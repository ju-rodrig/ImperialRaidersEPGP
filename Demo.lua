-- Imperial Raiders EPGP – Demo.lua
-- /epgp demo: una guild inventada para ver y probar todas las pestañas.
-- Vive solo en memoria: no se guarda, no se envía a nadie, no invita ni susurra. Se apaga al entrar a una raid.
local _, ns = ...
local L = ns.L

local TEAM = { -- nombre, clase, rol principal, off-spec, de otro servidor
    { "Tharion", "WARRIOR", "Tank", "DPS" }, { "Brakthar", "PALADIN", "Tank", "Healer" }, { "Seraphine", "PRIEST", "Healer", "DPS" }, { "Mooncleave", "DRUID", "Healer", nil, true },
    { "Isolde", "PALADIN", "Healer" }, { "Kaeldrin", "SHAMAN", "Healer", "DPS" }, { "Velmora", "MAGE", "DPS", nil, true }, { "Rookhand", "ROGUE", "DPS" }, { "Ashwyn", "HUNTER", "DPS" },
    { "Drokmar", "DEATHKNIGHT", "DPS", "Tank" }, { "Lunareth", "DRUID", "DPS", "Healer" }, { "Zephyria", "EVOKER", "DPS", nil, true }, { "Grimtusk", "WARRIOR", "DPS" }, { "Nerissa", "WARLOCK", "DPS" },
    { "Fenwick", "MONK", "DPS", "Tank" }, { "Sylvanor", "HUNTER", "DPS", nil, true }, { "Maelis", "MAGE", "DPS" }, { "Torvald", "SHAMAN", "DPS" }, { "Corvina", "WARLOCK", "DPS" }, { "Ulfgar", "DEMONHUNTER", "DPS" },
}
local BOSSES = { "Imperator Averzian", "Vorasius", "Fallen-King Salhadaar", "Vaelgor & Ezzorak", "Lightblinded Vanguard", "Crown of the Cosmos" }
local KINDS = { "up", "up", "minor", "up", "off", "up", "mog" }

