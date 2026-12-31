-- Run with the same LuaJIT fixture as integration.lua.
local M = dofile((os.getenv("AW_TEST_DIR") or ".").."/mock.lua")
local mt = minetest
local scenarios = {
    -- One representative Minetest Game site per species. Optional numbers
    -- are maximum-axis distances to a nearby node in the stated group.
    {"fox","deciduous_forest","dirt_with_grass",9,{tree=4}},
    {"wolf","taiga","snow",8,{tree=3}},
    {"rabbit","grassland","dirt_with_grass",9},
    {"leopard","sandstone_desert","sand",12},
    {"deer","deciduous_forest","dirt_with_grass",9},
    {"tiger","rainforest","dirt_with_rainforest_litter",12,{tree=2}},
    {"panda","rainforest","dirt_with_rainforest_litter",12,{tree=2,junglegrass=1}},
    {"raccoon","deciduous_forest","dirt_with_grass",4,{water=4}},
    {"squirrel","deciduous_forest","dirt_with_grass",9,{tree=1}},
    {"otter","deciduous_forest","dirt_with_grass",2,{water=2}},
    {"lynx","snowy_grassland","snow",12},
    {"bear","coniferous_forest","dirt_with_coniferous_litter",14,{tree=3}},
    {"goat","tundra","permafrost_with_stones",21},
    {"cat","grassland_dunes","sand",5},
    {"fennec","desert","desert_sand",7},
    {"badger","coniferous_forest_dunes","sand",4},
    {"redpanda","rainforest","dirt_with_rainforest_litter",18,{tree=2}},
    {"zebra","savanna","dry_dirt_with_dry_grass",7},
    {"lion","savanna","dry_dirt_with_dry_grass",7,{tree=4}},
    {"skunk","grassland","dirt_with_grass",9,{flower=3}},
}
local groups={snow={snowy=1},sand={sand=1},desert_sand={sand=1},permafrost_with_stones={}}
local surface, y, distances
local p=M.player("Scout")
function mt.get_node(q)
    return {name=math.floor(q.y+.5)<=y and surface or "air"}
end
mt.get_node_or_nil = mt.get_node
function mt.find_node_near(g,r,selectors)
    local gap=distances[selectors[1]:sub(7)]
    if gap and gap<=r then return M.pos(g.x+gap,g.y,g.z) end
end
function mt.find_nodes_in_area_under_air(low,high,selectors)
    for _,k in ipairs(selectors) do
        if k==surface or mt.get_item_group(surface,k:sub(7))>0 then
            return {M.pos(low.x+4,y,low.z+4)}
        end
    end
    error("No matching terrain selector for "..surface)
end
dofile(M.path.."/init.lua")
-- Exercise a host that registers its terrain after the mod.
for _,s in ipairs(scenarios) do
    local def = {walkable=true,groups=groups[s[3]] or {soil=1}}
    local node = "default:"..s[3]
    mt.registered_nodes[node],mt.registered_items[node] = def,def
end
for _,cb in ipairs(M.loaded) do cb() end
assert(mt.registered_chatcommands.amberwild.func(p.name,""))
local seen,hints={},{}
for _,s in ipairs(scenarios) do
    local expected=s[1]
    local d=mt.registered_entities["amberwild:"..expected].def
    assert(not seen[d.id] and not hints[d.habitat] and #d.habitat<=42,d.id)
    seen[d.id],hints[d.habitat]=true,true
    for i,entry in ipairs(dofile(M.path.."/cast.lua")) do
        if entry.id==expected then
            for _,cb in ipairs(M.fields) do cb(p,"amberwild:journal",{["pic"..i]=true}) end
            assert(M.forms[p.name].text:find(d.habitat,1,true),d.id.." journal")
        end
    end
    M.biome,surface,y,distances=s[2],"default:"..s[3],s[4],s[5] or {}
    p.q=M.pos(0,y+.51,0)
    M.objects={}
    for _,cb in ipairs(M.steps) do cb(5) end
    if M.mode=="disabled" then assert(#M.objects==0)
    else
        local actual=assert(M.objects[1],expected.." missing").entity.def.id
        assert(actual==expected,expected.." got "..actual)
    end
end
assert(#scenarios==20)
print("PASS 20 distinct habitat rules and live journal hints ("..(M.mode or "standard")..")")
