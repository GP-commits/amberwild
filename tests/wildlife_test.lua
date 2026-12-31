local M=dofile(os.getenv("AW_TEST_DIR").."/mock.lua")
local mt,pos=minetest,M.pos
math.randomseed(521)
local p=M.player("Birder")
local get=mt.settings.get
function mt.settings:get(k)
    if k=="amberwild_wildlife" then
        if M.mode=="forced" then return "on" elseif M.mode=="off" then return "off" end
    end
    return get(self,k)
end
dofile(M.path.."/init.lua")
mt.registered_nodes["default:dirt"]=mt.registered_nodes["default:dirt_with_grass"]
if M.mode=="pack" or M.mode=="forced" then mt.registered_entities["animalia:rat"]={} end
for _,cb in ipairs(M.loaded) do cb() end
local function count()
    local n=0
    for _,o in ipairs(M.objects) do if o.entity._aw_game then n=n+1 end end
    return n
end
local function advance(n) for i=1,n do for _,cb in ipairs(M.steps) do cb(15) end end end
M.protected=true
advance(20)
M.protected=false
assert(count()==0)
advance(40)
local natural=M.mode=="standard" or M.mode=="forced"
assert(count()==(natural and 3 or 0))
for _,o in ipairs(M.objects) do
    if o.entity._aw_game then
        assert(o.entity.source=="wild")
        p.q=pos(80,.51,0)
        o.entity:on_step(121)
        assert(o.removed)
        p.q=pos(0,.51,0)
    end
end
M.objects={}
for _,id in ipairs({"quail","field_hare"}) do
    local egg=ItemStack("amberwild:egg_"..id)
    local spot={type="node",under=pos(3,0,0)}
    local place=egg:get_definition().on_place
    M.protected=true
    assert(place(egg,p,spot):get_count()==1)
    M.protected=false
    assert(place(egg,p,spot):is_empty())
    local o=M.objects[#M.objects]
    assert(o.entity.source=="egg" and o.entity._aw_game)
    assert(o.entity.name=="amberwild:"..id)
    if os.getenv("AW_CHECK_MEDIA") then
        for _,f in ipairs({"models/"..o.props.mesh,"textures/"..o.props.textures[1],
            "textures/"..mt.registered_items["amberwild:egg_"..id].inventory_image,
            "textures/awv_game_meat.png","textures/awv_roast.png"}) do
            local file=assert(io.open(M.path.."/"..f,"rb"))
            assert(file:read(4)==(f:match("png$") and string.char(137).."PNG" or "BB3D"))
            file:close()
        end
    end
    local other=ItemStack("amberwild:egg_fox")
    assert(other:get_definition().on_place(other,p,spot):get_count()==1)
    M.tick(o,.28)
    assert(o.v.x>1 and o.animation[1].x==25)
    local n=#M.drops
    o:punch(p,1,{damage_groups={fleshy=6}},pos(1,0,0))
    o.entity:on_death()
    assert(o.removed and #M.drops==n+1 and M.drops[n+1].item=="amberwild:game_meat")
end
assert(M.recipes["amberwild:game_meat"].output=="amberwild:roast")
print("PASS wildlife spawns, eggs, crowd checks, flight, expiry, meat and cooking ("..M.mode..")")