-- Objetos reales, con sus atributos: los que lleva puestos quien usa el modo de prueba.
local function gear()
    local list = {}
    for slot = 1, 17 do
        local link = ns.plain(GetInventoryItemLink("player", slot))
        if link and ns.ItemString(link) and ns.IsGear(ns.ItemString(link)) then
            list[#list + 1] = { l = ns.ItemString(link), i = ns.ItemName(link) }
        end
    end
    return list
end

-- El equipo de quien prueba, con los encantamientos que le faltan a ese jugador inventado.
local function dress(id, less)
    local miss = {}
    for _, slot in ipairs(ns.enchants[id] and ns.enchants[id].miss or {}) do
        miss[slot] = true
    end
    ns.gear[id] = ns.ReadGear("player")
    for slot, link in pairs(ns.gear[id]) do
        if miss[slot] or ns.NeedsEnchant(slot, link) then
            ns.gear[id][slot] = link:gsub("^(item:%d+:)%d*", miss[slot] and "%1" or "%17000", 1)
        end
    end
    ns.ilvl[id] = math.max(1, (ns.plain((select(2, GetAverageItemLevel()))) or 1) - less)
end

-- Frascos, pociones de combate y de vida reales, repartidos entre los jugadores inventados.
local function pack(i, flasks, potions)
    local f, p, h = { 241324, 241322, 241326, 241320 }, { 241308, 241288, 271887 }, { 271884, 271883, 241304 }
    local one, few = { lf = {}, lp = {}, f = flasks, p = potions }, math.floor(potions / 3)
    one.lf[1] = { f[i % 4 + 1], flasks > 2 and flasks - 1 or flasks }
    one.lf[2] = flasks > 2 and { f[(i + 1) % 4 + 1], 1 } or nil
    if flasks == 4 then
        for k = 1, 4 do
            one.lf[k] = { f[k], 1 }
        end
    end
    one.lp[1] = { p[i % 3 + 1], i % 4 == 0 and potions - few or potions }
    one.lp[2] = i % 4 == 0 and few > 0 and { p[(i + 1) % 3 + 1], few } or nil
    one.h = i % 7 ~= 6 and { h[i % 3 + 1], i % 5 == 0 and 5 + i or 20 + i } or nil
    one.x = i % 9 == 4 and 1 or nil
    one.lw = not one.x and i % 6 ~= 5 and { { ({ 243734, 237371, 243734, 237369 })[i % 4 + 1], 1 + i % 3 } } or {}
    one.w = one.lw[1] and one.lw[1][2] or 0
    one.lo = i % 3 == 0 and { { 241300, 10 + i } } or i % 4 == 1 and { { 241300, 5 }, { 241306, 2 }, { 241286, 3 } } or {}
    return one
end

local function fill(ids, items)
    local entries, count = {}, {}
    local function add(author, time, kind, e)
        local stream = author .. "#demo"
        count[stream] = (count[stream] or 0) + 1
        e.s, e.n, e.t, e.k = stream, count[stream], math.floor(time), kind
        entries[ns.EntryId(e)] = e
        return e
    end
    local gm, officer = ids[1], ids[3]
    local now, tz, rules = GetServerTime(), ns.OwnTz(), {}
    for _, rule in ipairs(ns.RULES) do
        rules[rule[1]] = rule[3]
    end
    local today = math.floor((now + tz * 60) / 86400) * 86400 - tz * 60
    add(gm, now - 23 * 86400, "rules", { set = { tz = tz, hour = rules.hour } })
    local list = {}
    for i, one in ipairs(TEAM) do
        list[i] = { p = ids[i], c = one[2], m = one[3] }
    end
    list[#list + 1] = { p = ns.me, c = select(2, UnitClass("player")), m = "DPS" }
    add(officer, now - 23 * 86400 + 60, "add", { list = list })
    for i, one in ipairs(TEAM) do
        if one[4] then
            add(officer, now - 23 * 86400 + 60 + i, "role", { p = ids[i], m = one[3], o = one[4] })
        end
    end
    local turn, killed = 0, {}
    for n, ago in ipairs({ 21, 19, 14, 12, 7, 5 }) do -- la noche de hoy empieza vacía: la inicia quien prueba
        local start = today - ago * 86400 + rules.hour * 60
        local night = ns.Night(start)
        local here, bench = { ns.me }, {}
        for i, id in ipairs(ids) do
            if i == #ids and n < 6 then -- el último llegó hace poco: queda bajo el mínimo
            elseif (i * 7 + n * 5) % 13 == 0 and i > 2 then
                bench[#bench + 1] = id
            elseif (i * 5 + n * 3) % 11 ~= 0 or i <= 2 then
                here[#here + 1] = id
            end
        end
        if (n == 3 or n == 5) then
            add(gm, start - 40000, "decay", { v = rules.decay, key = "demo:" .. n, auto = true })
        end
        local levels = {}
        for _, id in ipairs(here) do
            levels[id] = math.max(1, math.floor(((ns.ilvl[id] or ns.ilvl[ns.me] - 9) - (7 - n) * 2) * 10))
        end
        add(gm, start, "ep", { il = levels, w = here, v = rules.time, r = "time", d = night, key = "time:" .. night, auto = true })
        add(gm, start - 60, "raid", { on = true, d = night })
        if n >= 5 then -- el EP por tiempo empezó hace poco
            for k = 1, 8 do
                add(gm, start + k * rules.every * 60, "ep", { w = here, v = rules.stay, r = "stay", d = night, key = ("stay:%s:%d"):format(night, k), auto = true })
            end
        end
        for b = 1, math.min(6, 3 + n) do
            local time = start + b * 1500
            add(gm, time, "boss", { w = here, b = bench, v = rules.boss, enc = 900000 + b, name = BOSSES[b], diff = 15, d = night, inst = "The Voidspire", pulls = (b * n) % 5 + 1,
                key = ("boss:%d:15:%s"):format(900000 + b, night), auto = true })
            if not killed[b] then
                killed[b] = true
                add(gm, time + 1, "ep", { w = here, v = rules.firsth, r = "first", x = BOSSES[b], diff = 15, d = night, key = ("first:%d:15"):format(900000 + b), auto = true })
            end
            if (b * n) % 5 == 0 then
                add(gm, time, "ep", { w = here, v = rules.shot, r = "shot", d = night, key = ("shot:%d:15:%s"):format(900000 + b, night), auto = true })
            end
            if #items > 0 then
                for _ = 1, 2 do
                    turn = turn + 1
                    local item, answer = items[turn % #items + 1], KINDS[turn % #KINDS + 1]
                    local price = ns.Price(item.l, 15) or 0
                    local who, other, mark = here[(turn * 5) % #here + 1], here[(turn * 5 + 3) % #here + 1], 4 + turn % 7 * 0.63
                    local dice = turn % 5 == 0 and { [who] = 60 + turn % 40, [other] = 5 + turn % 50 } or nil
                    add(turn % 3 == 0 and officer or gm, time + 120 + turn, "gp", { p = who, ro = dice, y = dice and { pr = mark, rs = { dice } } or { pr = mark, s = other, sp = mark * 0.87, sa = answer }, v = answer == "mog" and 0 or (answer == "minor" or answer == "off") and math.floor(price / 2 + 0.5) or price,
                        l = item.l, i = item.i, a = answer, boss = BOSSES[b], enc = 900000 + b, diff = 15, d = night, key = "loot:demo" .. turn })
                end
            end
        end
        add(officer, start + 11000, "ep", { w = here, v = rules["end"], r = "end", d = night, key = "end:" .. night })
        add(officer, start + 11100, "raid", { on = false, d = night })
    end
    local wrong = add(officer, now - 5 * 86400 + 90, "ep", { w = { ids[8] }, v = 100, r = "fix", x = "Brought feasts", d = ns.Night(now - 5 * 86400) })
    add(gm, now - 5 * 86400 + 300, "undo", { ref = ns.EntryId(wrong) })
    -- Un empate en el primer lugar, para probar el roll: quien usa la demostración y dos más.
    local state, best = ns.Replay(entries), 0
    for _, p in pairs(state.players) do
        best = math.max(best, p.ep / (p.gp + rules.start))
    end
    local tied, most = { ns.me, ids[7], ids[11] }, 0
    for _, id in ipairs(tied) do
        most = math.max(most, state.players[id].gp)
    end
    for _, id in ipairs(tied) do -- con los mismos GP, el empate sigue cuando la raid gana puntos
        local p = state.players[id]
        if p.gp < most then
            add(officer, now - 61, "gp", { p = id, v = most - p.gp, x = L("Tie for testing") })
        end
        add(officer, now - 60, "ep", { w = { id }, v = (math.ceil(best) + 1) * (most + rules.start) - p.ep, r = "fix", x = L("Tie for testing") })
    end
    return entries
end

-- Al pulsar Start raid: lo que pasa en una noche, en medio minuto. Se detiene con End raid.
local function simulate(raid)
    local night = ns.Night()
    local function stay(k)
        local key = ("stay:%s:demo%d"):format(night, k)
        if not ns.state.used[key] then
            ns.GiveRaid("stay", true, key)
        end
    end
    local function at(seconds, what)
        C_Timer.After(seconds, function()
            local now = ns.demo and ns.Running()
            if now and now.start == raid.start then
                what()
            end
        end)
    end
    at(4, function()
        if not ns.state.used["time:" .. night] then
            ns.GiveRaid("time", true)
        end
    end)
    at(12, function() stay(1) end)
    at(20, function()
        local key = ("boss:900004:15:%s"):format(night)
        if not ns.state.used[key] then
            ns.Add("boss", { w = ns.Present(), b = ns.Standby(), v = ns.state.rules.boss, enc = 900004, name = BOSSES[4], diff = 15, d = night, inst = "The Voidspire", pulls = 1, key = key, auto = true })
            ns.GiveRaid("shot", true, ("shot:900004:15:%s"):format(night))
        end
    end)
    at(28, function() stay(2) end)
end
ns.Listen("STARTED", function()
    if ns.demo then
        ns.Print(L("Test data: a raid night passes in half a minute. Watch Raid night."))
        C_Timer.After(0.5, function() -- el cambio ya está contado
            if ns.demo and ns.Running() then
                simulate(ns.Running())
            end
        end)
    end
end)

-- Los empatados inventados tiran solos.
function ns.DemoRoll(roll)
    for i, id in ipairs(roll.w) do
        if id ~= ns.me then
            C_Timer.After(1.5 * i, function()
                if ns.demo and ns.roll == roll then
                    ns.RecordRoll(id, math.random(1, 100))
                end
            end)
        end
    end
end

-- Lo que esa raid respondería a cada pregunta.
function ns.DemoAnswers(list)
    for n, item in ipairs(list) do
        for i, id in ipairs(ns.demo.raid) do
            C_Timer.After(0.6 + i * 0.35, function()
                if ns.demo then
                    ns.Handle["A"](id, { id = item.id, a = n == 1 and (id == ns.demo.tied[1] or id == ns.demo.tied[2]) and "up" or ({ "pass", "up", "pass", "minor", "off", "pass", "up", "mog", "pass" })[(i + n) % 9 + 1] })
                end
            end)
        end
    end
end

-- Invitar: entran a los dos segundos; una persona rechaza la primera vez.
function ns.DemoInvite(ids)
    for i, id in ipairs(ids) do
        local member = ns.members[id]
        if member and member.online and not ns.group[id] then
            ns.invited[id] = "invited"
            C_Timer.After(1.5 + i * 0.5, function()
                if not ns.demo then
                    return
                elseif id == ns.demo.shy then
                    ns.demo.shy, ns.invited[id] = nil, "declined"
                else
                    ns.invited[id] = nil
                    ns.group[id] = { sub = 4, rank = 0, cls = member.cls, online = true, role = ns.Player(id).main }
                    ns.enchants[id] = { miss = {}, seen = true }
                    ns.ready[id] = pack(i, 2, 20 + i)
                    dress(id, i % 7)
                    table.insert(ns.demo.raid, id)
                end
                ns.Fire("ROSTER")
            end)
        end
    end
    ns.Fire("ROSTER")
end

local real
local function start()
    if IsInRaid() then
        ns.Print(L("Leave the raid group first. Test data only works outside a raid."))
        return
    elseif not ns.data then
        ns.Print(L("Loading guild data..."))
        return
    end
    local ids, items = {}, gear()
    for i, one in ipairs(TEAM) do
        ids[i] = one[1] .. "-" .. (one[5] and (ns.realm == "Azralon" and "Ragnaros" or "Azralon") or ns.realm)
    end
    real = { data = ns.data, members = ns.members, group = ns.group, auto = ns.auto }
    ns.demo = { raid = {}, bare = { ids[9], ids[16] }, shy = ids[18], tied = { ids[7], ids[11] } }
    ns.auto = false
    wipe(ns.invited)
    wipe(ns.enchants)
    ns.ForgetBags()
    wipe(ns.questions)
    ns.roll = nil
    ns.Fire("ROLL")
    local _, class = UnitClass("player")
    ns.members = { [ns.me] = { raw = ns.me, rank = 0, rankName = "Guild Master", online = true, cls = class, level = 90 } }
    ns.group = { [ns.me] = { sub = 1, rank = 2, cls = class, online = true, role = "DPS" } }
    ns.enchants[ns.me] = { miss = {}, seen = true }
    ns.ready[ns.me] = ns.CountBags() -- en mi fila, lo que llevo de verdad
    dress(ns.me, 0)
    for i, one in ipairs(TEAM) do
        local id, there = ids[i], i <= 16
        ns.members[id] = { raw = id, rank = i <= 3 and 1 or 2, rankName = i <= 3 and "Officer" or "Raider", online = i <= 19, cls = one[2], level = 90 }
        if there then
            ns.group[id] = { sub = math.floor(i / 5) + 1, rank = (i <= 3 or one[3] == "Tank") and 1 or 0, marked = one[3] == "Tank", cls = one[2], online = true, role = one[3] }
            table.insert(ns.demo.raid, id)
            ns.enchants[id] = { miss = i == 8 and { 1, 11 } or i == 13 and { 8 } or {}, seen = i ~= 16 }
            if i ~= 9 and i ~= 16 then -- los dos sin addon no informan sus bolsas
                ns.ready[id] = pack(i, i % 6 == 0 and 1 or 2 + i % 3, i % 5 == 0 and i or 20 + i * 2)
            else
                ns.enchants[id] = i == 9 and { miss = {}, seen = true } or nil
            end
            if i ~= 16 then
                dress(id, i * 7 % 12)
            end
        end
    end
    ns.fresh[ids[17]] = GetTime()
    local loot = {}
    for n = 1, math.min(4, #items) do
        local item = items[n * 3 % #items + 1]
        loot[n] = { id = "demo-now" .. n, l = item.l, i = item.i, h = ns.me, boss = BOSSES[4], enc = 900004, diff = 15, d = ns.Night(), t = GetServerTime(), ans = {}, p = ns.Price(item.l, 15) or 0 }
    end
    ns.OpenLedger({ entries = fill(ids, items), loot = loot, standby = { d = ns.Night(), w = { ids[20] } } })
    ns.Print(L("Test data is on. Nothing is sent or saved. Write /epgp demo again to go back to your real data."))
    ns.Print(L("Write /epgp shop to see the shopping list, or press its button in the auction house."))
    ns.ShowWindow()
end

function ns.StopDemo()
    if not ns.demo then
        return
    end
    ns.demo = nil
    ns.members, ns.group, ns.auto = real.members, real.group, real.auto
    wipe(ns.invited)
    wipe(ns.enchants)
    ns.ForgetBags()
    wipe(ns.questions)
    ns.roll = nil
    ns.Fire("ROLL")
    wipe(ns.fresh)
    ns.myMissing, ns.warnBags = nil, nil
    ns.OpenLedger(real.data)
    real = nil
    ns.Fire("QUESTION")
    ns.Fire("ENCHANTS")
    ns.ReadGroup()
    C_GuildInfo.GuildRoster()
    ns.AskForHistory(true) -- por si algo cambió mientras tanto
    ns.HideShop()
    ns.Print(L("Test data is off. These are your real data."))
end

function ns.ToggleDemo()
    if ns.demo then
        ns.StopDemo()
    else
        start()
    end
end

-- El aviso, tal como lo ve quien viene incompleto.
function ns.DemoWarning(all)
    ns.myMissing, ns.warn, ns.warnBags = { 1, 11 }, true, all
    if all then
        ns.ready[ns.me] = pack(0, 1, 12)
    end
    ns.Fire("ENCHANTS")
end
