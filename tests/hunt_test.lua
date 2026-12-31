local M=dofile(os.getenv("AW_TEST_DIR").."/mock.lua")
local mt,pos=minetest,M.pos
local enabled=M.mode~="off"
local allow_wild=M.mode~="tameonly"
local get=mt.settings.get_bool
function mt.settings:get_bool(k,d)
    if k=="amberwild_hunting" then return enabled end
    if k=="amberwild_wild_hunting" then return allow_wild end
    return get(self,k,d)
end
math.randomseed(804)
dofile(M.path.."/init.lua")
for _,cb in ipairs(M.loaded) do cb() end
local p=M.player("Scout")
p.wield=ItemStack("amberwild:whistle")
p.keys.sneak=true
local function pet(id,x,z,who)
    local raw=mt.serialize({owner=who or p.name,mode="follow"})
    return mt.add_entity(pos(x,.51,z or 0),"amberwild:"..id,raw)
end
local function whistle(o) o.entity:on_rightclick(p) end
local function spawn(id,x)
    local own=id:match("^amberwild:")
    if own then return mt.add_entity(pos(x,.51,0),id) end
    mt.registered_entities[id]={name=id,type="animal",health=5,growth_scale=1,
        hp=5,despawn_after=500,initial_properties={hp_max=5,physical=true},on_activate=function() end}
    return mt.add_entity(pos(x,.51,0),id)
end
local function clear()
    for _,o in ipairs(M.objects) do if not o.removed then o:remove() end end
    M.objects={}
    M.drops={}
end
local function ticks(n,o,prey)
    for i=1,n do
        M.tick(o,.1)
        if prey and not prey.removed then M.clock=M.clock-.1 M.tick(prey,.1) end
    end
end
M.time=.25
local wolf=pet("wolf",5,0,"")
local hare=spawn("amberwild:field_hare",9)
ticks(60,wolf,hare)
if enabled and allow_wild then
    assert(hare.removed and #M.drops==1 and M.drops[1].item=="amberwild:game_meat")
    assert(not wolf.entity._quarry)
    local quail=spawn("amberwild:quail",wolf.q.x+1)
    ticks(20,wolf)
    assert(not quail.removed,"wild rest interval")
else assert(not hare.removed and not wolf.entity._quarry) end
clear()
wolf=pet("wolf",2)
hare=spawn("amberwild:field_hare",7)
ticks(10,wolf)
assert(not wolf.entity._quarry and not hare.removed)
whistle(wolf)
ticks(80,wolf,hare)
if not enabled then
    assert(not hare.removed and not wolf.entity._order)
    print("PASS hunting disabled")
    return
end
assert(hare.removed and #M.drops==1 and not wolf.entity._order and not wolf.entity._quarry)
assert(vector.distance(wolf.q,p.q)<3.5,"did not return to owner")
clear()
local guest=M.player("Guest")
guest.wield=ItemStack("amberwild:whistle")
guest.keys.sneak=true
wolf=pet("wolf",2)
wolf.entity:on_rightclick(guest)
assert(not wolf.entity._order)
guest.q=pos(60,.51,0)
local herb=pet("deer",3)
whistle(herb)
assert(not herb.entity._order)
local cat=pet("cat",-2)
hare=spawn("amberwild:field_hare",6)
whistle(cat)
ticks(20,cat)
assert(cat.entity._order and not cat.entity._quarry)
whistle(cat)
assert(not cat.entity._order)
whistle(wolf)
ticks(2,wolf)
assert(wolf.entity._quarry==hare)
local fox=pet("fox",2,2)
whistle(fox)
ticks(2,fox)
assert(not fox.entity._quarry,"multiple hunters on one animal")
whistle(wolf)
assert(not wolf.entity._order and not wolf.entity._quarry)
whistle(wolf)
ticks(2,wolf)
assert(wolf.entity._quarry==hare)
p.wield=ItemStack()
p.keys.sneak=false
whistle(wolf)
assert(wolf.entity.mode=="stay" and not wolf.entity._order and not wolf.entity._quarry)
p.wield=ItemStack("amberwild:whistle")
p.keys.sneak=true
whistle(wolf)
assert(not wolf.entity._order)
clear()
wolf=pet("wolf",2)
hare=spawn("amberwild:field_hare",8)
whistle(wolf)
ticks(2,wolf)
local sight=mt.line_of_sight
mt.line_of_sight=function() return false end
hare.q.x=4
ticks(35,wolf)
assert(not hare.removed and not wolf.entity._order)
mt.line_of_sight=sight
clear()
wolf=pet("wolf",2)
hare=spawn("amberwild:field_hare",7)
local guard=mt.is_protected
mt.is_protected=function(q,_) return q.x>=3 and q.x<4 end
whistle(wolf)
ticks(4,wolf)
assert(not wolf.entity._order and not hare.removed and wolf.q.x<3)
mt.is_protected=guard
clear()
for _,id in ipairs({"mobs_animal:bunny","animalia:chicken","animalworld:hare"}) do
    wolf=pet("wolf",2)
    local prey=spawn(id,6)
    local strikes=0
    function prey:punch(attacker,t,caps,dir)
        assert(attacker==wolf and t==1 and dir.x>0 and caps.damage_groups.fleshy==4)
        assert(not M.protected and not self.entity.owner)
        strikes=strikes+1
        self.entity.health=self.entity.health-4
        if self.entity.health<=0 then self:remove() end
    end
    whistle(wolf)
    ticks(2,wolf)
    assert(wolf.entity._quarry==prey)
    M.protected=true
    ticks(4,wolf)
    assert(strikes==0 and not wolf.entity._quarry)
    M.protected=false
    whistle(wolf)
    ticks(2,wolf)
    assert(wolf.entity._quarry==prey)
    prey.entity.owner="AnotherPlayer"
    ticks(4,wolf)
    assert(strikes==0 and not wolf.entity._quarry)
    prey.entity.owner=nil
    whistle(wolf)
    ticks(40,wolf)
    assert(strikes==2 and prey.removed and #M.drops==0,id)
    clear()
end
wolf=pet("wolf",2)
whistle(wolf)
M.clock=M.clock+50
ticks(2,wolf)
assert(not wolf.entity._order)
whistle(wolf)
local raw=wolf.entity:get_staticdata()
wolf:remove()
wolf=mt.add_entity(pos(2,.51,0),"amberwild:wolf",raw)
assert(not wolf.entity._order and wolf.entity.mode=="follow")
print("PASS hunt, cooldowns, diets, single pursuit, recall, occlusion, new owners, third-party punch, return and reload ("..M.mode..")")
