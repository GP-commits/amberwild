-- Test steering against a local voxel map. No Luanti client required.
local M=dofile(os.getenv("AW_TEST_DIR").."/mock.lua")
local mt=minetest
local A={}
function A.feet(g) return M.pos(g.x,g.y+.51,g.z) end
local tiles={}
local function key(x,z) return x..":"..z end
local function put(x,z,v) tiles[key(x,z)]=v end
local function cell(x,z) return tiles[key(x,z)] or 0 end
function A.can_stand(p,d)
    local tile=cell(p.x,p.z)
    if tile=="roof" then return p.y<1 and d.height<2 end
    return type(tile)=="number" and tile==math.floor(p.y)
end
dofile(M.path.."/navigation.lua")(A)
local mob={def={height=1.86}}
local start=M.pos(0,.51,0)
local east=M.pos(1,0,0)
local calls=0
local scripted
function mt.find_path(a,b,rise,jump,drop,algorithm)
    assert(algorithm=="A*_noprefetch" and jump==1 and drop==1 and rise<=6)
    assert(vector.distance(a,b)<14)
    calls=calls+1
    return scripted
end
local function route(p,q,stop,speed,kind)
    local dt=.2
    local dir,_,cap=A.navigate(mob,p,q,speed,dt,stop,kind)
    if not dir then return p,false end
    assert(math.abs(vector.length(dir)-1)<.0001 and dir.y==0)
    local nextp=vector.add(p,vector.multiply(dir,dt*math.min(speed,cap or speed)))
    local y=cell(math.floor(nextp.x+.5),math.floor(nextp.z+.5))
    assert(type(y)=="number" and math.abs(y-math.floor(p.y))<=1,"unsafe landing")
    nextp.y=y+.51
    return nextp,true
end
local function reach(goal,stop,speed,kind)
    local p=start
    for tick=1,90 do
        local moving
        p,moving=route(p,goal,stop,speed,kind)
        if not moving and vector.distance(p,goal)<=stop+.05 then return p end
    end
    error(kind.." failed to reach "..mt.serialize(goal).." from "..mt.serialize(p))
end
reach(M.pos(8,.51,0),.7,4.6,"follow")
assert(calls==0,"open terrain must not pathfind")
put(1,0,1)
assert(A.safe_step(start,east,2,mob.def))
put(0,0,"roof")
assert(not A.safe_step(start,east,2,mob.def),"low ceiling on upward step")
tiles={}
-- Wall between a follower and owner already inside stopping distance.
put(1,0,3)
scripted={M.pos(0,1,0),M.pos(0,1,1),M.pos(1,1,1),M.pos(2,1,1),M.pos(2,1,0)}
local arrival=reach(M.pos(2,.51,0),2.2,3.1,"follow")
assert(calls==1 and arrival.z>.8)
-- An engine route may cross a non-walkable hazard. Reject it and detour.
for _,bad in ipairs({"water","fire","unloaded",-5,4}) do
    A.clear_route(mob)
    tiles={}
    put(1,0,bad)
    scripted={M.pos(0,1,0),M.pos(1,1,0),M.pos(2,1,0),M.pos(3,1,0)}
    assert(not A.safe_step(start,east,4.2,mob.def))
    reach(M.pos(3,.51,0),.25,4.2,"return")
end
tiles={}
scripted=nil
for z=-2,2 do put(2,z,3) end
reach(M.pos(6,.51,0),.65,3,"hunt")
-- Changing the target invalidates the route. Fleeing doesn't pathfind.
A.clear_route(mob)
local p=route(start,M.pos(20,.51,0),1,4,"track")
local before=calls
local dir=A.navigate(mob,p,M.pos(-3,.51,0),3,.2,.7,"track")
assert(dir and dir.x<-.7)
dir=A.navigate(mob,start,M.pos(4,.51,0),3,.2,.2,"flee")
assert(dir and calls==before)
-- A non-node obstruction stalls the creature despite a clear line.
tiles={}
A.clear_route(mob)
local tried_side=false
for _=1,6 do
    dir=A.navigate(mob,start,M.pos(5,.51,0),2,.2,.2,"track")
    if dir and math.abs(dir.z)>.1 then tried_side=true end
end
assert(tried_side,"failed to sidestep a dynamic obstruction")
-- No exit. Braking must be safe and path queries remain throttled.
tiles={}
for i=-1,1 do for j=-1,1 do
    if i~=0 or j~=0 then put(i,j,"water") end
end end
A.clear_route(mob)
before=calls
for _=1,12 do assert(not A.navigate(mob,start,M.pos(5,.51,0),4,.2,.2,"follow")) end
assert(calls-before==2)
print("PASS navigation, clear ground, stairs, headroom, obstruction, hazard detours, pursuit, flee and throttling")
