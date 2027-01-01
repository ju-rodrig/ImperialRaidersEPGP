-- Imperial Raiders EPGP – Loot.lua
-- Botín: todos pasan, el líder se lo queda, la raid responde, un officer entrega y el objeto entra solo al comercio.
local _, ns = ...

local WEIGHT = {
    INVTYPE_2HWEAPON = 2, INVTYPE_RANGED = 2, INVTYPE_RANGEDRIGHT = 2,
    INVTYPE_TRINKET = 1.25, INVTYPE_WEAPON = 1.25, INVTYPE_WEAPONMAINHAND = 1.25,
    INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1,
    INVTYPE_SHOULDER = 0.75, INVTYPE_HAND = 0.75, INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75,
    INVTYPE_WEAPONOFFHAND = 0.75, INVTYPE_HOLDABLE = 0.75, INVTYPE_SHIELD = 0.75,
    INVTYPE_FINGER = 0.55, INVTYPE_NECK = 0.55, INVTYPE_CLOAK = 0.55, INVTYPE_WRIST = 0.55,
}
ns.WEIGHTS = { { "Two-hand weapon", 2 }, { "Trinket, one-hand weapon", 1.25 }, { "Head, chest, legs", 1 },
    { "Shoulders, hands, waist, feet, off-hand", 0.75 }, { "Neck, back, wrist, ring", 0.55 } }
local RULE = { [14] = "n", [15] = "h", [16] = "m" }   -- dificultad de la raid
local CONTEXT = { [3] = "n", [5] = "h", [6] = "m" }   -- origen escrito en el enlace del objeto
ns.ANSWERS = { up = "Upgrade", minor = "Minor upgrade", off = "Off-spec", mog = "Transmog", pass = "Pass" }
-- Íconos propios (media/i-*.tga, los dibuja .tools/iconos.py): respuestas, roll y motivos de puntos.
function ns.Icon(key)
    return "Interface\\AddOns\\ImperialRaidersEPGP\\media\\i-" .. key
end
-- El mismo ícono dentro de un texto.
function ns.Mark(key)
    return key and ("|T%s:18:18|t"):format(ns.Icon(key)) or ""
end
-- Ícono y palabra juntos, igual en todas las ventanas.
function ns.AnswerWords(a)
    return ns.Mark(ns.ANSWERS[a] and a or "up") .. " " .. ns.L(ns.ANSWERS[a] or "Upgrade")
end
-- Qué significa cada ícono, en una línea. list: { clave, texto en inglés }.
function ns.Legend(list)
    local parts = {}
    for i, one in ipairs(list) do
        parts[i] = ns.Mark(one[1]) .. " " .. ns.L(one[2])
    end
    return table.concat(parts, "      ")
end
ns.ANSWER_LEGEND = { { "up", "Upgrade" }, { "minor", "Minor upgrade" }, { "off", "Off-spec" }, { "mog", "Transmog" }, { "pass", "Pass" }, { "roll", "Roll" } }
local ORDER = { up = 1, minor = 2, off = 3, mog = 4 }

function ns.ItemString(link)
    return type(link) == "string" and link:match("item:[%d:%-]+") or nil
end

-- Nombre sin el ícono de calidad que el juego agrega a algunos objetos.
function ns.ItemName(link)
    local name = link:match("%[(.-)%]")
    name = name and strtrim((name:gsub("|A.-|a", ""):gsub("|T.-|t", "")))
    return name ~= "" and name or nil
end

local function weight(link)
    local _, _, _, slot, _, class, sub = C_Item.GetItemInfoInstant(link)
    if WEIGHT[slot] then
        return WEIGHT[slot]
    elseif class == Enum.ItemClass.Miscellaneous and sub == 0 then
        return 1 -- ficha de tier
    end
end
ns.IsGear = weight

function ns.Price(link, difficulty)
    local rule = RULE[difficulty] or CONTEXT[tonumber((select(12, strsplit(":", (link:gsub("^item:", "")))))) or 0]
    local value = weight(link)
    return rule and value and math.floor(ns.state.rules[rule] * value + 0.5) or nil
