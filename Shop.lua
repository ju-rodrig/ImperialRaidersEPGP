-- Imperial Raiders EPGP – Shop.lua
-- Un botón en la casa de subastas abre la lista de lo que se lleva a la raid: cuánto tienes, el mínimo, lo que falta y, si está Picks.lua, con marco dorado lo recomendado para tu especialización. Un clic lo busca; comprar lo hace siempre el jugador.
local _, ns = ...
local W, L = ns.W, ns.L
ns.PICKS = ns.PICKS or {} -- la versión pública no trae Picks.lua

-- Un objeto por tipo: la búsqueda va por nombre y trae todas sus calidades.
local GOODS = {
    { "Flasks", "flask", { 241326, 241322, 241324, 241320 } },
    { "Combat potions", "pot", { 241308, 241288, 271887, 241292, 241296, 271890 } },
    { "Health potions", "heal", { 271884, 241304 } },
    { "Weapon oil or stone", "oil", { 243734, 243736, 243738, 237371, 237369 } },
}
local AMMO = { 257750, 257752 } -- solo cazadores
-- Encantamientos: palabra, subclases de «Mejora de objeto» en la casa de subastas, ranuras, y su nombre en Picks.lua.
local PARTS = { { "Head", { 0 }, { 1 }, "head" }, { "Shoulders", { 2 }, { 3 }, "shoulder" }, { "Chest", { 4 }, { 5 }, "chest" }, { "Legs", { 8 }, { 7 }, "legs" }, { "Feet", { 9 }, { 8 }, "feet" }, { "Ring", { 10 }, { 11, 12 }, "ring" }, { "Weapon", { 11, 12 }, { 16, 17 }, "weapon" } }

-- Lo recomendado para mi especialización, y cómo se llama.
local function picks()
    local current = C_SpecializationInfo.GetSpecialization()
    if current then
        local id, name = C_SpecializationInfo.GetSpecializationInfo(current)
        return ns.PICKS[id or 0] or {}, ns.PICKS[id or 0] and name
    end
    return {}
end

local bought = {} -- [nombre] = unidades compradas que siguen en el correo

local function search(words, parts)
    if not AuctionHouseFrame or not AuctionHouseFrame:IsShown() then
        ns.Print(L("Open the auction house to search for it."))
        return
    end
    local filters, classes = { Enum.AuctionHouseFilter.CurrentExpansionOnly }, nil
    for filter, on in pairs(AUCTION_HOUSE_DEFAULT_FILTERS) do
        if on then
            filters[#filters + 1] = filter
        end
    end
    for _, part in ipairs(parts or {}) do
        classes = classes or {}
        classes[#classes + 1] = { classID = Enum.ItemClass.ItemEnhancement, subClassID = part }
    end
    AuctionHouseFrame:GetCategoriesList():SetSelectedCategory(nil)
    AuctionHouseFrame.SearchBar:SetSearchText(words)
    AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
    C_AuctionHouse.SendBrowseQuery({ searchString = words, filters = filters, itemClassFilters = classes,
        sorts = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } } })
end

-- Cuántos llevo de cada objeto: todas sus calidades juntas, más lo comprado que sigue en el correo.
local function counter()
    local bags = ns.demo and { [271884] = 12 } or {}
    for bag = 0, ns.demo and -1 or NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id, n = info and ns.plain(info.itemID), info and ns.plain(info.stackCount)
            if id and n then
                local key = ns.KindOf(id) or ns.plain(info.itemName) or id -- aceites y encantamientos: sus calidades se llaman igual
                bags[key] = (bags[key] or 0) + n
            end
        end
    end
    return function(id)
        local name = C_Item.GetItemNameByID(id) or ""
        return (bags[id] or 0) + (bags[name] or 0) + (bought[name] or 0)
    end
end

