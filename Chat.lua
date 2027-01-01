-- Imperial Raiders EPGP – Chat.lua
-- Avisos en el chat de la raid: puntos, inicio y fin, y quién gana cada objeto. Los escribe solo quien anotó el cambio.
-- En los dos idiomas, porque los lee toda la raid. El juego bloquea el chat de los addons en la pelea: esperan en una cola.
local _, ns = ...

local WHY = { time = "on time / a la hora", stay = "time in the raid / tiempo en la raid", prog = "progress night / noche de progreso", ["end"] = "stayed to the end / hasta el final",
    ench = "came prepared / llegaron listos", boss = "boss kill / jefe", shot = "first pull / primer intento", first = "FIRST KILL" }
local ANSWER = { up = "upgrade / mejora", minor = "minor upgrade / mejora menor", off = "off-spec", mog = "transmog" }
local DIFF = { [14] = "Normal", [15] = "Heroic", [16] = "Mythic" }
local LATE = 900 -- segundos: un aviso más viejo ya no se dice

local queue, busy = {}, false
local function pump()
    if #queue == 0 then
        busy = false
        return
    end
    busy = true
    if GetTime() - queue[1].at > LATE or not IsInRaid() then
        table.remove(queue, 1)
    elseif not C_ChatInfo.InChatMessagingLockdown() then
        C_ChatInfo.SendChatMessage(table.remove(queue, 1).text, "RAID")
    end
    C_Timer.After(1, pump)
end

local function say(text)
    if ns.demo then
        ns.Print("[Raid] " .. text) -- en los datos de prueba solo lo ve quien prueba
    elseif IsInRaid() then
        queue[#queue + 1] = { text = text, at = GetTime() }
        if not busy then
            pump()
        end
    end
end

-- Un jefe puede dar hasta tres premios a la vez: van en una sola línea.
local kill
local function sayKill()
    local parts, total, e = {}, 0, kill[1]
    for _, one in ipairs(kill) do
        total = total + one.v
        parts[#parts + 1] = WHY[one.k == "boss" and "boss" or one.r] .. " " .. one.v
    end
    kill = nil
    say(("+%d EP: %s (%s). %s"):format(total, e.name, DIFF[e.diff] or "?", table.concat(parts, ", ")))
end

local function sayLoot(e)
    local link = select(2, C_Item.GetItemInfo(e.l))
    local item = link and #link <= 150 and link or "[" .. (e.i or "item") .. "]"
    say(("%s wins / gana %s (%s%s, %d GP)"):format(ns.Short(e.p), item, ANSWER[e.a] or "loot", e.y and e.y.pr and (", PR %.2f"):format(e.y.pr) or "", e.v))
end

ns.Listen("ADDED", function(e)
    if not ns.state or ns.state.rules.chat == 0 then
        return
    elseif e.k == "raid" then
        say(e.on and "Raid started, EP is running / Raid iniciada, ya corren los EP" or "Raid ended / Raid terminada")
    elseif e.k == "boss" then
        kill = { e }
        C_Timer.After(0.5, sayKill)
    elseif e.k == "ep" and kill and (e.r == "shot" or e.r == "first") then
        kill[#kill + 1] = e
    elseif e.k == "ep" and WHY[e.r] and e.v > 0 then -- las correcciones a una persona no se anuncian
        say(("+%d EP: %s%s (%d players / jugadores)"):format(e.v, WHY[e.r], e.x and ", " .. e.x or "", #e.w))
    elseif e.k == "gp" and e.l and not e.ro then -- el ganador de un roll ya se anunció
        sayLoot(e)
    end
end)
