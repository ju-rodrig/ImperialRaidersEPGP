-- Imperial Raiders EPGP – Ledger.lua
-- Registro de cambios. Nada se borra: los puntos salen de repasar todas las entradas en orden.
-- Cada entrada: s = autor#época, n = número correlativo de ese autor, t = hora, k = tipo, y sus datos.
local _, ns = ...

ns.RULES = { -- clave, texto, valor, paso, mínimo, máximo
    { "hour", "On time: in the raid by (server time)", 1260, 5, 0, 1435 },
    { "time", "On time", 50, 5, 0, 10000 },
    { "stay", "For being in the raid, every so often", 10, 5, 0, 10000 },
    { "every", "Minutes between those EP (0 = off)", 20, 5, 0, 240 },
    { "boss", "Boss kill", 40, 5, 0, 10000 },
    { "shot", "Boss killed on the first pull", 10, 5, 0, 10000 },
    { "firstn", "First kill ever, Normal", 20, 5, 0, 10000 },
    { "firsth", "First kill ever, Heroic", 50, 5, 0, 10000 },
    { "firstm", "First kill ever, Mythic", 100, 5, 0, 10000 },
    { "prog", "Progress night", 20, 5, 0, 10000 },
    { "end", "Stayed to the end", 50, 5, 0, 10000 },
    { "ench", "Came prepared (Raid check)", 20, 5, 0, 10000 },
    { "min", "Minimum EP to have priority", 500, 50, 0, 100000 },
    { "wait", "Seconds to answer for loot (0 = no limit)", 60, 10, 0, 600 },
    { "chat", "Announce in raid chat (1 = yes, 0 = no)", 1, 1, 0, 1 },
    { "start", "Starting GP", 100, 10, 1, 100000 },
    { "decay", "Weekly decay (%)", 10, 1, 0, 90 },
    { "n", "Normal base price", 100, 5, 0, 100000 },
    { "h", "Heroic base price", 130, 5, 0, 100000 },
    { "m", "Mythic base price", 170, 5, 0, 100000 },
    { "minor", "Minor upgrade cost (%)", 50, 5, 0, 100 },
    { "off", "Off-spec cost (%)", 50, 5, 0, 100 },
    { "flask", "Flasks in bags, at least", 2, 1, 0, 100 },
    { "pot", "Combat potions in bags, at least", 20, 1, 0, 1000 },
    { "heal", "Health potions in bags, at least", 20, 1, 0, 1000 },
    { "oil", "Weapon oils or stones, at least (0 = off)", 1, 1, 0, 100 },
}
local LIMITS = { rank = { 1, 9 }, tz = { -840, 840 } } -- rank: último rango que es officer; el 0 es el Guild Master
for _, rule in ipairs(ns.RULES) do
    LIMITS[rule[1]] = { rule[5], rule[6] }
end

local ROLES = { Tank = true, Healer = true, DPS = true }
local ANSWERS = { up = true, minor = true, off = true, mog = true }

-- Comprobación de lo que llega de otros: tipos y límites, porque un addon modificado puede enviar cualquier cosa.
local function word(value, max)
    return type(value) == "string" and #value > 0 and #value <= (max or 60) and not value:find("[|\n]")
end
local function number(value, low, high)
    return type(value) == "number" and value == value and value >= low and value <= high
end
local function optional(value, check, ...)
    return value == nil or check(value, ...)
end
local function names(list)
    if type(list) ~= "table" or #list > 60 then
        return false
    end
    for key, name in pairs(list) do
        if type(key) ~= "number" or not word(name) or not name:find("-", 1, true) then
            return false
        end
    end
    return true
end
local function link(value)
    return type(value) == "string" and #value < 400 and value:match("^item:[%d:%-]+$") ~= nil
end

-- il: nivel de objeto x10 de quienes reciben puntos, solo si cambió desde el último guardado.
local function levels(list)
    if type(list) ~= "table" then
        return false
    end
    local n = 0
    for name, level in pairs(list) do
        n = n + 1
        if n > 120 or not word(name) or not name:find("-", 1, true) or not number(level, 1, 100000) then
            return false
        end
    end
    return true
