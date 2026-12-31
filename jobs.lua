return function(A)
    local mt = minetest
    local function search(job, use, target, nodes, reward, label)
        return {job=job, use=use, target=target, nodes=nodes, reward=reward, label=label}
    end
    local function scout(job, use, target, accepts)
        return {job=job, use=use, target=target, accepts=accepts}
    end
    local roles = {
        fox=search("Fruit finder","Marks a visible apple or ripe blueberry bush.","Fruit",
            {"default:apple","default:blueberry_bush_leaves_with_berries","group:food_apple"}),
        wolf=scout("Pack guard","Flags a visible monster or reports time to dawn or dusk.","Hostile mob",
            function(e) return e.type=="monster" or e.is_monster==true end),
        rabbit=search("Seed gatherer","Finds one wheat seed in nearby grass.","Grass",
            {"group:grass"},"farming:seed_wheat","one wheat seed"),
        leopard=scout("Trail tracker","Marks an unclaimed Amberwild wanderer in sight.","Wild wanderer",
            function(e) return e._amberwild and e.owner=="" end),
        deer=search("Florist","Marks nearby wildflowers for dyes or decoration.","Flowers",
            {"group:flower"}),
        tiger=search("Fire lookout","Warns of visible lava or flames on the surface.","Fire hazard",
            {"group:lava","group:igniter","fire:basic_flame"}),
        panda=search("Kindling","Collects one stick near a tree or bamboo.","Tree cover",
            {"group:tree","group:bamboo","group:leaves"},"default:stick","one stick"),
        raccoon=scout("Lost and found","Marks a dropped item in sight without picking it up.","Dropped item",
            function(e) return e.name=="__builtin:item" end),
        squirrel=search("Tree nursery","Finds one apple tree sapling near apple tree leaves.","Apple foliage",
            {"default:leaves"},"default:sapling","one apple tree sapling"),
        otter=search("River potter","Collects one clay lump at the water's edge.","Shore",
            {"group:water"},"default:clay_lump","one clay lump"),
        lynx=search("Snow scout","Marks a patch of visible snow or ice.","Snow or ice",
            {"group:snowy","default:ice","group:ice"}),
        bear=search("Berry picker","Gathers blueberries near a ripe bush.","Blueberry bush",
            {"default:blueberry_bush_leaves_with_berries"},"default:blueberries","blueberries"),
        goat=search("Pathfinder","Marks higher ground with room to stand on a rocky or grassy hill.","High ground",
            {"group:stone","group:soil"}),
        cat=search("Lamplighter","Locates a nearby outdoor torch or lamp.","Light",
            {"group:torch","default:torch","default:meselamp","default:torch_wall"}),
        fennec=search("Water scout","Marks open water in sight, even at night.","Water",{"group:water"}),
        badger=search("Gravel sifter","Finds one flint near a gravel patch.","Gravel",
            {"default:gravel","group:gravel"},"default:flint","one flint"),
        redpanda=search("Camp cook","Makes one trail mix near foliage.","Foliage",
            {"group:leaves"},"amberwild:trail_mix","one trail mix"),
        zebra=search("Fiber gatherer","Gathers one cotton tuft near wild cotton or dry grass.","Dry grass or cotton",
            {"farming:cotton_wild","default:dry_grass_1","default:dry_grass_2","default:dry_grass_3",
             "default:dry_grass_4","default:dry_grass_5","group:dry_grass"},"farming:cotton","one cotton tuft"),
        lion=scout("Roll call","Counts your other visible companions and marks the closest.","Companion",
            function(e,name) return e._amberwild and e.owner==name end),
        skunk=search("Mushroom scout","Marks brown mushrooms in sight for cooking.","Brown mushroom",
            {"flowers:mushroom_brown"}),
    }
    for _,d in ipairs(A.cast) do
        local role = assert(roles[d.id],d.id)
        d.job,d.use = role.job,role.use
    end
    local marks = {}
    local function clear(player)
        local name=player:get_player_name()
        if marks[name] then player:hud_remove(marks[name].id) end
        marks[name]=nil
    end
    mt.register_on_leaveplayer(clear)
    local function mark(player, q, text)
        clear(player)
        local name=player:get_player_name()
        local id=player:hud_add({type="waypoint", name=text, text=" m",
            precision=1, number=0xffdf83, world_pos=q})
        if not id then return false end
        local token={id=id}
        marks[name]=token
        mt.after(20,function()
            if marks[name]~=token then return end
            local p=mt.get_player_by_name(name)
            if p then clear(p) else marks[name]=nil end
        end)
        return true
    end
    local function locate(self,player,role)
        local name = player:get_player_name()
        local center = self.object:get_pos()
        local eye = vector.add(player:get_pos(),{x=0,y=player:get_properties().eye_height or 1.625,z=0})
        if role.accepts then
            local nearest,dist,count=nil,math.huge,0
            for _,obj in ipairs(mt.get_objects_inside_radius(center,20)) do
                local e=obj:get_luaentity()
                if e and e~=self and role.accepts(e,name) then
                    local point=obj:get_pos()
                    if point and not mt.is_protected(point,name) and mt.line_of_sight(eye,point) then
                        count=count+1
                        local gap=vector.distance(center,point)
                        if gap<dist then nearest,dist=point,gap end
                    end
                end
            end
            return nearest,count
        end
        local filter={}
        for _,id in ipairs(role.nodes) do
            if id:match("^group:") or mt.registered_nodes[id] then
                filter[#filter+1]=id
            end
        end
        if #filter==0 then return nil,0,"This game has no matching resource." end
        local r=role.reward and 5 or 16
        local offset={x=r,y=5,z=r}
        local list=mt.find_nodes_in_area_under_air(vector.subtract(center,offset),vector.add(center,offset),filter)
        local climb=self.def.id=="goat"
        table.sort(list,function(a,b)
            if climb and a.y~=b.y then return a.y>b.y end
            return vector.distance(center,a)<vector.distance(center,b)
        end)
        for i=1,math.min(#list,48) do
            local q=list[i]
            local above={x=q.x,y=q.y+1,z=q.z}
            if (not climb or (q.y>center.y and A.can_stand(A.feet(q),self.def)))
                and not mt.is_protected(q,name)
                and (mt.get_natural_light(above,.5) or 0)>=7 then
                local clear_path,hit=mt.line_of_sight(eye,q)
                if clear_path or (hit and vector.equals(hit,q)) then return q end
            end
        end
    end
    function A.work(self,player)
        local d,name=self.def,player:get_player_name()
        if self.owner~=name or name=="" then return false end
        local point=self.object:get_pos()
        if not point or vector.distance(player:get_pos(),point)>8 or mt.is_protected(point,name) then
            return false
        end
        local function say(text) mt.chat_send_player(name,d.name.."  /  "..text) end
        local role=roles[d.id]
        local now=mt.get_gametime()
        local key="amberwild:work_"..d.id
        local ready=math.max(self.work_ready or 0,player:get_meta():get_int(key))
        if now<ready then
            say(("Ready again in %d s."):format(ready-now))
            return false
        end
        self.work_ready=now+3
        local q,count,reason=locate(self,player,role)
        if not q and d.id=="wolf" then
            local t=mt.get_timeofday()
            local daytime=t>=.25 and t<.75
            local edge=daytime and .75 or .25
            local minutes=math.ceil(((edge-t)%1)*1440)
            say(("No monsters spotted. %dh %02dm of game time until %s."):format(
                math.floor(minutes/60),minutes%60,daytime and "dusk" or "dawn"))
            self.work_ready=now+12
            return true
        end
        if not q then
            say(reason or ("Nothing in sight. "..d.use))
            return false
        end
        if role.reward and mt.registered_items[role.reward] then
            local inv=player:get_inventory()
            if not inv or not inv:room_for_item("main",role.reward)
                or not inv:add_item("main",role.reward):is_empty() then
                say("Make space in your inventory first.")
                return false
            end
            self.work_ready=now+120
            player:get_meta():set_int(key,self.work_ready)
            say("Brought you "..role.label..".")
        else
            if not mark(player,q,role.target) then return false end
            self.work_ready=now+12
            local note=d.id=="lion" and ("I spotted "..count.." other companions. ") or ""
            if role.reward then note="This game lacks that item. " end
            say(note..role.target.." marked for 20 s.")
        end
        return true
    end
end
