-- Minimal in-memory Luanti fixture. Anything touching mapgen, global player
-- controls, or the host inventory layout is intentionally not implemented.
local mode = os.getenv("AW_TEST_MODE")
local path = os.getenv("AMBERWILD_PATH") or (os.getenv("HOME").."/.minetest/mods/amberwild")
local builtin = (os.getenv("LUANTI_BUILTIN") or "/usr/share/luanti/builtin").."/common/"
local M = {mode=mode,path=path,objects={},steps={},fields={},leave={},players={},messages={},
    time=.5,clock=10,forms={},loaded={},protected=false,blocked=false,creative=false}
local function nop() end
local mt = {
    settings={},registered_nodes={},registered_items={},registered_entities={},
    registered_chatcommands={},registered_craftitems={},log=nop
}
minetest,core=mt,mt
dofile(builtin.."math.lua")
dofile(builtin.."vector.lua")
dofile(builtin.."serialize.lua")
local function pos(x,y,z) return vector.new(x or 0,y or 0,z or 0) end
M.pos=pos
function mt.settings:get(k) if k=="amberwild_spawn_cap" then return "3" end end
function mt.settings:get_bool(k,default)
    if k=="amberwild_natural_spawn" then return mode~="disabled" end
    return default
end
function mt.get_current_modname() return "amberwild" end
function mt.get_modpath(name) if name=="amberwild" then return path end end
function mt.get_timeofday() return M.time end
function mt.get_gametime() return math.floor(M.clock) end
function mt.get_us_time() return math.floor(M.clock*1000000) end
function mt.get_connected_players() return M.players end
function mt.get_player_by_name(name)
    for _,p in ipairs(M.players) do if p.name==name then return p end end
end
function mt.is_creative_enabled(_) return M.creative end
function mt.check_player_privs(who,privs)
    local p=type(who)=="string" and mt.get_player_by_name(who) or who
    for name,val in pairs(privs) do if val and not p.privs[name] then return false,{name} end end
    return true,{}
