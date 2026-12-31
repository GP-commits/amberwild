local M=dofile(os.getenv("AW_TEST_DIR").."/mock.lua")
local mt,pos=minetest,M.pos
local food={berries="default:apple",herbs="default:grass_3",nuts="default:pine_sapling",fish="farming:cooked_salmon"}
for _,id in pairs(food) do mt.registered_items[id]={groups={}} end
local existing={func=function() return true end}
if M.mode=="collision" then mt.registered_chatcommands.aw=existing end
math.randomseed(882)
dofile(M.path.."/init.lua")
for _,cb in ipairs(M.loaded) do cb() end
local cast=dofile(M.path.."/cast.lua")
assert(#cast==20)
local p=M.player("Ari")
local function steps(n)
    for i=1,n do for _,cb in ipairs(M.steps) do cb(5) end end
end
if M.mode=="collision" then
    assert(mt.registered_chatcommands.aw==existing)
    assert(mt.registered_chatcommands.amberwild.func(p.name,""))
    print("PASS existing aw command preserved")
    return
elseif M.mode=="disabled" then
    steps(40)
    assert(#M.objects==0,"spawned despite settings")
    print("PASS spawning disabled")
    return
end
M.protected=true;steps(8);M.protected=false
M.blocked=true;steps(8);M.blocked=false
assert(#M.objects==0)
steps(40)
assert(#M.objects==3,"spawn cap")
for _,o in ipairs(M.objects) do
    assert(o.entity.source=="wild")
    o.entity:on_step(.3)
    p.q=pos(100,1,100)
    o.entity:on_step(181)
    assert(o.removed)
end
M.objects={}
p.q=pos(0,.5,0)
local guest=M.player("Sol")
local function open(alias)
    assert(mt.registered_chatcommands[alias].func(p.name,""))
    return M.forms[p.name].text
end
local function submit(key)
    for _,cb in ipairs(M.fields) do cb(p,"amberwild:journal",{[key]=true}) end
end
assert(not open("amberwild"):find("Get one spawn egg",1,true))
submit("egg");assert(#p.bag==0)
p.privs.give=true
assert(open("aw"):find("Get one spawn egg",1,true))
print("PASS natural spawning, cap, protections, headroom, wild expiry and journal permissions")
local function reload(o)
    local data=o.entity:get_staticdata()
    local q=o:get_pos()
    o:remove()
    return mt.add_entity(q,o.entity.name,data)
end
local function place(stack,x)
    local pt={type="node",under=pos(x,0,0),above=pos(x,1,0)}
    return stack:get_definition().on_place(stack,p,pt)
end
for i,d in ipairs(cast) do
    submit((i%2==0 and "pic" or "pick")..i)
    assert(M.forms[p.name].text:find(d.name,1,true))
    local profile=mt.registered_entities["amberwild:"..d.id].def
    assert(M.forms[p.name].text:find(profile.habitat,1,true))
    submit("tab2");assert(M.forms[p.name].text:find(profile.job,1,true))
    submit("tab3");assert(M.forms[p.name].text:find("Milk and cheese",1,true))
    submit("tab1")
    submit("egg")
    local stack=assert(p.bag[i])
    assert(stack.name=="amberwild:egg_"..d.id)
    M.protected=true;assert(place(stack,3):get_count()==1);M.protected=false
    M.blocked=true;assert(place(stack,3):get_count()==1);M.blocked=false
    assert(place(stack,15):get_count()==1)
    assert(place(stack,0):get_count()==1)
    assert(place(stack,3):is_empty())
    local o=assert(M.objects[#M.objects])
    local e=o.entity
    assert(e.def.id==d.id and e.source=="egg" and e.owner=="" and e.mode=="roam")
    if os.getenv("AW_CHECK_MEDIA") then
        for _,asset in ipairs({"models/"..o.props.mesh,"textures/"..o.props.textures[1],
            "textures/aw_portrait_"..d.id..".png","textures/"..mt.registered_items["amberwild:egg_"..d.id].inventory_image,
            "textures/"..mt.registered_items["amberwild:trail_mix"].inventory_image}) do
            local f=assert(io.open(M.path.."/"..asset,"rb"))
            assert(f:read(4)==(asset:match("png$") and string.char(137).."PNG" or "BB3D"),asset)
            f:close()
        end
    end
    assert(o.props.static_save and o.props.mesh=="awv_"..d.id..".b3d")
    p.wield=ItemStack("default:dirt_with_grass")
    p.q=pos(2.5,.5,0)
    e:on_step(.21)
    assert(o.props.infotext:find(d.id=="skunk" and "Warning" or "Startled",1,true))
    p.keys.sneak=true;e:on_step(.21);p.keys.sneak=false
    assert(o.props.infotext:find("Watching",1,true))
    p.q=pos(0,.5,0)
    e:on_rightclick(p);assert(e.owner=="")
    p.wield=ItemStack(food[d.food].." 2")
    e:on_step(.21)
    assert(o.props.infotext:find("Interested",1,true))
    M.protected=true;e:on_rightclick(p);M.protected=false
    assert(e.owner=="" and p.wield.n==2)
    p.wield=ItemStack(food[d.food].." 6")
    local attempts=0
    repeat
        M.clock=M.clock+3
        attempts=attempts+1
        e:on_rightclick(p)
    until e.owner==p.name or attempts>=4
    assert(e.owner==p.name and e.mode=="follow" and p.wield.n==6-attempts,d.id)
    p.wield=ItemStack()
    guest.wield=ItemStack("amberwild:trail_mix")
    guest.keys.sneak=true;e:on_rightclick(guest)
    assert(e.owner==p.name and e.mode=="follow" and guest.wield.n==1)
    o=reload(o);e=o.entity
    assert(e.owner==p.name and e.mode=="follow")
    p.q=pos(-2,.5,0) -- beyond even the most reserved companion’s preferred gap
    for j=1,8 do M.tick(o,.1) end
    assert(o.q.x<3,d.id.." failed to approach owner")
    p.q=pos(0,.5,0)
    e:on_rightclick(p)
    assert(e.mode=="stay")
    o=reload(o);e=o.entity
    for j=1,5 do M.tick(o,.1) end
    assert(e.mode=="stay" and o.v.x==0 and o.v.z==0)
    e:on_rightclick(p);assert(e.mode=="follow")
    p.keys.sneak=true;p.wield=ItemStack()
    e:on_rightclick(p);p.keys.sneak=false
    o=reload(o);e=o.entity
    assert(e.owner=="" and e.mode=="roam")
    guest.q=pos(50,.5,0);p.q=pos(50,.5,0)
    M.time=d.time=="day" and .05 or .5
    e:on_step(.21)
    assert(o.props.infotext:find("Resting",1,true),d.id)
    for _,t in ipairs({.05,.25,.5,.75}) do
        M.time=t
        for j=1,80 do M.tick(o,.1) end
    end
    p.q=pos(0,.5,0);guest.q=p.q
    M.objects={}
end
assert(open("aw"):find("20 / 20 friends",1,true))
submit("close");submit("egg");assert(#p.bag==20)
M.creative=true
local egg=ItemStack("amberwild:egg_fox")
assert(place(egg,3):get_count()==1)
p.wield=ItemStack("amberwild:trail_mix")
local fox=M.objects[1].entity
fox:on_rightclick(p)
assert(fox.owner==p.name and p.wield.n==1)
for _,cb in ipairs(M.leave) do cb(p) end
print("PASS 20 eggs, 20 diets, journal, owner controls, 60 persistence cycles, 6400 wild steps and creative mode")
