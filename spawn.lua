return function(A)
    local mt = minetest
    A.habitats = {
        fox      = "Edges of deciduous woods",
        wolf     = "Snowy taiga and pine groves",
        rabbit   = "Open grassland away from flowers",
        leopard  = "Sandstone desert and rocky dry hills",
        deer     = "Clearings in deciduous forests",
        tiger    = "Lowland rainforest near jungle trees",
        panda    = "Rainforest glades and jungle grass",
        raccoon  = "Wooded banks 3 to 5 nodes from water",
        squirrel = "Beside deciduous tree trunks",
        otter    = "Within 2 nodes of open water",
        lynx     = "Snowy grassland and cold desert",
        bear     = "Under conifers on pine litter",
        goat     = "Tundra and exposed stone slopes",
        cat      = "Grassland dunes and sandy beaches",
        fennec   = "Red desert sand",
        badger   = "Conifer clearings and pine dunes",
        redpanda = "Rainforest hills at height 18 or more",
        zebra    = "Open dry grass in the savanna",
        lion     = "Savanna shade near acacia trunks",
        skunk    = "Flower patches in grassland",
    }
    for _,d in ipairs(A.cast) do d.habitat = A.habitats[d.id] or d.habitat end
    if not mt.settings:get_bool("amberwild_natural_spawn", true) then return end
    local limit = math.floor(tonumber(mt.settings:get("amberwild_spawn_cap") or "") or 8)
    if limit < 1 then return end
    limit = math.min(limit, 32)
    local terrain = {
        "group:soil", "group:sand", "group:snowy", "group:grass_block",
        "group:spreading_dirt_type", "group:stone",
    }
    mt.register_on_mods_loaded(function()
        for _,name in ipairs({"default:permafrost", "default:permafrost_with_stones",
                "default:permafrost_with_moss", "default:gravel"}) do
            if mt.registered_nodes[name] then terrain[#terrain+1] = name end
        end
    end)
    local function habitat(g)
        local node = mt.get_node(g).name
        local info = mt.get_biome_data(g)
        local biome = info and mt.get_biome_name(info.biome) or ""
        local label = (node .. " " .. biome):lower()
        local function has(word) return label:find(word,1,true) end
        local function near(radius,group)
            return mt.find_node_near(g,radius,{"group:"..group})
        end
        local water = near(5,"water")
        if water then
            local distance = math.max(math.abs(water.x-g.x),math.abs(water.y-g.y),math.abs(water.z-g.z))
            if distance <= 2 then return "otter" end
            if has("forest") or has("wood") or near(4,"tree") then return "raccoon" end
        end
        if has("tundra") or has("permafrost") or has("mountain") then return "goat" end
        if has("taiga") or has("podzol") then return "wolf" end
        if has("snow") or has("cold_desert") or has("silver_sand") or has("icesheet") then
            if near(4,"tree") then return "wolf" end
            return "lynx"
        end
        if has("sandstone_desert") or has("desert_stone") then return "leopard" end
        if has("desert") then return "fennec" end
        if has("savanna") or has("dry_grass") or has("dry_dirt") then
            if mt.get_item_group(node,"stone") > 0 then return "leopard" end
            return near(4,"tree") and "lion" or "zebra"
        end
        if has("conifer") or has("pine_forest") then
            if has("dunes") or not near(4,"tree") then return "badger" end
            return "bear"
        end
        if has("jungle") or has("rainforest") or has("bamboo") or near(3,"junglegrass") then
            if g.y >= 18 then return "redpanda" end
            if near(1,"junglegrass") or not near(4,"tree") then return "panda" end
            return "tiger"
        end
        if has("dunes") or has("beach") or mt.get_item_group(node,"sand") > 0 then return "cat" end
        if mt.get_item_group(node,"stone") > 0 then return "goat" end
        if near(2,"tree") then return "squirrel" end
        if near(5,"tree") then return "fox" end
        if has("forest") or has("woodland") then return "deer" end
        if near(3,"flower") then return "skunk" end
        return "rabbit"
    end
    local function try_spawn(player)
        local center = player:get_pos()
        if not center then return end
        local count, counts, occupied = 0, {}, {}
        for _, obj in ipairs(mt.get_objects_inside_radius(center, 40)) do
            local ent = obj:get_luaentity()
            if obj:is_player() or (ent and ent._amberwild) then
                occupied[#occupied + 1] = obj:get_pos()
                if ent and ent._amberwild then
                    count = count + 1
                    if count >= limit then return end
                    local id = ent.def.id
                    counts[id] = (counts[id] or 0) + 1
                end
            end
        end
        local angle, r = math.random() * math.pi * 2, math.random(14, 24)
        local x = math.floor(center.x + math.cos(angle) * r + .5)
        local z = math.floor(center.z + math.sin(angle) * r + .5)
        local y = math.floor(center.y)
        local ground = mt.find_nodes_in_area_under_air(
            {x=x-4, y=y-8, z=z-4}, {x=x+4, y=y+8, z=z+4}, terrain)
        local best, site, abundance
        for i = 1, math.min(6, #ground) do
            local g = table.remove(ground, math.random(#ground))
            local feet = A.feet(g)
            local clear = true
            for _, p in ipairs(occupied) do
                if vector.distance(p, feet) < 6 then clear = false break end
            end
            if clear and (mt.get_natural_light(feet, .5) or 0) >= 7
                and not mt.is_protected(g, "") and not mt.is_protected(feet, "")
                and not mt.is_protected({x=g.x, y=g.y+2, z=g.z}, "")
                and not mt.is_protected({x=g.x, y=g.y+3, z=g.z}, "") then
                local id = habitat(g)
                local d, n = A.by_id[id], counts[id] or 0
                if d and (not best or n < abundance) and A.can_stand(feet,d) then
                    best, site, abundance = d, feet, n
                    if n == 0 then break end
                end
            end
        end
        if best then A.spawn(best,site,"wild") end
    end
    local timer, turn = 2, 0
    mt.register_globalstep(function(dt)
        timer = timer + dt
        if timer < 5 then return end
        timer = 0
        local players = mt.get_connected_players()
        if #players == 0 then return end
        turn = turn % #players + 1
        try_spawn(players[turn])
    end)
end
