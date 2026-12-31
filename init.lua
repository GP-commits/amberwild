local mt = minetest
local path = mt.get_modpath("amberwild")
local A = {cast=dofile(path.."/cast.lua"), by_id={}}
for _,d in ipairs(A.cast) do A.by_id[d.id] = d end
dofile(path.."/character.lua")(A)
local function tell(player, message)
    mt.chat_send_player(player:get_player_name(), message)
end
local mix = "amberwild:trail_mix"
mt.register_craftitem(mix, {
    description = "Amberwild Trail Mix\nOffer to any wild wanderer",
    inventory_image = "aw_trail_mix.png",
})
mt.register_craft({
    type="shapeless", output=mix.." 4", recipe={"group:food_apple","group:leaves"},
})
mt.register_on_mods_loaded(function()
    for id,def in pairs(mt.registered_items) do
        if id:match(":apple$") and (not def.groups or not def.groups.food_apple) then
            mt.register_craft({type="shapeless", output=mix.." 4", recipe={id,"group:leaves"}})
        end
    end
end)
local food_groups = {
    berries={"food_apple","food_berry","food_berries"},
    herbs={"grass","food_wheat","wheat"},
    nuts={"seed","seeds","sapling","food_nut"},
    fish={"fish","meat","food_fish","food_meat","food_meat_raw","food_meat_cooked"},
}
local foods = {
    berries={apple=true,blueberries=true,berries=true,sweet_berry=true,strawberry=true},
    herbs={grass=true,tallgrass=true,wheat=true,dry_grass=true},
    nuts={seeds=true,seed=true,sapling=true,acorn=true},
    fish={fish=true,meat=true,salmon=true,cod=true,beef=true,mutton=true,chicken=true,
          porkchop=true,trout=true,carp=true,venison=true},
}
function A.edible(d, item)
    if item == mix then return true end
    local def = mt.registered_items[item]
    if not def or def.type=="tool" then return false end
    for _,group in ipairs(food_groups[d.food]) do
        if mt.get_item_group(item, group) > 0 then return true end
    end
    local key = item:match(":(.+)$") or ""
    if d.food == "herbs" and key:match("^grass_%d+$") then return true end
    if d.food == "nuts" and (key:match("^seed_") or key:match("_seeds?$") or key:match("_sapling$")) then
        return true
    end
    if d.food == "fish" then
        key = key:gsub("^raw_", ""):gsub("^cooked_", ""):gsub("_raw$", ""):gsub("_cooked$", "")
    end
    return foods[d.food][key] == true
end
function A.feet(g)
    return {x=g.x, y=g.y+.51, z=g.z}
end
local function safe_node(pos)
    local n = mt.get_node_or_nil(pos)
    if not n or n.name == "ignore" then return nil end
    local def = mt.registered_nodes[n.name]
    if not def or (def.damage_per_second or 0) > 0 or (def.drowning or 0) > 0
        or (def.liquidtype and def.liquidtype ~= "none")
        or (def.groups and (def.groups.liquid or 0) > 0) then return nil end
    return def
end
local function clear(p, d, actor)
    local bottom = math.floor(p.y)
    local top = math.floor(p.y+d.height+.499)
    for x=math.floor(p.x+.19),math.floor(p.x+.81) do
        for z=math.floor(p.z+.19),math.floor(p.z+.81) do
            for y=bottom,top do
                local q = {x=x,y=y,z=z}
                local def = safe_node(q)
                if not def or (y==bottom) ~= def.walkable then return false end
                if actor and mt.is_protected(q,actor) then return false end
            end
        end
    end
    return true
end
function A.can_stand(p,d)
    return clear(p,d,nil)
end
function A.spawn(d,feet,source,actor)
    if not clear(feet,d,actor or "") then return nil end
    for _,obj in ipairs(mt.get_objects_inside_radius(feet, 1.58)) do
        local e = obj:get_luaentity()
        if obj:is_player() or (e and (e._amberwild or e._aw_game or (obj:get_properties() or {}).physical)) then return nil end
    end
    return mt.add_entity(feet,"amberwild:"..d.id,mt.serialize({source=source,home=feet}))
end
local function egg_name(d) return "amberwild:egg_"..d.id end
function A.can_give(player)
    local name = player:get_player_name()
    return mt.is_creative_enabled(name) or mt.check_player_privs(name,{give=true})
end
function A.give_egg(player,d)
    if not A.can_give(player) then return end
    local inv = player:get_inventory()
    if not inv or not inv:room_for_item("main",egg_name(d)) then
        tell(player,"Make space in your inventory for a spawn egg.")
        return
    end
    inv:add_item("main",egg_name(d))
    tell(player,"Received one "..d.label.." spawn egg.")