end

-- ro: lo que sacó cada empatado.
local function rolls(list)
    if type(list) ~= "table" then
        return false
    end
    local n = 0
    for name, value in pairs(list) do
        n = n + 1
        if n > 40 or not word(name) or not number(value, 1, 100) then
            return false
        end
    end
    return true
end

-- y: por qué ganó, con los datos de ese momento. pr = su PR; s/sp/sa = quién seguía, su PR y su respuesta;
-- f/fp/fa = quién iba primero, si un officer eligió a otro; rs = vueltas de roll, con 0 para quien no tiró.
local function grounds(y)
    if type(y) ~= "table" or not optional(y.pr, number, 0, 1e7) or not optional(y.s, word) or not optional(y.sp, number, 0, 1e7) or not optional(y.sa, word, 12)
        or not optional(y.f, word) or not optional(y.fp, number, 0, 1e7) or not optional(y.fa, word, 12) or y.rs ~= nil and type(y.rs) ~= "table" then
        return false
    end
    for i, round in pairs(y.rs or {}) do
        if type(i) ~= "number" or i < 1 or i > 10 or type(round) ~= "table" then
            return false
        end
        local n = 0
        for name, value in pairs(round) do
            n = n + 1
            if n > 40 or not word(name) or not number(value, 0, 100) then
                return false
            end
        end
    end
    return true
end

local KINDS = {
    ep = function(e)
        return names(e.w) and number(e.v, -100000, 100000) and word(e.r, 12) and optional(e.x, word, 120)
            and optional(e.d, word, 8) and optional(e.key, word, 80) and optional(e.il, levels)
    end,
    boss = function(e)
        return names(e.w) and names(e.b) and number(e.v, 0, 100000) and number(e.enc, 0, 1e7) and word(e.name)
            and number(e.diff, 0, 1000) and word(e.d, 8) and word(e.key, 80) and number(e.pulls, 1, 9999) and optional(e.inst, word) and optional(e.il, levels)
    end,
    gp = function(e)
        return word(e.p) and number(e.v, -100000, 100000) and optional(e.l, link) and optional(e.i, word, 120)
            and optional(e.a, function(a) return ANSWERS[a] end) and optional(e.boss, word) and optional(e.enc, number, 0, 1e7)
            and optional(e.diff, number, 0, 1000) and optional(e.d, word, 8) and optional(e.key, word, 80) and optional(e.x, word, 120) and optional(e.ro, rolls) and optional(e.y, grounds)
    end,
    decay = function(e) return number(e.v, 0, 90) and word(e.key, 80) end,
    raid = function(e) return type(e.on) == "boolean" and word(e.d, 8) end, -- un officer inicia o termina la raid
    bin = function(e) -- nadie lo quiso: a desencantar o al banco de la guild
        return (e.to == "de" or e.to == "bank") and optional(e.l, link) and optional(e.i, word, 120) and optional(e.boss, word) and optional(e.enc, number, 0, 1e7)
            and optional(e.diff, number, 0, 1000) and optional(e.d, word, 8) and word(e.key, 80)
    end,
    had = function(e) -- jefes que la guild ya había matado, «número:dificultad» (ok: de la 0.23.0, ya no se usa)
        if type(e.w) ~= "table" or #e.w > 60 or type(e.on) ~= "boolean" or not (e.ok == nil or e.ok == true) then
            return false
        end
        for i, key in pairs(e.w) do
            if type(i) ~= "number" or type(key) ~= "string" or not key:find("^%d+:1[456]$") or #key > 12 then
                return false
            end
        end
        return true
    end,
    undo = function(e) return word(e.ref, 100) end,
    role = function(e) return word(e.p) and ROLES[e.m] and (e.o == nil or ROLES[e.o]) end,
    add = function(e)
        if type(e.list) ~= "table" or #e.list == 0 or #e.list > 60 then
            return false
        end
        for _, one in ipairs(e.list) do
            if type(one) ~= "table" or not word(one.p) or not optional(one.c, word, 20) or not (one.m == nil or ROLES[one.m]) then
                return false
            end
        end
        return true
    end,
    del = function(e) return word(e.p) end,
    ren = function(e) return word(e.p) and word(e.q) and e.p ~= e.q end,
    rules = function(e)
        if type(e.set) ~= "table" or next(e.set) == nil then
            return false
        end
        for key, value in pairs(e.set) do
            if not LIMITS[key] or not number(value, LIMITS[key][1], LIMITS[key][2]) then
                return false
            end
        end
        return true
    end,
}

