-- Imperial Raiders EPGP – Roll.lua
-- Empates: los empatados tiran con el /roll del juego (lo sortea el servidor y lo ve toda la raid).
-- El addon del officer que lo abre anota los números y entrega el objeto. Una tirada a la vez.
local _, ns = ...
local L = ns.L

local SECONDS, SHOW, MAX = 30, 12, 40

-- Quiénes empatan en el primer lugar: misma respuesta, mismo lado del mínimo y mismo PR a dos decimales.
function ns.Tied(item)
    local list, tied = ns.Candidates(item), {}
    for _, one in ipairs(list) do
        if one.a == list[1].a and one.low == list[1].low and one.key == list[1].key and #tied < MAX then
            tied[#tied + 1] = one
        end
    end
    return #tied > 1 and tied or nil
end

function ns.Rolling()
    return ns.roll and not ns.roll.done and ns.roll or nil
end

local function own(id)
    return ns.Player(id).id
end

function ns.CanRoll()
    local roll = ns.Rolling()
    return roll and roll.set[own(ns.me)] and not roll.got[own(ns.me)] and true or false
end

local function say(text)
    if ns.demo or not IsInRaid() or C_ChatInfo.InChatMessagingLockdown() then
        return
    end
    local high = UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")
    C_ChatInfo.SendChatMessage(text, ns.plain(high) and "RAID_WARNING" or "RAID")
end

-- Nombres en mensajes de hasta 255 bytes.
local function sayNames(list)
    local line = ""
    for _, id in ipairs(list) do
        local name = ns.Short(id)
        if #line + #name > 230 then
            say(line)
            line = ""
        end
        line = line .. (line == "" and "" or ", ") .. name
    end
    say(line)
end

local function itemText(roll, room)
    local link = select(2, C_Item.GetItemInfo(roll.l))
    return link and #link <= room and link or "[" .. (roll.i or "item") .. "]"
end

local function open(data, host)
    local roll = { id = data.id, l = data.l, i = data.i, diff = data.diff, n = data.n, w = data.w, host = host, set = {}, got = {}, ends = GetTime() + data.s, s = data.s }
    for _, id in ipairs(data.w) do
        roll.set[id] = true
    end
    ns.roll = roll
    ns.Fire("ROLL", true)
    if ns.demo then
        ns.DemoRoll(roll)
    end
    return roll
end

-- had: el GP de cada uno al empezar. Si el ganador sube de GP en medio (ganó otro objeto), el empate ya no existe.
local function round(item, list, n, cost, answer, past, had)
    local data = { id = item.id, l = item.l, i = item.i, diff = item.diff, n = n, s = SECONDS, w = list }
    ns.Send("RAID", "D", data, true)
    local roll = open(data, ns.me)
    roll.item, roll.cost, roll.answer, roll.past, roll.had = item, cost, answer, past or {}, had
    if n == 1 then
        say(("Tie / Empate: %s"):format(itemText(roll, 235)))
        say(("Press Roll or type /roll (%d s) / Pulsa Roll o escribe /roll:"):format(SECONDS))
    else
        say("Tie again, roll once more / Otro empate, tiren de nuevo:")
    end
    sayNames(list)
end

function ns.StartRoll(item)
    local tied = not ns.Winner(item) and ns.Tied(item)
    if not tied or not ns.IsOfficer() or ns.Rolling() or not ns.InRaid() then
        return
    elseif not ns.demo and C_ChatInfo.InChatMessagingLockdown() then
        ns.Print(L("The game blocks rolls right now. Try again after the fight."))
        return
    end
    local plan, list, had = ns.PlanFor(item), {}, {}
    if plan and plan.act == "roll" then
        tied = plan.claim -- sin los empatados que prefieren otro objeto
    end
    for i, one in ipairs(tied) do
        list[i], had[one.id] = one.id, ns.Player(one.id).gp
    end
    round(item, list, 1, tied[1].cost, tied[1].a, nil, had)
end

-- Cierre. why: nil con ganador, o «none» (nadie tiró) o «stop» (se canceló).
local function finish(roll, winner, why)
    roll.done, roll.winner, roll.why = GetTime(), winner, why
    ns.Fire("ROLL")
end

local function settle(roll)
    local best, top = 0, {}
    for _, id in ipairs(roll.w) do
        local number = roll.got[id]
        if number and number > best then
            best, top = number, { id }
        elseif number and number == best then
            top[#top + 1] = id
        end
    end
    local all = {} -- quien no tiró queda con 0
    for _, id in ipairs(roll.w) do
        all[id] = roll.got[id] or 0
    end
    if #roll.past >= 10 then
        table.remove(roll.past, 1)
    end
    roll.past[#roll.past + 1] = all
    if #top > 1 then
        round(roll.item, top, roll.n + 1, roll.cost, roll.answer, roll.past, roll.had)
        return
    end
    local winner, why = top[1], nil
    if winner and ns.Player(winner).gp > (roll.had[winner] or 0) + 0.01 then
        say(("%s won another item: roll cancelled / ganó otro objeto: se cancela"):format(ns.Short(winner)))
        ns.Print(L("%s won another item during the roll, so the tie is over. Check the new order.", ns.Short(winner)))
        winner, why = nil, "stop"
    elseif winner then
        if ns.Award(roll.item, winner, roll.cost, roll.got, roll.answer, nil, roll.past) then
            say(("%s wins / gana %s (%d)"):format(ns.Short(winner), itemText(roll, 170), best))
        else
            winner, why = nil, "stop" -- otro officer ya lo entregó
        end
    else
        why = "none"
    end
    ns.Send("RAID", "O", { id = roll.id, w = winner, y = why, g = roll.got }, true)
    finish(roll, winner, why)
end

function ns.StopRoll()
    local roll = ns.Rolling()
    if roll and roll.host == ns.me then
        ns.Send("RAID", "O", { id = roll.id, y = "stop", g = roll.got }, true)
        finish(roll, nil, "stop")
    end
end

local function record(id, number)
    local roll = ns.Rolling()
    if roll and roll.set[id] and not roll.got[id] then -- solo los empatados, y solo su primera tirada
        roll.got[id] = number
        ns.Fire("ROLL")
    end
end
ns.RecordRoll = record

function ns.RollNow()
    if not ns.CanRoll() then
        return
    elseif ns.demo then
        record(own(ns.me), math.random(1, 100))
    else
        RandomRoll(1, 100)
    end
end

-- «Lyn tira los dados y obtiene 87 (1-100)», en el idioma del juego.
local function pattern()
    local text = RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)"
    text = text:gsub("%%%d%$", "%%"):gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. text .. "$"
end
ns.On("CHAT_MSG_SYSTEM", function(text)
    local roll = ns.Rolling()
    text = roll and not ns.demo and ns.plain(text)
    if not text then
        return
    end
    local name, number, low, high = text:match(pattern())
    local id = name and ns.Id(name)
    number = tonumber(number)
    if not id or not number or low ~= "1" or high ~= "100" then
        return
    end
    id = own(id)
    if not roll.set[id] and not name:find("-", 1, true) and not ns.group[ns.Id(name)] then
        -- de otro servidor y el juego no lo dijo: vale si solo un empatado se llama así
        local found
        for _, one in ipairs(roll.w) do
            if one:match("^[^%-]+") == name then
                if found then
                    return
                end
                found = one
            end
        end
        id = found
    end
    if id then
        record(id, number)
    end
end)

-- Mensajes: D abre una tirada, O la cierra.
local function word(value, max)
    return type(value) == "string" and #value > 0 and #value <= max and not value:find("|")
end
ns.Handle["D"] = function(sender, data)
    if not ns.IsOfficer(sender) or not ns.group[sender] or not word(data.id, 90) or type(data.l) ~= "string" or ns.ItemString(data.l) ~= data.l
        or type(data.w) ~= "table" or #data.w < 2 or #data.w > MAX or type(data.s) ~= "number" or not (data.s >= 5 and data.s <= 120) then
        return
    end
    local list = {}
    for i = 1, #data.w do
        if not word(data.w[i], 60) then
            return
        end
        list[i] = own(data.w[i])
    end
    local now = ns.Rolling()
    if now and now.host ~= sender and now.host < sender then
        return -- dos officers a la vez: en todos los addons queda la del primero por nombre
    end
    open({ id = data.id, l = data.l, i = word(data.i, 120) and data.i or nil, diff = tonumber(data.diff), n = tonumber(data.n) or 1, s = data.s, w = list }, sender)
end

ns.Handle["O"] = function(sender, data)
    local roll = ns.Rolling()
    if not roll or roll.host ~= sender or roll.id ~= data.id then
        return
    end
    for id, number in pairs(type(data.g) == "table" and data.g or {}) do -- la cuenta que vale es la de quien la abrió
        if roll.set[id] and type(number) == "number" and number >= 1 and number <= 100 then
            roll.got[id] = number
        end
    end
    finish(roll, roll.set[data.w] and data.w or nil, not data.w and (data.y == "stop" and "stop" or "none") or nil)
end

C_Timer.NewTicker(0.5, function()
    local roll = ns.roll
    if not roll then
        return
    elseif roll.done then
        if GetTime() - roll.done > SHOW then
            ns.roll = nil
            ns.Fire("ROLL")
        end
        return
    end
    if roll.host ~= ns.me then
        if GetTime() > roll.ends + 15 then
            finish(roll, nil, "stop") -- quien la abrió se desconectó
        end
        return
    end
    local all = true
    for _, id in ipairs(roll.w) do
        all = all and roll.got[id] ~= nil
    end
    if not ns.demo and C_ChatInfo.InChatMessagingLockdown() or ns.Winner(roll.item) then
        ns.StopRoll() -- empezó una pelea y los números ya no se ven, o el objeto ya se entregó
    elseif all or GetTime() >= roll.ends then
        settle(roll)
    end
end)
