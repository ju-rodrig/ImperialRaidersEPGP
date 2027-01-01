-- Imperial Raiders EPGP – Roster.lua
-- Miembros de la guild, permisos, grupo de raid e invitaciones.
local _, ns = ...

ns.members = {}   -- [Nombre-Servidor] = { raw, rank, rankName, online, cls, level }
ns.group = {}     -- [Nombre-Servidor] = { unit, rank, cls, online, role }
ns.invited = {}   -- [Nombre-Servidor] = "invited" | "declined" | "failed"
local fresh = {}  -- hora en que se conectó
ns.fresh = fresh
local BY_ROLE = { TANK = "Tank", HEALER = "Healer", DAMAGER = "DPS" }

local function readGuild()
    if ns.demo then
        return
    end
    local total = GetNumGuildMembers()
    if total == 0 then
        return
    end
    local before, list, first = ns.members, {}, next(ns.members) == nil
    for i = 1, total do
        local name, rankName, rank, level, _, _, _, _, online, _, cls, _, _, mobile = GetGuildRosterInfo(i)
        local id = ns.Id(name)
        if id and ns.plain(rank) then
            online = online and not mobile and true or false
            list[id] = { raw = name, rank = rank, rankName = rankName, online = online, cls = cls, level = level }
            if online and not first and before[id] and not before[id].online then
                fresh[id] = GetTime()
                ns.invited[id] = nil
            end
        end
    end
    ns.members = list
    ns.Fire("ROSTER")
end

function ns.Rank(id)
    return ns.members[id] and ns.members[id].rank
end

-- En raid de verdad, o en la inventada de /epgp demo.
function ns.InRaid()
    return ns.demo ~= nil or IsInRaid()
end

function ns.IsGM(id)
    if ns.demo and not id then
        return true
    elseif not id then
        return IsGuildLeader()
    end
    return ns.Rank(id) == 0
end

function ns.IsOfficer(id)
    local rank = ns.Rank(id or ns.me)
    if not id and rank == nil then
        return IsInGuild() and IsGuildLeader()
    end
    return rank ~= nil and rank <= (ns.state and ns.state.rules.rank or 1)
end

function ns.ClassOf(id)
    local p = ns.state and ns.state.players[id]
    return ns.group[id] and ns.group[id].cls or ns.members[id] and ns.members[id].cls or p and p.cls
end

function ns.ClassColor(id)
    local color = RAID_CLASS_COLORS[ns.ClassOf(id) or ""]
    if color then
        return color.r, color.g, color.b
    end
    return 0.95, 0.92, 0.84
end

-- Fuera de combate el juego entrega nombres; si vienen ocultos se conserva la última lista buena.
local function readGroup()
    if ns.demo then
        if IsInRaid() then
            ns.StopDemo() -- empezó una raid de verdad; esto vuelve a leer el grupo
        end
        return
    end
    local list, hidden = {}, false
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local name, rank, group, _, _, cls, _, online, _, duty, _, role = GetRaidRosterInfo(i)
            local id = ns.Id(name)
            if id then
                list[id] = { unit = "raid" .. i, sub = ns.plain(group), marked = ns.plain(duty) == "MAINTANK", rank = ns.plain(rank) or 0, cls = ns.plain(cls), online = ns.plain(online), role = BY_ROLE[ns.plain(role) or ""] }
            elseif name then
                hidden = true
            end
        end
    elseif IsInGroup() then
        for _, unit in ipairs({ "player", "party1", "party2", "party3", "party4" }) do
            if UnitExists(unit) then
                local id = ns.Id(UnitFullName(unit))
                if id then
                    local _, cls = UnitClass(unit)
                    list[id] = { unit = unit, rank = ns.plain(UnitIsGroupLeader(unit)) and 2 or 0, cls = ns.plain(cls), online = ns.plain(UnitIsConnected(unit)),
                        role = BY_ROLE[ns.plain(UnitGroupRolesAssigned(unit)) or ""] }
                else
                    hidden = true
                end
            end
        end
    end
    if hidden then
        return
    end
    for id in pairs(list) do
        ns.invited[id] = nil
    end
    ns.group = list
    ns.Fire("GROUP")
end
ns.ReadGroup = readGroup

ns.On("GUILD_ROSTER_UPDATE", function()
    ns.FindGuild()
    readGuild()
end)
ns.On("GROUP_ROSTER_UPDATE", readGroup)
ns.On("PLAYER_ENTERING_WORLD", readGroup)
ns.On("PLAYER_REGEN_ENABLED", readGroup)

