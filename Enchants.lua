-- Imperial Raiders EPGP – Enchants.lua
-- Cada jugador revisa su equipo; el officer además inspecciona antes de premiar.
local _, ns = ...

local SLOTS = { 1, 3, 5, 7, 8, 11, 12, 16, 17 }
ns.SLOTS = { [1] = "Head", [3] = "Shoulders", [5] = "Chest", [7] = "Legs", [8] = "Feet", [11] = "Ring 1", [12] = "Ring 2", [16] = "Weapon", [17] = "Off-hand weapon" }

-- true: falta el encantamiento. false: lo tiene. nil: esa pieza no se encanta.
function ns.NeedsEnchant(slot, link)
    if not ns.SLOTS[slot] or slot == 17 and select(6, C_Item.GetItemInfoInstant(link)) ~= Enum.ItemClass.Weapon then
        return nil
    end
    local enchant = link:match("^item:%d+:(%d*)")
    return enchant == "" or enchant == "0"
end

-- Piezas sin encantamiento. nil si todavía no se pudo leer el equipo.
function ns.Missing(unit)
    local list, read = {}, 0
    for _, slot in ipairs(SLOTS) do
        local link = ns.ItemString(ns.plain(GetInventoryItemLink(unit, slot)))
        if link then
            read = read + 1
            if ns.NeedsEnchant(slot, link) then
                list[#list + 1] = slot
            end
        end
    end
    return read >= 5 and list or nil
end

ns.enchants = {} -- [Nombre-Servidor] = { miss = {…}, seen = inspeccionado por mí }

local lastSent
local function report()
    if ns.demo or not ns.data or UnitLevel("player") < GetMaxLevelForPlayerExpansion() then
        return
    end
    ns.myMissing = ns.Missing("player")
    if IsInRaid() and ns.myMissing then
        local now = table.concat(ns.myMissing, ",")
        ns.enchants[ns.me] = { miss = ns.myMissing, seen = true }
        if now ~= lastSent then
            lastSent = now
            ns.Send("RAID", "U", { m = ns.myMissing })
        end
    end
    ns.Fire("ENCHANTS")
end

local due
local function soon()
    if not due then
        due = true
        C_Timer.After(2, function()
            due = nil
            report()
        end)
    end
end
ns.On("PLAYER_EQUIPMENT_CHANGED", soon)
ns.On("UNIT_INVENTORY_CHANGED", function(unit)
    if ns.plain(unit) == "player" then
        soon()
    end
end)
-- Aviso al entrar: encantamientos y bolsas. La ventana deja fuera las bolsas si esa noche ya cayó un jefe: las pociones se gastan.
function ns.warnAll()
    ns.warn, ns.warnBags = true, ns.warnBags or "entry"
end
local zoned
ns.On("PLAYER_ENTERING_WORLD", function() -- otra vez al cruzar el portal, una sola vez por noche
    local _, kind = GetInstanceInfo()
    if ns.plain(kind) == "raid" and IsInRaid() and ns.state and not ns.demo and zoned ~= ns.Night() then
        zoned = ns.Night()
        ns.warnAll()
        ns.ReportBags(true)
        soon()
    end
end)

local inRaid
ns.Listen("GROUP", function()
    if IsInRaid() ~= inRaid then
        inRaid, lastSent = IsInRaid(), nil
        if inRaid then
            ns.warnAll()
        end
        wipe(ns.enchants)
        soon()
    end
end)

ns.Handle["U"] = function(sender, data)
    if not ns.group[sender] or type(data.m) ~= "table" then
        return
    end
    local list = {}
    for i = 1, math.min(9, #data.m) do
        if ns.SLOTS[data.m[i]] then
            list[#list + 1] = data.m[i]
        end
    end
    ns.enchants[sender] = { miss = list }
    ns.Fire("NIGHT")
end

ns.Handle["R"] = function(sender, data) -- un officer pide que se avise otra vez; c: también frascos y pociones
    if ns.IsOfficer(sender) then
        ns.warn = true
        ns.warnBags = data.c ~= nil or ns.warnBags
        report()
    end
end

-- Inspección, de a uno y solo con Raid night o Raid check abiertas.
local current
local function finish()
    current = nil
    if not (InspectFrame and InspectFrame:IsShown()) then
        ClearInspectPlayer()
    end
end
ns.On("INSPECT_READY", function(guid)
    if not current or ns.plain(guid) ~= current.guid then
        return
    end
    local one = current
    C_Timer.After(0.4, function()
        if current == one then
            if ns.plain(UnitGUID(one.unit)) == one.guid then
                local miss = ns.Missing(one.unit)
                if miss then
                    ns.SawGear(one.id, one.unit)
                    ns.enchants[one.id] = { miss = miss, seen = true, at = GetTime() }
                    ns.Fire("NIGHT")
                end
            end
            finish()
        end
    end)
end)

C_Timer.NewTicker(1.5, function()
    if current and GetTime() - current.at > 4 then
        finish()
    end
    if current or not ns.NightShown or not ns.NightShown() or not IsInRaid() or InCombatLockdown() or not ns.IsOfficer()
        or InspectFrame and InspectFrame:IsShown() then
        return
    end
    local best, oldest
    for id, one in pairs(ns.group) do
        local known = ns.enchants[id]
        local at = id == ns.gearOf and not ns.gear[id] and -60 or known and known.seen and known.at or 0 -- primero el que se está mirando
        if id ~= ns.me and one.online ~= false and GetTime() - at > 60 and (one.tried or 0) < GetTime() - 15 and (not oldest or at < oldest) and CanInspect(one.unit) then
            best, oldest = id, at
        end
    end
    if best then
        local one = ns.group[best]
        one.tried = GetTime()
        current = { id = best, unit = one.unit, guid = ns.plain(UnitGUID(one.unit)), at = GetTime() }
        NotifyInspect(one.unit)
    end
end)

-- done: comprobados y completos. bad: les falta algo. open: aún sin comprobar.
function ns.EnchantList()
    local done, bad, open = {}, {}, {}
    for id, one in pairs(ns.group) do
        if one.online ~= false and (ns.members[id] or ns.Player(id).team) then
            local known = ns.enchants[id]
            if known and #known.miss > 0 then
                bad[#bad + 1] = { id = id, miss = known.miss }
            elseif known and known.seen then
                done[#done + 1] = id
            else
                open[#open + 1] = id
            end
        end
    end
    table.sort(done)
    table.sort(open)
    table.sort(bad, function(a, b) return a.id < b.id end)
    return done, bad, open
end

-- Premio por llegar preparado: encantado, con frascos y pociones (estado «ready» de Raid check), una vez por noche.
-- Conserva el motivo "ench" y su número de Rules, que antes premiaba solo los encantamientos.
function ns.Prepared()
    local paid, list = {}, {}
    for _, e in ipairs(ns.state.log) do
        if e.k == "ep" and e.r == "ench" and e.d == ns.Night() and not ns.state.undone[ns.EntryId(e)] then
            for _, id in ipairs(e.w) do
                paid[ns.Player(id).id] = true
            end
        end
    end
    for _, row in ipairs((ns.ReadyList())) do
        if row.state == "ready" and (ns.members[row.id] or ns.Player(row.id).team) and not paid[ns.Player(row.id).id] then
            list[#list + 1] = row.id
        end
    end
    return list, paid
end

function ns.RewardPrepared()
    local list = ns.Prepared()
    if #list > 0 and ns.state.rules.ench > 0 then
        ns.Add("ep", { w = list, v = ns.state.rules.ench, r = "ench", d = ns.Night() })
    end
    return #list
end

function ns.RemindEnchants(all)
    if ns.demo then
        ns.DemoWarning(all)
        return
    end
    local _, bad = ns.EnchantList()
    ns.Send("RAID", "R", { b = 1, c = all and 1 or nil }, true)
    for _, one in ipairs(bad) do
        local member = ns.members[one.id]
        if member and not ns.HasAddon(one.id) and one.id ~= ns.me and not C_ChatInfo.InChatMessagingLockdown() then
            local names = {}
            for _, slot in ipairs(one.miss) do
                names[#names + 1] = ns.L(ns.SLOTS[slot])
            end
            C_ChatInfo.SendChatMessage(ns.L("You are missing enchants: %s", table.concat(names, ", ")), "WHISPER", nil, member.raw)
        end
    end
end
