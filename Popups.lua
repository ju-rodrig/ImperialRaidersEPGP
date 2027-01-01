-- Imperial Raiders EPGP – Popups.lua
-- Ventanas sueltas: «¿quieres este objeto?», encantamientos que faltan, texto para la página y confirmación.
local _, ns = ...
local W, L = ns.W, ns.L

local function window(w, h, y, title)
    local frame = W.Box(UIParent, 0, 0, w, h, "back", "edge", true)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, y)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    local bar = W.Panel(frame, 2, 2, w - 4, 42)
    W.Fill(bar, 0, 0, w - 4, 41, "title")
    W.Fill(bar, 0, 41, w - 4, 1, "edge", "ARTWORK")
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() frame:StartMoving() end)
    bar:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    frame.head = bar -- lo que va en la franja del título cuelga de aquí; en frame quedaría tapado
    frame.title = W.Text(bar, 14, 0, w - 80, 41, "18 bold", "gold", title)
    local close = CreateFrame("Button", nil, bar)
    close:SetPoint("TOPLEFT", bar, "TOPLEFT", w - 46, 0)
    close:SetSize(40, 41)
    W.Text(close, 0, 0, 40, 41, "22", "ff8a7a", "×", "CENTER")
    close:SetScript("OnClick", function() frame:Hide() end)
    frame:Hide()
    return frame
end

ns.Popup = window

-- Barra de tiempo bajo el título: se vacía de a poco; naranja en el último tercio y roja en los últimos 10 segundos.
local function timeBar(frame, w)
    local bar = W.Panel(frame, 2, 44, w - 4, 6)
    W.Fill(bar, 0, 0, w - 4, 6, "field")
    bar.fill = W.Fill(bar, 0, 0, w - 4, 6, "ffffff", "ARTWORK")
    function bar:Draw()
        local left = math.max(0, math.min(self.total, self.ends - GetTime()))
        self.fill:SetWidth(math.max(1, (w - 4) * left / self.total))
        self.fill:SetVertexColor(W.rgb(left <= 10 and "e0503c" or left <= self.total / 3 and "gp" or "gold"))
    end
    function bar:Time(ends, total) -- ends en GetTime(); nil la oculta
        self:SetShown(ends ~= nil)
        if ends then
            self.ends, self.total = ends, total
            self:Draw()
        end
    end
    bar:SetScript("OnUpdate", function(self)
        if self.ends then
            self:Draw()
        end
    end)
    bar:Hide()
    return bar
end

-- ¿Quieres este objeto? -------------------------------------------------------------------
local ask, at
local BUTTONS = { "up", "minor", "off", "mog", "pass" }

