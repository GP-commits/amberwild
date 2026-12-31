-- Companion job tests. Run with the same LuaJIT fixture as integration.lua.
local M=dofile((os.getenv("AW_TEST_DIR") or ".").."/mock.lua")
local mt=minetest
local A={cast=dofile(M.path.."/cast.lua"),feet=function(q) return M.pos(q.x,q.y+.51,q.z) end,
    can_stand=function() return true end}
dofile(M.path.."/jobs.lua")(A)
local owner=M.player("Work")
local guest=M.player("Guest")
local timers,mark,removed={},nil,0
function owner:get_properties() return {eye_height=1.6} end
function owner:hud_add(def) assert(def.type=="waypoint");mark=def;return 1 end
function owner:hud_remove(id) assert(id==1);mark=nil;removed=removed+1 end
function mt.after(t,cb) assert(t==20);timers[#timers+1]=cb end
local expected={rabbit="farming:seed_wheat",panda="default:stick",squirrel="default:sapling",
    otter="default:clay_lump",bear="default:blueberries",badger="default:flint",
    redpanda="amberwild:trail_mix",zebra="farming:cotton"}
for _,key in pairs(expected) do mt.registered_items[key]={} end
for _,node in ipairs({"default:leaves","default:blueberry_bush_leaves_with_berries","flowers:mushroom_brown"}) do
    mt.registered_nodes[node]={}
end
local p=M.pos(2,.51,0)
local ob={get_pos=function() return p end}
local test_targets={{type="monster"},{name="__builtin:item"},{_amberwild=true,owner=""},{_amberwild=true,owner=owner.name}}
for _,target in ipairs(test_targets) do
    M.objects[#M.objects+1]={get_pos=function() return M.pos(5,.51,3) end,get_luaentity=function() return target end}
end
local q=M.pos(4,2,1)
function mt.find_nodes_in_area_under_air() return {q} end
local names={}
for _,d in ipairs(A.cast) do
    assert(d.job and not names[d.job] and #d.use<74,d.id)
    names[d.job]=true
    local e={def=d,object=ob,owner=owner.name}
    assert(not A.work(e,guest))
    M.protected=true;assert(not A.work(e,owner));M.protected=false
    mt.line_of_sight=function() return false,M.pos(2,2,2) end
    if d.id=="wolf" then
        assert(A.work(e,owner) and M.messages[#M.messages][2]:find("6h 00m of game time until dusk",1,true))
        M.clock=M.clock+12;M.time=0
        assert(A.work(e,owner) and M.messages[#M.messages][2]:find("6h 00m of game time until dawn",1,true))
        M.clock=M.clock+12;M.time=.5
    else
        assert(not A.work(e,owner),"blocked target "..d.id)
    end
    M.clock=M.clock+4
    mt.line_of_sight=function(_,pt)
        if vector.equals(pt,q) then return false,q end
        return true
    end
    local old_size=#owner.bag
    assert(A.work(e,owner),d.id)
    assert(not A.work(e,owner),"cooldown "..d.id)
    if expected[d.id] then
        assert(#owner.bag==old_size+1 and owner.bag[#owner.bag].name==expected[d.id])
        assert(not A.work({def=d,object=ob,owner=owner.name},owner))
    else
        assert(#owner.bag==old_size and mark)
    end
end
assert(#owner.bag==8 and #timers==12)
for i=1,#timers-1 do timers[i]();assert(mark) end
timers[#timers]();assert(not mark and removed==12)
M.clock=M.clock+121
local e={def=A.cast[1],object=ob,owner=owner.name}
assert(A.work(e,owner) and mark)
local rabbit
for _,d in ipairs(A.cast) do if d.id=="rabbit" then rabbit=d end end
local gatherer={def=rabbit,object=ob,owner=owner.name}
local old_size=#owner.bag
local room_for_item=owner.room_for_item
owner.room_for_item=function() return false end
assert(not A.work(gatherer,owner) and #owner.bag==old_size)
owner.room_for_item=room_for_item
M.clock=M.clock+4
mt.registered_items[expected.rabbit]=nil
assert(A.work(gatherer,owner) and mark and mark.name=="Grass" and #owner.bag==old_size)
for _,fn in ipairs(M.leave) do fn(owner) end
assert(not mark)
print("PASS 20 distinct jobs, blocked targets, protection, owner checks, cooldowns, 8 supplies and 12 private marks")
