return function(A)
    local classes = {
        ["amberwild:quail"]="small", ["amberwild:field_hare"]="medium",
        ["mobs_animal:rat"]="small", ["mobs_animal:bunny"]="medium",
        ["mobs_animal:chicken"]="medium",
        ["animalworld:blackbird"]="small", ["animalworld:blackgrouse"]="medium",
        ["animalworld:goose"]="medium", ["animalworld:hare"]="medium",
        ["animalworld:moose"]="large", ["animalworld:boar"]="large",
        ["animalia:rat"]="small", ["animalia:song_bird"]="small",
        ["animalia:chicken"]="medium", ["animalia:turkey"]="medium",
        ["animalia:reindeer"]="large",
    }
    local extra=minetest.settings:get("amberwild_extra_prey") or ""
    for token in extra:gmatch("[^,]+") do
        local id=token:match("^%s*([a-z0-9_]+:[A-Za-z0-9_]+)%s*$")
        if id and not id:match("^amberwild:") and not id:match("^__builtin:") then
            classes[id]=classes[id] or "medium"
        end
    end
    function A.has_prey_pack()
        for id in pairs(classes) do
            if not id:match("^amberwild:") and minetest.registered_entities[id] then return true end
        end
        return false
    end
    local function present(v)
        return v~=nil and v~=false and v~="" and v~=0
    end
    local function claimed(e)
        return present(e.owner) or present(e._owner) or present(e.owner_name)
            or present(e.tamed) or present(e._tamed) or present(e.is_tamed)
            or present(e.protected) or present(e.pet) or present(e.is_pet)
            or present(e.nametag) or present(e._nametag) or present(e.custom_name)
            or present(e._lassod_to) or present(e.lasso_origin) or present(e.leashed)
            or present(e.driver) or present(e.rider) or present(e.saddled)
            or present(e.breeding) or present(e.horny)
            or (tonumber(e.feed_no) or 0)>0 or (tonumber(e.food) or 0)>0
    end
    function A.prey(obj)
        if not obj or obj:is_player() then return nil end
        local e=obj:get_luaentity()
        local size=e and classes[e.name]
        if not size or e._amberwild or e.dead or e._dead or e.state=="die" then return nil end
        if e.type and e.type~="animal" then return nil end
        if claimed(e) or present(e.child) or present(e.is_child) or present(e.baby)
            or present(e.juvenile) or e.adult==false or e.wild==false
            or (tonumber(e.growth_scale) or 1)<1 then return nil end
        if (tonumber(e.hp) or 1)<=0 or (tonumber(e.health) or 1)<=0 then return nil end
        if e.name:match("^animalia:") then
            if type(e.despawn_after)~="number" or e.despawn_after<=0 or e._despawn==false
                or e.growth_scale~=1 or (tonumber(e.hp) or 0)<=0 then return nil end
        elseif e.name:match("^mobs_animal:") or e.name:match("^animalworld:") then
            if e.type~="animal" or (tonumber(e.health) or 0)<=0 then return nil end
        end
        if obj:get_attach() or (obj:get_hp() or 0)<=0 then return nil end
        local props=obj:get_properties()
        if not props or present(props.nametag) then return nil end
        return size
    end
end
