return function(A)
    local mt = minetest
    local function awake(d)
        local t = mt.get_timeofday()
        if d.time == "day" then return t > .22 and t < .78 end
        if d.time == "night" then return t < .25 or t > .75 end
        return math.abs(t-.25) < .12 or math.abs(t-.75) < .12
    end
    local function horizontal(p, q)
        local x,z = p.x-q.x, p.z-q.z
        return math.sqrt(x*x+z*z)
    end
    local function choose_goal(self, p)
        local d, id = self.def, self.def.id
        self.goal, self.action = nil, "Exploring"
        self.stop = .65
        self.plan = math.random(4,8)
        if d.social > 0 and math.random() < .6 then
            for _,obj in ipairs(mt.get_objects_inside_radius(p, d.social+3)) do
                local other = obj:get_luaentity()
                if other and other ~= self and other._amberwild and other.def.id == id
                    and horizontal(obj:get_pos(),self.home) < 9 then
                    self.goal = obj:get_pos()
                    self.stop, self.action = 2.3, "Keeping together"
                    return
                end
            end
        end
        if math.random()<.57 then
            local target = mt.find_node_near(p,5,d.interests)
            if target and horizontal(target,self.home)<9 then
                self.goal,self.stop,self.action=target,1.65,d.habit
                return
            end
        end
        local a, r = math.random()*math.pi*2, math.random(2,7)
        self.goal = {x=self.home.x+r*math.cos(a),y=p.y,z=self.home.z+r*math.sin(a)}
    end
    local function decide(self,p,near,r,dt)
        local d = self.def
        if self.mode == "stay" then return near and near:get_pos(),0,"Staying","idle" end
        if self.mode == "follow" then
            local owner = mt.get_player_by_name(self.owner)
            if not owner then
                if self._order then A.cancel_hunt(self) end
                return nil,0,"Waiting","idle"
            end
            local q=owner:get_pos()
            if self._order then
                local goal,speed,state,clip,stop,kind=A.hunt(self,p,q,dt)
                if goal then return goal,speed,state,clip,stop,kind end
            end
            return A.follow(self,p,q)
        end
        if self._quarry and (not awake(d) or (near and (r<math.max(4,d.fear) or
                A.edible(d,near:get_wielded_item():get_name())))) then
            A.cancel_hunt(self)
        end
        local home_dist = horizontal(p,self.home)
        if home_dist > 10 and not self._quarry then self.returning = true end
        if home_dist < 3 then self.returning = false end
        if self.returning then return self.home,d.speed*.8,"Returning","idle",1.4,"return" end
        if near then
            local food = A.edible(d,near:get_wielded_item():get_name())
            if food and home_dist < 9 then
                return near:get_pos(),r > 2 and d.speed*.65 or 0,"Interested","alert",1.95,"food"
            end
            if r < d.fear and self.owner == "" and not near:get_player_control().sneak then
                if d.id == "skunk" then
                    self.warning = (self.warning or 0)+dt
                    if self.warning < 1.5 then return near:get_pos(),0,"Warning","alert" end
                end
                local away = vector.subtract(p,near:get_pos())
                if away.x == 0 and away.z == 0 then away.x=1 end
                return vector.add(p,away),math.min(4.7,d.speed*1.4),"Startled","alert",0,"flee"
            end
            if r < 4 then return near:get_pos(),0,"Watching","alert" end
        end
        self.warning = 0
        if not awake(d) then
            if home_dist > 2.5 then return self.home,d.speed*.45,"Returning","idle",1.4,"return" end
            return nil,0,"Resting","rest"
        end
        if self.reserved<=mt.get_gametime() then
            local goal,speed,state,clip,stop,kind=A.hunt(self,p,self.home,dt)
            if goal then return goal,speed,state,clip,stop,kind end
        end
        self.plan = (self.plan or 0)-dt
        if self.plan <= 0 then choose_goal(self,p) end
        local gap = horizontal(p,self.goal)
        if gap <= self.stop or self.plan < 1.2 then
            local action = self.action
            if action == "Exploring" then action = "Foraging" end
            return self.goal,0,action,"forage"
        end
        return self.goal,d.speed*.6,self.action,"walk",self.stop,"roam"
    end
    function A.step(self,dt)
        self.elapsed = (self.elapsed or 0)+dt
        if self.elapsed < .19 then return end
        dt,self.elapsed = self.elapsed,0
        local obj,d = self.object,self.def
        local p,v = obj:get_pos(),obj:get_velocity()
        if not p or not v then return end
        local player,nearest = nil,math.huge
        for _,other in ipairs(mt.get_connected_players()) do
            local dist = vector.distance(p,other:get_pos())
            if dist < nearest then player,nearest = other,dist end
        end
        if self.source == "wild" and self.owner == "" and nearest > 32 then
            self.absent = (self.absent or 0)+dt
            if self.absent > 180 then obj:remove() return end
        else self.absent = 0 end
        if nearest > math.max(d.fear,7) then player = nil end
        local goal,speed,action,clip,stop,kind=decide(self,p,player,nearest,dt)
        local dir,_,cap=A.navigate(self,p,goal,speed,dt,stop,kind)
        if not dir and speed>0 then
            self.plan,speed,clip=0,0,"idle"
        end
        dir,speed=A.separate(self,p,dir,cap or speed,dt)
        if dir and self._quarry and not A.hunt_step(self,p,dir,speed,dt) then
            dir,speed,action,clip=nil,0,"Waiting","idle"
        end
        if not dir and (clip=="walk" or clip=="hop") then clip="idle" end
        if dir then
            obj:set_yaw(mt.dir_to_yaw(dir)+math.pi)
            v.x,v.z = dir.x*speed,dir.z*speed
            if d.gait.hop>0 or action=="Pouncing" then
                clip="hop"
                if math.abs(v.y)<.01 then v.y=d.gait.hop>0 and d.gait.hop or 2.65 end
            else clip="walk" end
        else
            v.x,v.z = 0,0
            if goal and horizontal(p,goal)>.1 then
                obj:set_yaw(mt.dir_to_yaw(vector.subtract(goal,p))+math.pi)
            end
        end
        obj:set_velocity(v)
        A.animate(self,clip,speed)
        A.state(self,action)
    end
end
