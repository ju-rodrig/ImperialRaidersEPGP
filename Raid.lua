-- Imperial Raiders EPGP – Raid.lua
-- Noche de raid: EP por llegar a la hora, por jefe y a mano. Lo automático lo anota solo quien lleva la raid.
local _, ns = ...

local RAIDS = { [14] = true, [15] = true, [16] = true } -- normal, heroico y mítico; el buscador de raids no cuenta

local function sorted(set)
    local list = {}
    for id in pairs(set) do
        list[#list + 1] = id
    end
    table.sort(list)
    return list
end

-- Presentes que cuentan: miembros de la guild o del equipo. Si alguien es nuevo, entra al equipo con su clase y rol.
function ns.Present()
    local set, new = {}, {}
    for id, one in pairs(ns.group) do
        local p = ns.state.players[id]
        if one.online ~= false and (ns.members[id] or p and p.team) then
            set[id] = true
            if not p or not p.left and (not p.team or not p.main and one.role or not p.cls and one.cls) then
                new[#new + 1] = { p = id, c = one.cls, m = one.role }
            end
        end
    end
    return sorted(set), new
end

function ns.Standby()
    local list = {}
    if ns.data.standby.d == ns.Night() then
        for _, id in ipairs(ns.data.standby.w) do
            if not ns.group[id] then
                list[#list + 1] = id
            end
        end
    end
    return list
end

function ns.SetStandby(id, on)
    local set = {}
    for _, one in ipairs(ns.Standby()) do
        set[one] = true
    end
    set[id] = on or nil
    ns.data.standby = { d = ns.Night(), w = sorted(set) }
    ns.Send("GUILD", "B", { d = ns.Night(), w = ns.data.standby.w }, true)
    ns.Fire("NIGHT")
end

ns.Handle["B"] = function(sender, data)
    if ns.IsOfficer(sender) and type(data.w) == "table" and data.d == ns.Night() then
        local list = {}
        for i = 1, math.min(40, #data.w) do
            if type(data.w[i]) == "string" and #data.w[i] < 60 and not data.w[i]:find("|") then
                list[#list + 1] = data.w[i]
            end
        end
        ns.data.standby = { d = data.d, w = list }
        ns.Fire("NIGHT")
    end
end

local function addNew(new)
    if #new > 0 then
        ns.Add("add", { list = new, auto = true })
    end
end

-- EP para la raid completa y la banca. reason: time, stay, prog, end, shot o boss (corrección a mano).
function ns.GiveRaid(reason, auto, key)
    if not ns.state or not ns.IsOfficer() then
        return
    end
    local list, new = ns.Present()
    if #list == 0 then
        ns.Print(ns.L("You are not in a raid group."))
        return
    end
    for _, id in ipairs(ns.Standby()) do
        list[#list + 1] = id
    end
    addNew(new)
    local night = ns.Night()
    return ns.Add("ep", { w = list, v = ns.state.rules[reason], r = reason, d = night, auto = auto or nil,
        key = key or (reason == "time" or reason == "end") and reason .. ":" .. night or nil })
end

function ns.GiveOne(id, amount, note)
    return ns.Add("ep", { w = { id }, v = amount, r = "fix", x = note ~= "" and note or nil, d = ns.Night() })
end

function ns.ChargeOne(id, amount, note)
    return ns.Add("gp", { p = id, v = amount, x = note ~= "" and note or nil })
end

-- Inicio y fin ----------------------------------------------------------------------------
-- Lo automático (a la hora, tiempo y jefes) solo corre entre que un officer inicia la raid y la termina, hasta 6 horas.
local LONGEST = 6 * 3600
function ns.Running()
    local raid = ns.state and ns.state.raids[ns.Night()]
    return raid and raid.start and not raid.stop and GetServerTime() - raid.start < LONGEST and raid or nil
end

function ns.StartRaid()
    if ns.InRaid() and ns.IsOfficer() and not ns.Running() then
        if ns.state.raids[ns.Night()] and ns.state.raids[ns.Night()].start and not ns.state.raids[ns.Night()].stop then
            ns.Add("raid", { on = false, d = ns.Night() }) -- quedó abierta más de 6 horas
        end
        local e = ns.Add("raid", { on = true, d = ns.Night() })
        ns.Fire("STARTED")
        return e
    end
end

function ns.EndRaid()
    if ns.Running() then
        return ns.Add("raid", { on = false, d = ns.Night() })
    end
end

-- Jefe al primer intento de la noche: premio aparte, para la raid y la banca. Solo si este addon vio empezar ese único intento.
local function oneShot(enc, difficulty, night)
    local pulls = ns.data.pulls
    if ns.state.rules.shot > 0 and pulls.d == night and pulls[enc .. "-" .. difficulty] == 1 then
        ns.GiveRaid("shot", true, ("shot:%d:%d:%s"):format(enc, difficulty, night))
    end
end

-- Jefes ------------------------------------------------------------------------------
ns.On("ENCOUNTER_START", function(enc, _, difficulty)
    if ns.data and RAIDS[ns.plain(difficulty)] then
        local night, key = ns.Night(), ns.plain(enc) .. "-" .. difficulty
        if ns.data.pulls.d ~= night then
            ns.data.pulls = { d = night }
        end
        ns.data.pulls[key] = (ns.data.pulls[key] or 0) + 1
    end
end)

ns.On("ENCOUNTER_END", function(enc, name, difficulty, _, success)
    enc, name, difficulty = ns.plain(enc), ns.plain(name), ns.plain(difficulty)
    if ns.plain(success) ~= 1 or not enc or not name or not RAIDS[difficulty] or not ns.state then
        return
    end
    ns.Fire("BOSS", enc, name, difficulty)
    if not ns.IsRunner() then
        return
    end
    local list, new = ns.Present()
    if #list < 5 then
        return
    end
    local night = ns.Night()
    local bench, inst = ns.Standby(), (GetInstanceInfo())
    local function count()
        addNew(new)
        local first = ns.FirstKill(enc, difficulty)
        local kill = ns.Add("boss", { w = list, b = bench, v = ns.state.rules.boss, enc = enc, name = name, diff = difficulty, d = night,
        inst = inst, pulls = ns.data.pulls.d == night and ns.data.pulls[enc .. "-" .. difficulty] or 1,
        key = ("boss:%d:%d:%s"):format(enc, difficulty, night), auto = true })
        oneShot(enc, difficulty, night)
        if kill and first then
            ns.GiveFirst(kill)
        end
    end
    if ns.Running() then
        count()
    else
        ns.Ask(ns.L("The raid has not been started, so %s gave no points. Start it now and count this boss?", name), function()
            ns.StartRaid()
            count()
        end)
    end
end)

-- A la hora ------------------------------------------------------------------------------
function ns.Minutes()
    local now = ns.Date(GetServerTime())
    return now.hour * 60 + now.min
end

-- A la hora indicada, o al iniciar la raid si se inició hasta una hora tarde.
local function onTime(raid)
    local now, hour = ns.Minutes(), ns.state.rules.hour
    local since = GetServerTime() - raid.start
    local late = (now - hour) % 1440
    return late < 5 or since < 300 and (late - math.floor(since / 60)) <= 60
end

C_Timer.NewTicker(15, function()
    local raid = not ns.demo and IsInRaid() and ns.IsRunner() and ns.Running()
    if raid and not ns.state.used["time:" .. ns.Night()] and onTime(raid) and #ns.Present() >= 5 then
        ns.GiveRaid("time", true)
    end
end)

-- Por estar en la raid: cada tantos minutos desde que se inició, y solo dentro de una raid.
-- La clave es la hora del turno: si dos officers lo anotan a la vez, o el GM cambia los minutos, no se cobra dos veces.
local GRACE = 5
function ns.StayTurn() -- turno en curso y el que sigue, en minutos desde el inicio; y minutos pasados del turno
    local every, raid = ns.state.rules.every, ns.Running()
    if every <= 0 or ns.state.rules.stay <= 0 or not raid then
        return nil
    end
    local passed = math.floor((GetServerTime() - raid.start) / 60)
    local turn = math.floor(passed / every) * every
    return turn, turn + every, passed - turn
end

function ns.TurnClock(turn)
    local d = ns.Date(ns.Running().start + turn * 60)
    return ("%02d:%02d"):format(d.hour, d.min)
end

C_Timer.NewTicker(15, function()
    if not ns.state or ns.demo or not IsInRaid() or not ns.IsRunner() then
        return
    end
    local turn, _, late = ns.StayTurn()
    if not turn or turn == 0 or late >= GRACE or not RAIDS[ns.plain((select(3, GetInstanceInfo())))] then
        return
    end
    local key = ("stay:%s:%s"):format(ns.Night(), ns.TurnClock(turn))
    if ns.state.used[key] or #ns.Present() < 5 then
        return
    end
    ns.GiveRaid("stay", true, key)
end)

-- Si ya es la hora, la raid está dentro y nadie la inició, se le recuerda a quien la lleva cada 5 minutos.
local nagged = -1000
C_Timer.NewTicker(30, function()
    if not ns.state or ns.demo or not IsInRaid() or not ns.IsRunner() or GetTime() - nagged < 300 then
        return
    end
    local raid = ns.state.raids[ns.Night()]
    if raid and raid.start or (ns.Minutes() - ns.state.rules.hour) % 1440 > 360 or not RAIDS[ns.plain((select(3, GetInstanceInfo())))] or #ns.Present() < 5 then
        return
    end
    nagged = GetTime()
    local words = ns.L("The raid has not been started: no points are running. Press Start raid in /epgp.")
    ns.Print(words)
    UIErrorsFrame:AddMessage(words, 1, 0.7, 0.3)
end)

-- La hora se guarda con la zona del servidor del Guild Master; si cambia por el horario de verano, su addon la corrige.
C_Timer.NewTicker(60, function()
    if ns.state and not ns.demo and ns.IsGM() and ns.OwnTz() ~= ns.state.rules.tz and ns.synced then
        ns.Add("rules", { set = { tz = ns.OwnTz() }, auto = true })
    end
end)
ns.Listen("GUILD", function()
    C_Timer.After(90, function() ns.synced = true end)
end)

-- Fichas ---------------------------------------------------------------------------------
-- Noches en orden, la más nueva primero.
function ns.Nights()
    local list = {}
    for _, raid in pairs(ns.state.raids) do
        if #raid.bosses > 0 or raid.time then
            list[#list + 1] = raid
        end
    end
    table.sort(list, function(a, b) return a.d > b.d end)
    return list
end

-- Asistencia de un jugador, contada desde su primera noche.
function ns.Attendance(id)
    local list, came, first = {}, 0, nil
    local nights = ns.Nights()
    for i = #nights, 1, -1 do
        local raid, here, bench = nights[i], 0, 0
        for _, boss in ipairs(raid.bosses) do
            here = here + (boss.here[id] and 1 or 0)
            bench = bench + (boss.bench[id] and 1 or 0)
        end
        local some = here > 0 or bench > 0 or (raid.ep[id] or 0) > 0
        first = first or some and raid.d
        if first then
            local total = #raid.bosses
            local status = not some and "Absent" or (total == 0 or here == total) and "Present" or here > 0 and (bench > 0 and "Part on standby" or "Part of the raid")
                or bench > 0 and "Standby" or "Present"
            came = came + (some and 1 or 0)
            table.insert(list, 1, { d = raid.d, raid = raid, here = here, total = total, ep = raid.ep[id] or 0, status = status })
        end
    end
    return list, came
end

function ns.Won(id)
    local list = {}
    for i = #ns.state.drops, 1, -1 do
        if ns.state.drops[i].p == id then
            list[#list + 1] = ns.state.drops[i].e
        end
    end
    return list
end
