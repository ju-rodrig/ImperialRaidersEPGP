-- Imperial Raiders EPGP – Sync.lua
-- Mensajes entre addons. Solo se aceptan cambios si el remitente, según el juego, es officer.
local _, ns = ...

ns.PREFIX = "GEPGP1"
ns.Handle = ns.Handle or {}
local PART = 230 -- el juego admite 255 bytes por mensaje
local MAX_PARTS = 400

function ns.Pack(value)
    local plain = C_EncodingUtil.SerializeCBOR(value)
    local small = C_EncodingUtil.CompressString(plain, Enum.CompressionMethod.Deflate, Enum.CompressionLevel.OptimizeForSize)
    return small and C_EncodingUtil.EncodeBase64(small)
end

function ns.Unpack(text)
    local ok, value = pcall(function()
        return C_EncodingUtil.DeserializeCBOR(C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(text), Enum.CompressionMethod.Deflate))
    end)
    return ok and type(value) == "table" and value or nil
end

-- Cola de salida: hasta 10 mensajes seguidos y luego uno por segundo, que es lo que permite el juego.
local fast, slow, tokens, pause, serial = {}, {}, 10, 0, 0
function ns.Send(channel, kind, data, urgent)
    if ns.demo or channel == "GUILD" and not IsInGuild() or channel == "RAID" and not IsInRaid() then
        return
    end
    local text = ns.Pack(data)
    if not text then
        return
    end
    serial = (serial + 1) % 1000
    local total = math.ceil(#text / PART)
    if total > MAX_PARTS then
        return
    end
    local queue = urgent and fast or slow
    for i = 1, total do
        queue[#queue + 1] = { channel, ("%s:%d:%d:%d:%s"):format(kind, serial, i, total, text:sub((i - 1) * PART + 1, i * PART)) }
    end
end

local R = Enum.SendAddonMessageResult
C_Timer.NewTicker(0.25, function()
    tokens = math.min(10, tokens + 0.25)
    if GetTime() < pause then
        return
    end
    while tokens >= 1 do
        local queue = #fast > 0 and fast or slow
        local one = queue[1]
        if not one then
            return
        end
        if C_ChatInfo.InChatMessagingLockdown() then
            pause = GetTime() + 3
            return
        end
        local result = C_ChatInfo.SendAddonMessage(ns.PREFIX, one[2], one[1])
        if result == R.AddonMessageThrottle or result == R.ChannelThrottle or result == R.AddOnMessageLockdown then
            tokens, pause = 0, GetTime() + 3
            return
        end
        table.remove(queue, 1)
        tokens = tokens - 1
    end
end)

function ns.Pending()
    return #fast + #slow
end

local parts = {}
local seen = {} -- [Nombre-Servidor] = última vez que su addon habló
function ns.HasAddon(id)
    return seen[id] ~= nil
end

function ns.Receive(text, channel, sender)
    local from = ns.Id(sender)
    if not text or not from or from == ns.me or not ns.data or ns.demo then
        return
    end
    local kind, id, i, total, body = text:match("^(%a):(%d+):(%d+):(%d+):(.*)$")
    i, total = tonumber(i), tonumber(total)
    if not kind or not ns.Handle[kind] or total < 1 or total > MAX_PARTS or i < 1 or i > total then
        return
    end
    seen[from] = GetTime()
    local key = from .. ":" .. id .. ":" .. kind
    local message = parts[key]
    if not message or message.total ~= total or GetTime() - message.at > 900 then
        message = { total = total, got = 0 }
        parts[key] = message
    end
    message.at = GetTime()
    if not message[i] then
        message[i], message.got = body, message.got + 1
    end
    if message.got == total then
        parts[key] = nil
        local data = ns.Unpack(table.concat(message, "", 1, total))
        if data then
            ns.Handle[kind](from, data, channel)
        end
    end
end

ns.On("CHAT_MSG_ADDON", function(prefix, text, channel, sender)
    if ns.plain(prefix) == ns.PREFIX then
        ns.Receive(ns.plain(text), ns.plain(channel), ns.plain(sender))
    end
end)

-- V: «hasta aquí tengo». Un officer que tenga más lo envía a toda la guild.
local lastAsk = -1000
function ns.AskForHistory(force)
    if ns.data and (force or GetTime() - lastAsk > 30) then
        lastAsk = GetTime()
        ns.Send("GUILD", "V", { v = ns.vector, b = ns.version, p = ns.LastSeat() })
    end
end

function ns.SendEntries(list, urgent)
    for i = 1, #list, 25 do
        local batch = {}
        for j = i, math.min(i + 24, #list) do
            batch[#batch + 1] = list[j]
        end
        ns.Send("GUILD", "E", { e = batch }, urgent)
    end
end

local wanted, timer -- lo que falta a alguien: [autor] = número más bajo que tienen
local function answer()
    timer = nil
    local list = {}
    for _, e in pairs(ns.data and wanted and ns.data.entries or {}) do
        if e.n > (wanted[e.s] or 0) then
            list[#list + 1] = e
        end
    end
    wanted = nil
    if #list > 0 then
        table.sort(list, function(a, b)
            return a.t < b.t or a.t == b.t and ns.EntryId(a) < ns.EntryId(b)
        end)
        ns.Send("GUILD", "S", { n = #list }, true)
        ns.SendEntries(list)
    end
end

ns.Handle["V"] = function(sender, data)
    if type(data.v) ~= "table" then
        return
    end
    ns.Fire("ASKED", sender, data)
    local behind, ahead = false, false
    for stream, n in pairs(ns.vector) do
        local theirs = tonumber(data.v[stream]) or 0
        behind = behind or theirs < n
    end
    for stream, n in pairs(data.v) do
        ahead = ahead or type(n) == "number" and n > (ns.vector[stream] or 0)
    end
    if behind and ns.IsOfficer() then
        local before = wanted
        wanted = {}
        for stream in pairs(ns.vector) do
            local theirs = tonumber(data.v[stream]) or 0
            wanted[stream] = before and math.min(before[stream] or 0, theirs) or theirs
        end
        timer = timer or C_Timer.NewTimer(2 + math.random() * 6, answer)
    end
    if ahead and ns.IsOfficer(sender) then
        C_Timer.After(1 + math.random() * 4, function() ns.AskForHistory() end)
    end
end

-- S: otro officer ya está respondiendo.
ns.Handle["S"] = function(sender)
    if ns.IsOfficer(sender) and timer then
        timer:Cancel()
        timer, wanted = nil, nil
    end
end

-- E: cambios. Las reglas solo valen si son del Guild Master.
ns.Handle["E"] = function(sender, data)
    if not ns.IsOfficer(sender) and not ns.IsGM(sender) or type(data.e) ~= "table" then
        return
    end
    local new = 0
    for i = 1, math.min(#data.e, 50) do
        local e = data.e[i]
        if ns.ValidEntry(e) then
            local author = ns.Author(e)
            local forged = author == ns.me -- nadie más puede escribir cambios nuevos en mi nombre
                and ns.data.streams[ns.me] and e.s == ns.me .. "#" .. ns.data.streams[ns.me].e and e.n > ns.data.streams[ns.me].n
            local rules = e.k ~= "rules" or ns.IsGM(sender) or ns.IsGM(author) or author ~= sender and GetServerTime() - e.t > 86400
            if rules and not forged and ns.Store(e) then
                new = new + 1
                ns.Fire("ENTRY", e)
            end
        end
    end
    if new > 0 then
        ns.Changed()
    end
end

function ns.PrintStatus()
    local total = 0
    for _ in pairs(ns.data and ns.data.entries or {}) do
        total = total + 1
    end
    ns.Print(("%s | %s | %s | %d entries | %d messages waiting"):format(ns.version, ns.guildKey or "no guild",
        ns.IsGM() and "Guild Master" or ns.IsOfficer() and "Officer" or "Raider", total, ns.Pending()))
end

ns.Listen("GUILD", function()
    C_Timer.After(8, function() ns.AskForHistory(true) end)
    C_Timer.After(75, ns.CheckDecay) -- después de recibir lo que falte
end)
C_Timer.NewTicker(600, function()
    if ns.data and ns.IsOfficer() then
        ns.AskForHistory()
        C_Timer.After(75, ns.CheckDecay)
    end
end)
-- Al entrar a una raid los addons se presentan, y quien ya estaba contesta.
local greeted, lastHello, helloDue = nil, -100, false
ns.Handle["H"] = function(sender, data)
    if data.q and not helloDue then
        helloDue = true
        C_Timer.After(math.max(1, 15 - (GetTime() - lastHello)) + math.random() * 5, function()
            helloDue, lastHello = false, GetTime()
            ns.Send("RAID", "H", { b = ns.version })
            ns.ReportBags(true) -- quien recién entra o recargó no tiene mis números
        end)
    end
    ns.Fire("HELLO", sender)
end
ns.Listen("GROUP", function()
    if not IsInRaid() then
        greeted = nil
    elseif not greeted then
        greeted = true
        ns.Send("RAID", "H", { b = ns.version, q = 1 })
    end
    for id in pairs(seen) do -- quien se desconecta tiene que volver a presentarse
        local one = ns.group[id]
        if one and one.online == false then
            seen[id] = nil
        end
    end
end)

-- Quién está en la raid sin el addon activo. Se espera un poco para no acusar a quien recién llega.
local since = {}
function ns.WithoutAddon()
    if ns.demo then
        return ns.demo.bare
    end
    local list = {}
    for id, one in pairs(ns.group) do
        if id ~= ns.me and one.online ~= false and not seen[id] and since[id] and GetTime() - since[id] > 40 then
            list[#list + 1] = id
        end
    end
    table.sort(list)
    return list
end

local WARNING = "This raid uses the Imperial Raiders EPGP addon and yours is not active. Please turn it on. / Esta raid usa el addon Imperial Raiders EPGP y no lo tienes activo. Actívalo, por favor."
function ns.WarnWithoutAddon(again)
    if ns.demo or not ns.data or not ns.IsOfficer() or C_ChatInfo.InChatMessagingLockdown() then
        return
    end
    if not ns.data.told or ns.data.told.d ~= ns.Night() then
        ns.data.told = { d = ns.Night() }
    end
    for _, id in ipairs(ns.WithoutAddon()) do
        local member = ns.members[id]
        if member and (again or not ns.data.told[id]) then
            ns.data.told[id] = true
            C_ChatInfo.SendChatMessage(WARNING, "WHISPER", nil, member.raw)
        end
    end
end

C_Timer.NewTicker(10, function()
    if not IsInRaid() then
        wipe(since)
        return
    end
    local locked = C_ChatInfo.InChatMessagingLockdown()
    for id, one in pairs(ns.group) do
        if one.online == false then
            since[id] = nil
        elseif not since[id] or locked then -- en pelea nadie puede presentarse
            since[id] = GetTime()
        end
    end
    if ns.IsRunner() then
        ns.WarnWithoutAddon()
    end
    ns.Fire("NIGHT")
end)
