-- Imperial Raiders EPGP – First.lua
-- Primera vez que la guild mata a un jefe en cada dificultad: EP extra para quienes estuvieron, una sola vez.
-- Se da solo. Si un jefe cayó sin el addon, un officer lo marca en la ventana First kills y ya no da premio.
local _, ns = ...
local W, L = ns.W, ns.L

local RULE = { [14] = "firstn", [15] = "firsth", [16] = "firstm" }
local NAME = { [14] = "Normal", [15] = "Heroic", [16] = "Mythic" }

local function keyOf(enc, diff)
    return enc .. ":" .. diff
end

-- e: el cambio «boss» de esa muerte; de ahí salen los presentes y la banca.
local function give(e, auto)
    local list, seen = {}, {}
    for _, names in ipairs({ e.w, e.b }) do
        for _, id in ipairs(names) do
            if not seen[id] then
                seen[id] = true
                list[#list + 1] = id
            end
        end
    end
    return ns.Add("ep", { w = list, v = ns.state.rules[RULE[e.diff]], r = "first", x = e.name, diff = e.diff, d = e.d, auto = auto or nil, key = "first:" .. keyOf(e.enc, e.diff) })
end

local function mark(list, on)
    ns.Add("had", { w = list, on = on })
end

-- Se llama al morir un jefe, antes de que su muerte entre en la cuenta.
function ns.FirstKill(enc, diff)
    local key = keyOf(enc, diff)
    return RULE[diff] and ns.state.rules[RULE[diff]] > 0 and not ns.state.kills[key] and not ns.state.had[key] and not ns.state.used["first:" .. key]
end
function ns.GiveFirst(e)
    give(e, true)
end

-- La lista ---------------------------------------------------------------------------------
local frame
local function draw()
    if not frame or not frame:IsShown() then
        return
    end
    local rows = {}
    for i, boss in ipairs(ns.RaidBosses()) do
        local row = { boss = boss, name = boss.name }
        for diff, field in pairs(NAME) do
            local key = keyOf(boss.enc, diff)
            local kill, given = ns.state.kills[key], ns.state.keys["first:" .. key]
            row[field] = kill and (given and ns.Mark("first") .. " " or "") .. ns.NightDate(kill.d) or ns.state.had[key] and L("Killed") or L("Not yet")
            row[field .. "S"] = (kill or ns.state.had[key]) and "green" or "dark"
        end
        rows[i] = row
    end
    frame.table:Set(rows)
    frame.none:SetShown(#rows == 0)
    local r = ns.state.rules
    frame.note:SetText(L("Only the guild's first kill gives extra EP: Normal +%d, Heroic +%d, Mythic +%d.", r.firstn, r.firsth, r.firstm) .. " "
        .. L("It is added automatically. If a boss died without the addon, an officer can click it to mark it."))
end

local function click(diff)
    return function(row)
        if not ns.IsOfficer() then
            return
        end
        local key = keyOf(row.boss.enc, diff)
        local kill = ns.state.kills[key]
        if not kill then
            mark({ key }, not ns.state.had[key])
        elseif ns.state.keys["first:" .. key] then
            ns.Print(L("The first kill of %s was already rewarded.", row.name))
        elseif ns.state.rules[RULE[diff]] > 0 then
            ns.Ask(L("%s has no first kill reward. Give +%d EP to the %d players who were there?", row.name, ns.state.rules[RULE[diff]], #kill.w + #kill.b), function() give(kill) end)
        end
    end
end

function ns.ShowFirsts()
    if not frame then
        frame = ns.Popup(700, 580, 0, L("First kills"))
        frame.note = W.Text(frame, 20, 54, 660, 46, "15", "text", "", "LEFT", true)
        frame.table = W.Table(frame, 14, 104, 664, 10, 42, { { "Boss", 0.43, "name" }, { "Normal", 0.19, "Normal", button = click(14) }, { "Heroic", 0.19, "Heroic", button = click(15) }, { "Mythic", 0.19, "Mythic", button = click(16) } })
        frame.none = W.Text(frame, 20, 180, 660, 30, "16", "soft", L("The Adventure Guide is not available."), "CENTER")
    end
    frame:Show()
    draw()
end
ns.Listen("STATE", draw)
ns.Listen("LANGUAGE", function()
    if frame then
        frame:Hide()
        frame = nil
    end
end)
