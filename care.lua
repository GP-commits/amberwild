return function(A)
    local mt=minetest
    local function say(p,s) mt.chat_send_player(p:get_player_name(),s) end
    local whistle="amberwild:whistle"
    local pail="amberwild:pail"
    local cheese="amberwild:cheese"
    local milk_interval=math.max(1,math.floor(tonumber(mt.settings:get("amberwild_milk_interval") or "") or 180))
    A.milk_interval=milk_interval
    mt.register_craftitem(whistle,{
        description="Companion Whistle\nRight-click for a skill. Sneak and right-click to hunt or recall.",
        inventory_image="awv_whistle.png",stack_max=1,
    })
    mt.register_craftitem(pail,{
        description="Wooden Milk Pail\nRight-click a fed companion",
        inventory_image="awv_pail.png",stack_max=1,
    })
    mt.register_craftitem(cheese,{
        description="Trail Cheese",inventory_image="awv_cheese.png",
        groups={food_cheese=1},on_use=mt.item_eat(3),
    })
    mt.register_craft({type="shapeless",recipe={"group:stick","group:wood","group:leaves"},output=whistle})
    mt.register_craft({output=pail,recipe={{"group:wood","group:stick","group:wood"},{"","group:wood",""}}})
    local containers={}
    local function dairy(empty,filled,display)
        containers[empty]=filled
        mt.register_craftitem(filled,{
            description=display.."\nDrink or craft into two pieces of cheese",
            inventory_image="awv_milk.png",stack_max=1,
            on_use=mt.item_eat(4,empty),
        })
        mt.register_craft({type="shapeless",output=cheese.." 2",recipe={filled},
            replacements={{filled,empty}}})
    end
    dairy(pail,"amberwild:milk","Fresh Milk Pail")
    if mt.registered_items["bucket:bucket_empty"] then
        dairy("bucket:bucket_empty","amberwild:milk_bucket","Fresh Milk Bucket")
    end
    local function remain(t) return math.max(0,(t or 0)-mt.get_gametime()) end
    local function consume(player,stack)
        if not mt.is_creative_enabled(player:get_player_name()) then
            stack:take_item()
            player:set_wielded_item(stack)
        end
    end
    local function hearts(self)
        local p=self.object:get_pos()
        for i=-1,1 do
            mt.add_particle({pos=vector.offset(p,i*.22,self.def.height+.18,0),
                velocity={x=i*.15,y=1,z=0},expirationtime=1.15,size=2.6,
                texture="awv_heart.png",glow=7})
        end
    end
    local function collect(self,player,stack,filled)
        local wait=remain(self.milk_ready)
        if wait>0 then return say(player,"Milk ready in "..wait.."s. One meal per refill.") end
        if not self.fed then return say(player,"Feed "..self.def.name.." first. Try "..self.def.diet:lower().." or trail mix.") end
        local keep=mt.is_creative_enabled(player:get_player_name())
        if stack:get_count()==1 and not keep then
            player:set_wielded_item(ItemStack(filled))
        else
            local inv=player:get_inventory()
            if not inv or not inv:room_for_item("main",filled) then
                return say(player,"Make room for a full milk pail first.")
            end
            if not inv:add_item("main",filled):is_empty() then return end
            consume(player,stack)
        end
        self.fed=false
        self.milk_ready=mt.get_gametime()+milk_interval
        say(player,"Fresh milk collected. Feed once for the next refill in "..milk_interval.."s.")
    end
    local function tame(self,player,stack)
        local d,name=self.def,player:get_player_name()
        local now=mt.get_gametime()
        if self.candidate~=name and remain(self.reserved)>0 then
            say(player,d.name.." is getting to know someone else. Try again in "..remain(self.reserved).."s.")
            return false
        end
        if self.candidate==name and remain(self.next_feed)>0 then
            say(player,"Give "..d.name.." "..remain(self.next_feed).."s to finish eating.")
            return false
        end
        if self.candidate~=name then self.trust=0 end
        A.cancel_hunt(self)
        local gain=A.bonus(d,player) and 2 or 1
        if mt.is_creative_enabled(name) then gain=d.target end
        self.trust=math.min(d.target,self.trust+gain)
        self.candidate,self.next_feed,self.reserved=name,now+3,now+45
        consume(player,stack)
        hearts(self)
        if self.trust<d.target then
            say(player,d.name.."   Trust "..self.trust.."/"..d.target..". "..d.tip.." for double trust. Feed again in 3s.")
            return false
        end
        self.owner,self.mode,self.fed=name,"follow",true
        self.candidate,self.reserved,self.next_feed,self.trust="",0,0,0
        player:get_meta():set_int("amberwild:friend_"..d.id,1)
        say(player,d.name.."   “"..d.greeting.."”")
        say(player,"Tamed! Use a whistle for "..d.job..", an empty pail for milk, or an empty hand to stay.")
        return true
    end
    function A.status(self)
        if self.owner=="" then
            local d=self.def
            local trust=(self.trust or 0)>0 and ("Trust "..self.trust.."/"..d.target.."   ") or ""
            return trust..d.diet.." or trail mix"
        end
        local milk=not self.fed and "Feed for milk" or (remain(self.milk_ready)>0 and "Milk resting" or "Milk ready")
        return self.owner.."  /  "..(self._order and "hunting" or self.mode).."  /  "..milk.."\n"..self.def.job..
          (remain(self.work_ready)>0 and " resting" or " ready")
    end
    function A.interact(self,player)
        if not player or not player:is_player() then return end
        local name,d=player:get_player_name(),self.def
        local p=self.object:get_pos()
        if not p or vector.distance(player:get_pos(),p)>8 then return end
        local stack=player:get_wielded_item()
        local item=stack:get_name()
        if self.owner~="" and self.owner~=name then
            return say(player,d.name.." already travels with "..self.owner..".")
        end
        if mt.is_protected(p,name) then return say(player,"This area is protected.") end
        if self.owner=="" then
            if not A.edible(d,item) then
                return say(player,d.name.." is "..d.temper:lower()..". Offer "..d.diet:lower().." or trail mix. "..d.tip.." for double trust.")
            end
            if not tame(self,player,stack) then return end
        elseif containers[item] then
            collect(self,player,stack,containers[item])
        elseif item==whistle then
            if player:get_player_control().sneak then A.order_hunt(self) else A.work(self,player) end
        elseif A.edible(d,item) then
            if self.fed then return say(player,d.name.." is already fed. Use an empty hand to follow or stay.") end
            consume(player,stack)
            self.fed=true
            hearts(self)
            say(player,d.name.." is fed. "..(remain(self.milk_ready)>0 and "Milk ready in "..remain(self.milk_ready).."s." or "Milk ready."))
        elseif player:get_player_control().sneak and stack:is_empty() then
            A.cancel_hunt(self)
            self.owner,self.mode,self.home,self.fed="","roam",vector.new(p),false
            self.plan,self.returning,self.warning=0,false,0
            say(player,d.name.." is free to roam. Your journal keeps this friendship.")
        elseif self.mode=="follow" then
            A.cancel_hunt(self)
            self.mode,self.home="stay",vector.new(p)
            say(player,d.name.." will stay here. Right-click to follow again.")
        else
            self.mode="follow"
            say(player,d.name.."   “"..d.greeting.."”")
        end
        A.sync_pack(self)
        self.object:set_velocity({x=0,y=self.object:get_velocity().y,z=0})
        A.state(self,self.owner=="" and "Wild" or "Companion")
    end
end
