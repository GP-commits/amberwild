return function(A)
    local mt = minetest
    local profiles = {
        fox = {"Inquisitive", 3, "sneak", 2.1, {"group:leaves","group:flora"}, "Sniffing out a trail",
            "I found three shortcuts. Two of them are dry."},
        wolf = {"Loyal", 4, "still", 1.9, {"group:tree"}, "Checking the perimeter",
            "You take the lead. I'll listen behind us."},
        rabbit = {"Timid", 2, "sneak", 2.6, {"group:flower","group:grass"}, "Nibbling clover",
            "That rustle was just me. Probably."},
        leopard = {"Patient", 4, "night", 3.0, {"group:tree","group:stone"}, "Watching from cover",
            "Stand in the shade and let your eyes adjust."},
        deer = {"Watchful", 4, "sneak", 3.1, {"group:flora","group:leaves"}, "Browsing tender shoots",
            "Wait. The birds have gone quiet."},
        tiger = {"Solitary", 4, "still", 3.4, {"group:water","group:junglegrass"}, "Patrolling the bank",
            "A little room, please. I like a clear view."},
        panda = {"Easygoing", 2, "day", 2.5, {"group:junglegrass","group:leaves"}, "Choosing fresh leaves",
            "I'll come along. Can we stop for lunch twice?"},
        raccoon = {"Mischievous", 3, "night", 1.8, {"group:water","group:sand"}, "Sifting the shallows",
            "If it sparkles, let me have the first look."},
        squirrel = {"Restless", 3, "tree", 2.2, {"group:tree","group:sapling"}, "Checking a cache",
            "I remember every hiding place. Almost every one."},
        otter = {"Playful", 2, "water", 1.7, {"group:water"}, "Looking for skipping stones",
            "Race you to the next bend in the river!"},
        lynx = {"Reserved", 4, "twilight", 3.2, {"group:snowy","group:tree"}, "Listening for movement",
            "Walk lightly. I want to hear the snow settle."},
        bear = {"Protective", 3, "day", 2.3, {"group:water","group:food_apple"}, "Searching for breakfast",
            "I'll bring up the rear. Keep the little ones close."},
        goat = {"Headstrong", 3, "stone", 2.0, {"group:stone","group:cracky"}, "Testing the footing",
            "That ledge looks perfectly wide to me."},
        cat = {"Independent", 3, "still", 2.8, {"group:wood","group:tree"}, "Choosing a perch",
            "I was going that way anyway."},
        fennec = {"Alert", 3, "night", 2.4, {"group:sand"}, "Listening under the sand",
            "I can hear a beetle under all that sand."},
        badger = {"Methodical", 3, "still", 2.0, {"group:soil","group:sand"}, "Testing burrow soil",
            "Good soil here. Crumbles clean between the claws."},
        redpanda = {"Shy", 3, "tree", 2.7, {"group:tree","group:leaves"}, "Sheltering in the shade",
            "Could we take the path through the trees?"},
        zebra = {"Sociable", 2, "day", 1.9, {"group:grass","group:flora"}, "Grazing beside the herd",
            "That's a good pace. Let's keep everyone together."},
        lion = {"Confident", 4, "night", 2.6, {"group:dry_grass","group:stone"}, "Surveying the grassland",
            "From the top of that ridge we'll see the whole plain."},
        skunk = {"Cautious", 3, "sneak", 3.0, {"group:soil","group:flora"}, "Hunting for beetles",
            "A little warning before you sneak up next time!"}
    }
    local tips = {sneak="Sneak while feeding",still="Stand still",night="Feed at night",
        day="Feed in daylight",tree="Feed near a tree",water="Feed near water",
        stone="Feed near stone",twilight="Feed at dawn or dusk"}
    local gaits = dofile(mt.get_modpath("amberwild").."/gaits.lua")
    for _,d in ipairs(A.cast) do
        local p = assert(profiles[d.id])
        d.temper,d.target,d.bonus,d.gap,d.interests,d.habit,d.greeting = unpack(p)
        d.tip,d.gait = tips[d.bonus],assert(gaits[d.id])
    end
    function A.bonus(d,player)
        local b=d.bonus
        if b=="sneak" then return player:get_player_control().sneak end
        if b=="still" then return vector.length(player:get_velocity())<.15 end
        if b=="water" or b=="tree" or b=="stone" then
            return mt.find_node_near(player:get_pos(),5,{"group:"..b})~=nil
        end
        local t=mt.get_timeofday()
        if b=="night" then return t<.23 or t>.77 end
        if b=="day" then return t>.25 and t<.75 end
        return math.min(math.abs(t-.25),math.abs(t-.75))<.07
    end
end