end
function mt.get_player_privs(name) return mt.get_player_by_name(name).privs end
function mt.formspec_escape(v) assert(type(v)=="string");return v end
function mt.colorize(_,v) return v end
function mt.show_formspec(name,form,text) M.forms[name]={form=form,text=text} end
function mt.close_formspec(name) M.forms[name]=nil end
function mt.chat_send_player(name,text) M.messages[#M.messages+1]={name,text} end
function mt.register_globalstep(cb) table.insert(M.steps,cb) end
function mt.register_on_player_receive_fields(cb) table.insert(M.fields,cb) end
function mt.register_on_leaveplayer(cb) table.insert(M.leave,cb) end
function mt.register_on_mods_loaded(cb) table.insert(M.loaded,cb) end
function mt.register_chatcommand(name,def)
    assert(not mt.registered_chatcommands[name],"command collision "..name)
    mt.registered_chatcommands[name]=def
end
function mt.register_entity(name,def)
    assert(name:match("^amberwild:") and not mt.registered_entities[name],name)
    def.name=name
    mt.registered_entities[name]=def
end
function mt.register_craftitem(name,def)
    assert(name:match("^amberwild:") and not mt.registered_items[name],name)
    mt.registered_items[name]=def
    mt.registered_craftitems[name]=def
end
M.recipes={}
function mt.register_craft(def)
 assert(def.output:match("^amberwild:"))
 M.recipes[type(def.recipe)=="table" and def.recipe[1] or def.recipe]=def
end
function mt.item_eat(hp,empty)
 return function(stack,user)
  user.healed=hp
  return ItemStack(empty)
 end
end
function mt.is_protected(_,_) return M.protected end
mt.record_protection_violation=nop
mt.registered_nodes.air={walkable=false,buildable_to=true,liquidtype="none",groups={}}
mt.registered_nodes["default:dirt_with_grass"]={walkable=true,liquidtype="none",groups={soil=1}}
mt.registered_nodes["default:water_source"]={walkable=false,liquidtype="source",groups={water=1}}
for k,v in pairs(mt.registered_nodes) do mt.registered_items[k]=v end
function mt.get_node(q)
    local y=math.floor(q.y+.5)
    return {name=(y<=0 or M.blocked) and "default:dirt_with_grass" or "air"}
end
mt.get_node_or_nil=mt.get_node
function mt.get_item_group(name,group)
    local def=mt.registered_items[name] or {}
    return (def.groups or {})[group] or 0
end
function mt.get_biome_data() return {biome=1} end
function mt.get_biome_name() return M.biome or "grassland" end
function mt.get_natural_light() return 15 end
mt.get_node_light=mt.get_natural_light
function mt.find_node_near() return nil end
function mt.find_nodes_in_area_under_air(a,b)
    return {pos((a.x+b.x)/2,0,(a.z+b.z)/2)}
end
function mt.find_nodes_in_area() return {} end
function mt.line_of_sight() return true end
function mt.dir_to_yaw(d) return -math.atan2(d.x,d.z) end
function mt.yaw_to_dir(a) return pos(-math.sin(a),0,math.cos(a)) end
mt.add_particle=nop
mt.add_particlespawner=nop
mt.sound_play=nop
function mt.get_objects_inside_radius(q,r)
    local out={}
    for _,group in ipairs({M.players,M.objects}) do
        for _,o in ipairs(group) do
            if o:get_pos() and vector.distance(q,o:get_pos())<=r then out[#out+1]=o end
        end
    end
    return out
end
function mt.objects_inside_radius(q,r)
    local list,i=mt.get_objects_inside_radius(q,r),0
    return function() i=i+1;return list[i] end
end
local Stack={}
Stack.__index=Stack
function ItemStack(s)
    if type(s)=="table" then s=s:to_string() end
    local name,count=(s or ""):match("^(%S*)%s*(%d*)")
    return setmetatable({name=name,n=tonumber(count) or (name=="" and 0 or 1)},Stack)
end
function Stack:get_name() return self.name end
function Stack:get_count() return self.n end
function Stack:is_empty() return self.n==0 end
function Stack:get_definition() return mt.registered_items[self.name] end
function Stack:to_string() return self.name.." "..self.n end
function Stack:take_item(n)
    local name=self.name
    n=math.min(self.n,n or 1)
    self.n=self.n-n
    if self.n==0 then self.name="" end
    return ItemStack(name.." "..n)
end
local Base={}
function Base:get_pos() if not self.removed then return vector.new(self.q) end end
function Base:get_velocity() return vector.new(self.v) end
function Base:get_luaentity() return self.entity end
function Base:get_attach() return nil end
function Base:is_player() return false end
function Base:get_player_name() return "" end
local Player=setmetatable({},{__index=Base})
Player.__index=Player
function M.player(name)
    local p=setmetatable({name=name,q=pos(0,.5,0),v=pos(),privs={interact=true},
        meta={},bag={},wield=ItemStack(),keys={}},Player)
    M.players[#M.players+1]=p
    return p
end
function Player:get_player_name() return self.name end
function Player:is_player() return true end
function Player:get_player_control() return self.keys end
function Player:get_wielded_item() return ItemStack(self.wield) end
function Player:set_wielded_item(v) self.wield=ItemStack(v) end
function Player:get_meta() return self end
function Player:get_int(k) return tonumber(self.meta[k]) or 0 end
function Player:get_string(k) return self.meta[k] or "" end
function Player:set_string(k,v) self.meta[k]=tostring(v) end
Player.set_int=Player.set_string
function Player:get_inventory() return self end
function Player:room_for_item(list,_) return list=="main" and #self.bag<32 end
function Player:add_item(list,stack)
    assert(list=="main" and self:room_for_item(list,stack))
    local val=ItemStack(stack)
    assert(mt.registered_items[val.name],"unregistered item "..val.name)
    table.insert(self.bag,val)
    return ItemStack()
end
local Object=setmetatable({},{__index=Base})
Object.__index=Object
function Object:set_pos(q) self.q=vector.new(q) end
function Object:set_velocity(v) self.v=vector.new(v) end
function Object:set_acceleration(a) self.a=vector.new(a) end
function Object:add_velocity(v) self.v=vector.add(self.v,v) end
function Object:set_yaw(yaw) self.yaw=yaw end
function Object:get_yaw() return self.yaw end
M.drops={}
function mt.add_item(q,item) table.insert(M.drops,{q=q,item=item}) end
function Object:get_hp() return self.hp or self.props.hp_max or 10 end
function Object:punch(attacker,delta,caps,dir)
    if self.entity.on_punch and self.entity:on_punch(attacker,delta,caps,dir) then return end
    self.hp=math.max(0,self:get_hp()-caps.damage_groups.fleshy)
    if self.hp<=0 then
        if self.entity.on_death then self.entity:on_death(attacker) end
        self:remove()
    end
end
function Object:set_properties(props) for k,v in pairs(props) do self.props[k]=v end end
function Object:get_properties() return self.props end
function Object:set_animation(frames,speed) self.animation={frames,speed} end
function Object:remove()
    if self.entity.on_deactivate and not self.removed then self.entity:on_deactivate(true) end
    self.removed=true
end
function Object:set_animation_frame_speed(fps) self.animation[2]=fps end
Object.set_armor_groups=nop
Object.set_texture_mod=nop
function mt.add_entity(q,name,staticdata)
    local def=assert(mt.registered_entities[name],name)
    local ob=setmetatable({q=vector.new(q),v=pos(),a=pos(),props={},yaw=0},Object)
    ob:set_properties(def.initial_properties)
    ob.entity=setmetatable({object=ob},{__index=def})
    table.insert(M.objects,ob)
    ob.entity:on_activate(staticdata or "",0)
    return ob
end
function M.tick(o,dt)
    M.clock=M.clock+dt
    o.entity:on_step(dt,{touching_ground=o.q.y<.6,collides=false,collisions={}})
    o.v=vector.add(o.v,vector.multiply(o.a,dt))
    o.q=vector.add(o.q,vector.multiply(o.v,dt))
    if o.q.y<=.5 then o.q.y=.5;o.v.y=0 end
    for _,v in ipairs({o.q.x,o.q.y,o.q.z}) do assert(v==v and math.abs(v)<1000) end
end
return M