function ns.EntryId(e)
    return e.s .. ":" .. e.n
end

function ns.Author(e)
    return e.s:match("^(.-)#")
end

function ns.ValidEntry(e)
    return type(e) == "table" and type(e.s) == "string" and #e.s <= 80 and e.s:match("^[^#|]+%-[^#|]+#%w+$") ~= nil
        and number(e.n, 1, 1e6) and e.n % 1 == 0 and number(e.t, 1.7e9, GetServerTime() + 600)
        and type(e.k) == "string" and KINDS[e.k] ~= nil and KINDS[e.k](e) and true or false
end

function ns.OpenLedger(data)
    data.entries = data.entries or {}
    data.streams = data.streams or {}
    data.pulls = data.pulls or {}
    data.loot = data.loot or {}
    data.standby = data.standby or {}
    data.seats = data.seats or {} -- grupo de raid recordado, ver Groups.lua
    ns.data = data
    ns.Recount()
    ns.Changed()
end

-- Hasta qué número tengo, sin huecos, de cada autor.
function ns.Recount()
    ns.vector = {}
    for _, e in pairs(ns.data.entries) do
        ns.vector[e.s] = ns.vector[e.s] or 0
    end
    for stream in pairs(ns.vector) do
        local n = 0
        while ns.data.entries[stream .. ":" .. (n + 1)] do
            n = n + 1
        end
        ns.vector[stream] = n
    end
end

function ns.Store(e)
    local id = ns.EntryId(e)
    if ns.data.entries[id] then
        return false
    end
    ns.data.entries[id] = e
    local n = ns.vector[e.s] or 0
    while ns.data.entries[e.s .. ":" .. (n + 1)] do
        n = n + 1
    end
    ns.vector[e.s] = n
    return true
end

local function newLevels(e)
    local list = nil
    for _, names in ipairs({ e.w, e.b or {} }) do
        for _, id in ipairs(names) do
            local level = ns.ilvl[id] and math.floor(ns.ilvl[id] * 10 + 0.5)
            if level and ns.state and ns.Player(id).ilvl ~= level then
                list = list or {}
                list[id] = level
            end
        end
    end
    return list
end

-- Anotar un cambio propio. La época evita repetir números si alguien pierde sus datos guardados.
function ns.Add(kind, e)
    if not ns.data or not (ns.IsOfficer() or (kind == "rules" and ns.IsGM())) or (kind == "rules" and not ns.IsGM()) then
        return nil
    end
    local streams = ns.data.streams
    streams[ns.me] = streams[ns.me] or { e = ("%x"):format(GetServerTime()), n = 0 }
    local mine = streams[ns.me]
    if kind == "ep" or kind == "boss" then
        e.il = newLevels(e)
    end
    e.k, e.t, e.s, e.n = kind, GetServerTime(), ns.me .. "#" .. mine.e, mine.n + 1
    if not ns.ValidEntry(e) then
        ns.Print(ns.L("That change is not valid and was not saved."))
        return nil
    end
    mine.n = e.n
    ns.Store(e)
    ns.SendEntries({ e }, true)
    ns.Changed()
    ns.Fire("ADDED", e)
    return e
end

local function player(state, id)
    id = state.alias[id] or id
    local p = state.players[id]
    if not p then
        p = { id = id, ep = 0, gp = 0 }
        state.players[id] = p
    end
    return p
end

local function night(state, key)
    local raid = state.raids[key]
    if not raid then
        raid = { d = key, bosses = {}, ep = {}, seen = {} }
        state.raids[key] = raid
    end
    return raid
end

