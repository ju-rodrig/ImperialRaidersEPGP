-- Imperial Raiders EPGP – Choice.lua
-- Todos los objetos a la vez: qué toca hacer con cada uno, y qué prefiere quien va primero en varios.
-- Al ganar uno su PR baja y los demás siguen el orden nuevo, así que se entrega antes el que esa persona elija.
local _, ns = ...
local L = ns.L

local wish = {}  -- [jugador] = objeto que quiere primero
local asked = {} -- [jugador] = hora en que se le preguntó
local WAIT = 45  -- después se puede preguntar otra vez

local function own(id)
    return ns.Player(id).id
end

local function find(id)
    for _, item in ipairs(ns.data and ns.data.loot or {}) do
        if item.id == id then
            return item
        end
    end
end

-- Lo que toca cuando ya todos eligieron. claim: los de arriba que lo quieren ahora (o no tienen otro). Quien prefiere otro espera a ese.
-- Un objeto está cerrado si lo pide uno solo y los que se apartaron tienen seguro el suyo; así dos que se cruzan no se esperan para siempre.
local function resolve(rows)
    local of, closed = {}, {}
    for _, row in ipairs(rows) do
        of[row.item] = row
        closed[row] = #row.claim == 1
    end
    local changed = true
    while changed do
        changed = false
        for _, row in ipairs(rows) do
            for _, other in ipairs(closed[row] and row.others or {}) do
                if of[other] and not closed[of[other]] then
                    closed[row], changed = false, true
                end
            end
        end
    end
    local moves = false
    for _, row in ipairs(rows) do
        for _, other in ipairs(row.others) do
            row.other = row.other or not (of[other] and closed[of[other]]) and other or nil
        end
        if #row.claim == 0 then
            row.other = row.others[1]
        end
        row.why = row.other and "after" or #row.claim > 1 and "tie" or "ready"
        moves = moves or not row.other
    end
    for _, row in ipairs(moves and {} or rows) do -- todos se esperan entre sí: se sortea entre quienes lo quieren primero
        if #row.claim > 0 then
            row.other, row.why = nil, #row.claim > 1 and "tie" or "ready"
        end
    end
end

-- Una fila por objeto sin entregar. act: award, roll, ask (preguntar cuál prefiere), bin, o nil si hay que esperar.
-- why: open (sin preguntar), wait, none, tie, many, sent (preguntado), after (espera a other), ready.
-- claim: a quién se entrega o entre quiénes se sortea. pending: { id, items } de quienes van arriba en varios y no han elegido.
function ns.LootPlan()
    local plan, tops = {}, {}
    for i = #ns.data.loot, 1, -1 do
        local item = ns.data.loot[i]
        if not ns.Winner(item) and (item.asked or item.d == ns.Night()) then
            local row = { item = item, list = {}, claim = {}, others = {} }
            plan[#plan + 1] = row
            if not item.asked then
                row.why = "open"
            else
                row.list, row.left = ns.Candidates(item), ns.WaitLeft(item)
                row.why = row.left > 0 and "wait" or not row.list[1] and "none" or "top"
                if row.why == "top" then
                    row.top = ns.Tied(item) or { row.list[1] } -- los empatados también van primero
                    for _, one in ipairs(row.top) do
                        if one.cost > 0 then
                            local id = own(one.id)
                            tops[id] = tops[id] or {}
                            table.insert(tops[id], item)
                        end
                    end
                end
            end
        end
    end
    local decided = {}
    for _, row in ipairs(plan) do
        if row.top then
            row.pending = {}
            local sent = true
            for _, one in ipairs(row.top) do
                local id = own(one.id)
                local many, want = one.cost > 0 and tops[id] or {}, nil
                for _, item in ipairs(many) do
                    want = want or wish[id] == item.id and item or nil
                end
                if #many > 1 and not want then
                    row.pending[#row.pending + 1] = { id = id, items = many }
                    row.many = row.many or many
                    sent = sent and asked[id] and GetTime() - asked[id] < WAIT
                elseif #many > 1 and want ~= row.item then
                    row.others[#row.others + 1] = want
                else
                    row.claim[#row.claim + 1] = one
                end
            end
            if row.pending[1] then
                row.why = sent and "sent" or "many"
            end
            decided[#decided + 1] = row
        end
    end
    local ready = {}
    for _, row in ipairs(decided) do
        if not row.pending[1] then
            ready[#ready + 1] = row
        end
    end
    resolve(ready)
    for _, row in ipairs(plan) do
        row.act = ({ none = "bin", tie = "roll", many = "ask", sent = "ask", ready = "award" })[row.why]
    end
    return plan
end

function ns.PlanFor(item)
    for _, row in ipairs(ns.LootPlan()) do
        if row.item == item then
            return row
        end
    end
end

-- Lo que eligió, si sigue entre los objetos donde va primero.
function ns.Wish(id)
    local item = wish[id] and find(wish[id])
    return item and not ns.Winner(item) and item or nil
end

local function set(id, item)
    wish[id], asked[id] = item.id, nil
    if ns.IsOfficer() then
        ns.Print(L("%s wants %s first.", ns.Short(id), ns.LootName(item)))
    end
    ns.Fire("LOOT")
end

-- El officer lo anota a mano: lo dijo por voz o no tiene el addon.
function ns.SetWish(id, item)
    if ns.IsOfficer() then
        ns.Send("RAID", "W", { p = id, c = item.id }, true)
        set(id, item)
    end
end

function ns.AskWish(id, items)
    if not ns.IsOfficer() then
        return
    end
    local ids = {}
    for i = 1, math.min(10, #items) do
        ids[i] = items[i].id
    end
    asked[id] = GetTime()
    if id == own(ns.me) then
        ns.ShowWish(items)
    elseif ns.demo then
        C_Timer.After(2.5, function()
            if ns.demo then
                set(id, items[math.random(#items)])
            end
        end)
    else
        ns.Send("RAID", "W", { p = id, w = ids }, true)
    end
    ns.Fire("LOOT")
end

-- Mi respuesta.
function ns.Choose(item)
    ns.Send("RAID", "W", { c = item.id }, true)
    set(own(ns.me), item)
end

-- W: { p, w } un officer pregunta; { c } responde el jugador; { p, c } lo anota un officer.
ns.Handle["W"] = function(sender, data)
    local officer = ns.IsOfficer(sender)
    if not ns.group[sender] or data.p ~= nil and (not officer or type(data.p) ~= "string" or #data.p > 60) then
        return
    end
    local id = own(data.p or sender)
    local item = type(data.c) == "string" and find(data.c)
    if item and not ns.Winner(item) then
        set(id, item)
    elseif data.p and type(data.w) == "table" then
        asked[id] = GetTime()
        local items = {}
        for i = 1, math.min(10, #data.w) do
            local one = find(data.w[i])
            if one and not ns.Winner(one) then
                items[#items + 1] = one
            end
        end
        if id == own(ns.me) and #items > 1 then
            ns.ShowWish(items)
        end
        ns.Fire("LOOT")
    end
end
