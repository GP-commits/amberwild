-- Pure eligibility checks. No dependency on a running map or mob mods.
local path = os.getenv("AMBERWILD_PATH") or os.getenv("HOME").."/Amberwild/VoxelMod/companions"
local settings={value=""}
function settings:get(name) assert(name=="amberwild_extra_prey");return self.value end
minetest={settings=settings, registered_entities={["amberwild:quail"]={},["amberwild:field_hare"]={}}}
local A={}
local register=dofile(path.."/prey.lua")
register(A)
assert(not A.has_prey_pack())
minetest.registered_entities["animalia:rat"]={}
assert(A.has_prey_pack())
minetest.registered_entities["animalia:rat"]=nil
minetest.registered_entities["test:duck"]={}
assert(not A.has_prey_pack())
local o={hp=9,e={},properties={nametag=""}}
function o:get_luaentity() return self.e end
function o:get_properties() return self.properties end
function o:get_attach() return self.attached end
function o:is_player() return self.player end
function o:get_hp() return self.hp end

for id,size in pairs({
    ["amberwild:quail"]="small", ["amberwild:field_hare"]="medium",
    ["mobs_animal:rat"]="small", ["mobs_animal:chicken"]="medium",
    ["mobs_animal:bunny"]="medium", ["animalworld:hare"]="medium",
    ["animalworld:boar"]="large", ["animalia:reindeer"]="large",
    ["animalia:chicken"]="medium", ["animalia:turkey"]="medium",
    ["animalia:rat"]="small",
}) do
    local e={name=id}
    if id:match("^animalia:") then
        e.hp=5;e.despawn_after=500;e.growth_scale=1
    elseif not id:match("^amberwild:") then
        e.type="animal";e.health=3;e.owner="";e.tamed=false
    end
    o.e=e
    assert(A.prey(o)==size,id)
    for field,val in pairs({owner="Kim",_owner="Mira",tamed=true,protected=2,
        nametag="Bun",_nametag="Doe",_lassod_to={},driver={},pet=true,
        child=true,baby=true,growth_scale=.87,dead=true,hp=0,health=0,
        food=1,feed_no=2,breeding=true,type="monster",_amberwild=true}) do
        local was=e[field]
        e[field]=val
        assert(not A.prey(o),id.." "..field)
        e[field]=was
    end
    if id:match("^animalia:") then
        e.despawn_after=false;assert(not A.prey(o));e.despawn_after=500
        e._despawn=false;assert(not A.prey(o));e._despawn=nil
    end
    o.properties.nametag="Pet";assert(not A.prey(o));o.properties.nametag=""
    o.attached={};assert(not A.prey(o));o.attached=nil
    o.player=true;assert(not A.prey(o));o.player=false
    o.hp=0;assert(not A.prey(o));o.hp=9
end
o.e={name="mobs_animal:cow",type="animal",health=12}
assert(not A.prey(o))
settings.value=" test:duck ,test:*,*,mobs_animal:cow,amberwild:fox,__builtin:item, test:bad? ,test:rat.*"
register(A)
assert(A.has_prey_pack())
assert(A.prey(o)=="medium")
o.e.owner="Other";assert(not A.prey(o))
o.e={name="test:duck"}
assert(A.prey(o)=="medium")
o.e.pet=true;assert(not A.prey(o))
for _,id in ipairs({"test:rat","test:bad","__builtin:item","amberwild:fox","test:duckling","mobs_animal:kitten"}) do
    o.e={name=id}
    assert(not A.prey(o),id)
end
o.e=nil;assert(not A.prey(o))
print("PASS native, Mobs Redo, Animalia, wild status, attachments, ownership, extra prey IDs")
