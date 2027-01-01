-- Imperial Raiders EPGP – Ready.lua
-- Pestaña Raid check: frascos, pociones y aceites de arma en las bolsas y encantamientos de cada jugador.
-- Nadie puede ver bolsas ajenas: cada addon cuenta lo suyo y lo envía a la raid (mensaje K).
local _, ns = ...

-- Midnight: cada tipo con todas sus calidades y versiones. El valor es el objeto que da nombre al tipo.
local function kinds(lists)
    local set = {}
    for _, list in ipairs(lists) do
        for _, id in ipairs(list) do
            set[id] = list[1]
        end
    end
    return set
end
local FLASKS = kinds({ -- otros frascos de la expansión se reconocen por su tipo de objeto
    { 241326, 241327, 245928, 245929, 289025 }, -- Shattered Sun, crítico
    { 241322, 241323, 245932, 245933, 288772 }, -- Magisters, maestría
    { 241324, 241325, 245930, 245931, 289027 }, -- Blood Knights, celeridad
    { 241320, 241321, 245926, 245927, 289028 }, -- Thalassian Resistance, versatilidad
})
-- Las demás que sirven en raid, en el orden en que se muestran. Sin invisibilidad (241302) ni caída lenta (241338).
local USEFUL = {
    { 241300, 241301, 245916, 245917 }, -- Lightfused, maná
    { 241306, 241307 }, -- Refreshing Serum, vida y maná
    { 241286, 241287 }, -- Light's Preservation, escudo
    { 241298, 241299 }, -- Amani Extract, vida en 20 s
    { 241294, 241295 }, -- Potion of Devoured Dreams, maná sentado 10 s
}
local OTHERS, PLACE = kinds(USEFUL), {}
for i, list in ipairs(USEFUL) do
    PLACE[list[1]] = i
end
-- Las versiones cuyo número no conozco (Fleeting) tienen el mismo efecto que la normal: se cuentan como ella.
local BASES = { 241292, 241296, 271890, 241286, 241298, 241294, 241306 }
local function sameEffect(spell)
    for _, id in ipairs(BASES) do
        if spell and select(2, C_Item.GetItemSpell(id)) == spell then
            return id
        end
    end
end
local HONOR = 241334 -- frasco de JcJ: no cuenta
-- Pociones de combate, de estadística principal o secundaria. Las de vida, maná e invisibilidad no cuentan.
local POTIONS = kinds({
    { 241308, 241309, 245897, 245898 }, -- Light's Potential
    { 241288, 241289, 245902, 245903 }, -- Potion of Recklessness
    { 271887, 271886, 274763, 274764 }, -- Liquid Luster
    { 241292, 241293 }, -- Draught of Rampant Abandon
    { 241296, 241297 }, -- Potion of Zealotry, daño a un objetivo
    { 271890, 271889 }, -- Alluring Nostrum, daño en área
})
local SPELLS = { [1236616] = true, [1236998] = true, [1236994] = true, [1295132] = true } -- las mismas y Draught of Rampant Abandon, por su efecto

-- Pociones de vida de Midnight, de la más fuerte a la más débil. Transcendent llega en 12.2.
local HEALTH = { 288946, 288945, 271884, 271883, 241304, 245918, 241305, 245919 }
local RANK = {}
for i, id in ipairs(HEALTH) do
    RANK[id] = i
end
function ns.StrongHealth(id) -- Concentrated o mejor
    return RANK[id] ~= nil and RANK[id] <= RANK[271883]
end

-- Aceites, piedras y munición de arma de Midnight. Las otras calidades se reconocen porque se llaman igual.
local OILS = { [243733] = true, [243734] = true, -- Thalassian Phoenix Oil
    [243736] = true, -- Oil of Dawn
    [243738] = true, -- Smuggler's Enchanted Edge
    [237369] = true, -- Refulgent Weightstone, armas contundentes
    [237371] = true, -- Refulgent Whetstone, armas de filo
    [257750] = true, [257752] = true } -- Laced Zoomshots y Weighted Boomshots, solo cazadores
local function isOil(id, name)
    if OILS[id] then
        return true
    end
    for oil in pairs(OILS) do
        if name and C_Item.GetItemNameByID(oil) == name then
            return true
        end
    end
end
-- Quien imbuye su arma con un hechizo no usa aceite: chamanes, y paladines con un rito de Lightsmith.
local RITES = { 433568, 433583 }
local function ownImbue()
    local class = select(2, UnitClass("player"))
    if class == "PALADIN" then
        return C_SpellBook.IsSpellKnown(RITES[1]) or C_SpellBook.IsSpellKnown(RITES[2])
    end
    return class == "SHAMAN"
