local M=dofile(os.getenv("AW_TEST_DIR").."/mock.lua")
local mt,pos=minetest,M.pos
math.randomseed(183)
dofile(M.path.."/init.lua")
for _,cb in ipairs(M.loaded) do cb() end
local p=M.player("Trek")
local cast=dofile(M.path.."/cast.lua")
local function spawn(x,z,mode,n)
    for i=1,n do
        local o=mt.add_entity(pos(x,.51,z),"amberwild:"..cast[i].id,mt.serialize({owner=p.name,mode=mode}))
        assert(o.props.collide_with_objects)
    end
end
local function simulate(steps,speed)
    for i=1,steps do
        local t=M.clock
        p.q.x=p.q.x+speed*.1
        for _,o in ipairs(M.objects) do
            M.clock=t
            M.tick(o,.1)
        end
    end
end
local function stats(name)
    local gap,far,still,close=99,0,0,99
    for i,o in ipairs(M.objects) do
        for j=1,i-1 do
            local q=M.objects[j].q
            gap=math.min(gap,math.sqrt((o.q.x-q.x)^2+(o.q.z-q.z)^2))
        end
        local r=vector.distance(o.q,p.q)
        far=math.max(far,r)
        close=math.min(close,r)
        if o.v.x==0 and o.v.z==0 then still=still+1 end
        if os.getenv("AW_DEBUG") then print(i,o.entity._slot,math.floor(o.q.x*10)*.1,math.floor(o.q.z*10)*.1,math.floor(o.v.x*10)*.1,math.floor(o.v.z*10)*.1) end
    end
    print(("%s: %d companions, %.2f min gap, %.2f near, %.2f far, %d stationary"):format(name,#M.objects,gap,close,far,still))
    return gap,far,still,close
end
local function clear()
    for _,o in ipairs(M.objects) do o:remove() end
    M.objects={}
end
spawn(0,0,"follow",20)
simulate(140,0)
local gap,r,n,near=stats("Stacked follow")
assert(gap>1.47 and r<7 and near>1.3 and n>=18)
simulate(90,3.3)
gap,r,n,near=stats("Moving")
assert(gap>1.05 and r<10)
simulate(120,0)
gap,r,n,near=stats("Stopped")
assert(gap>1.47 and r<7 and near>1.3 and n>=18)
clear()
p.q=pos(-4,.51,0)
spawn(0,0,"stay",20)
simulate(130,0)
gap,r,n=stats("Stacked stay")
assert(gap>1.3 and n>=18)
clear()
p.q=pos(-5,.51,0)
spawn(-7,0,"follow",6)
simulate(90,0)
local previous=mt.get_node_or_nil
function mt.get_node_or_nil(q)
    if q.x==0 and math.abs(q.z)>=1 and math.abs(q.z)<=10 and q.y>=1 and q.y<=4 then
        return {name="default:dirt_with_grass"}
    end
    return previous(q)
end
simulate(60,2)
simulate(300,0)
gap,r,n=stats("Through door")
assert(gap>1.32 and r<5)
clear()
print("PASS group separation, owner movement, stays, doorway, pack cleanup")
