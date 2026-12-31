return function(A)
    local mt = minetest
    local floor, abs, min, max = math.floor, math.abs, math.min, math.max
    local function round(n) return floor(n+.5) end
    local function distance(p,q)
        return math.sqrt((p.x-q.x)^2+(p.z-q.z)^2)
    end
    local function direction(p,q)
        local r=distance(p,q)
        if r<.001 then return end
        return {x=(q.x-p.x)/r,y=0,z=(q.z-p.z)/r}
    end
    local neighbors={{1,0},{-1,0},{0,1},{0,-1}}
    local levels={0,1,-1}
    local function key(x,y,z) return x..":"..y..":"..z end
    local function terrain(d)
        local cache={}
        local tall={height=d.height+1}
        local function column(x,y,z)
            local id=key(x,y,z)
            if cache[id]~=nil then return cache[id] end
            local q={x=x,y=y,z=z}
            cache[id]=A.can_stand(A.feet(q),d) and q or false
            return cache[id]
        end
        local function landing(x,y,z)
            for _,dy in ipairs(levels) do
                local q=column(x,y+dy,z)
                if q then return q end
            end
        end
        local function pass(a,b)
            if not b or abs(a.y-b.y)>1 then return false end
            if a.y==b.y then return true end
            return A.can_stand(A.feet(a.y<b.y and a or b),tall)
        end
        local function open(p,from,dir,length)
            local v=from
            for i=1,math.ceil(length/.27) do
                local delta=min(i*.27,length)
                local x,z=p.x+dir.x*delta,p.z+dir.z*delta
                local nextcol=landing(round(x),v.y,round(z))
                if not pass(v,nextcol) then return false end
                for cx=round(x-.31),round(x+.31) do
                    for cz=round(z-.31),round(z+.31) do
                        if not pass(nextcol,landing(cx,nextcol.y,cz)) then return false end
                    end
                end
                v=nextcol
            end
            return v
        end
        return column,landing,pass,open
    end
    local function detour(start,target,landing,pass)
        local queue,seen={start},{[key(start.x,start.y,start.z)]=true}
        local best=start
        for cursor=1,88 do
            local a=queue[cursor]
            if not a then break end
            if distance(a,target)<distance(best,target) then best=a end
            if best==target then break end
            for _,step in ipairs(neighbors) do
                local b=landing(a.x+step[1],a.y,a.z+step[2])
                if b then
                    local id=key(b.x,b.y,b.z)
                    if not seen[id] and pass(a,b) then
                        seen[id]=a
                        queue[#queue+1]=b
                    end
                end
            end
        end
        if best==start then return end
        local path={}
        while best~=start do
            table.insert(path,1,best)
            best=seen[key(best.x,best.y,best.z)]
        end
        return path
    end
    local function plan(start,goal,column,landing,pass)
        local dir=direction(start,goal)
        if not dir then return end
        local len=min(10,distance(start,goal))
        local y=start.y+max(-3,min(3,floor(goal.y)-start.y))
        local x,z=round(start.x+dir.x*len),round(start.z+dir.z*len)
        local target=landing(x,y,z) or landing(x,start.y,z)
        if not target then
            for _,step in ipairs(neighbors) do
                local b=landing(x+step[1],start.y,z+step[2])
                if b and b~=start and (not target or distance(start,b)<distance(start,target)) then target=b end
            end
        end
        if not target or target==start then return end
        local function air(q) return {x=q.x,y=q.y+1,z=q.z} end
        local raw=mt.find_path and mt.find_path(air(start),air(target),5,1,1,"A*_noprefetch")
        if raw and #raw<=48 then
            local path,prev={},start
            for _,v in ipairs(raw) do
                local b=column(v.x,v.y-1,v.z)
                if not pass(prev,b) or distance(prev,b)>1.01 then break end
                if b~=prev then path[#path+1]=b end
                prev=b
            end
            if prev==target and #path>0 then return path end
        end
        return detour(start,target,landing,pass)
    end
    function A.safe_step(p,dir,speed,d)
        local _,land,_,open=terrain(d)
        local start=land(round(p.x),floor(p.y),round(p.z))
        return not not (start and open(p,start,dir,max(.8,.25*speed+.2)))
    end
    function A.clear_route(self)
        self._route=nil
    end
    function A.navigate(self,p,goal,speed,dt,stop,kind)
        if not goal or speed<=0 then A.clear_route(self) return end
        local gap=distance(p,goal)
        if gap<.001 then A.clear_route(self) return end
        stop=max(0,stop or 0)
        local period=max(.19,dt)
        local col,land,pass,open=terrain(self.def)
        local start=land(round(p.x),floor(p.y),round(p.z))
        if not start then A.clear_route(self) return end
        local route=self._route or {wait=0,stuck=0,side=1}
        self._route=route
        route.wait=max(0,route.wait-dt)
        if route.last and distance(route.last,p)<min(.07,.23*speed*dt) then
            route.stuck=route.stuck+dt
        else route.stuck=0 end
        route.last={x=p.x,z=p.z}
        local stuck=route.stuck>=.5
        if stuck or route.kind~=kind or (route.goal and
                (distance(goal,route.goal)>1.8 or abs(goal.y-route.goal.y)>1.5)) then
            route.path=nil
        end
        route.kind=kind
        local dir=direction(p,goal)
        local horizon=max(3.25,stop+.3,speed*period+.35)
        local direct=open(p,start,dir,min(gap,horizon))
        if direct and gap<=stop+.025 then A.clear_route(self) return end
        if direct and not stuck and (not route.path or gap<=horizon) then
            route.path=nil
            return dir,nil,min(speed,max(.05,gap-stop)/period)
        end
        if kind~="flee" and not route.path and route.wait<=0 then
            route.path=plan(start,goal,col,land,pass)
            if route.path and kind=="follow" and self._pack and self._pack.count>1 then
                for i=1,min(7,#route.path) do
                    local k=route.path[i]
                    if (not land(k.x-1,k.y,k.z) and not land(k.x+1,k.y,k.z)) or
                        (not land(k.x,k.y,k.z-1) and not land(k.x,k.y,k.z+1)) then
                        self._pack.gate={x=k.x,z=k.z,expires=mt.get_gametime()+8}
                        break
                    end
                end
            end
            route.goal={x=goal.x,y=goal.y,z=goal.z}
            route.wait=route.path and .8 or 1.35
            if stuck then route.side=-route.side end
        end
        if route.path and not stuck then
            for i=min(4,#route.path),1,-1 do
                local q=route.path[i]
                local r=distance(p,q)
                if r<.125 then
                    for j=1,i do table.remove(route.path,1) end
                    break
                end
                local aim=direction(p,q)
                local dest=open(p,start,aim,r)
                if dest and dest.y==q.y then
                    for j=1,i-1 do table.remove(route.path,1) end
                    return aim,nil,min(speed,r/period)
                end
            end
            route.path=nil
        end
        local angle=math.atan2(dir.z,dir.x)
        for _,offset in ipairs({.65,-.65,1.14,-1.14,1.55,-1.55}) do
            local a=angle+route.side*offset
            local trial={x=math.cos(a),y=0,z=math.sin(a)}
            if open(p,start,trial,max(1.05,speed*period+.3)) then
                if offset<0 then route.side=-route.side end
                if stuck then route.stuck=0 end
                return trial,nil,speed
            end
        end
        route.last=nil
    end
end