local function openQuestions(all)
    local list = {}
    for _, item in ipairs(ns.questions) do
        if not ns.Winner(item) and (all or not item.mine) and GetServerTime() - item.t < 4 * 3600 and not (item.till and GetServerTime() > item.till) then
            list[#list + 1] = item
        end
    end
    return list
end

local function countdown()
    local left = ask.now.till and ("%d s"):format(math.max(0, ask.now.till - GetServerTime()))
    ask.count:SetText((ask.many or "") .. (ask.many and left and ", " or "") .. (left or ""))
end

local again = false
local drawQuestion, drawWorn


-- A la izquierda el objeto; a la derecha lo que llevo puesto, las respuestas y la confirmación.
local function buildQuestion()
    ask = window(720, 560, 40, L("Do you want this item?"))
    ask.count = W.Text(ask.head, 490, 0, 174, 41, "15", "text", "", "RIGHT")
    ask.item = W.Item(ask, 20, 62, 340)
    ask.item.sized = function(h)
        ask:SetHeight(math.max(62 + h + 20, 62 + ask.rightH + 16))
    end
    ask.bar = timeBar(ask, 720)
    ask.verdict = W.Box(ask, 378, 62, 322, 48, "green", "tabEdge")
    ask.verdict.head = W.Text(ask.verdict, 12, 4, 298, 23, "17 bold", "text")
    ask.verdict.more = W.Text(ask.verdict, 12, 25, 298, 19, "14", "text")
    W.Text(ask, 378, 116, 322, 22, "15 medium", "soft", L("You are wearing"))
    ask.worn = {}
    for i = 1, 2 do
        local row = W.Panel(ask, 378, 140 + (i - 1) * 40, 322, 36)
        row:EnableMouse(true)
        W.Fill(row, 0, 0, 36, 36, "tabEdge")
        row.image = row:CreateTexture(nil, "ARTWORK")
        row.image:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        row.image:SetSize(34, 34)
        row.image:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.name = W.Text(row, 46, 0, 186, 19, "15", "item")
        row.step = W.Text(row, 46, 18, 186, 18, "13", "soft")
        row.level = W.Text(row, 234, 0, 88, 36, "15 medium", "text", "", "RIGHT")
        W.Hover(row, function(self) return self.link and { link = self.link } end)
        ask.worn[i] = row
    end
    ask.bare = W.Text(ask, 378, 140, 322, 36, "15", "dim")
    ask.low = W.Panel(ask, 378, 184, 322, 330)
    ask.pr = W.Text(ask.low, 0, 0, 322, 24, "15", "soft")
    ask.buttons = {}
    for i, key in ipairs(BUTTONS) do
        local button = W.Button(ask.low, 0, 30 + (i - 1) * 42, 322, 38, "dark", "", function()
            ask.pick = key
            drawQuestion()
        end)
        button.icon = button:CreateTexture(nil, "OVERLAY")
        button.icon:SetPoint("TOPLEFT", button, "TOPLEFT", 12, -7)
        button.icon:SetSize(24, 24)
        button.icon:SetTexture(ns.Icon(key))
        button.label:SetPoint("TOPLEFT", button, "TOPLEFT", 48, 0)
        button.label:SetWidth(264)
        button.label:SetJustifyH("LEFT")
        ask.buttons[key] = button
    end
    ask.confirm = W.Button(ask.low, 0, 246, 322, 44, "green", "", function()
        ns.Answer(ask.now, ask.pick)
        ask.id = nil
        if again then
            at = at + 1
            if at > #openQuestions(true) then
                again = false
            end
        end
        drawQuestion()
    end)
    ask.note = W.Text(ask.low, 0, 294, 322, 40, "14", "soft", "", "LEFT", true)
    ask:SetScript("OnHide", function() again, ask.id = false, nil end)
end

-- El aviso grande: si es mejora, de qué dificultad a cuál, y hasta qué nivel llega cada uno.
local VERDICT = { empty = { "green", "tabEdge", "good" }, up = { "green", "tabEdge", "good" }, later = { "tabOn", "gold", "gold" }, same = { "dark", "tabEdge", "text" }, down = { "red", "redEdge", "text" } }
local function gradeWords(grade)
    local name = grade.rank and L(ns.RANKS[grade.rank])
    return name and grade.step and name .. ", " .. grade.step or grade.step or ""
end
local function drawVerdict(item)
    local kind, new, old, gain = ns.Compare(item.l)
    local look, known = VERDICT[kind or "same"], select(2, ns.Wearing(item.l))
    ask.verdict:Paint(look[1], look[2])
    ask.verdict.head:SetTextColor(W.rgb(look[3]))
    ask.verdict.head:SetText(not kind and L(known and "Loading..." or "Cannot compare") or kind == "empty" and L("Upgrade: that slot is empty") or kind == "up" and L("Upgrade: +%d item levels", gain)
        or kind == "later" and L(gain == 0 and "Better once upgraded" or "Better once upgraded (%d now)", gain) or kind == "same" and L("Same item level") or L("Not an upgrade: %d item levels", gain))
    local more = not kind and (known and "" or L("This item does not say its slot")) or gradeWords(new)
    if old then
        local from, to = old.rank and L(ns.RANKS[old.rank]), new.rank and L(ns.RANKS[new.rank])
        more = from and to and (from == to and L("Both %s", to) or from .. " > " .. to) or to or ""
        if new.max ~= old.max then
            more = more .. (more ~= "" and ". " or "") .. L("Reaches %d, yours %d", new.max, old.max)
        end
    end
    ask.verdict.more:SetText(more)
end

-- Lo puesto en ese lugar, con su nivel y cuánto subiría o bajaría.
function drawWorn(item)
    drawVerdict(item)
    local links, known = ns.Wearing(item.l)
    local new = C_Item.GetDetailedItemLevelInfo(item.l)
    for i, row in ipairs(ask.worn) do
        local link = links[i]
        row:SetShown(link ~= nil)
        row.link = link
        if link then
            local level = C_Item.GetDetailedItemLevelInfo(link)
            local gain = new and level and new - level
            row.image:SetTexture(C_Item.GetItemIconByID(link))
            row.name:SetText((C_Item.GetItemInfo(link)) or "...")
            local grade = ns.Grade(link)
            row.step:SetText(grade and gradeWords(grade) or "")
            row.level:SetText((level or "") .. (gain and gain ~= 0 and ("  |cff%s%+d|r"):format(gain > 0 and "8fdc8f" or "ff8a80", gain) or ""))
        end
    end
    ask.bare:SetShown(#links == 0)
    ask.bare:SetText(L(known and "Nothing in that slot" or "This item does not say its slot"))
    local y = 140 + math.max(1, #links) * 40 + 4
    ask.low:SetPoint("TOPLEFT", ask, "TOPLEFT", 378, -y)
    ask.rightH = y + 334 - 62
end

function drawQuestion()
    local list = openQuestions(again)
    if not list[1] or InCombatLockdown() then
        if ask then
            ask:Hide()
        end
        return
    end
    if not ask then
        buildQuestion()
    end
    local n = again and math.min(at, #list) or 1
    local item = list[n]
    ask.now = item
    ask.many = #list > 1 and L("Item %d of %d", n, #list) or nil
    countdown()
    if item.till and item.till ~= ask.till then -- la hora del servidor solo da segundos enteros: se convierte una vez
        ask.ends = GetTime() + item.till - GetServerTime()
    end
    ask.till = item.till
    ask.bar:Time(item.till and ask.ends or nil, item.s or math.max(1, ns.state.rules.wait))
    if ask.id ~= item.id then
        ask.id, ask.pick = item.id, item.mine
    end
    drawWorn(item)
    ask.item:Item(item.l, item.diff)
    local p = ns.Player(ns.me)
    ask.pr:SetText(L("Your PR: %.2f. If you win: %.2f", ns.PR(p), ns.PR(p, ask.pick and ask.pick ~= "pass" and ns.Cost(item.p, ask.pick) or not ask.pick and item.p or 0)))
    local function words(key)
        local cost = key ~= "pass" and ns.Cost(item.p, key)
        return L(ns.ANSWERS[key]) .. (key == "mog" and ", " .. L("Free") or cost and (", %d GP"):format(cost) or "")
    end
    for key, button in pairs(ask.buttons) do
        button:Say(words(key))
        button:Paint(key == ask.pick and "tabOn" or "dark", key == ask.pick and "gold" or "tabEdge")
        button.icon:SetAlpha(ask.pick and key ~= ask.pick and 0.4 or 1)
    end
    local sent = ask.pick and ask.pick == item.mine
    ask.confirm:Say(not ask.pick and L("Choose an answer") or L(sent and "Sent: %s" or "Confirm: %s", words(ask.pick)))
    ask.confirm:Allow(ask.pick)
    ask.note:SetText(L(ask.pick and not sent and "Not sent yet. Press Confirm to send it." or "You can change your answer with /epgp loot until the time runs out."))
    ask.note:SetTextColor(W.rgb(ask.pick and not sent and "gp" or "soft"))
    ask:Show()
end

-- ¿Cuál quieres primero? --------------------------------------------------------------------
local choose, options
local function drawChoice()
    local rows = {}
    for _, item in ipairs(options or {}) do
        if not ns.Winner(item) then
            local level = ns.ItemLevel(item.l)
            rows[#rows + 1] = { loot = item, link = item.l, diff = item.diff, name = ns.LootName(item), info = L("%s, %d GP", ns.SlotName(item.l), item.p) .. (level and ", " .. L("Ilvl") .. " " .. level or ""), act = L("I want this one"), style = "red" }
        end
    end
    if #rows < 2 then
        options = nil
    end
    if not options or InCombatLockdown() then
        if choose then
            choose:Hide()
        end
        return
    end
    if not choose then
        choose = window(560, 460, 60, L("Which one do you want first?"))
        choose.note = W.Text(choose, 20, 54, 520, 66, "15", "text", "", "LEFT", true)
        choose.table = W.Table(choose, 16, 124, 520, 5, 50, { { "Item", 0.66, "name", sub = "info", color = "item", art = "link" }, { "", 0.34, "act", button = function(row)
            options = nil
            choose:Hide()
            ns.Choose(row.loot)
        end } })
        choose:SetScript("OnHide", function()
            if not InCombatLockdown() then
                options = nil
            end
        end)
    end
    local p, least = ns.Player(ns.me), rows[1].loot.p
    for _, row in ipairs(rows) do
        least = math.min(least, row.loot.p)
    end
    choose.note:SetText(L("You are first in line, or tied for first, for all of these. When you win one, your PR goes from %.2f to about %.2f, and the others go to whoever is first then.", ns.PR(p), ns.PR(p, least)))
    choose.table:Set(rows)
    choose:SetHeight(124 + 33 + math.min(5, #rows) * 50 + 18)
    choose:Show()
end
function ns.ShowWish(items)
    options = items
    drawChoice()
end
ns.Listen("STATE", function()
    if options then
        drawChoice()
    end
end)
ns.On("PLAYER_REGEN_ENABLED", drawChoice)
ns.On("PLAYER_REGEN_DISABLED", function()
    local keep = options
    if choose then
        choose:Hide()
    end
    options = keep -- vuelve al terminar la pelea
end)

function ns.ShowQuestion(all)
    again, at = all, 1
    if all and #openQuestions(true) == 0 then
        again = false
        ns.Print(L("There is nothing to answer now."))
        return
    end
    drawQuestion()
end
C_Timer.NewTicker(0.5, function()
    if ask and ask:IsShown() and ask.now.till then
        if GetServerTime() > ask.now.till then
            drawQuestion() -- se acabó el tiempo: sigue con otro objeto o se cierra
        else
            countdown()
        end
    end
end)
ns.Listen("QUESTION", drawQuestion)
ns.Listen("STATE", function()
    if ask and ask:IsShown() then
        drawQuestion() -- lo entregado desaparece
    end
end)
ns.On("PLAYER_REGEN_ENABLED", drawQuestion)
ns.On("GET_ITEM_INFO_RECEIVED", function() -- llegó un nombre o un nivel que faltaba
    if ask and ask:IsShown() then
        drawWorn(ask.now)
    end
end)
ns.On("PLAYER_REGEN_DISABLED", function()
    if ask then
        ask:Hide()
    end
end)

-- Empate: el objeto, quiénes pueden tirar y lo que sacó cada uno. La ve toda la raid. ---------------
local dice, shut
local function drawRoll(fresh)
    local roll = ns.roll
    if fresh then
        shut = false
    end
    if not roll or shut then
        if dice then
            dice:Hide()
        end
        return
    end
    if not dice then
        dice = window(400, 300, 160, "")
        dice.time = W.Text(dice.head, 270, 0, 84, 41, "16 medium", "gold", "", "RIGHT")
        dice.item = CreateFrame("Frame", nil, dice)
        dice.item:SetPoint("TOPLEFT", dice, "TOPLEFT", 16, -54)
        dice.item:SetSize(368, 44)
        dice.item:EnableMouse(true)
        dice.icon = dice.item:CreateTexture(nil, "ARTWORK")
        dice.icon:SetPoint("TOPLEFT", dice.item, "TOPLEFT", 0, 0)
        dice.icon:SetSize(44, 44)
        dice.name = W.Text(dice.item, 54, 0, 314, 24, "17 medium", "item")
        dice.info = W.Text(dice.item, 54, 23, 314, 21, "14", "soft")
        W.Hover(dice.item, function() return ns.roll and { link = ns.roll.l, diff = ns.roll.diff } end)
        dice.bar = timeBar(dice, 400)
        dice.rows = {}
        dice.low = W.Panel(dice, 0, 0, 400, 62)
        dice.go = W.Button(dice.low, 16, 6, 368, 46, "red", "Roll", ns.RollNow)
        dice.say = W.Text(dice.low, 16, 6, 368, 46, "17 medium", "text", "", "CENTER")
        dice.stop = W.Button(dice.low, 16, 58, 368, 34, "dark", L("Cancel the roll"), ns.StopRoll)
        dice:HookScript("OnHide", function() shut = true end)
    end
    dice.title:SetText(L(roll.n > 1 and "Tie again: roll once more" or "Tie: roll for the item"))
    dice.time:SetText(roll.done and "" or L("%d s", math.max(0, math.ceil(roll.ends - GetTime()))))
    dice.bar:Time(not roll.done and roll.ends or nil, roll.s)
    dice.icon:SetTexture(C_Item.GetItemIconByID(roll.l))
    dice.name:SetText(roll.i or (C_Item.GetItemInfo(roll.l)) or "...")
    local level, price = C_Item.GetDetailedItemLevelInfo(roll.l), ns.Price(roll.l, roll.diff)
    dice.info:SetText((level and level > 1 and ("|cffffd100%d|r"):format(level) or "") .. (price and "  " .. L("EPGP price: %d GP", price) or ""))
    local best = 0
    for _, number in pairs(roll.got) do
        best = math.max(best, number)
    end
    local two = #roll.w > 8
    local wide, tall = two and 180 or 368, two and math.ceil(#roll.w / 2) or #roll.w
    for i = 1, math.max(#roll.w, #dice.rows) do
        local id = roll.w[i]
        if id and not dice.rows[i] then
            dice.rows[i] = { W.Text(dice, 0, 0, 10, 28, "16", "text"), W.Text(dice, 0, 0, 10, 28, "17 bold", "text", "", "RIGHT") }
        end
        local row = dice.rows[i]
        row[1]:SetShown(id ~= nil)
        row[2]:SetShown(id ~= nil)
        if id then
            local x, y = 16 + math.floor((i - 1) / tall) * 188, 108 + (i - 1) % tall * 28
            local name, color = W.Name(id)
            local number = roll.got[id]
            row[1]:SetPoint("TOPLEFT", dice, "TOPLEFT", x, -y)
            row[2]:SetPoint("TOPLEFT", dice, "TOPLEFT", x + wide - 50, -y)
            row[1]:SetWidth(wide - 54)
            row[2]:SetWidth(50)
            row[1]:SetText(name)
            row[1]:SetTextColor(color[1], color[2], color[3])
            row[2]:SetText(number and tostring(number) or "-")
            row[2]:SetTextColor(W.rgb(not number and "dim" or number == best and "gold" or "text"))
        end
    end
    local y = 108 + tall * 28 + 6
    dice.low:SetPoint("TOPLEFT", dice, "TOPLEFT", 0, -y)
    local host = roll.host == ns.me and not roll.done
    dice.stop:SetShown(host)
    dice:SetHeight(y + (host and 104 or 64))
    local me = ns.Player(ns.me).id
    dice.go:SetShown(ns.CanRoll())
    dice.say:SetShown(not ns.CanRoll())
    dice.say:SetText(roll.winner and L("%s wins with %d!", ns.Short(roll.winner), roll.got[roll.winner] or 0) or roll.done and L(roll.why == "none" and "Nobody rolled." or "The roll was stopped.")
        or roll.got[me] and L("Your roll: %d", roll.got[me]) or L("Only the tied players can roll."))
    dice.say:SetTextColor(W.rgb(roll.winner and "gold" or "text"))
    dice:Show()
end
ns.Listen("ROLL", drawRoll)
C_Timer.NewTicker(0.5, function()
    if dice and dice:IsShown() and ns.Rolling() then
        drawRoll() -- cuenta regresiva
    end
end)
function ns.ShowRoll()
    if ns.roll then
        drawRoll(true)
    else
        ns.Print(L("There is no roll now."))
    end
end

-- Encantamientos que faltan ---------------------------------------------------------------
local warn
local function drawWarning()
    local miss = ns.myMissing or {}
    local flasks, potions, healing, oils, counted = 0, 0, 0, 0, nil
    local raid = ns.state and ns.state.raids[ns.Night()]
    if ns.warnBags == "entry" and raid and #raid.bosses > 0 then
        ns.warnBags = false
    end
    if ns.warnBags and ns.state then -- al entrar, o cuando un officer lo recuerda: las pociones se gastan durante la noche
        flasks, potions, healing, oils, counted = ns.MyShortage()
        ns.warnBags = (flasks + potions + healing + oils > 0 or not counted) and ns.warnBags
    end
    local total = #miss + (flasks > 0 and 1 or 0) + (potions > 0 and 1 or 0) + (healing > 0 and 1 or 0) + (oils > 0 and 1 or 0)
    if total == 0 or not ns.warn or not ns.InRaid() or InCombatLockdown() or not ns.state then
        if warn and (total == 0 or not ns.InRaid() or InCombatLockdown()) then
            warn:Hide()
        end
        return
    end
    if not warn then
        warn = window(400, 200, 220, "")
        warn.rows = {}
        for i = 1, 13 do
            warn.rows[i] = { W.Text(warn, 20, 54 + (i - 1) * 30, 150, 30, "16", "soft"), W.Text(warn, 174, 54 + (i - 1) * 30, 206, 30, "16", "item") }
        end
        warn.note = W.Text(warn, 20, 0, 360, 66, "15", "text", "", "LEFT", true)
        warn:HookScript("OnHide", function()
            if not InCombatLockdown() then
                ns.warn, ns.warnBags = false, false -- cerrado a mano: no insistir hasta que un officer lo recuerde
            end
        end)
    end
    warn.title:SetText(flasks + potions + healing + oils > 0 and L("You are not ready for the raid") or #miss == 1 and L("You are missing 1 enchant") or L("You are missing %d enchants", #miss))
    for i, row in ipairs(warn.rows) do
        local slot = miss[i]
        row[1]:SetText(slot and L(ns.SLOTS[slot]) or "")
        local link = slot and GetInventoryItemLink("player", slot)
        row[2]:SetText(link and (C_Item.GetItemInfo(link)) or "")
    end
    local at = #miss
    for _, one in ipairs({ { "Flasks", flasks }, { "Combat potions", potions }, { "Health potions", healing }, { "Weapon oil or stone", oils } }) do
        if one[2] > 0 then
            at = at + 1
            warn.rows[at][1]:SetText(L(one[1]))
            warn.rows[at][2]:SetText(L("%d more needed", one[2]))
        end
    end
    local y = 54 + total * 30 + 10
    warn.note:SetPoint("TOPLEFT", warn, "TOPLEFT", 20, -y)
    warn.note:SetText((ns.state.rules.ench > 0 and L("Have everything ready before the first pull to get the +%d EP reward.", ns.state.rules.ench) .. " " or "") .. L("This closes by itself when nothing is missing."))
    warn:SetHeight(y + 76)
    warn:Show()
end
ns.Listen("ENCHANTS", drawWarning)
ns.Listen("STATE", function()
    if ns.warnBags == "entry" then -- al caer el primer jefe deja de pedir pociones
        drawWarning()
    end
end)
ns.On("PLAYER_REGEN_DISABLED", drawWarning)
ns.On("PLAYER_REGEN_ENABLED", drawWarning)

-- Equipo de un jugador, como en la hoja de personaje -----------------------------------------
-- ranura, nombre en el juego, x, y, lado del texto
local PLACES = { { 1, "HeadSlot", 18, 0, "LEFT" }, { 2, "NeckSlot", 18, 1, "LEFT" }, { 3, "ShoulderSlot", 18, 2, "LEFT" }, { 15, "BackSlot", 18, 3, "LEFT" }, { 5, "ChestSlot", 18, 4, "LEFT" },
    { 4, "ShirtSlot", 18, 5, "LEFT" }, { 19, "TabardSlot", 18, 6, "LEFT" }, { 9, "WristSlot", 18, 7, "LEFT" }, { 10, "HandsSlot", 488, 0, "RIGHT" }, { 6, "WaistSlot", 488, 1, "RIGHT" },
    { 7, "LegsSlot", 488, 2, "RIGHT" }, { 8, "FeetSlot", 488, 3, "RIGHT" }, { 11, "Finger0Slot", 488, 4, "RIGHT" }, { 12, "Finger1Slot", 488, 5, "RIGHT" }, { 13, "Trinket0Slot", 488, 6, "RIGHT" },
    { 14, "Trinket1Slot", 488, 7, "RIGHT" }, { 16, "MainHandSlot", 220, 8, "RIGHT" }, { 17, "SecondaryHandSlot", 286, 8, "LEFT" } }
local TRACKS = {} -- color de la línea de mejora, según su nombre en inglés, español o portugués
for color, names in pairs({ ff8000 = { "Myth", "Mito" }, ff4dff = { "Hero", "Héroe", "Herói" }, ["4a9dff"] = { "Champion", "Campeón", "Campeão" }, ["1eff00"] = { "Veteran", "Veterano" } }) do
    for _, name in ipairs(names) do
        TRACKS[name] = color
    end
end
local SLOT = {}
for _, slot in ipairs(ns.GEAR) do
    SLOT[slot[1]] = slot[2]
end

-- Ícono de calidad del encantamiento, sacado de la línea que escribe el juego.
local function enchantIcon(link)
    local data = C_TooltipInfo.GetHyperlink(link)
    for _, line in ipairs(data and data.lines or {}) do
        if line.type == Enum.TooltipDataLineType.ItemEnchantmentPermanent then
            local icon = (ns.plain(line.leftText) or ""):match("|A:[^|]+|a")
            return icon and icon:gsub("^(|A:[^:]+):%d+:%d+", "%1:20:20") or nil
        end
    end
end

local function slotFrame(parent, place)
    local x, y, left = place[3], 84 + place[4] * 60, place[5] == "LEFT"
    local box = W.Panel(parent, x, y, 54, 54)
    box:EnableMouse(true)
    box.edge = W.Fill(box, 0, 0, 54, 54, "line")
    W.Fill(box, 2, 2, 50, 50, "field", "BORDER")
    box.icon = W.Fill(box, 2, 2, 50, 50, "field", "ARTWORK")
    box.empty = select(2, C_PaperDollInfo.GetInventorySlotInfo(place[2]))
    box.level = W.Text(parent, left and x + 62 or x - 128, y + 5, 120, 22, "17 bold", "text", "", place[5])
    box.enchant = W.Text(parent, left and x + 62 or x - 128, y + 28, 120, 22, "14", "bad", "", place[5])
    box.gems = {}
    for i = 1, 3 do
        local gem = W.Panel(box, 31, 54 - i * 22, 21, 21)
        gem.edge = W.Fill(gem, 0, 0, 21, 21, "gold")
        gem.icon = W.Fill(gem, 2, 2, 17, 17, "field", "ARTWORK")
        box.gems[i] = gem
    end
    W.Hover(box, function(self) return self.item end)
    return box
end

local function picture(texture, file)
    texture:SetVertexColor(1, 1, 1)
    texture:SetTexture(file)
    texture:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- sin el marco que traen los íconos
end

local function fillSlot(box, slot, link)
    box.item = link and { link = link } or { tip = L(SLOT[slot]) }
    picture(box.icon, link and C_Item.GetItemIconByID(link) or box.empty)
    box.icon:SetDesaturated(link == nil)
    local quality = link and C_Item.GetItemQualityByID(link)
    local color = quality and ITEM_QUALITY_COLORS[quality]
    if color then
        box.edge:SetColorTexture(color.r, color.g, color.b)
    else
        box.edge:SetColorTexture(W.rgb("line"))
    end
    local real = link and slot ~= 4 and slot ~= 19
    local level, up = real and C_Item.GetDetailedItemLevelInfo(link), real and C_Item.GetItemUpgradeInfo(link)
    local steps = up and up.maxLevel > 0 and ("(%d/%d)"):format(up.currentLevel, up.maxLevel)
    box.level:SetText(not level and "" or not steps and tostring(level) or box.right and steps .. " " .. level or level .. " " .. steps)
    box.level:SetTextColor(W.rgb(up and TRACKS[up.trackString] or "text"))
    local need = nil
    if real then
        need = ns.NeedsEnchant(slot, link)
    end
    box.enchant:SetText(need and L("Not enchanted") or need == false and (enchantIcon(link) or L("Enchanted")) or "")
    box.enchant:SetTextColor(W.rgb(need and "bad" or "good"))
    local sockets, used = real and C_Item.GetItemNumSockets(link) or 0, 0
    for i, gem in ipairs(box.gems) do
        local id = real and C_Item.GetItemGemID(link, i)
        used = used + (id and 1 or 0)
        gem:SetShown(id ~= nil and id ~= false or i <= sockets and i > used)
        gem.edge:SetColorTexture(W.rgb(id and "gold" or "bad")) -- rojo: ranura sin gema
        if id then
            picture(gem.icon, C_Item.GetItemIconByID(id))
        else
            gem.icon:SetColorTexture(W.rgb("field"))
        end
    end
end

local worn
local function drawModel(id)
    if worn.modelOf == id or InCombatLockdown() then -- en combate el juego no deja saber quién es
        return
    end
    local unit = ns.demo and "player" or ns.group[id].unit
    local seen = unit and worn.model:SetUnit(unit) or false
    worn.modelOf = seen and id or nil
    worn.model:SetShown(seen)
    worn.class:SetShown(not seen)
    local class = ns.ClassOf(id)
    if class then
        worn.class:SetAtlas("classicon-" .. class:lower())
    end
end

local function drawGear()
    local id = ns.gearOf
    if not worn or not worn:IsShown() or not id then
        return
    elseif not ns.group[id] or not ns.state then
        worn:Hide()
        return
    end
    local gear, level, missing = ns.gear[id], ns.ilvl[id], 0
    worn.title:SetText(ns.Short(id))
    worn.title:SetTextColor(ns.ClassColor(id))
    for i, place in ipairs(PLACES) do
        local link = gear and gear[place[1]]
        fillSlot(worn.slots[i], place[1], link)
        if link and ns.NeedsEnchant(place[1], link) then
            missing = missing + 1
        end
    end
    worn.info:SetText((level and L("Equipped item level: %.1f", level) or "") .. (missing > 0 and "  |cffff8a80" .. L("Missing enchants: %d", missing) .. "|r" or ""))
    worn.wait:SetText(gear and "" or L(ns.HasAddon(id) and "Asking their addon..." or "Their addon is not active. Get closer to them, out of combat, to see their gear."))
    drawModel(id)
end

function ns.ShowGear(id)
    if not worn then
        worn = window(560, 634, 0, "")
        worn.info = W.Text(worn, 20, 48, 520, 26, "16", "soft", "", "CENTER")
        worn.model = CreateFrame("PlayerModel", nil, worn)
        worn.model:SetPoint("TOPLEFT", worn, "TOPLEFT", 160, -84)
        worn.model:SetSize(240, 470)
        worn.class = worn:CreateTexture(nil, "ARTWORK")
        worn.class:SetPoint("TOPLEFT", worn, "TOPLEFT", 232, -240)
        worn.class:SetSize(96, 96)
        worn.class:SetAlpha(0.5)
        worn.slots = {}
        for i, place in ipairs(PLACES) do
            worn.slots[i] = slotFrame(worn, place)
            worn.slots[i].right = place[5] == "RIGHT"
        end
        worn.wait = W.Text(worn, 190, 350, 180, 120, "15", "soft", "", "CENTER", true)
        worn:SetScript("OnHide", function(self)
            ns.gearOf, self.modelOf = nil, nil
        end)
    end
    ns.gearOf = id
    ns.AskGear(id)
    worn:Show()
    drawGear()
end
ns.Listen("NIGHT", drawGear)
ns.Listen("ROSTER", drawGear)
ns.Listen("GROUP", drawGear)
local naming
ns.On("GET_ITEM_INFO_RECEIVED", function() -- llegan los nombres que faltaban
    if ns.gearOf and not naming then
        naming = true
        C_Timer.After(0.2, function()
            naming = nil
            drawGear()
        end)
    end
end)

-- Texto para la página --------------------------------------------------------------------
local text
function ns.ShowText(load)
    if not ns.IsOfficer() then
        return
    end
    if not text then
        text = window(560, 330, 60, "")
        text.info = W.Text(text, 20, 54, 520, 44, "15", "text", "", "LEFT", true)
        local box = W.Box(text, 20, 104, 520, 150, "field", "tabEdge")
        local scroll = CreateFrame("ScrollFrame", nil, box)
        scroll:SetPoint("TOPLEFT", 8, -8)
        scroll:SetSize(504, 134)
        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true)
        edit:SetMaxLetters(0)
        edit:SetFontObject(ChatFontNormal)
        edit:SetWidth(504)
        edit:SetAutoFocus(false)
        edit:SetScript("OnEscapePressed", function() text:Hide() end)
        scroll:SetScrollChild(edit)
        text.edit = edit
        text.ok = W.Button(text, 390, 270, 150, 42, "red", L("Load"), function()
            local new = ns.ImportText(text.edit:GetText())
            ns.Print(new and L("%d new changes loaded.", new) or L("That text is not valid."))
            if new then
                text:Hide()
            end
        end)
    end
    text.title:SetText(L(load and "Load from website" or "Copy for website"))
    text.info:SetText(L(load and "Paste the text from the website here, then click Load." or "Press Ctrl+C to copy this text, then paste it on the website."))
    text.ok:SetShown(load)
    text.edit:SetText(load and "" or ns.ExportText())
    text:Show()
    text.edit:SetFocus()
    if not load then
        text.edit:HighlightText()
    end
end

-- Confirmación ----------------------------------------------------------------------------
local confirm
function ns.Ask(question, yes)
    if not confirm then
        confirm = window(460, 200, 100, "Imperial Raiders EPGP")
        confirm.words = W.Text(confirm, 20, 56, 420, 70, "16", "text", "", "LEFT", true)
        W.Button(confirm, 20, 140, 206, 42, "dark", L("Cancel"), function() confirm:Hide() end)
        confirm.yes = W.Button(confirm, 234, 140, 206, 42, "red", L("Confirm"), function()
            confirm:Hide()
            confirm.run()
        end)
    end
    confirm.words:SetText(question)
    confirm.run = yes
    confirm:Show()
end

-- Motivo obligatorio. El registro admite 120 bytes, y una letra con tilde ocupa dos.
local reason
function ns.AskReason(words, yes)
    if not reason then
        reason = window(460, 244, 100, L("Reason"))
        reason.words = W.Text(reason, 20, 54, 420, 70, "16", "text", "", "LEFT", true)
        reason.edit = W.Field(reason, 20, 134, 420, 40, L("Write the reason"))
        reason.edit:SetMaxLetters(60)
        W.Button(reason, 20, 186, 206, 42, "dark", L("Cancel"), function() reason:Hide() end)
        reason.yes = W.Button(reason, 234, 186, 206, 42, "red", L("Confirm"), function()
            reason:Hide()
            reason.run(strtrim((reason.edit:GetText():gsub("[|\n]", ""))))
        end)
        reason.edit.changed = function()
            reason.yes:Allow(#strtrim((reason.edit:GetText():gsub("[|\n]", ""))) >= 3)
        end
    end
    reason.words:SetText(words)
    reason.run = yes
    reason.edit:SetText("")
    reason.yes:Allow(false)
    reason:Show()
    reason.edit:SetFocus()
end

ns.Listen("LANGUAGE", function() -- se vuelven a crear en el idioma nuevo
    for _, frame in pairs({ ask or false, warn or false, text or false, confirm or false, worn or false, dice or false, reason or false }) do
        if frame then
            frame:Hide()
        end
    end
    ask, warn, text, confirm, worn, dice, reason = nil, nil, nil, nil, nil, nil, nil
end)
