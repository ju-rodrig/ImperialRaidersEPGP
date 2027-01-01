-- Imperial Raiders EPGP – Groups.lua
-- Los ocho grupos de la raid: mover jugadores, recordar el grupo de cada uno y devolverlos a él al entrar.
-- Recordado en data.seats[id] = { grupo, hora }; entre officers gana el cambio más nuevo (mensaje P).
local _, ns = ...

local KEEP = 90 * 86400 -- un lugar sin usar se olvida a los 90 días

local function valid(id, seat)
    return type(id) == "string" and #id < 60 and not id:find("|") and type(seat) == "table"
        and type(seat[1]) == "number" and seat[1] >= 1 and seat[1] <= 8 and seat[1] % 1 == 0
        and type(seat[2]) == "number" and seat[2] <= GetServerTime() + 300 and seat[2] > GetServerTime() - KEEP
end

-- Por qué no se puede mover a nadie ahora; nil si se puede.
function ns.CannotMove()
    local own = ns.group[ns.me]
    if not ns.IsOfficer() then
        return ns.L("Only officers can move players.")
    elseif ns.demo then
        return nil
    elseif not IsInRaid() or not own or own.rank == 0 then
        return ns.L("You need to be in the raid as leader or assistant.")
    elseif InCombatLockdown() then
        return ns.L("Players cannot be moved in combat.")
    end
end

local function index(id)
    local unit = ns.group[id] and ns.group[id].unit
    return unit and tonumber(unit:match("^raid(%d+)$"))
end

-- Mueve en el juego. Con other, los dos cambian de lugar.
local function move(id, group, other)
    if ns.demo then
        if other then
            ns.group[other].sub = ns.group[id].sub
        end
        ns.group[id].sub = group
        ns.Fire("GROUP")
    elseif other and index(id) and index(other) then
        SwapRaidSubgroup(index(id), index(other))
    elseif not other and index(id) then
        SetRaidSubgroup(index(id), group)
    end
end

local placed = {} -- quién ya fue puesto en su lugar en esta raid: si después lo mueven a mano, no se insiste
local tries = {}

-- Lo que hace arrastrar un jugador en Invites: mueve y recuerda.
function ns.MovePlayer(id, group, other)
    local why = ns.CannotMove()
    local own, his = ns.group[id], other and ns.group[other]
    if why then
        ns.Print(why)
        return false
    elseif not own or own.sub == group or other and not his then
        return false
    end
    local now, change = GetServerTime(), {}
    change[id] = { group, now }
    if other then
        change[other] = { own.sub, now }
    end
    for who, seat in pairs(change) do
        ns.data.seats[who], placed[who] = seat, true
    end
    move(id, group, other)
    ns.Send("GUILD", "P", { g = change }, true)
    return true
end

-- Jugadores de la raid que no están en su grupo recordado.
function ns.Misplaced()
    local list = {}
    for id, one in pairs(ns.group) do
        local seat = ns.data and ns.data.seats[id]
        if seat and one.sub and seat[1] ~= one.sub then
            list[#list + 1] = id
        end
    end
    table.sort(list)
    return list
end

-- De a uno por vez: el juego avisa cuando el cambio está hecho. Si el grupo está lleno, cambia con alguien que no sea de ahí.
local waiting
local mine = false -- este officer pulsó Restore groups: lo hace su addon aunque no lleve la raid
local function step()
    waiting = nil
    if not ns.data or ns.CannotMove() or not mine and not ns.IsRunner() then
        mine = false
        return
    end
    for _, id in ipairs(ns.Misplaced()) do
        if not placed[id] then
            local group, here, other = ns.data.seats[id][1], 0, nil
            for who, one in pairs(ns.group) do
                if one.sub == group then
                    here = here + 1
                    local seat = ns.data.seats[who]
                    if (not seat or seat[1] ~= group) and (not other or who < other) then
                        other = who
                    end
                end
            end
            tries[id] = (tries[id] or 0) + 1
            if here >= 5 and not other or tries[id] > 2 then
                placed[id] = true -- lleno con gente de ese grupo, o el juego no lo acepta
            else
                waiting = C_Timer.NewTimer(1, step)
                move(id, group, here >= 5 and other or nil)
                return
            end
        end
    end
    for id in pairs(ns.group) do
        placed[id] = true
    end
    mine = false
end

function ns.RestoreGroups()
    local why = ns.CannotMove()
    if why then
        ns.Print(why)
        return
    end
    for _, id in ipairs(ns.Misplaced()) do
        placed[id], tries[id] = nil, nil
    end
    mine = true
    if waiting then
        waiting:Cancel()
    end
    step()
end

local loaded = GetTime()
ns.Listen("GROUP", function()
    if ns.demo then
        return
    elseif not IsInGroup() then
        wipe(placed)
        wipe(tries)
        return
    end
    for id in pairs(placed) do
        if not ns.group[id] then
            placed[id], tries[id] = nil, nil
        end
    end
    if GetTime() - loaded < 20 then -- tras /reload la raid ya estaba armada
        for id in pairs(ns.group) do
            placed[id] = true
        end
    elseif IsInRaid() and not waiting then
        waiting = C_Timer.NewTimer(2, step)
    end
end)

-- Compartir ------------------------------------------------------------------------------
-- El cambio viaja al hacerlo. Además, cada «hasta aquí tengo» (V) lleva la hora del último: un officer con algo más nuevo manda la lista.
function ns.LastSeat()
    local last = 0
    for _, seat in pairs(ns.data and ns.data.seats or {}) do
        last = math.max(last, seat[2])
    end
    return last
end

local answering
ns.Listen("ASKED", function(sender, data)
    if not ns.data or not ns.IsOfficer() or not ns.IsOfficer(sender) or answering or ns.LastSeat() <= (tonumber(data.p) or 0) then
        return
    end
    answering = C_Timer.NewTimer(3 + math.random() * 6, function()
        answering = nil
        local all, n = {}, 0
        for id, seat in pairs(ns.data.seats) do
            if valid(id, seat) and n < 100 then
                all[id], n = seat, n + 1
            end
        end
        if n > 0 then
            ns.Send("GUILD", "P", { g = all, a = true })
        end
    end)
end)

ns.Handle["P"] = function(sender, data)
    if not ns.data or not ns.IsOfficer(sender) or type(data.g) ~= "table" then
        return
    end
    local n, last = 0, 0
    for id, seat in pairs(data.g) do
        n = n + 1
        if n > 100 then
            break
        end
        local own = ns.data.seats[id]
        last = valid(id, seat) and math.max(last, seat[2]) or last
        if valid(id, seat) and (not own or seat[2] > own[2]) then
            ns.data.seats[id] = { seat[1], seat[2] }
            placed[id] = not data.a or placed[id] -- lo movió ese officer; con la lista completa no
        end
    end
    if answering and data.a and last >= ns.LastSeat() then -- otro ya respondió, y con algo igual de nuevo
        answering:Cancel()
        answering = nil
    end
    ns.Fire("ROSTER")
end