end

function ns.Cost(price, answer)
    local rules = ns.state.rules
    if answer == "mog" then
        return 0
    end
    local part = answer == "minor" and rules.minor or answer == "off" and rules.off or 100
    return math.floor(price * part / 100 + 0.5)
end

-- Precio en la descripción de cualquier objeto de raid.
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    if not ns.state or not data then
        return
    end
    local link = ns.ItemString(ns.plain(data.hyperlink))
    local price = link and ns.Price(link, tooltip == ns.itemTip and ns.hoverDifficulty or nil)
    if price then
        tooltip:AddLine(ns.L("EPGP price: %d GP", price), 1, 0.82, 0)
    end
end)

-- Lista de objetos caídos -------------------------------------------------------------
local lastBoss
ns.Listen("BOSS", function(enc, name, difficulty)
    lastBoss = { enc = enc, name = name, diff = difficulty, at = GetTime() }
end)

local function context()
    if lastBoss and GetTime() - lastBoss.at < 1800 then
        return lastBoss
    end
    local _, _, difficulty = GetInstanceInfo()
    return { diff = difficulty }
end

local count = 0
local function addLoot(link, holder, byHand)
    if not ns.data or not ns.IsOfficer() or not ns.state then
        return
    end
    local item, where = ns.ItemString(link), context()
    if not item or not byHand and not weight(item) then
        return
    end
    count = count + 1
    local entry = {
        id = ("%s-%x-%d"):format(ns.me, GetServerTime(), count), l = item, i = ns.ItemName(link), h = holder,
        boss = where.name, enc = where.enc, diff = where.diff, d = ns.Night(), t = GetServerTime(), ans = {},
        p = ns.Price(item, where.diff) or 0,
    }
    table.insert(ns.data.loot, entry)
    while #ns.data.loot > 60 do
        table.remove(ns.data.loot, 1)
    end
    ns.Fire("LOOT")
    return entry
end

function ns.AddLootByHand(link)
    if not ns.IsOfficer() then
        ns.Print(ns.L("Only officers can do that."))
    elseif not ns.ItemString(link) then
        ns.Print(ns.L("Write /epgp add and then shift-click the item."))
    else
        addLoot(link, nil, true)
    end
end

function ns.RemoveLoot(item)
    for i, one in ipairs(ns.data.loot) do
        if one == item then
            table.remove(ns.data.loot, i)
            ns.Fire("LOOT")
            return
        end
    end
end

-- Todos pasan ---------------------------------------------------------------------------
-- Solo si el líder de esta raid es officer y su addon avisó que recibe el botín. Si no, nadie pasa.
function ns.MasterIsMe()
    return ns.data and ns.data.collect ~= false and ns.InRaid() and ns.AmLeader() and ns.IsOfficer() and true or false
end

function ns.Master()
    if ns.MasterIsMe() then
        return ns.me
    end
    local leader, saved = ns.Leader(), ns.data and ns.data.master
    if saved and leader and saved.id == leader and saved.on and saved.d == ns.Night() and ns.IsOfficer(leader) then
        return leader
    end
end

local lastTold = -100
function ns.TellMaster(force)
    if ns.data and IsInRaid() and ns.AmLeader() and ns.IsOfficer() and (force or GetTime() - lastTold > 8) then
        lastTold = GetTime()
        ns.Send("RAID", "M", { on = ns.MasterIsMe() }, true)
    end
end

ns.Handle["M"] = function(sender, data)
    if sender == ns.Leader() and ns.IsOfficer(sender) then
        ns.data.master = { id = sender, on = data.on == true, d = ns.Night() }
        ns.Fire("LOOT")
    end
end
ns.Listen("HELLO", function() -- alguien llegó: el líder vuelve a avisar
    C_Timer.After(2, function() ns.TellMaster() end)
end)
ns.Listen("GROUP", function()
    C_Timer.After(4, function() ns.TellMaster() end)
end)