-- Todo lo que se lleva a la raid: { palabra, cuántos tengo con lo del correo, mínimo, objetos con lo recomendado primero, no lo necesito, { [objeto] = recomendado } }, las partes sin encantar y cuántas cosas faltan.
function ns.ShoppingList()
    local rules, bags, list, missing = ns.state.rules, ns.demo and { f = 0, p = 0, h = { 1, 12 }, w = 0 } or (ns.CountBags()), {}, 0 -- en la demo, un ejemplo
    local have, least = { bags.f, bags.p, bags.h and bags.h[2] or 0, bags.w }, { rules.flask, rules.pot, rules.heal, rules.oil }
    local best = picks()
    for i, good in ipairs(GOODS) do
        local items, chosen = {}, {}
        for _, id in ipairs(best[good[2]] or {}) do
            items[#items + 1] = id
            chosen[id] = true
        end
        for _, id in ipairs(good[3]) do
            if not chosen[id] then
                items[#items + 1] = id
            end
        end
        if i == 4 and select(2, UnitClass("player")) == "HUNTER" then
            for _, id in ipairs(AMMO) do
                if not chosen[id] then
                    items[#items + 1] = id
                end
            end
        end
        for _, id in ipairs(items) do
            have[i] = have[i] + (bought[C_Item.GetItemNameByID(id) or ""] or 0)
        end
        list[i] = { good[1], have[i], least[i], items, i == 4 and bags.x, chosen }
        if have[i] < least[i] and not list[i][5] then
            missing = missing + 1
        end
    end
    local bare = {}
    for _, slot in ipairs(ns.demo and { 1, 11, 16 } or ns.Missing("player") or {}) do
        bare[slot] = true
        missing = missing + 1
    end
    return list, bare, missing
end

-- Cuántas unidades de este objeto me faltan. 0 si ya tengo el mínimo o no es de la lista.
local function lacking(id)
    local list, bare = ns.ShoppingList()
    local kind, name = ns.KindOf(id), C_Item.GetItemNameByID(id)
    for _, one in ipairs(list) do
        for _, item in ipairs(one[4]) do
            if item == id or item == kind or name and name == C_Item.GetItemNameByID(item) then
                return one[5] and 0 or math.max(0, one[3] - one[2])
            end
        end
    end
    local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
    for _, part in ipairs(class == Enum.ItemClass.ItemEnhancement and PARTS or {}) do
        if tContains(part[2], sub) then
            local n = 0
            for _, slot in ipairs(part[3]) do
                n = n + (bare[slot] and 1 or 0)
            end
            return math.max(0, n - counter()(id))
        end
    end
    return 0
end

local frame, opener
local function icon(i)
    local button = frame.icons[i]
    if not button then
        button = CreateFrame("Button", nil, frame)
        button:SetSize(38, 38)
        button.gold = W.Fill(button, -2, -2, 42, 42, "gold", "BACKGROUND")
        button.art = button:CreateTexture(nil, "ARTWORK")
        button.art:SetAllPoints()
        button.art:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        W.Fill(button, 0, 22, 38, 16, "000000", "OVERLAY"):SetAlpha(0.6)
        button.have = W.Text(button, 0, 21, 36, 17, "15 bold", "text", "", "RIGHT")
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(self.id)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        button:SetScript("OnClick", function(self)
            local name = C_Item.GetItemNameByID(self.id)
            if name then
                search(name)
            else
                C_Item.RequestLoadItemDataByID(self.id) -- aún sin cargar: el siguiente clic ya lo busca
            end
        end)
        frame.icons[i] = button
    end
    return button
end

local function put(n, id, x, y, have, gold)
    local button = icon(n)
    button.id = id
    button.art:SetTexture(C_Item.GetItemIconByID(id))
    button:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
    button.have:SetText(have)
    button.have:SetTextColor(W.rgb(have > 0 and "good" or "soft"))
    button.gold:SetShown(gold)
    button:Show()
end

local function count() -- en el botón, cuántas cosas faltan
    if opener and opener:IsVisible() and ns.state then
        local _, _, n = ns.ShoppingList()
        opener:Say(n > 0 and L("Raid list: %d missing", n) or L("Raid list: ready"))
        opener:Style(n > 0 and "red" or "dark")
    end
end

local function draw()
    count()
    if not frame or not frame:IsShown() or not ns.state then
        return
    end
    local list, bare, missing = ns.ShoppingList()
    local best, spec = picks()
    local own, n = counter(), 0
    for i, one in ipairs(list) do
        local label = frame.counts[i]
        label:SetText(one[5] and L("Own") or ("%d / %d"):format(one[2], one[3]))
        label:SetTextColor(W.rgb((one[5] or one[2] >= one[3]) and "good" or "bad"))
        for k, id in ipairs(one[4]) do
            n = n + 1
            put(n, id, 18 + (k - 1) * 46, 80 + (i - 1) * 74, own(id), one[6][id] and not one[5] or false)
        end
    end
    local runes = select(2, UnitClass("player")) == "DEATHKNIGHT" -- graban su arma ellos mismos
    for i, part in ipairs(PARTS) do
        local lacks = bare[part[3][1]] or bare[part[3][2] or 0]
        frame.parts[i]:Style(lacks and "red" or "dark")
        frame.parts[i]:Allow(not (runes and part[4] == "weapon"))
        for k, id in ipairs(best[part[4]] or {}) do
            n = n + 1
            put(n, id, 110 + (i - 1) % 2 * 184 + (k - 1) * 44, 376 + math.floor((i - 1) / 2) * 46, own(id), true)
        end
    end
    for i = n + 1, #frame.icons do
        frame.icons[i]:Hide()
    end
    frame.guide:SetText(spec and L(ns.PICKS_TEXT, spec, ns.PICKS_PATCH) or "")
    frame.note:SetText(ns.demo and L("Example, not your real list. Searching works, and buying spends real gold.") or (missing == 0 and L("You have everything for the raid.") .. " " or "") .. L("The number is how many you have. Click to search. Open an item and the amount you are missing is filled in."))
end

function ns.ShowShop()
    if not ns.state then
        return
    end
    if not frame then
        frame = ns.Popup(392, 680, 0, L("For the raid"))
        frame.counts, frame.icons, frame.parts = {}, {}, {}
        for i, good in ipairs(GOODS) do
            W.Text(frame, 18, 52 + (i - 1) * 74, 230, 24, "16 medium", "text", L(good[1]))
            frame.counts[i] = W.Text(frame, 256, 52 + (i - 1) * 74, 118, 24, "16", "good", "", "RIGHT")
            for _, id in ipairs(good[3]) do
                C_Item.RequestLoadItemDataByID(id)
            end
        end
        W.Text(frame, 18, 346, 356, 24, "16 medium", "text", L("Enchants"))
        for i, part in ipairs(PARTS) do
            frame.parts[i] = W.Button(frame, 18 + (i - 1) % 2 * 184, 379 + math.floor((i - 1) / 2) * 46, 86, 32, "dark", L(part[1]), function() search("", part[2]) end)
            for _, id in ipairs(picks()[part[4]] or {}) do
                C_Item.RequestLoadItemDataByID(id)
            end
        end
        frame.guide = W.Text(frame, 18, 562, 356, 42, "15", "gold", "", "LEFT", true)
        frame.note = W.Text(frame, 18, 604, 356, 64, "15", "soft", "", "LEFT", true)
        C_Timer.After(1, draw) -- con los nombres ya cargados, se reconocen todas las calidades
    end
    frame:ClearAllPoints()
    if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
        frame:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 10, 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    frame:Show()
    draw()
end

function ns.HideShop()
    if frame then
        frame:Hide()
    end
end
ns.On("AUCTION_HOUSE_SHOW", function()
    C_Timer.After(0.3, function() -- con la ventana del juego ya abierta
        if not ns.state or not AuctionHouseFrame or not AuctionHouseFrame:IsShown() then
            return
        end
        if not opener then
            opener = W.Button(AuctionHouseFrame, 0, 0, 210, 30, "dark", "", function()
                if frame and frame:IsShown() then
                    frame:Hide()
                else
                    ns.ShowShop()
                end
            end)
            opener:ClearAllPoints()
            opener:SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "TOPRIGHT", 0, 4) -- por fuera, para no tapar nada del juego
        end
        count()
    end)
end)
-- Al abrir un objeto con la lista a la vista, la cantidad que falta queda escrita una vez; cambiarla y comprar es del jugador.
local hooked, fresh
ns.On("COMMODITY_SEARCH_RESULTS_RECEIVED", function()
    C_Timer.After(0, function() -- después de que la ventana del juego reciba los precios
        local buy = AuctionHouseFrame and AuctionHouseFrame.CommoditiesBuyFrame
        if not fresh or not buy or not buy:IsShown() or not frame or not frame:IsShown() or not ns.state then
            return
        end
        fresh = false
        local id = buy:GetItemID()
        local n = id and lacking(id) or 0
        if n > 1 then -- el juego ya pone 1
            AuctionHouseFrame:TriggerEvent(AuctionHouseFrameMixin.Event.CommoditiesQuantitySelectionChanged, n)
        end
    end)
end)
ns.On("AUCTION_HOUSE_SHOW", function()
    if not hooked and AuctionHouseFrame and AuctionHouseFrame.CommoditiesBuyFrame then
        hooked = true
        AuctionHouseFrame.CommoditiesBuyFrame:HookScript("OnShow", function() fresh = true end)
    end
end)
ns.On("AUCTION_HOUSE_CLOSED", ns.HideShop)
ns.On("AUCTION_HOUSE_SHOW_COMMODITY_WON_NOTIFICATION", function(name, count)
    name, count = ns.plain(name), ns.plain(count)
    if name and count then
        bought[name] = (bought[name] or 0) + count
        draw()
    end
end)
ns.On("MAIL_CLOSED", function() wipe(bought) end) -- lo recogido ya se ve en las bolsas
ns.On("BAG_UPDATE_DELAYED", draw)
ns.On("PLAYER_EQUIPMENT_CHANGED", draw)
ns.On("PLAYER_SPECIALIZATION_CHANGED", draw)
ns.Listen("LANGUAGE", function()
    if frame then
        frame:Hide()
        frame = nil
    end
end)