end
local function place_egg(d,stack,player,pointed)
    if not player or not player:is_player() or pointed.type~="node" then return stack end
    local name = player:get_player_name()
    local feet = A.feet(pointed.under)
    local origin = player:get_pos()
    if vector.distance(origin,feet)>8 or not A.spawn(d,feet,"egg",name) then
        tell(player,"Choose nearby unprotected ground with clear space above it.")
        return stack
    end
    if not mt.is_creative_enabled(name) then stack:take_item() end
    return stack
end
local clips = {
    idle={0,30,9}, walk={31,55,24}, forage={56,80,13},
    rest={81,111,8}, alert={112,136,18}, hop={137,161,28},
}
function A.animate(self,clip,speed)
    local c = clips[clip]
    local fps = c[3]
    if clip=="walk" and speed then
        fps=math.max(9,math.min(64,math.floor(24*speed/self.def.gait.stride+.5)))
    elseif clip=="hop" then
        local launch=self.def.gait.hop
        fps=math.floor(24/((launch>0 and launch or 2.65)*.2+.10)+.5)
    end
    if self._clip ~= clip then
        self.object:set_animation({x=c[1],y=c[2]},fps,0,true)
    elseif fps ~= self._fps then
        self.object:set_animation_frame_speed(fps)
    end
    self._clip,self._fps = clip,fps
end
function A.state(self,text)
    local d = self.def
    local info = d.name.."  /  "..d.temper.." "..d.label.."  /  "..text.."\n"..A.status(self)
    if self._info ~= info then
        self.object:set_properties({infotext=info})
        self._info=info
    end
end
function A.bonded(player,d)
    return player:get_meta():get_int("amberwild:friend_"..d.id) == 1
end
dofile(path.."/navigation.lua")(A)
dofile(path.."/formation.lua")(A)
dofile(path.."/prey.lua")(A)
dofile(path.."/hunting.lua")(A)
dofile(path.."/wildlife.lua")(A)
dofile(path.."/jobs.lua")(A)
dofile(path.."/care.lua")(A)
local saved = {"source","owner","home","mode","trust","candidate","next_feed","reserved","fed","milk_ready","work_ready"}
local function activate(self,raw)
    local t = (raw~="" and mt.deserialize(raw,true)) or {}
    if type(t)~="table" then t={} end
    self.home=vector.new(t.home or self.object:get_pos())
    self.source=t.source=="wild" and "wild" or "egg"
    self.owner=type(t.owner)=="string" and t.owner or ""
    self.mode=self.owner=="" and "roam" or (t.mode=="stay" and "stay" or "follow")
    self.candidate=type(t.candidate)=="string" and t.candidate or ""
    for _,field in ipairs({"trust","next_feed","reserved","milk_ready","work_ready"}) do
        self[field]=math.max(0,tonumber(t[field]) or 0)
    end
    self.fed=t.fed==true or (t.fed==nil and self.owner~="")
    self.object:set_acceleration({x=0,y=-10,z=0})
    self.object:set_armor_groups({immortal=1})
    A.sync_pack(self)
    A.animate(self,"idle")
    A.state(self,self.owner=="" and "Wild" or "Companion")
end
local function deactivate(self)
    A.leave_pack(self)
    A.cancel_hunt(self)
end
local function save(self)
    local data={}
    for _,field in ipairs(saved) do data[field]=self[field] end
    return mt.serialize(data)
end
dofile(path.."/behavior.lua")(A)
for _,d in ipairs(A.cast) do
    local box = {-.31,0,-.31,.31,d.height,.31}
    local s = d.scale
    mt.register_entity("amberwild:"..d.id,{
        _amberwild=true, def=d,
        initial_properties={
            physical=true, collide_with_objects=true, static_save=true, stepheight=1.1,
            collisionbox=box, selectionbox=box,
            visual="mesh", mesh="awv_"..d.id..".b3d", textures={"awv_"..d.id..".png"},
            visual_size={x=s,y=s,z=s}, backface_culling=false,
            nametag=d.name, nametag_color="#FFF1C6", nametag_bgcolor="#17222AAA",
        },
        on_activate=activate, on_deactivate=deactivate, get_staticdata=save, on_rightclick=A.interact, on_step=A.step,
    })
    mt.register_craftitem(egg_name(d),{
        description=d.label.." Spawn Egg", inventory_image="aw_egg_"..d.id..".png",
        on_place=function(stack,player,pointed) return place_egg(d,stack,player,pointed) end,
    })
end
dofile(path.."/spawn.lua")(A)
dofile(path.."/journal.lua")(A)
