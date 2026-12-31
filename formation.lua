return function(A)
    local mt=minetest
    local min,max,sqrt,abs=math.min,math.max,math.sqrt,math.abs
    local packs,serial={},0
    local function length(x,z) return sqrt(x*x+z*z) end
    function A.leave_pack(self)
        local pack=self._pack
        if not pack then return end
        pack.slots[self._slot]=nil
        pack.count=pack.count-1
        if pack.count==0 then packs[pack.name]=nil end
        self._pack,self._slot,self._offset,self._settle=nil,nil,nil,nil
    end
    local function join(self,p,q)
        local pack=packs[self.owner] or {name=self.owner,slots={},count=0}
        packs[self.owner]=pack
        local ring,base,best,offset=0,0
        repeat
            local n,r=8+6*ring,3.25+2.65*ring
            local cost=math.huge
            for i=1,n do
                if not pack.slots[base+i] then
                    local a=(i-1+.5*(ring%2))*2*math.pi/n
                    local dx,dz=math.cos(a)*r,math.sin(a)*r
                    local score=length(p.x-q.x-dx,p.z-q.z-dz)
                    if score<cost then
                        cost,best,offset=score,base+i,{x=dx,z=dz}
                    end
                end
            end
            base,ring=base+n,ring+1
        until best
        pack.slots[best],pack.count=self,pack.count+1
        self._pack,self._slot,self._offset=pack,best,offset
    end
    function A.sync_pack(self)
        if not self._serial then serial=serial+1 self._serial=serial end
        if self._pack and (self.mode~="follow" or self.owner~=self._pack.name) then A.leave_pack(self) end
        if self.mode=="follow" and not self._pack then
            local owner=mt.get_player_by_name(self.owner)
            if owner then join(self,self.object:get_pos(),owner:get_pos()) end
        end
    end
    local function improve(self,p,q)
        if self._order then return end
        local pack=self._pack
        local v=self._offset
        local x,z=p.x-q.x,p.z-q.z
        local old=length(x-v.x,z-v.z)
        local now=mt.get_gametime()
        if old<1 or self._review==now then return end
        self._review=now
        local gain,swap=.35
        for _,other in pairs(pack.slots) do
            if other~=self and not other._order then
                local t=other._offset
                local a=other.object:get_pos()
                if a then
                    local ax,az=a.x-q.x,a.z-q.z
                    local benefit=old+length(ax-t.x,az-t.z)-length(x-t.x,z-t.z)-length(ax-v.x,az-v.z)
                    if benefit>gain then gain,swap=benefit,other end
                end
            end
        end
        if swap then
            pack.slots[self._slot],pack.slots[swap._slot]=swap,self
            self._slot,swap._slot=swap._slot,self._slot
            self._offset,swap._offset=swap._offset,self._offset
        end
    end
    local function slot(self,q)
        local v=self._offset
        if not v or self._pack.count==1 then return end
        local x,z=q.x+v.x,q.z+v.z
        for _,k in ipairs({1,.86,1.17}) do
            for _,dy in ipairs({0,1,-1,2,-2}) do
                local spot={x=x,y=math.floor(q.y)+dy+.51,z=z}
                if k~=1 then
                    spot.x=math.floor(q.x+v.x*k+.5)
                    spot.z=math.floor(q.z+v.z*k+.5)
                end
                if A.can_stand(spot,self.def) then return spot end
            end
        end
    end
    function A.follow(self,p,q)
        A.sync_pack(self)
        local dist=length(p.x-q.x,p.z-q.z)
        local gate=self._pack.gate
        if gate and (mt.get_gametime()>gate.expires or length(q.x-gate.x,q.z-gate.z)<3.2) then gate=nil end
        if self._pack.count>1 and dist<10 then
            local s=self._settle
            local now=mt.get_gametime()
            if not s or length(s.x-q.x,s.z-q.z)>.7 or abs(s.y-q.y)>1 then
                self._settle={x=q.x,z=q.z,y=q.y,since=now}
            elseif now-s.since>=5 and (not gate or length(p.x-gate.x,p.z-gate.z)>2.6) and dist<length(self._offset.x,self._offset.z)+1.2 and dist>1.4
                and abs(p.y-q.y)<1.6 and mt.line_of_sight(vector.offset(p,0,.8,0),vector.offset(q,0,.8,0)) then
                return q,0,"Following","idle"
            end
            improve(self,p,q)
        else
            self._settle=nil
        end
        local spot=slot(self,q)
        if gate and spot and length(spot.x-gate.x,spot.z-gate.z)<2.65 then
            spot=nil
        end
        local target=spot or q
        local gap=length(p.x-target.x,p.z-target.z)
        local stop=spot and .16 or (gate and 1.6 or self.def.gap)
        local speed=min(5.4,max(.65,(gap-stop)*1.65+.55))
        if gap<stop+.05 and abs(target.y-p.y)<1.2 and
           (spot or mt.line_of_sight(vector.offset(p,0,.85,0),vector.offset(q,0,.85,0))) then
            return q,0,"Following","idle"
        end
        return target,speed,"Following","idle",stop,"follow"
    end
    local function spacing(self,other,dir)
        if other==self.object or other==self._quarry then return end
        if other:is_player() then
            if self.mode~="stay" then return 1.48 end
            return
        end
        local e=other:get_luaentity()
        if not e or e.name=="__builtin:item" then return end
        if e._amberwild then
            if self.mode=="stay" and e.mode~="stay" then return end
            if dir and self._route and self._route.path and self.mode=="follow" then
                if not e._route or not e._route.path or self._serial<e._serial then return .95 end
            end
            return dir and 1.4 or 1.68
        end
        local props=other:get_properties()
        if props and props.physical then
            local box=props.collisionbox
            return box and min(2.3,1+max(abs(box[1]),abs(box[4]))) or 1.4
        end
    end
    local turns={0,.62,-.62,1.18,-1.18,1.57,-1.57,2.35,-2.35,math.pi}
    function A.separate(self,p,dir,speed,dt)
        local vx,vz=dir and dir.x*speed or 0,dir and dir.z*speed or 0
        local wait=min(.38,max(.19,dt))
        local near={}
        local fx,fz,small=0,0,99
        for _,obj in ipairs(mt.get_objects_inside_radius(p,3.6)) do
            local radius=spacing(self,obj,dir)
            if radius then
                local q=obj:get_pos()
                if q and abs(p.y-q.y)<1.45 then
                    local x,z=p.x-q.x,p.z-q.z
                    local r=length(x,z)
                    if r<radius+.04+speed*wait then
                        if r<.001 then
                            local a=dir and math.atan2(dir.z,dir.x) or self._serial*2.399963
                            x,z,r=math.cos(a)*.001,math.sin(a)*.001,.001
                        end
                        small=min(small,r+max(0,1.4-radius))
                        local nx,nz=x/r,z/r
                        if r<radius-.015 then
                            local strength=(radius-r)*3.2
                            fx,fz=fx+nx*strength,fz+nz*strength
                        end
                        near[#near+1]={x=nx,z=nz,limit=(radius-r)/wait}
                    end
                end
            end
        end
        if #near==0 then return dir,speed end
        local f=length(fx,fz)
        local crowded=small<1.22
        if crowded or not dir then
            local strength=min(.95,2.9/max(.01,f))
            local dx,dz=fx*strength,fz*strength
            if crowded and dir and small>.01 then
                dx,dz=dx+dir.x*.55,dz+dir.z*.55
            end
            local s=min(2.9,length(dx,dz))
            if s<.14 then return nil,0 end
            local angle=math.atan2(dz,dx)
            for _,turn in ipairs({0,.62,-.62,1.22,-1.22}) do
                local trial={x=math.cos(angle+turn),y=0,z=math.sin(angle+turn)}
                if A.safe_step(p,trial,s,self.def) then return trial,s end
            end
            return nil,0
        end
        if f>3.2 then fx,fz=fx*3.2/f,fz*3.2/f end
        local x,z=vx+fx,vz+fz
        for _,o in ipairs(near) do
            local approach=x*o.x+z*o.z
            local correction=min(o.limit,2.6)-approach
            if correction>0 then
                x,z=x+o.x*correction,z+o.z*correction
                if dir and approach<-.4 then
                    local side=(vx*o.z-vz*o.x)>=0 and 1 or -1
                    local amount=min(1.8,-approach*.64)*side
                    x,z=x+o.z*amount,z-o.x*amount
                end
            end
        end
        local s=min(length(x,z),max(speed,2.65))
        if s<.12 then return nil,0 end
        if x==vx and z==vz then return dir,speed end
        local angle=math.atan2(z,x)
        for _,turn in ipairs(turns) do
            local trial={x=math.cos(angle+turn),y=0,z=math.sin(angle+turn)}
            local cap=s
            for _,o in ipairs(near) do
                local approach=trial.x*o.x+trial.z*o.z
                if approach<-.001 then
                    cap=min(cap,max(0,-o.limit+.07)/-approach)
                end
            end
            if cap>.1 and A.safe_step(p,trial,cap,self.def) then return trial,cap end
        end
        return nil,0
    end
end
