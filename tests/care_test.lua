local M=dofile(os.getenv("AW_TEST_DIR").."/mock.lua")
local mt=minetest
mt.registered_items["bucket:bucket_empty"]={groups={}}
dofile(M.path.."/init.lua")
for _,cb in ipairs(M.loaded) do cb() end
local p,guest=M.player("Ranger"),M.player("Visitor")
local function interact(e,item,n)
    p.wield=ItemStack("amberwild:"..item.." "..(n or 1))
    e:on_rightclick(p)
    return p.wield.name
end
local function reload(e)
    local raw=e:get_staticdata()
    local name=e.name
    local pos=e.object:get_pos()
    e.object:remove()
    return mt.add_entity(pos,name,raw).entity
end
local function submit(k)
    for _,cb in ipairs(M.fields) do cb(p,"amberwild:journal",{[k]=true}) end
end
assert(mt.registered_chatcommands.amberwild.func(p.name,""))
submit("kit");assert(#p.bag==0)
p.privs.give=true
submit("kit")
assert(#p.bag==3 and p.bag[1].name=="amberwild:whistle" and p.bag[2].name=="amberwild:pail" and p.bag[3].n==4)
p.privs.give=false
local used,personalities,locations,strides={},{},{},{}
for i,d in ipairs(dofile(M.path.."/cast.lua")) do
    local e=mt.add_entity(M.pos(2,.51,0),"amberwild:"..d.id,"").entity
    local def=e.def
    for seen,val in pairs({[used]=def.job,[personalities]=def.temper,[locations]=def.habitat,[strides]=def.gait.label}) do
        assert(val and not seen[val],d.id)
        seen[val]=true
    end
    p.keys.sneak=false
    p.v=M.pos(.9,0,0)
    M.time=def.bonus=="day" and .05 or .50
    assert(interact(e,"trail_mix",2)=="amberwild:trail_mix")
    assert(e.owner=="" and e.trust==1 and e.candidate==p.name,d.id)
    e:on_rightclick(p)
    assert(p.wield.n==1 and e.trust==1)
    e=reload(e);assert(e.trust==1 and e.next_feed>M.clock)
    M.clock=M.clock+4
    guest.wield=ItemStack("amberwild:trail_mix")
    e:on_rightclick(guest)
    assert(guest.wield.n==1 and e.candidate==p.name)
    p.keys.sneak=true;p.v=M.pos()
    local prev=mt.find_node_near
    mt.find_node_near=function() return M.pos(2,0,1) end
    M.time=({night=.02,day=.53,twilight=.25})[def.bonus] or .5
    interact(e,"trail_mix")
    if def.target>3 then
        assert(e.trust==3 and e.owner=="")
        M.clock=M.clock+4
        interact(e,"trail_mix")
    end
    assert(e.owner==p.name and e.fed and e.trust==0,d.id)
    mt.find_node_near=prev
    p.keys.sneak=false
    guest.wield=ItemStack("amberwild:pail")
    e:on_rightclick(guest)
    assert(guest.wield.name=="amberwild:pail" and e.fed)
    M.protected=true
    assert(interact(e,"pail")=="amberwild:pail" and e.fed)
    M.protected=false
    assert(interact(e,"pail")=="amberwild:milk")
    assert(e.milk_ready==math.floor(M.clock)+180 and not e.fed)
    local empty=mt.registered_items[p.wield.name].on_use(p.wield,p)
    assert(empty.name=="amberwild:pail" and p.healed==4)
    e=reload(e)
    assert(interact(e,"pail")=="amberwild:pail")
    assert(interact(e,"trail_mix")=="" and e.fed)
    assert(interact(e,"trail_mix")=="amberwild:trail_mix" and e.fed)
    M.clock=M.clock+179
    assert(interact(e,"pail")=="amberwild:pail")
    M.clock=M.clock+1
    p.wield=ItemStack("bucket:bucket_empty 3")
    local room=p.room_for_item
    p.room_for_item=function() return false end
    e:on_rightclick(p)
    assert(e.fed and p.wield.n==3)
    p.room_for_item=room
    e:on_rightclick(p)
    assert(p.wield.n==2 and p.bag[#p.bag].name=="amberwild:milk_bucket" and not e.fed)
    p.bag={}
    M.clock=M.clock+200
    assert(interact(e,"pail")=="amberwild:pail" and not e.fed)
    e.object:remove()
end
for _,pair in ipairs({{"amberwild:milk","amberwild:pail"},{"amberwild:milk_bucket","bucket:bucket_empty"}}) do
    local r=assert(M.recipes[pair[1]])
    assert(r.output=="amberwild:cheese 2" and r.replacements[1][2]==pair[2])
end
-- Previously tamed companion without any of the new fields.
local old=mt.add_entity(M.pos(2,.51,0),"amberwild:rabbit",mt.serialize({owner=p.name,mode="stay",source="egg"})).entity
assert(old.owner==p.name and old.mode=="stay" and old.fed)
M.creative=true
assert(interact(old,"pail")=="amberwild:pail" and p.bag[1].name=="amberwild:milk")
mt.registered_items["farming:seed_wheat"]={groups={}}
function p:get_properties() return {eye_height=1.6} end
interact(old,"whistle")
assert(old.mode=="stay" and old.work_ready>M.clock and p.bag[2].name=="farming:seed_wheat")
old=reload(old)
assert(old.work_ready>M.clock and old.milk_ready>M.clock and not old.fed)
interact(old,"whistle")
assert(#p.bag==2)
print("PASS 20 unique profiles, trust bonuses, protection, creative kit, feeding, milk cooldowns, cheese, tool integration and old saves")
