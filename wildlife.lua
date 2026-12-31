return function(A)
    local mt = minetest
    local hare = {id="field_hare", label="Field hare", art="hare",
        radius=.21, height=.52, top=.78, hp=4, speed=2.65, fps=34}
    local quail = {id="quail", label="Quail", art="quail",
        radius=.18, height=.45, top=.59, hp=3, speed=2.15, fps=42}
    mt.register_craftitem("amberwild:game_meat",{
        description="Raw Game Meat", inventory_image="awv_game_meat.png",
        groups={food_meat=1, food_meat_raw=1},
    })
    mt.register_craftitem("amberwild:roast",{
        description="Roast Game", inventory_image="awv_roast.png",
        groups={food_meat=1, food_meat_cooked=1}, on_use=mt.item_eat(5),
    })
    mt.register_craft({type="cooking", recipe="amberwild:game_meat",
        output="amberwild:roast", cooktime=6})
    local function animate(self, moving)
        if self.moving == moving then return end
        self.moving = moving
        self.object:set_animation(moving and {x=25,y=45} or {x=0,y=24},
            moving and self.def.fps or 10,0,true)
    end
    local function activate(self, data)
        local t = data ~= "" and mt.deserialize(data,true) or {}
        self.source = type(t)=="table" and t.source=="wild" and "wild" or "egg"
        self.wait,self.absent,self.pause = 0,0,math.random(1,4)
        self.object:set_acceleration({x=0,y=-10,z=0})
        self.object:set_armor_groups({fleshy=100})
        self.object:set_yaw(math.random()*2*math.pi)
        animate(self,false)
    end
    local function punch(self, attacker)
        if not attacker then return end
        local ent = attacker:get_luaentity()
        local name = attacker:is_player() and attacker:get_player_name()
            or (ent and ent._amberwild and ent.owner) or ""
        if mt.is_protected(self.object:get_pos(),name) then return true end
        self.alarm = attacker:get_pos()
        self.fright = 1.4
    end
    local function die(self)
        if self.dead then return end
        self.dead = true
        local p = self.object:get_pos()
        if p then mt.add_item(p,"amberwild:game_meat") end
    end
    local function threat(self,p)
        local danger, range
        for _,ob in ipairs(mt.get_objects_inside_radius(p,5)) do
            local e=ob:get_luaentity()
            local hunted=e and e._amberwild and e._quarry==self.object
            local startled=ob:is_player() and not ob:get_player_control().sneak
            if hunted or startled then
                local q=ob:get_pos()
                local gap=q and vector.distance(p,q)
                if gap and gap<(hunted and 5 or 3.4) and (not range or gap<range)
                    and mt.line_of_sight(p,q) then
                    danger,range=q,gap
                end
            end
        end
        return danger
    end
    local turns={0,.65,-.65,1.25,-1.25}
    local function step(self,dt)
        if self.dead then return end
        self.wait=self.wait+dt
        if self.wait<.24 then return end
        dt,self.wait=self.wait,0
        local ob,d=self.object,self.def
        local p=ob:get_pos()
        if not p then return end
        if self.source=="wild" then
            self.absent=self.absent+dt
            for _,player in ipairs(mt.get_connected_players()) do
                if vector.distance(player:get_pos(),p)<36 then self.absent=0 break end
            end
            if self.absent>120 then ob:remove() return end
        end
        local danger=threat(self,p)
        if danger then self.alarm,self.fright=danger,.85 end
        local angle,speed
        if self.alarm and self.fright>0 then
            self.fright=self.fright-dt
            angle=math.atan2(p.z-self.alarm.z,p.x-self.alarm.x)
            speed=d.speed
            self.pause,self.until_stop=2,nil
        else
            self.pause=self.pause-dt
            if self.pause<=0 then
                self.heading=math.random()*math.pi*2
                self.pause=math.random(3,6)
                self.until_stop=self.pause-1.15
            end
            if self.until_stop and self.pause>self.until_stop then
                angle,speed=self.heading,d.speed*.36
            end
        end
        local v=ob:get_velocity()
        v.x,v.z=0,0
        if angle then
            for _,turn in ipairs(turns) do
                local dir={x=math.cos(angle+turn),y=0,z=math.sin(angle+turn)}
                if A.safe_step(p,dir,speed,d) then
                    v.x,v.z=dir.x*speed,dir.z*speed
                    ob:set_yaw(mt.dir_to_yaw(dir)+math.pi)
                    if d==hare and math.abs(v.y)<.01 then v.y=2.35 end
                    break
                end
            end
        end
        ob:set_velocity(v)
        animate(self,v.x~=0 or v.z~=0)
    end
    for _,d in ipairs({hare,quail}) do
        local w=d.radius
        local art="awv_prey_"..d.art
        mt.register_entity("amberwild:"..d.id,{
            type="animal", _aw_game=true, def=d,
            initial_properties={
                physical=true, collide_with_objects=false, static_save=true,
                hp_max=d.hp, stepheight=1.1, infotext=d.label,
                collisionbox={-w,0,-w,w,d.height,w},
                selectionbox={-w,0,-w,w,d.top,w},
                visual="mesh", visual_size={x=1,y=1,z=1},
                mesh=art..".b3d", textures={art..".png"}, backface_culling=false,
            },
            on_activate=activate, on_step=step, on_punch=punch, on_death=die,
            get_staticdata=function(self) return mt.serialize({source=self.source}) end,
        })
        mt.register_craftitem("amberwild:egg_"..d.id,{
            description=d.label.." Spawn Egg", inventory_image="awv_"..d.art.."_egg.png",
            on_place=function(stack, player, pointed)
                if not player or not player:is_player() or pointed.type~="node" then return stack end
                local feet,name=A.feet(pointed.under),player:get_player_name()
                if vector.distance(player:get_pos(),feet)<=8 and A.spawn(d,feet,"egg",name) then
                    if not mt.is_creative_enabled(name) then stack:take_item() end
                else
                    mt.chat_send_player(name,"Choose nearby unprotected ground with room above it.")
                end
                return stack
            end,
        })
    end
    local cap=math.min(3,math.floor(tonumber(mt.settings:get("amberwild_spawn_cap") or "") or 8))
    local policy=mt.settings:get("amberwild_wildlife") or "auto"
    if policy=="off" or cap<1 or not mt.settings:get_bool("amberwild_natural_spawn",true) then return end
    local terrain={}
    mt.register_on_mods_loaded(function()
        if policy~="on" and (not mt.registered_nodes["default:dirt"] or A.has_prey_pack()) then return end
        for _,name in ipairs({"default:dirt_with_grass","default:dirt_with_dry_grass",
            "default:dry_dirt_with_dry_grass","default:dirt_with_coniferous_litter",
            "default:dirt_with_rainforest_litter","default:dirt_with_snow","default:snow"}) do
            if mt.registered_nodes[name] then terrain[#terrain+1]=name end
        end
        if #terrain==0 and policy=="on" then terrain={"group:grass_block","group:soil"} end
    end)
    local timer,turn=0,0
    mt.register_globalstep(function(dt)
        if #terrain==0 then return end
        timer=timer+dt
        if timer<14 then return end
        timer=0
        local players=mt.get_connected_players()
        if #players==0 then return end
        turn=turn%#players+1
        local p=players[turn]:get_pos()
        local count=0
        for _,ob in ipairs(mt.get_objects_inside_radius(p,40)) do
            local e=ob:get_luaentity()
            if e and e._aw_game then
                count=count+1
                if count>=cap then return end
            end
        end
        local a,r=math.random()*2*math.pi,math.random(12,23)
        local x,z=math.floor(p.x+math.cos(a)*r+.5),math.floor(p.z+math.sin(a)*r+.5)
        local y=math.floor(p.y)
        local sites=mt.find_nodes_in_area_under_air({x=x-3,y=y-6,z=z-3},
            {x=x+3,y=y+6,z=z+3},terrain)
        for _=1,math.min(4,#sites) do
            local ground=table.remove(sites,math.random(#sites))
            local feet=A.feet(ground)
            if (mt.get_natural_light(feet,.5) or 0)>=8 and not mt.is_protected(ground,"")
                and not mt.is_protected(feet,"") then
                local node=mt.get_node(ground).name
                local d
                if node:find("snow") or node:find("coniferous") then d=hare
                elseif node:find("dry_grass") or node:find("rainforest") then d=quail
                else d=math.random(2)==1 and hare or quail end
                if A.spawn(d,feet,"wild") then return end
            end
        end
    end)
end