end
local function coated() -- el arma ya lleva algo puesto
    for _, slot in pairs(Enum.WeaponSlot) do
        for _, one in pairs(C_Item.GetWeaponEnchantInfo(slot)) do
            if ns.plain(one.hasEnchant) then
                return true
            end
        end
    end
    return false
end

-- El objeto que da nombre al tipo, juntando calidades y versiones. Nada si no es frasco ni poción conocida.
local VIALS = kinds({ { 271884, 271883 }, { 241304, 245918, 241305, 245919 } })
function ns.KindOf(id)
    return FLASKS[id] or POTIONS[id] or VIALS[id] or sameEffect(select(2, C_Item.GetItemSpell(id)))
end

ns.ready = {} -- [Nombre-Servidor] = { f = frascos, p = pociones, lf y lp = { { id, cantidad }, … }, h = { la mejor poción de vida, cantidad sumando todas }, lo = las demás pociones, w = aceites o piedras, más 1 si ya hay uno puesto, lw = cuáles, x = imbuye su arma y no los necesita }
ns.ilvl = {} -- [Nombre-Servidor] = nivel de objeto equipado
ns.gear = {} -- [Nombre-Servidor] = { [ranura] = "item:…" }
ns.GEAR = { { 1, "Head" }, { 2, "Neck" }, { 3, "Shoulders" }, { 15, "Back" }, { 5, "Chest" }, { 4, "Shirt" }, { 19, "Tabard" }, { 9, "Wrist" }, { 10, "Hands" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" },
    { 11, "Ring 1" }, { 12, "Ring 2" }, { 13, "Trinket 1" }, { 14, "Trinket 2" }, { 16, "Weapon" }, { 17, "Off-hand" } }

function ns.ReadGear(unit)
    local gear = {}
    for _, slot in ipairs(ns.GEAR) do
        gear[slot[1]] = ns.ItemString(ns.plain(GetInventoryItemLink(unit, slot[1])))
    end
    return gear
end

function ns.SawGear(id, unit) -- recién inspeccionado
    ns.gear[id] = ns.ReadGear(unit)
    local level = ns.plain(C_PaperDollInfo.GetInspectItemLevel(unit))
    if level and level > 0 then
        ns.ilvl[id] = level
    end
end

local function sorted(bag) -- lo más abundante primero; el orden fijo evita avisos repetidos
    local list, total = {}, 0
    for id, n in pairs(bag) do
        list[#list + 1] = { id, n }
        total = total + n
    end
    table.sort(list, function(a, b)
        if a[2] ~= b[2] then
            return a[2] > b[2]
        end
        return a[1] > b[1]
    end)
    return list, total
end

-- Un solo ícono por tipo, con la suma de sus calidades. Muestra el objeto del que hay más.
function ns.ByKind(list)
    local found, out = {}, {}
    for _, one in ipairs(list or {}) do
        local kind = FLASKS[one[1]] or POTIONS[one[1]] or OTHERS[one[1]] or one[1]
        if found[kind] then
            found[kind][2] = found[kind][2] + one[2]
        else
            found[kind] = { one[1], one[2] }
            out[#out + 1] = found[kind]
        end
    end
    table.sort(out, function(a, b)
        if a[2] ~= b[2] then
            return a[2] > b[2]
        end
        return a[1] > b[1]
    end)
    return out
end

-- El primer lugar es siempre de la poción de vida, o queda vacío. En rojo si son pocas, en naranja si hay una más fuerte.
function ns.OtherPotions(bags)
    local list = ns.ByKind(bags.lo)
    table.sort(list, function(a, b)
        local x, y = PLACE[OTHERS[a[1]] or 0] or 99, PLACE[OTHERS[b[1]] or 0] or 99
        return x < y or x == y and a[1] < b[1]
    end)
    table.insert(list, 1, bags.h and { bags.h[1], bags.h[2], bags.h[2] < ns.state.rules.heal and "bad" or not ns.StrongHealth(bags.h[1]) and "gp" or nil } or false)
    return list
end

-- Devuelve lo que llevo, con la forma de ns.ready, y si falta cargar algún objeto.
function ns.CountBags()
    for _, id in ipairs(BASES) do
        if not C_Item.IsItemDataCachedByID(id) then
            C_Item.RequestLoadItemDataByID(id)
        end
    end
    for id in pairs(OILS) do
        if not C_Item.IsItemDataCachedByID(id) then
            C_Item.RequestLoadItemDataByID(id)
        end
    end
    local flasks, potions, health, others, oils, wait = {}, {}, {}, {}, {}, false
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id, count = info and ns.plain(info.itemID), info and ns.plain(info.stackCount)
            if id and count then
                local _, _, _, _, _, class, kind = C_Item.GetItemInfoInstant(id)
                local into = nil
                if FLASKS[id] then
                    into = flasks
                elseif POTIONS[id] then
                    into = potions
                elseif RANK[id] then
                    into = health
                elseif OTHERS[id] then
                    into = others
                elseif isOil(id, ns.plain(info.itemName)) then
                    into = oils
                elseif class == Enum.ItemClass.Consumable and id ~= HONOR then
                    if not C_Item.IsItemDataCachedByID(id) then
                        C_Item.RequestLoadItemDataByID(id)
                        wait = true
                    elseif kind == Enum.ItemConsumableSubclass.Flasksphials then
                        if select(15, C_Item.GetItemInfo(id)) == LE_EXPANSION_LEVEL_CURRENT then
                            into = flasks
                        end
                    else
                        local spell = select(2, C_Item.GetItemSpell(id))
                        local base = sameEffect(spell)
                        if SPELLS[spell or 0] or POTIONS[base or 0] then
                            into = potions
                        elseif base then
                            into = others
                        end
                        id = base or id
                    end
                end
                if into then
                    into[id] = (into[id] or 0) + count
                end
            end
        end
    end
    local mine = {}
    mine.lf, mine.f = sorted(flasks)
    mine.lp, mine.p = sorted(potions)
    mine.lo = sorted(others)
    mine.lw, mine.w = sorted(oils)
    mine.w = mine.w + (coated() and 1 or 0)
    mine.x = ownImbue() and 1 or nil
    local _, healing = sorted(health)
    for _, id in ipairs(HEALTH) do
        if health[id] then
            mine.h = { id, healing }
            break
        end
    end
    return mine, wait
end

local due, lastSent, tries = nil, nil, 0
local function soon(delay)
    if not due then
        due = true
        C_Timer.After(delay or 3, function()
            due = nil
            ns.ReportBags()
        end)
    end
end

function ns.ReportBags(again)
    if again then
        lastSent = nil
    end
    if ns.demo or not ns.data or not IsInRaid() or UnitLevel("player") < GetMaxLevelForPlayerExpansion() then
        return
    elseif InCombatLockdown() or C_ChatInfo.InChatMessagingLockdown() then
        soon(10) -- en pelea solo importa el número final
        return
    end
    local mine, wait = ns.CountBags()
    if wait and tries < 5 then
        tries = tries + 1
        soon()
        return
    end
    tries = 0
    ns.ready[ns.me] = mine
    local level = ns.plain((select(2, GetAverageItemLevel())))
    level = level and math.floor(level * 10 + 0.5) / 10 or nil
    ns.ilvl[ns.me] = level
    local data = { f = mine.f, p = mine.p, i = level, lf = mine.lf, lp = mine.lp, lo = mine.lo, h = mine.h, w = mine.w, lw = mine.lw, x = mine.x }
    local now = { level or "", mine.w, mine.x or "" }
    for _, list in ipairs({ mine.lf, mine.lp, mine.lo, mine.lw, { mine.h } }) do
        for _, one in ipairs(list) do
            now[#now + 1] = one[1] .. "x" .. one[2]
        end
        now[#now + 1] = "/"
    end
    now = table.concat(now, " ")
    if now ~= lastSent then
        lastSent = now
        ns.Send("RAID", "K", data)
    end
    ns.Fire("NIGHT")
    ns.Fire("ENCHANTS")
end
ns.On("BAG_UPDATE_DELAYED", function()
    if IsInRaid() then
        soon()
    end
end)

ns.On("WEAPON_ENCHANT_CHANGED", function()
    if IsInRaid() then
        soon()
    end
end)

ns.On("PLAYER_AVG_ITEM_LEVEL_UPDATE", function()
    if IsInRaid() then
        soon()
    end
end)

function ns.ForgetBags()
    wipe(ns.ready)
    wipe(ns.ilvl)
    wipe(ns.gear)
end

local inRaid
ns.Listen("GROUP", function()
    if IsInRaid() ~= inRaid then
        inRaid, lastSent = IsInRaid(), nil
        if not ns.demo then
            ns.ForgetBags()
        end
        if inRaid then
            soon()
        end
    end
end)

local function count(value, most)
    return type(value) == "number" and value >= 0 and value <= (most or 99999) and value % 1 == 0
end
local function one(value)
    return type(value) == "table" and count(value[1], 9999999) and count(value[2]) and value[1] > 0 and value[2] > 0 and { value[1], value[2] } or nil
end
local function several(list)
    local good = {}
    for i = 1, type(list) == "table" and math.min(#list, 24) or 0 do
        good[#good + 1] = one(list[i])
    end
    return good
end
ns.Handle["K"] = function(sender, data)
    if ns.group[sender] and count(data.f) and count(data.p) then
        ns.ready[sender] = { f = data.f, p = data.p, lf = several(data.lf), lp = several(data.lp), lo = several(data.lo), h = one(data.h), w = count(data.w) and data.w or nil, lw = several(data.lw), x = data.x == 1 and 1 or nil }
        if type(data.i) == "number" and data.i > 0 and data.i < 10000 then
            ns.ilvl[sender] = data.i
        end
        ns.Fire("NIGHT")
    end
end

-- Equipo: se pide al abrir la ficha de alguien (L) y su addon contesta con lo que lleva puesto (T).
function ns.AskGear(id)
    if id == ns.me and not ns.demo then
        ns.gear[id] = ns.ReadGear("player")
    elseif ns.HasAddon(id) then
        ns.Send("RAID", "L", { p = id }, true)
    end
end

local answered = -100
ns.Handle["L"] = function(sender, data)
    if data.p == ns.me and ns.IsOfficer(sender) and GetTime() - answered > 3 and not C_ChatInfo.InChatMessagingLockdown() then
        answered = GetTime()
        local list = {}
        for slot, link in pairs(ns.ReadGear("player")) do
            list[#list + 1] = slot .. "=" .. link
        end
        ns.Send("RAID", "T", { g = list }, true)
    end
end

ns.Handle["T"] = function(sender, data)
    if not ns.group[sender] or type(data.g) ~= "table" then
        return
    end
    local gear = {}
    for i = 1, math.min(#ns.GEAR, #data.g) do
        local slot, link = tostring(data.g[i]):match("^(%d+)=(item:%d+[%d:%-]*)$")
        if slot and #link < 400 then
            gear[tonumber(slot)] = link
        end
    end
    ns.gear[sender] = gear
    ns.Fire("NIGHT")
end

-- Aceite o piedra de arma: cuántos le faltan. Sin dato (addon viejo) no se cuenta como falta.
local function noOil(bags)
    return bags and bags.w and not bags.x and math.max(0, ns.state.rules.oil - bags.w) or 0
end

-- Lo que me falta a mí: frascos, pociones de combate y de vida y aceites, o 0. El quinto: si ya se contaron las bolsas.
function ns.MyShortage(bags)
    local mine, rules = bags or ns.ready[ns.me], ns.state.rules
    return mine and math.max(0, rules.flask - mine.f) or 0, mine and math.max(0, rules.pot - mine.p) or 0,
        mine and math.max(0, rules.heal - (mine.h and mine.h[2] or 0)) or 0, noOil(mine), mine ~= nil
end

-- state: bad = le falta algo, bare = sin addon, open = aún sin datos, ready = completo. En ese orden.
local ORDER = { bad = 1, bare = 2, open = 3, ready = 4 }
function ns.ReadyList()
    local list, n, rules = {}, { ready = 0, flask = 0, pot = 0, heal = 0, oil = 0, ench = 0 }, ns.state.rules
    local bare = {}
    for _, id in ipairs(ns.WithoutAddon()) do
        bare[id] = true
    end
    for id, one in pairs(ns.group) do
        if one.online ~= false then
            local bags, gear = ns.ready[id], ns.enchants[id]
            local row = { id = id, role = one.role, ilvl = ns.ilvl[id], flask = bags and bags.f, pot = bags and bags.p, heal = bags and (bags.h and bags.h[2] or 0), bags = bags, miss = gear and gear.miss }
            local noFlask, noPot, noEnch = bags and bags.f < rules.flask, bags and bags.p < rules.pot, gear and #gear.miss > 0
            local noHeal = bags and row.heal < rules.heal
            local dry = noOil(bags) > 0
            n.oil = n.oil + (dry and 1 or 0)
            n.heal = n.heal + (noHeal and 1 or 0)
            n.flask, n.pot, n.ench = n.flask + (noFlask and 1 or 0), n.pot + (noPot and 1 or 0), n.ench + (noEnch and 1 or 0)
            row.state = (noFlask or noPot or noHeal or dry or noEnch) and "bad" or bags and gear and "ready" or bare[id] and "bare" or "open"
            if row.state == "ready" then
                n.ready = n.ready + 1
            end
            list[#list + 1] = row
        end
    end
    table.sort(list, function(a, b)
        if a.state ~= b.state then
            return ORDER[a.state] < ORDER[b.state]
        end
        return a.id < b.id
    end)
    return list, n
end