local mine = {} -- tiradas hechas por el addon
ns.On("START_LOOT_ROLL", function(rollID)
    local link = ns.plain(GetLootRollItemLink(rollID))
    local _, _, _, quality, _, need, greed, _, _, _, _, _, transmog = GetLootRollItemInfo(rollID)
    local _, kind = IsInInstance()
    quality = ns.plain(quality)
    if not link or kind ~= "raid" or not quality or quality < Enum.ItemQuality.Epic then
        return
    end
    local master = ns.Master()
    if not master then
        return
    end
    local roll = 0
    if master == ns.me then
        roll = need and 1 or transmog and 4 or greed and 2 or 0
    end
    mine[rollID] = roll
    C_Timer.After(0.1, function()
        RollOnLoot(rollID, roll)
    end)
    addLoot(link, nil)
end)
ns.On("CONFIRM_LOOT_ROLL", function(rollID, roll)
    if mine[rollID] and mine[rollID] == roll then
        ConfirmLootRoll(rollID, roll)
        C_Timer.After(0, function() StaticPopup_Hide("CONFIRM_LOOT_ROLL") end)
    end
end)

ns.On("ENCOUNTER_LOOT_RECEIVED", function(_, itemID, link, _, player)
    link, player = ns.plain(link), ns.Id(player)
    local _, kind = IsInInstance()
    if not link or kind ~= "raid" or not ns.data or (C_Item.GetItemQualityByID(link) or 0) < Enum.ItemQuality.Epic then
        return
    end
    for _, item in ipairs(ns.data.loot) do -- el mismo objeto que ya se vio al empezar la tirada
        if not item.h and item.d == ns.Night() and C_Item.GetItemInfoInstant(item.l) == itemID then
            item.h = player
            ns.Fire("LOOT")
            return
        end
    end
    addLoot(link, player)
end)

-- Preguntar y responder ---------------------------------------------------------------------
ns.questions = {} -- lo que este jugador debe responder
local function question(items)
    for _, item in ipairs(items) do
        local old
        for _, one in ipairs(ns.questions) do
            old = old or one.id == item.id and one
        end
        if old then -- otra vez el mismo objeto: queda mi respuesta y corre el tiempo nuevo
            old.till, old.s = item.till, item.s
        else
            table.insert(ns.questions, item)
        end
    end
    ns.Fire("QUESTION")
end