-- Con la lista guardada: en combate el juego puede ocultar quién es el líder.
function ns.AmLeader()
    return ns.group[ns.me] ~= nil and ns.group[ns.me].rank == 2
end

function ns.Leader()
    for id, one in pairs(ns.group) do
        if one.rank == 2 then
            return id
        end
    end
end

-- Quién lleva la raid: el líder si es officer con el addon; si no, el primer officer con el addon.
function ns.Runner()
    if not IsInRaid() then
        return nil
    end
    local leader, first = ns.Leader(), nil
    for id in pairs(ns.group) do
        if ns.IsOfficer(id) and (id == ns.me or ns.HasAddon(id)) then
            if id == leader then
                return id
            elseif not first or id < first then
                first = id
            end
        end
    end
    return first
end

function ns.IsRunner()
    return ns.me ~= nil and ns.Runner() == ns.me
end

-- Lista de la pestaña Invites.
local ORDER = { fresh = 1, online = 2, failed = 3, declined = 4, invited = 5, offline = 6, raid = 7 }
function ns.InviteList()
    local list, count = {}, { fresh = 0, online = 0, failed = 0, declined = 0, invited = 0, offline = 0, raid = 0 }
    local far = not IsInGroup() and ns.remote and GetTime() - ns.remote.at < 600 and ns.remote.names or nil
    for id, p in pairs(ns.state and ns.state.players or {}) do
        if p.team then
            local member, status = ns.members[id], "offline"
            if ns.group[id] or far and far[id] then
                status = "raid"
            elseif member and member.online then
                status = ns.invited[id] or (fresh[id] and GetTime() - fresh[id] < 180 and "fresh") or "online"
            end
            count[status] = count[status] + 1
            list[#list + 1] = { id = id, p = p, status = status }
        end
    end
    table.sort(list, function(a, b)
        if a.status ~= b.status then
            return ORDER[a.status] < ORDER[b.status]
        end
        return a.id < b.id
    end)
    return list, count
end

local function canInvite()
    return not IsInGroup() or ns.group[ns.me] and ns.group[ns.me].rank > 0
end

local asked = 0 -- hora de la última invitación pedida por el addon
local queue = {}
local function pump()
    local id = table.remove(queue, 1)
    if not id then
        return
    end
    local member = ns.members[id]
    if member and member.online and not ns.group[id] and id ~= ns.me then
        if IsInGroup() and not IsInRaid() and ns.AmLeader() and not InCombatLockdown() then
            C_PartyInfo.ConvertToRaid()
        end
        asked = GetTime()
        ns.invited[id] = "invited"
        C_PartyInfo.InviteUnit(member.raw) -- el nombre tal cual lo da la guild, con su servidor
    end
    ns.Fire("ROSTER")
    if #queue > 0 then
        C_Timer.After(0.6, pump)
    end
end

function ns.Invite(ids)
    if not ns.IsOfficer() or #ids == 0 then
        return
    end
    if ns.demo then
        ns.DemoInvite(ids)
        return
    end
    -- Fuera de la raid o sin ser asistente, se le pide al addon del líder.
    local outside = not IsInGroup() and ns.remote and GetTime() - ns.remote.at < 600
    if outside or not canInvite() then
        ns.Send(IsInGroup() and "RAID" or "GUILD", "I", { w = ids }, true)
        for _, id in ipairs(ids) do
            ns.invited[id] = "invited"
        end
        ns.Fire("ROSTER")
        return
    end
    local idle = #queue == 0
    for _, id in ipairs(ids) do
        if #queue < 40 then
            queue[#queue + 1] = id
        end
    end
    if idle then
        pump()
    end
end

function ns.InviteOnline()
    local ids = {}
    for _, one in ipairs((ns.InviteList())) do
        if one.status == "online" or one.status == "fresh" then
            ids[#ids + 1] = one.id
        end
    end
    ns.Invite(ids)
end

ns.Handle = ns.Handle or {}
ns.Handle["I"] = function(sender, data)
    if ns.IsOfficer(sender) and IsInGroup() and ns.AmLeader() and ns.IsOfficer() and type(data.w) == "table" then
        local ids = {}
        for _, id in ipairs(data.w) do
            if #ids < 40 and type(id) == "string" and ns.members[id] then
                ids[#ids + 1] = id
            end
        end
        ns.Invite(ids)
    end
end

-- El líder cuenta quién está en la raid a los officers que siguen fuera.
ns.Handle["G"] = function(sender, data)
    if ns.IsOfficer(sender) and type(data.w) == "table" then
        ns.remote = { at = GetTime(), from = sender, names = {} }
        for _, id in ipairs(data.w) do
            if type(id) == "string" then
                ns.remote.names[id] = true
            end
        end
        ns.Fire("ROSTER")
    end
end

-- Confirmaciones del juego por servidor distinto o por pasar a raid: solo las de invitaciones recién pedidas aquí.
local function ours()
    return GetTime() - asked < 5
end
ns.On("INVITE_TRAVEL_PASS_CONFIRMATION", function(name, guid, toRaid)
    if ours() then
        if toRaid and not InCombatLockdown() then
            C_PartyInfo.ConfirmConvertToRaid()
        end
        C_PartyInfo.ConfirmInviteTravelPass(name, guid)
        C_Timer.After(0, function()
            StaticPopup_Hide("TRAVEL_PASS_INVITE")
            StaticPopup_Hide("TRAVEL_PASS_INVITE_CONVERT")
        end)
    end
end)
ns.On("INVITE_TO_PARTY_CONFIRMATION", function(name)
    if ours() then
        C_PartyInfo.ConfirmInviteUnit(name)
    end
end)

-- Si el juego no encuentra el nombre y está entre los amigos de Battle.net, se le invita por ahí.
function ns.ByBattleNet(id)
    for i = 1, BNGetNumFriends() or 0 do
        local friend = C_BattleNet.GetFriendAccountInfo(i)
        local game = friend and friend.gameAccountInfo
        if game and ns.plain(game.isOnline) and ns.Id(game.characterName, ns.plain(game.realmName)) == id then
            C_BattleNet.InviteFriend(game.gameAccountID)
            return true
        end
    end
end

-- Respuestas del juego a la invitación.
local REPLIES = { ERR_DECLINE_GROUP_S = "declined", ERR_ALREADY_IN_GROUP_S = "failed", ERR_BAD_PLAYER_NAME_S = "failed", ERR_PLAYER_WRONG_FACTION = "failed" }
ns.On("CHAT_MSG_SYSTEM", function(text)
    text = ns.plain(text)
    if not text or next(ns.invited) == nil then
        return
    end
    for global, status in pairs(REPLIES) do
        local format = _G[global]
        local pattern = format and format:find("%s", 1, true) and "^" .. format:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)") .. "$"
        local id = pattern and ns.Id(text:match(pattern))
        if id and ns.invited[id] then
            if global == "ERR_BAD_PLAYER_NAME_S" and ns.ByBattleNet(id) then
                status = "invited"
            end
            ns.invited[id] = status
            ns.Fire("ROSTER")
        end
    end
end)

function ns.IsTank(id)
    local one = ns.group[id]
    return one ~= nil and (one.role or ns.Player(id).main) == "Tank"
end

-- Tanks de la raid que aún no están marcados como tank principal, en orden de nombre.
function ns.UnmarkedTanks()
    local list = {}
    if IsInRaid() and ns.group[ns.me] and ns.group[ns.me].rank > 0 then
        for id, one in pairs(ns.group) do
            if not one.marked and one.unit and ns.IsTank(id) then
                list[#list + 1] = id
            end
        end
    end
    table.sort(list)
    return list
end

-- El líder hace asistentes a los officers y a los tanks de la guild, una vez por sesión: si después se lo quita, no insiste.
local promoted = {}
local lastGroup = ""
ns.Listen("GROUP", function()
    if not IsInRaid() or not ns.AmLeader() or not ns.IsOfficer() then
        return
    end
    local ids = {}
    for id, one in pairs(ns.group) do
        ids[#ids + 1] = id
        if one.rank == 0 and (ns.IsOfficer(id) or ns.members[id] and ns.IsTank(id)) and not promoted[id] and not InCombatLockdown() then
            promoted[id] = true
            C_PartyInfo.PromoteToAssistant(one.unit)
        end
    end
    table.sort(ids)
    local now = table.concat(ids, ",")
    if now ~= lastGroup then
        lastGroup = now
        C_Timer.After(5, function()
            if lastGroup == now and IsInRaid() then
                ns.Send("GUILD", "G", { w = ids })
            end
        end)
    end
end)

-- Invitar a medida que se conectan.
ns.auto = false
C_Timer.NewTicker(12, function()
    if IsInGuild() and (ns.auto or ns.WindowShown and ns.WindowShown()) then
        C_GuildInfo.GuildRoster()
    end
end)
ns.Listen("ROSTER", function()
    if not ns.auto or not ns.IsOfficer() or #queue > 0 then
        return
    end
    local ids = {}
    for _, one in ipairs((ns.InviteList())) do
        if one.status == "online" or one.status == "fresh" then
            ids[#ids + 1] = one.id
        end
    end
    if #ids > 0 then
        ns.Invite(ids)
    end
end)