local function earn(state, e, list)
    for _, name in ipairs(list) do
        local p = player(state, name)
        p.ep = math.max(0, p.ep + e.v)
        if not p.left then
            p.team = true
        end
        if e.d then
            local raid = night(state, e.d)
            raid.ep[p.id] = (raid.ep[p.id] or 0) + e.v
        end
    end
end

local APPLY = {
    ep = function(state, e)
        earn(state, e, e.w)
        if e.r == "time" and e.d then
            night(state, e.d).time = e.t
        end
    end,
    boss = function(state, e)
        earn(state, e, e.w)
        earn(state, e, e.b)
        local raid, boss = night(state, e.d), { e = e, here = {}, bench = {}, drops = {} }
        for _, name in ipairs(e.w) do
            boss.here[player(state, name).id] = true
        end
        for _, name in ipairs(e.b) do
            boss.bench[player(state, name).id] = true
        end
        table.insert(raid.bosses, boss)
        local key = e.enc .. ":" .. e.diff
        state.kills[key] = state.kills[key] or e
    end,
    gp = function(state, e)
        local p = player(state, e.p)
        p.gp = math.max(0, p.gp + e.v)
        if e.l or e.i then
            table.insert(state.drops, { e = e, p = p.id })
        end
    end,
    decay = function(state, e)
        for _, p in pairs(state.players) do
            p.ep, p.gp = p.ep * (1 - e.v / 100), p.gp * (1 - e.v / 100)
        end
        state.decayed = e.key
    end,
    raid = function(state, e)
        local raid = night(state, e.d)
        if not e.on then
            raid.stop = raid.start and e.t or raid.stop
        elseif not raid.start or raid.stop then -- dos officers a la vez: vale el primero
            raid.start, raid.stop = e.t, nil
        end
    end,
    bin = function(state, e)
        table.insert(state.drops, { e = e })
    end,
    had = function(state, e)
        for _, key in ipairs(e.w) do
            state.had[key] = e.on or nil
        end
    end,
    undo = function() end,
    role = function(state, e)
        local p = player(state, e.p)
        p.main, p.off = e.m, e.o
    end,
    add = function(state, e)
        for _, one in ipairs(e.list) do
            local p = player(state, one.p)
            p.team, p.left, p.cls, p.main = true, nil, one.c or p.cls, p.main or one.m
        end
    end,
    del = function(state, e)
        local p = player(state, e.p)
        p.team, p.left = nil, true
    end,
    ren = function(state, e) -- los puntos y el historial de p pasan al nombre q
        local old, new = player(state, e.p), player(state, e.q)
        if old == new then
            return
        end
        new.ep, new.gp = new.ep + old.ep, new.gp + old.gp
        new.cls, new.main, new.off = new.cls or old.cls, new.main or old.main, new.off or old.off
        new.team, new.left, new.ilvl = new.team or old.team, nil, new.ilvl or old.ilvl
        state.players[old.id] = nil
        for from, to in pairs(state.alias) do
            if to == old.id then
                state.alias[from] = new.id
            end
        end
        state.alias[old.id], state.alias[new.id] = new.id, nil
        for _, raid in pairs(state.raids) do
            raid.ep[new.id], raid.ep[old.id] = (raid.ep[new.id] or 0) + (raid.ep[old.id] or 0), nil
            for _, boss in ipairs(raid.bosses) do
                boss.here[new.id], boss.here[old.id] = boss.here[new.id] or boss.here[old.id], nil
                boss.bench[new.id], boss.bench[old.id] = boss.bench[new.id] or boss.bench[old.id], nil
            end
        end
        for _, drop in ipairs(state.drops) do
            if drop.p == old.id then
                drop.p = new.id
            end
        end
    end,
    rules = function(state, e)
        for key, value in pairs(e.set) do
            state.rules[key] = value
        end
    end,
}