local function unasked()
    local list = {}
    for _, item in ipairs(ns.data and ns.data.loot or {}) do
        if not item.asked and not ns.Winner(item) and item.d == ns.Night() then
            list[#list + 1] = item
        end
    end
    return list
end
ns.Unasked = unasked

-- again: volver a preguntar por un objeto que nadie ganó todavía.
function ns.AskRaid(again)
    local list = again and { again } or unasked()
    if #list == 0 or not ns.IsOfficer() or again and ns.Winner(again) then
        return
    elseif not ns.demo and (InCombatLockdown() or C_ChatInfo.InChatMessagingLockdown()) then
        ns.Print(ns.L("Wait until the fight ends to ask the raid.")) -- el tiempo correría sin que nadie pueda responder
        return
    end
    local seconds = ns.state.rules.wait > 0 and ns.state.rules.wait or nil
    local send = {}
    for i, item in ipairs(list) do
        if i <= 20 then
            item.asked, item.till = true, seconds and GetServerTime() + seconds or nil
            send[i] = { s = seconds, till = item.till, id = item.id, l = item.l, i = item.i, h = item.h, boss = item.boss, enc = item.enc, diff = item.diff, d = item.d, t = item.t, p = item.p }
        end
    end
    ns.Send("RAID", "Q", { q = send }, true)
    question(send)
    if ns.demo then
        ns.DemoAnswers(send)
    end
    ns.Fire("LOOT")
end

local function findLoot(id)
    for _, item in ipairs(ns.data.loot) do
        if item.id == id then
            return item
        end
    end
end

-- Segundos que faltan para poder entregar: 0 si ya respondieron todos o no hay límite.
function ns.WaitLeft(item)
    local left = item.till and not ns.Winner(item) and item.till - GetServerTime() or 0
    if left <= 0 then
        return 0
    end
    for id, one in pairs(ns.group) do
        if one.online ~= false and not item.ans[id] then
            return left
        end
    end
    return 0
end

local function text(value, max)
    return type(value) == "string" and #value <= max and not value:find("|") and value or nil
end
ns.Handle["Q"] = function(sender, data)
    if not ns.IsOfficer(sender) or not ns.group[sender] or type(data.q) ~= "table" then
        return
    end
    local list = {}
    for i = 1, math.min(20, #data.q) do
        local q = data.q[i]
        if type(q) == "table" and text(q.id, 90) and ns.ItemString(q.l) == q.l and tonumber(q.p) then
            local item = { id = q.id, l = q.l, i = text(q.i, 120), h = text(q.h, 60), boss = text(q.boss, 60), enc = tonumber(q.enc), diff = tonumber(q.diff),
                d = text(q.d, 8) or ns.Night(), t = tonumber(q.t) or GetServerTime(), p = tonumber(q.p), asked = true, ans = {} }
            item.till = tonumber(q.s) and GetServerTime() + math.max(0, math.min(600, tonumber(q.s))) or nil
            item.s = item.till and math.max(1, math.min(600, tonumber(q.s))) or nil
            list[#list + 1] = item
            local old = findLoot(item.id)
            if old then
                old.till = item.till
            else -- todos guardan el reparto, para verlo en la pestaña Loot; reemplaza mi copia sin preguntar del mismo objeto
                local id = C_Item.GetItemInfoInstant(item.l)
                for n, own in ipairs(ns.data.loot) do
                    if not own.asked and own.d == item.d and C_Item.GetItemInfoInstant(own.l) == id then
                        item.h = item.h or own.h
                        table.remove(ns.data.loot, n)
                        break
                    end
                end
                table.insert(ns.data.loot, item)
                while #ns.data.loot > 60 do
                    table.remove(ns.data.loot, 1)
                end
            end
        end
    end
    question(list)
    ns.Fire("LOOT")
end

-- Lo que alguien lleva puesto donde iría este objeto. Vacío en fichas de tier, que no dicen su lugar.
local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_RANGED = { 16 }, INVTYPE_RANGEDRIGHT = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_SHIELD = { 17 } }
local function worn(link, gear)
    local list = {}
    for _, slot in ipairs(SLOTS[(select(4, C_Item.GetItemInfoInstant(link)))] or {}) do
        list[#list + 1] = gear and gear[slot] or nil
    end
    return list
end

-- Lo informa su addon al responder; sin eso, sale de la inspección.
function ns.Worn(item, id)
    return item.eq and item.eq[id] or worn(item.l, ns.gear[id])
end

function ns.Wearing(link) -- lo que llevo puesto donde iría
    return worn(link, ns.ReadGear("player")), SLOTS[(select(4, C_Item.GetItemInfoInstant(link)))] ~= nil
end

-- Dificultad a la que equivale cada línea de mejora, con su nombre en inglés, español y portugués.
local RANK = {}
for rank, names in ipairs({ { "Veteran", "Veterano" }, { "Champion", "Campeón", "Campeão" }, { "Hero", "Héroe", "Herói" }, { "Myth", "Mito" } }) do
    for _, name in ipairs(names) do
        RANK[name] = rank
    end
end
ns.RANKS = { "Raid Finder", "Normal", "Heroic", "Mythic" }

-- Nivel de ahora, tope al que se puede subir, dificultad y paso de mejora. nil si el juego aún no lo cargó.
function ns.Grade(link)
    local level = C_Item.GetDetailedItemLevelInfo(link)
    if not level then
        return
    end
    local up = C_Item.GetItemUpgradeInfo(link)
    up = up and up.maxLevel > 0 and up or nil
    return { level = level, max = math.max(level, up and up.maxItemLevel or 0), rank = up and RANK[up.trackString], step = up and up.trackString and ("%s %d/%d"):format(up.trackString, up.currentLevel, up.maxLevel) }
end

-- ¿Es mejora? empty (ranura vacía), up, later (ahora no, pero llega más alto), same o down. Solo mira el nivel, no las estadísticas.
-- Con dos anillos o abalorios compara con el más bajo, salvo que ya lleve ese mismo objeto: no se pueden usar dos iguales.
function ns.Compare(link)
    local links, known = ns.Wearing(link)
    local new = known and ns.Grade(link)
    if not new then
        return
    end
    local id, _, _, slot = C_Item.GetItemInfoInstant(link)
    local pair = slot == "INVTYPE_FINGER" or slot == "INVTYPE_TRINKET"
    local old, twin
    for _, one in ipairs(links) do
        local grade = ns.Grade(one)
        if not grade then
            return
        end
        local same = pair and C_Item.GetItemInfoInstant(one) == id
        if same and not twin or not twin and (not old or grade.level < old.level) then
            old, twin = grade, same
        end
    end
    if not old or pair and #links < 2 and not twin then
        return "empty", new
    end
    local gain = new.level - old.level
    return gain > 0 and "up" or new.max > old.max and "later" or gain == 0 and "same" or "down", new, old, gain
end

function ns.Answer(item, answer)
    item.mine = answer
    local eq = answer ~= "pass" and worn(item.l, ns.ReadGear("player")) or nil
    ns.Send("RAID", "A", { id = item.id, a = answer, e = eq }, true)
    local own = findLoot(item.id)
    if own then
        own.ans[ns.me] = answer
        own.eq = own.eq or {}
        own.eq[ns.me] = eq
        ns.Fire("LOOT")
    end
end

ns.Handle["A"] = function(sender, data)
    local item = ns.group[sender] and text(data.id, 90) and findLoot(data.id)
    if not item or not ns.ANSWERS[data.a] or ns.Winner(item) then
        return
    end
    if data.p ~= nil then -- un officer anota la respuesta de otro, y todos la ven
        if ns.IsOfficer(sender) and text(data.p, 60) then
            item.ans[data.p] = data.a
            ns.Fire("LOOT")
        end
        return
    end
    if not item.till or GetServerTime() <= item.till + 5 then -- 5 s de margen por la demora del mensaje
        local eq = {}
        for i = 1, type(data.e) == "table" and math.min(2, #data.e) or 0 do
            local link = data.e[i]
            if type(link) == "string" and #link < 400 and ns.ItemString(link) == link then
                eq[#eq + 1] = link
            end
        end
        item.ans[sender] = data.a
        item.eq = item.eq or {}
        item.eq[sender] = #eq > 0 and eq or nil
        ns.Fire("LOOT")
    end
end

-- Un officer puede anotar la respuesta de quien no tenga el addon.
function ns.AnswerFor(item, id, answer)
    if ns.IsOfficer() and not ns.Winner(item) then
        item.ans[id] = answer
        ns.Send("RAID", "A", { id = item.id, a = answer, p = id }, true)
        ns.Fire("LOOT")
    end
end

-- Quién lo quiere, en orden: mejora, mejora menor, off-spec, transfiguración; en cada grupo, por PR. Bajo el mínimo, al final.
-- Ya entregado, el orden es el de ese momento: al ganar sube el GP, y con el PR de ahora parecería que no iba primero.
function ns.Candidates(item)
    local now, won = ns.state, ns.Winner(item)
    if won then
        ns.state = ns.StateBefore(won)
    end
    local list, min, total = {}, ns.state.rules.min, 0
    for id, answer in pairs(item.ans) do
        total = total + 1
        if ORDER[answer] then
            local p = ns.Player(id)
            local cost = ns.Cost(item.p, answer)
            list[#list + 1] = { id = p.id, a = answer, eq = ns.Worn(item, id), ep = p.ep, gp = ns.GP(p), pr = ns.PR(p), key = math.floor(ns.PR(p) * 100 + 0.5), after = ns.PR(p, cost), cost = cost, low = p.ep < min }
        end
    end
    table.sort(list, function(a, b)
        local mogA, mogB = a.a == "mog", b.a == "mog"
        if mogA ~= mogB then
            return mogB
        elseif a.low ~= b.low then
            return b.low
        elseif a.a ~= b.a then
            return ORDER[a.a] < ORDER[b.a]
        elseif a.key ~= b.key then -- a dos decimales, como se ve: si no, empatan (Roll.lua)
            return a.key > b.key
        end
        return a.id < b.id
    end)
    ns.state = now
    for _, one in ipairs(list) do
        one.id = ns.Player(one.id).id -- por si después cambió de nombre
    end
    return list, total
end

-- Otros objetos sin entregar donde la misma persona también va primera.
function ns.AlsoFirst(item, id)
    local list = {}
    for _, other in ipairs(ns.data.loot) do
        if other ~= item and other.asked and not ns.Winner(other) then
            for _, one in ipairs(ns.Tied(other) or { ns.Candidates(other)[1] }) do
                if one.id == id and one.cost > 0 then
                    list[#list + 1] = other
                end
            end
        end
    end
    return list
end

-- Dos officers le entregan a la misma persona a la vez, cada uno sin saber del otro: el segundo se decidió con un PR viejo.
ns.Listen("ENTRY", function(e)
    if e.k ~= "gp" or not e.l or not ns.IsOfficer() then
        return
    end
    for _, mine in ipairs(ns.state.log) do
        if mine.k == "gp" and mine.l and ns.Author(mine) == ns.me and not ns.state.undone[ns.EntryId(mine)] and ns.Player(mine.p).id == ns.Player(e.p).id and math.abs(mine.t - e.t) <= 30 then
            C_Timer.After(1, function() -- ya contados los dos
                local late = (e.t > mine.t or e.t == mine.t and e.s > mine.s) and e or mine
                local state = ns.StateBefore(late)
                local p = state.players[ns.Player(late.p).id]
                local real = p and p.ep / (p.gp + state.rules.start)
                if real and late.y and late.y.pr and late.y.pr - real > 0.01 and not ns.state.undone[ns.EntryId(late)] and not ns.state.undone[ns.EntryId(late == e and mine or e)] then
                    local words = ns.L("%s won two items at the same time from two officers. %s was decided with the old PR (%.2f, now %.2f): check who was next.", ns.Short(late.p), late.i or ns.LootName(late), late.y.pr, real)
                    ns.Print(words)
                    UIErrorsFrame:AddMessage(words, 1, 0.7, 0.3)
                end
            end)
            return
        end
    end
end)

-- Entregar -----------------------------------------------------------------------------------
function ns.Winner(item)
    return ns.state and ns.state.keys["loot:" .. item.id]
end

-- rolls: números de la tirada, si hubo empate. why: motivo escrito, si se saltó el orden o se cambió el precio.
-- rounds: todas las vueltas del roll.
local function grounds(item, id, rounds)
    local list, y = ns.Candidates(item), { rs = rounds }
    local function seen(one)
        return one.id, one.key / 100, one.low and one.a ~= "mog" and "low" or one.a
    end
    for i, one in ipairs(list) do
        if one.id == ns.Player(id).id then
            y.pr = one.key / 100
            if rounds then
                return y
            elseif i == 1 and list[2] then
                y.s, y.sp, y.sa = seen(list[2])
            end
        end
    end
    if list[1] and list[1].id ~= ns.Player(id).id then
        y.f, y.fp, y.fa = seen(list[1])
    end
    return y
end

-- Por qué ganó, en palabras. nil si es de antes de guardarlo.
function ns.WhyWon(e)
    local L, y = ns.L, e.y
    if e.k ~= "gp" or not (e.l or e.i) then
        return nil
    end
    local lines = {}
    local function pr(value)
        return ("%.2f"):format(value or 0)
    end
    local function answer(a)
        return L(a == "low" and "Below minimum" or ns.ANSWERS[a] or "Upgrade")
    end
    if y and y.rs then
        lines[1] = L("Tied at %s PR. A roll decided it.", pr(y.pr))
        for i, round in ipairs(y.rs) do
            local list = {}
            for id, number in pairs(round) do
                list[#list + 1] = { id, number }
            end
            table.sort(list, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)
            for n, one in ipairs(list) do
                list[n] = ns.Short(one[1]) .. " " .. (one[2] > 0 and one[2] or "(" .. L("did not roll") .. ")")
            end
            lines[#lines + 1] = (#y.rs > 1 and L("Round %d", i) or "Roll") .. ": " .. table.concat(list, ", ")
        end
    elseif y and y.f then
        lines[1] = L("An officer chose %s. First in line was %s: %s, %s PR.", ns.Short(e.p), ns.Short(y.f), answer(y.fa), pr(y.fp))
    elseif y and y.s then
        lines[1] = L("Won by priority: %s, %s PR.", answer(e.a), pr(y.pr))
        lines[2] = L("Next in line: %s, %s, %s PR.", ns.Short(y.s), answer(y.sa), pr(y.sp))
    elseif y and y.pr then
        lines[1] = L("Nobody else wanted it: %s, %s PR.", answer(e.a), pr(y.pr))
    end
    if e.x then
        lines[#lines + 1] = L("Reason: %s", e.x)
    end
    if #lines > 0 then
        lines[#lines + 1] = L("Awarded by %s.", ns.Short(ns.Author(e)))
        return lines
    end
end

function ns.Award(item, id, cost, rolls, answer, why, rounds)
    if ns.Winner(item) then
        return
    end
    return ns.Add("gp", { p = id, v = cost, l = item.l, i = item.i, a = answer or item.ans[id] ~= "pass" and item.ans[id] or nil, ro = rolls, x = why, y = grounds(item, id, rounds),
        boss = item.boss, enc = item.enc, diff = item.diff, d = item.d, key = "loot:" .. item.id })
end

-- Nadie lo quiso. to: «de» (desencantar) o «bank» (banco de la guild).
function ns.Bin(item, to)
    if not ns.Winner(item) then
        return ns.Add("bin", { to = to, l = item.l, i = item.i, boss = item.boss, enc = item.enc, diff = item.diff, d = item.d, key = "loot:" .. item.id })
    end
end

-- El juego deja comerciar el botín ligado por 2 horas desde que cayó. nil si ya no hay nada que comerciar.
function ns.TradeLeft(item)
    local won = ns.Winner(item)
    if item.done or won and not won.p then
        return nil
    end
    return math.max(0, math.ceil((item.t + 7200 - GetServerTime()) / 60))
end

C_Timer.NewTicker(20, function()
    if not ns.data or not ns.state or ns.demo then
        return
    end
    for _, item in ipairs(ns.data.loot) do
        local won, left = ns.Winner(item), ns.TradeLeft(item)
        if left and left > 0 and left <= 30 and (item.h == ns.me or not item.h and ns.MasterIsMe()) and not (won and won.p == ns.me) then
            local level = left <= 10 and 10 or 30
            if (item.told or 99) > level then -- una vez a los 30 minutos y otra a los 10
                item.told = level
                local words = ns.L("%s can only be traded for %d more minutes.", item.i or "?", left)
                ns.Print(words)
                UIErrorsFrame:AddMessage(words, 1, 0.7, 0.3)
            end
        end
    end
    ns.Fire("LOOT")
end)

function ns.Undo(e)
    return ns.Add("undo", { ref = ns.EntryId(e) })
end

-- Comercio: al abrirlo con un ganador, sus objetos entran solos. Aceptar lo hace cada jugador.
-- El nivel y la especialización del enlace cambian según quién mira: no se comparan.
local function same(a, b)
    local x, y = { strsplit(":", a) }, { strsplit(":", b) }
    for i = 1, math.max(#x, #y) do
        if i ~= 10 and i ~= 11 and (x[i] or "") ~= (y[i] or "") then
            return false
        end
    end
    return true
end
ns.SameItem = same

local function tradeable(bag, slot)
    local data = C_TooltipInfo.GetBagItem(bag, slot)
    local mark = BIND_TRADE_TIME_REMAINING and BIND_TRADE_TIME_REMAINING:match("^(.-)%%s")
    for _, line in ipairs(data and data.lines or {}) do
        local words = ns.plain(line.leftText)
        if words and mark and #mark > 5 and words:find(mark, 1, true) then
            return true
        end
    end
    return false
end

local function findInBags(link, used)
    local id, second = C_Item.GetItemInfoInstant(link), nil
    for exact = 1, 2 do -- primero la copia idéntica; si no, el mismo objeto
        for bag = 0, NUM_BAG_SLOTS do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                local own = info and ns.ItemString(info.hyperlink)
                if own and not info.isLocked and not used[bag .. ":" .. slot] and (exact == 1 and same(own, link) or exact == 2 and info.itemID == id) then
                    if tradeable(bag, slot) then
                        return bag, slot
                    elseif not info.isBound then
                        second = second or { bag, slot }
                    end
                end
            end
        end
    end
    if second then
        return second[1], second[2]
    end
end

function ns.ToDeliver(id)
    local list = {}
    for _, item in ipairs(ns.data and ns.data.loot or {}) do
        local won = ns.Winner(item)
        if won and won.p and not item.done and won.p ~= ns.me and (not id or ns.Player(won.p).id == ns.Player(id).id)
            and GetServerTime() - item.t < 8 * 3600 and (item.h == ns.me or not item.h and ns.MasterIsMe()) then
            list[#list + 1] = item
        end
    end
    return list
end

local trade = {}
ns.On("TRADE_SHOW", function()
    wipe(trade)
    local partner = ns.Id(UnitFullName("NPC"))
    if not partner or not ns.state then
        return
    end
    local used, slot = {}, 0
    for _, item in ipairs(ns.ToDeliver(partner)) do
        local bag, place = findInBags(item.l, used)
        if not bag then
            ns.Print(ns.L("%s is not in your bags or can no longer be traded.", item.i or item.l))
        elseif slot < MAX_TRADE_ITEMS - 1 then
            slot = slot + 1
            used[bag .. ":" .. place] = true
            trade[#trade + 1] = item
            local button = slot
            C_Timer.After(0.15 * slot, function()
                if TradeFrame:IsShown() and not InCombatLockdown() and not GetCursorInfo() then
                    C_Container.PickupContainerItem(bag, place)
                    ClickTradeButton(button)
                end
            end)
        end
    end
end)
ns.On("UI_INFO_MESSAGE", function(kind, message)
    kind, message = ns.plain(kind), ns.plain(message)
    if #trade > 0 and (kind and kind == LE_GAME_ERR_TRADE_COMPLETE or message and message == ERR_TRADE_COMPLETE) then
        for _, item in ipairs(trade) do
            item.done = true
        end
        wipe(trade)
        ns.Fire("LOOT")
    end
end)
ns.On("TRADE_CLOSED", function() -- el aviso de «comercio completo» puede llegar justo después
    C_Timer.After(1, function()
        if not TradeFrame:IsShown() then
            wipe(trade)
        end
    end)
end)

function ns.StartTrade(id)
    if ns.demo then
        for _, item in ipairs(ns.ToDeliver(id)) do
            item.done = true
        end
        ns.Fire("LOOT")
        return
    end
    local one = ns.group[id]
    if one and not InCombatLockdown() then
        InitiateTrade(one.unit)
    end
end
