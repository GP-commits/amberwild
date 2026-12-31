return function(A)
    local mt = minetest
    local form = "amberwild:journal"
    local selection, page = {}, {}
    local gold, mint, cream = "#FFD484", "#8DE0BA", "#FFF5D9"
    local escape = mt.formspec_escape
    local function portrait(d)
        return "aw_portrait_" .. d.id .. ".png"
    end
    local function show(player, index)
        local name = player:get_player_name()
        local current = A.cast[index]
        if not current then return end
        selection[name] = index
        local count, friends = 0, {}
        for i,d in ipairs(A.cast) do
            friends[i] = A.bonded(player, d)
            if friends[i] then count = count + 1 end
        end
        local fs = {
            "formspec_version[6]size[17.35,10.55]bgcolor[#10252B;false]",
            "style_type[button,button_exit,image_button;border=false;textcolor=#FFF5D9]",
            "style_type[button:hovered,button_exit:hovered;textcolor=#FFD484]",
            "style_type[label;font=bold;font_size=*1.2]",
        }
        local function put(fmt, ...)
            fs[#fs+1] = fmt:format(...)
        end
        local function label(x,y,text,color)
            put("label[%.2f,%.2f;%s]", x,y,escape(mt.colorize(color or cream, text)))
        end
        put("style_type[textarea;font_size=*0.94;textcolor=#FFF5D9]")
        local function paragraph(y,h,text)
            put("textarea[10.44,%.2f;6.26,%.2f;;;%s]", y,h,escape(text))
        end
        label(.43,.55,"AMBERWILD",gold)
        put("style_type[label;font=normal;font_size=*1]")
        label(3.92,.55,"Field journal")
        label(7.02,.55,("%d / %d friends"):format(count,#A.cast),mint)
        put("box[.42,1.02;16.51,.035;#466366]")
        if count > 0 then
            put("box[.42,1.02;%.2f,.035;%s]",16.51*count/#A.cast,mint)
        end
        put("box[15.2,.22;1.73,.64;#29484A]button_exit[15.2,.22;1.73,.64;close;Close]")
        put("style_type[button;font_size=*0.89]")
        for i,d in ipairs(A.cast) do
            local x = .42 + ((i-1)%5)*1.91
            local y = 1.32 + math.floor((i-1)/5)*2.23
            local selected = i == index
            local bg = selected and "#725233" or friends[i] and "#27554A" or "#203D44"
            local accent = selected and gold or friends[i] and mint or "#466366"
            put("box[%.2f,%.2f;1.77,2.07;%s]",x,y,bg)
            put("box[%.2f,%.2f;1.77,.055;%s]",x,y,accent)
            put("image_button[%.2f,%.2f;1.20,1.38;%s;pic%d;]",x+.285,y+.11,portrait(d),i)
            put("button[%.2f,%.2f;1.77,.55;pick%d;%s]",x,y+1.49,i,escape(d.label))
            local hint = escape(d.name.."   /   "..d.label..(friends[i] and "   + Friend" or "").."\n"..d.greeting)
            put("tooltip[pic%d;%s]tooltip[pick%d;%s]",i,hint,i,hint)
        end
        put("box[10.10,1.32;6.82,8.76;#1A353B]")
        put("image[10.41,1.59;1.64,1.89;%s]",portrait(current))
        put("style_type[label;font=bold;font_size=*1.12]")
        label(12.36,1.91,current.name.."   /   "..current.label,gold)
        put("style_type[label;font=normal;font_size=*1]")
        label(12.36,2.55,current.temper.."   /   "..current.time,mint)
        label(12.36,3.16,current.gait.label)
        local tab=page[name] or 1
        for j,title in ipairs({"Find & tame","Skill","Care"}) do
            local x=10.4+(j-1)*2.12
            put("box[%.2f,3.72;2.02,.66;%s]button[%.2f,3.72;2.02,.66;tab%d;%s]",
                x,tab==j and "#7B502C" or "#29494D",x,j,title)
        end
        if tab==1 then
            label(10.42,4.85,"Habitat",gold)
            paragraph(5.12,1.02,current.habitat)
            label(10.42,6.20,"Trust goal    "..current.target.." points",gold)
            paragraph(6.50,1.20,current.diet.." or trail mix. "..current.tip.." for double trust.")
            paragraph(7.84,1.23,"Right-click with food every 3 seconds. One feeding in Creative mode.")
        elseif tab==2 then
            label(10.42,4.85,current.job,gold)
            paragraph(5.16,1.37,current.use)
            put("image[10.45,6.70;.72,.72;awv_whistle.png]")
            label(11.36,7.04,"Companion whistle",mint)
            paragraph(7.54,1.6,A.hunter(current) and "Stick + plank + leaves. Right-click for skill. Sneak and right-click to hunt once or recall." or "Craft a stick, a wood plank and leaves in any order. Right-click your companion with the whistle.")
        else
            label(10.42,4.85,"Follow and stay",gold)
            paragraph(5.15,1.29,"Right-click with an empty hand. Sneak and right-click empty-handed to release.")
            label(10.42,6.78,"Milk and cheese",gold)
            paragraph(7.1,2.02,"Use an empty pail or bucket. Feed once per refill ("..A.milk_interval.."s). Drink the milk or craft it into two pieces of cheese.")
        end
        if A.can_give(player) then
            put("box[10.43,9.21;3.40,.62;#335E55]button[10.43,9.21;3.40,.62;egg;Get one spawn egg]")
            put("box[13.98,9.21;2.60,.62;#335E55]button[13.98,9.21;2.60,.62;kit;Get care kit]")
            put("tooltip[kit;Whistle, wooden pail and four servings of trail mix]")
        else
            label(10.42,9.50,friends[index] and "Friendship recorded" or "Yet to befriend",mint)
        end
        mt.show_formspec(name,form,table.concat(fs))
    end
    mt.register_on_player_receive_fields(function(player,formname,fields)
        if formname ~= form then return end
        local name = player:get_player_name()
        local selected = selection[name]
        if fields.quit or fields.close then
            selection[name],page[name] = nil,nil
        elseif selected then
            if fields.tab1 or fields.tab2 or fields.tab3 then
                page[name]=fields.tab1 and 1 or (fields.tab2 and 2 or 3)
                show(player,selected)
            elseif fields.kit and A.can_give(player) then
                local inv=player:get_inventory()
                if inv then
                    for _,stack in ipairs({"amberwild:whistle","amberwild:pail","amberwild:trail_mix 4"}) do
                        if inv:room_for_item("main",stack) then inv:add_item("main",stack)
                        else mt.chat_send_player(name,"Inventory full. Make room and try again.") return true end
                    end
                    mt.chat_send_player(name,"Care kit added. Use the mix first, then the whistle or pail.")
                end
            elseif fields.egg then
                if A.can_give(player) then A.give_egg(player,A.cast[selected]) end
            else
                for i=1,#A.cast do
                    if fields["pic"..i] or fields["pick"..i] then
                        show(player,i)
                        break
                    end
                end
            end
        end
        return true
    end)
    mt.register_on_leaveplayer(function(player)
        selection[player:get_player_name()], page[player:get_player_name()] = nil,nil
    end)
    local function open(name)
        local player = mt.get_player_by_name(name)
        if not player then return false,"Open the journal from inside the game." end
        page[name]=1
        show(player,1)
        return true
    end
    for _,command in ipairs({"amberwild","aw"}) do
        if not mt.registered_chatcommands[command] then
            mt.register_chatcommand(command,{
                description = "Open the Amberwild field journal",
                func = open,
            })
        end
    end
end
