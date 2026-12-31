return function(A)
    local mt=minetest
    local allowed=mt.settings:get_bool("amberwild_hunting",true)
    local natural=allowed and mt.settings:get_bool("amberwild_wild_hunting",true)
    local profiles={
        wolf={5.3,4,medium=1,large=2,small=0},
        fox={4.9,3,medium=2,small=1},
        fennec={4.8,3,small=2},
        lynx={5.2,4,medium=2,small=1},
        cat={4.7,3,small=2},
        leopard={5.6,5,medium=2,large=1},
        lion={5.3,6,large=3,medium=0},
        tiger={5.5,6,large=3,medium=0},
        bear={4.4,5,medium=1,large=0},
    }
    local claims=setmetatable({},{__mode="kv"})
    local function message(self,msg)
        if self.owner~="" then mt.chat_send_player(self.owner,self.def.name.." "..msg) end
    end
    function A.hunter(d) return allowed and profiles[d.id]~=nil end
    function A.cancel_hunt(self)
        if self._quarry then claims[self._quarry]=nil end
        self._quarry,self._seen,self._order,self._until=nil,nil,nil,nil
        self._hits,self._lost,self._strike,self._rush=0,0,0,false
        A.clear_route(self)
    end
    function A.order_hunt(self)
        if not allowed then return message(self,"cannot hunt on this server.") end
        if not A.hunter(self.def) then return message(self,"doesn't hunt. Use the whistle without sneaking for "..self.def.job..".") end
        if self._order then
            A.cancel_hunt(self)
            return message(self,"is coming back.")
        end
        if self.mode~="follow" then return message(self,"is staying here. Ask her to follow first.") end
        self._order=mt.get_gametime()+45
        self._scan=0
        message(self,"will hunt once. Sneak and use the whistle again to recall her.")
    end
    local function finish(self,msg,rest)
        if self._order then message(self,msg) end
        A.cancel_hunt(self)
        self._scan=mt.get_gametime()+rest
    end
    function A.hunt_step(self,p,dir,speed,dt)
        local len=math.max(.45,speed*math.min(.45,math.max(.25,dt)))
        for i=1,math.ceil(len/.45) do
            local d=math.min(i*.45,len)
            local node=vector.round(vector.offset(p,dir.x*d,.1,dir.z*d))
            if mt.is_protected(node,"") or mt.is_protected(vector.offset(node,0,-1,0),"") then
                finish(self,"stopped at protected ground.",3)
                return false
            end
        end
        return true
    end
    local function unclaimed(obj,self)
        local other=claims[obj]
        return not other or other==self or not other.object:get_pos()
    end
    local function visible(self,p,q)
        return mt.line_of_sight(vector.offset(p,0,self.def.height*.67,0),vector.offset(q,0,.22,0))
    end
    local function valid(self,p,anchor,obj,profile)
        if not obj or obj==self.object then return end
        local q=obj:get_pos()
        if not q or math.abs(p.y-q.y)>3.5 or not unclaimed(obj,self) then return end
        local weight=profile[A.prey(obj)]
        if not weight or vector.distance(anchor,q)>(self._order and 17 or 12)
            or mt.is_protected(q,"") then return end
        return q,vector.distance(p,q),weight
    end
    local function acquire(self,p,anchor,profile,now)
        local best,cost=nil,math.huge
        for _,obj in ipairs(mt.get_objects_inside_radius(p,13)) do
            local q,r,weight=valid(self,p,anchor,obj,profile)
            if q and r-weight<cost and visible(self,p,q) then best,cost=obj,r-weight end
        end
        if best then
            claims[best],self._quarry= self,best
            self._hits,self._lost,self._strike=0,0,0
            self._until=now+16
            self._rush=false
        end
    end
    function A.hunt(self,p,anchor,dt)
        local profile=profiles[self.def.id]
        if not allowed or not profile or not (self._order or (natural and self.owner=="")) then return end
        local now=mt.get_gametime()
        if self._order and (now>=self._order or vector.distance(anchor,p)>19) then
            return finish(self,"is back on the trail with you.",3)
        end
        if not self._quarry and now<(self._scan or 0) then return end
        if mt.is_protected(p,"") then
            if self._quarry then return finish(self,"stopped at protected ground.",3) end
            self._scan=now+2
            return
        end
        if not self._quarry then
            self._scan=now+math.random(1,2)
            acquire(self,p,anchor,profile,now)
            if not self._quarry then return end
        end
        local obj=self._quarry
        local q,r=valid(self,p,anchor,obj,profile)
        if not q or r>18 or now>=self._until then
            return finish(self,"has stopped pursuing the trail.",8)
        end
        if not visible(self,p,q) then
            self._lost=self._lost+dt
            if self._lost>3 or not self._seen or mt.is_protected(self._seen,"") then
                return finish(self,"lost the trail.",5)
            end
            return self._seen,self.def.speed,"Tracking","alert",.5,"track"
        end
        self._lost,self._seen=0,vector.new(q)
        self._strike=self._strike-dt
        if r<=1.38 and math.abs(q.y-p.y)<1.1 then
            if self._strike<=0 then
                self._strike=1
                self._hits=self._hits+1
                local caps={full_punch_interval=1,damage_groups={fleshy=profile[2]}}
                local ok=pcall(obj.punch,obj,self.object,1,caps,vector.direction(p,q))
                if not ok then
                    mt.log("warning","[amberwild] An animal's punch handler failed. Ending pursuit.")
                    return finish(self,"cannot hunt that animal.",30)
                end
                if not obj:get_pos() or not A.prey(obj) then
                    return finish(self,"finished hunting. Check the ground for drops.",65)
                end
                if self._hits>=6 then return finish(self,"let the animal get away.",15) end
            end
            return q,0,"Striking","alert"
        end
        local v=obj:get_velocity()
        if r<5.8 or (v and v.x*v.x+v.z*v.z>1) then self._rush=true end
        if not self._rush then return q,self.def.speed*.77,"Stalking","walk",.9,"hunt" end
        local goal=q
        if v and r>2.3 then
            local lead=math.min(.45,r/profile[1]*.4,1.4/math.max(1,vector.length(v)))
            local ahead=vector.offset(q,v.x*lead,0,v.z*lead)
            if not mt.is_protected(ahead,"") then goal=ahead end
        end
        local leap=r<2.55 and math.abs(p.y-q.y)<.7
        return goal,profile[1],leap and "Pouncing" or "Chasing",leap and "hop" or "walk",.5,"hunt"
    end
end