-- Repasa todo el registro. key evita contar dos veces lo que dos officers anotaron a la vez.
-- stop: solo lo anterior a ese cambio, sin lo que se deshizo después.
function ns.Replay(entries, stop)
    local state = { players = {}, raids = {}, drops = {}, rules = { rank = 1 }, alias = {}, keys = {}, used = {}, kills = {}, had = {}, undone = {}, log = {} }
    for _, rule in ipairs(ns.RULES) do
        state.rules[rule[1]] = rule[3]
    end
    local list = {}
    for _, e in pairs(entries) do
        list[#list + 1] = e
    end
    table.sort(list, function(a, b)
        if a.t ~= b.t then
            return a.t < b.t
        elseif a.s ~= b.s then
            return a.s < b.s
        end
        return a.n < b.n
    end)
    while stop and #list > 0 do
        if table.remove(list) == stop then
            break
        end
    end
    for i = #list, 1, -1 do
        local e = list[i]
        if e.k == "undo" and not state.undone[ns.EntryId(e)] then
            state.undone[e.ref] = ns.Author(e)
        end
    end
    for _, e in ipairs(list) do
        local undone = state.undone[ns.EntryId(e)]
        -- Lo automático que se deshizo no vuelve a contar por la copia de otro officer.
        local repeated = e.key and (state.keys[e.key] or e.auto and state.used[e.key])
        if not undone and not repeated then
            if e.key then
                state.keys[e.key] = e
            end
            APPLY[e.k](state, e)
        end
        for id, level in pairs(e.il or {}) do -- vale aunque se deshagan los puntos: ese era su equipo
            player(state, id).ilvl = level
        end
        if e.key then
            state.used[e.key] = true
        end
        if not repeated then
            state.log[#state.log + 1] = e
        end
    end
    -- Cada objeto va con su jefe; sin jefe conocido, con el último de esa noche.
    for _, drop in ipairs(state.drops) do
        local e = drop.e
        local raid = e.d and state.raids[e.d]
        if raid then
            local target
            for _, boss in ipairs(raid.bosses) do
                if boss.e.enc == e.enc and (not e.diff or boss.e.diff == e.diff) then
                    target = boss
                end
            end
            if target then
                table.insert(target.drops, drop)
            end
        end
    end
    return state
end

local waiting
-- Los puntos como estaban justo antes de un cambio. Se guarda hasta que cambie algo.
local past = {}
function ns.StateBefore(e)
    past[e] = past[e] or ns.Replay(ns.data.entries, e)
    return past[e]
end

function ns.Changed()
    if not waiting then
        waiting = true
        C_Timer.After(0, function()
            waiting = nil
            if ns.data then
                wipe(past)
                ns.state = ns.Replay(ns.data.entries)
                ns.Fire("STATE")
            end
        end)
    end
end

function ns.GP(p)
    return p.gp + ns.state.rules.start
end

function ns.PR(p, extra)
    return p.ep / (ns.GP(p) + (extra or 0))
end

function ns.Player(id)
    id = ns.state.alias[id] or id
    return ns.state.players[id] or { id = id, ep = 0, gp = 0 }
end

-- El equipo actual, con mayor prioridad primero; bajo el mínimo de EP, al final.
function ns.Standings()
    local list, min = {}, ns.state.rules.min
    for _, p in pairs(ns.state.players) do
        if p.team then
            list[#list + 1] = p
        end
    end
    table.sort(list, function(a, b)
        local lowA, lowB = a.ep < min, b.ep < min
        if lowA ~= lowB then
            return lowB
        end
        local x, y = ns.PR(a), ns.PR(b)
        if x ~= y then
            return x > y
        end
        return a.id < b.id
    end)
    return list
end

-- Descuento semanal: lo anota el primer officer que entra tras el reinicio. key evita que se repita.
function ns.WeekKey()
    return "week:" .. math.floor((GetServerTime() + C_DateAndTime.GetSecondsUntilWeeklyReset() + 43200) / 604800)
end

function ns.CheckDecay()
    local state = ns.state
    if ns.demo or not state or not ns.IsOfficer() or state.rules.decay <= 0 or state.used[ns.WeekKey()] then
        return
    end
    local start = GetServerTime() + C_DateAndTime.GetSecondsUntilWeeklyReset() - 604800
    for _, e in ipairs(state.log) do
        if e.t < start and (e.k == "ep" or e.k == "boss" or e.k == "gp") then
            ns.Add("decay", { v = state.rules.decay, key = ns.WeekKey(), auto = true })
            return
        end
    end
end
