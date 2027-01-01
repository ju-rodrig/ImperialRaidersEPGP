-- Imperial Raiders EPGP – Widgets.lua
-- Piezas de la ventana: marcos redondeados, textos, botones, tablas y descripción de objetos.
-- Todo se coloca con x, y desde la esquina superior izquierda de su padre.
local _, ns = ...

local MEDIA = "Interface\\AddOns\\ImperialRaidersEPGP\\media\\"
local FONTS = { regular = MEDIA .. "FiraSansCondensed-Regular.ttf", medium = MEDIA .. "FiraSansCondensed-Medium.ttf", bold = MEDIA .. "FiraSansCondensed-SemiBold.ttf" }
local W = {}
ns.W = W

W.C = { -- colores del boceto
    back = "14110c", edge = "7a6536", title = "2a2317", tab = "1b1710", tabOn = "4a3a17", tabEdge = "6b5a36", gold = "ffd100", text = "f2ead6", soft = "c9b57c",
    line = "4a3f28", row = "2c261a", pick = "3a2f14", card = "1b1710", cardOn = "2d2413", good = "8fdc8f", bad = "ff8a80", dim = "a3977a", gp = "ffb37a", item = "c88cff",
    red = "7d1511", redEdge = "c0392b", dark = "2a251d", darkText = "f2e6c4", remove = "5a1713", green = "2f5a2c", field = "0f0d09",
}

function W.rgb(color)
    color = W.C[color] or color
    return tonumber(color:sub(1, 2), 16) / 255, tonumber(color:sub(3, 4), 16) / 255, tonumber(color:sub(5, 6), 16) / 255
end

local function place(region, parent, x, y, w, h)
    region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    region:SetSize(w, h)
    return region
end

local function slice(frame, file, layer, margin)
    local texture = frame:CreateTexture(nil, layer)
    texture:SetTexture(MEDIA .. file)
    texture:SetTextureSliceMargins(margin, margin, margin, margin)
    texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    texture:SetAllPoints(frame)
    return texture
end

function W.Box(parent, x, y, w, h, fill, edge, big, kind)
    local box = place(CreateFrame(kind or "Frame", nil, parent), parent, x, y, w, h)
    box.fill = slice(box, big and "fill8" or "fill4", "BACKGROUND", big and 10 or 6)
    box.line = slice(box, big and "line8" or "line4", "BORDER", big and 10 or 6)
    function box:Paint(back, line)
        self.fill:SetVertexColor(W.rgb(back))
        self.line:SetVertexColor(W.rgb(line))
    end
    box:Paint(fill, edge)
    return box
end

function W.Panel(parent, x, y, w, h)
    return place(CreateFrame("Frame", nil, parent), parent, x, y, w, h)
end

function W.Fill(parent, x, y, w, h, color, layer)
    local texture = place(parent:CreateTexture(nil, layer or "BACKGROUND"), parent, x, y, w, h)
    texture:SetColorTexture(W.rgb(color))
    return texture
end

-- font: tamaño y peso, por ejemplo "16" o "18 bold".
function W.Text(parent, x, y, w, h, font, color, words, align, top)
    local size, weight = font:match("^(%d+)%s*(%a*)$")
    local label = place(parent:CreateFontString(nil, "OVERLAY"), parent, x, y, w, h)
    label:SetFont(FONTS[weight ~= "" and weight or "regular"], tonumber(size), "")
    label:SetTextColor(W.rgb(color))
    label:SetJustifyH(align or "LEFT")
    label:SetJustifyV(top and "TOP" or "MIDDLE")
    label:SetWordWrap(top and true or false)
    if top then
        label:SetSpacing(4)
    end
    label:SetText(words or "")
    return label
end

local STYLE = { red = { "red", "redEdge", "gold", "bold" }, dark = { "dark", "tabEdge", "darkText", "medium" }, remove = { "remove", "tabEdge", "text", "medium" }, green = { "green", "tabEdge", "text", "medium" } }
function W.Button(parent, x, y, w, h, style, words, click)
    local button = W.Box(parent, x, y, w, h, "dark", "tabEdge", false, "Button")
    button.label = W.Text(button, 6, 0, w - 12, h, "15 " .. STYLE[style][4], STYLE[style][3], words, "CENTER")
    button.glow = W.Fill(button, 1, 1, w - 2, h - 2, "ffffff", "ARTWORK")
    button.glow:SetAlpha(0.08)
    button.glow:Hide()
    function button:Style(name)
        self:Paint(STYLE[name][1], STYLE[name][2])
        self.label:SetTextColor(W.rgb(STYLE[name][3]))
    end
    function button:Say(text)
        self.label:SetText(text)
    end
    function button:Allow(on)
        self:SetEnabled(on and true or false)
        self:SetAlpha(on and 1 or 0.45)
    end
    button:Style(style)
    button:SetScript("OnEnter", function(self)
        self.glow:Show()
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.tip, nil, nil, nil, nil, true)
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", function(self)
        self.glow:Hide()
        GameTooltip:Hide()
    end)
    button:SetScript("OnClick", function(self, mouse) click(self, mouse) end)
    return button
end

function W.Field(parent, x, y, w, h, hint, align)
    local box = W.Box(parent, x, y, w, h, "field", "tabEdge")
    local edit = place(CreateFrame("EditBox", nil, box), box, 8, 0, w - 16, h)
    edit:SetFont(FONTS.regular, 15, "")
    edit:SetTextColor(W.rgb("text"))
    edit:SetAutoFocus(false)
    edit:SetJustifyH(align or "LEFT")
    edit.hint = W.Text(box, 8, 0, w - 16, h, "15", "dim", hint, align)
    edit:SetScript("OnTextChanged", function(self)
        self.hint:SetShown(self:GetText() == "")
        if self.changed then
            self.changed()
        end
    end)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    edit:SetScript("OnEnterPressed", edit.ClearFocus)
    edit.box = box
    return edit
end

-- Barra para listas largas: rueda del mouse o clic en la barra.
local function scroller(frame, x, y, h, visible, draw)
    local bar = W.Panel(frame, x, y, 8, h)
    W.Fill(bar, 2, 0, 4, h, "row")
    local thumb = W.Fill(bar, 1, 0, 6, 20, "tabEdge", "ARTWORK")
    frame.offset, frame.total = 0, 0
    function frame:Scroll(to)
        local most = math.max(0, self.total - visible)
        self.offset = math.max(0, math.min(most, to))
        bar:SetShown(most > 0)
        if most > 0 then
            local size = math.max(20, h * visible / self.total)
            thumb:SetHeight(size)
            thumb:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -(h - size) * self.offset / most)
        end
        draw()
    end
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(self, delta) self:Scroll(self.offset - delta * math.max(1, math.floor(visible / 4))) end)
    bar:EnableMouse(true)
    bar:SetScript("OnMouseDown", function(self)
        local _, y0 = GetCursorPosition()
        local part = (self:GetTop() - y0 / self:GetEffectiveScale()) / h
        frame:Scroll(math.floor((frame.total - visible) * part + 0.5))
    end)
end

-- Tabla. Columnas: { título, ancho (parte de 1), campo, align=, color=, bold=, button= }. Cada dato trae sus campos;
-- sort = campo numérico: pulsar el título ordena de mayor a menor, de menor a mayor, y vuelve al orden original.
-- sub = campo que va en chico debajo del texto.
-- art = campo con el enlace de un objeto o la ruta de un ícono: su ícono va a la izquierda del texto. slide = sin ícono, el texto ocupa ese hueco; over = parte de la columna siguiente que puede usar.
-- icons = n: a la derecha del texto (ancho text), hasta n objetos de campo.."I" = { { id o enlace, número, color }, … }.
-- campo.."C" cambia el color; pick marca la fila; click(dato, botón del mouse) al pulsarla.
function W.Table(parent, x, y, w, rows, rowH, columns, click)
    local frame = W.Panel(parent, x, y, w, 33 + rows * rowH)
    frame.rows = {}
    local at = 0
    for _, column in ipairs(columns) do
        column.x, column.w = math.floor(at * w + 0.5), math.floor(column[2] * w + 0.5)
        at = at + column[2]
        local button = place(CreateFrame(column.sort and "Button" or "Frame", nil, frame), frame, column.x, 0, column.w, 32)
        column.head = W.Text(button, 10, 0, column.w - 20, 32, "14 medium", "soft", ns.L(column[1]), column.align)
        if column.sort then
            button:SetScript("OnEnter", function() column.head:SetTextColor(W.rgb("gold")) end)
            button:SetScript("OnLeave", function() column.head:SetTextColor(W.rgb(frame.by == column and "gold" or "soft")) end)
            button:SetScript("OnClick", function() frame:SortBy(column) end)
        end
    end
    W.Fill(frame, 0, 32, w, 1, "line", "ARTWORK")
    local list = {}
    local function draw()
        for i, row in ipairs(frame.rows) do
            local item = list[i + frame.offset]
            row.item = item
            row:SetShown(item ~= nil)
            if item then
                row.back:SetShown(item.pick and true or false)
                for n, column in ipairs(columns) do
                    local cell, value = row.cells[n], item[column[3]]
                    if column.button then
                        cell:SetShown(value ~= nil)
                        if value then
                            cell:Say(value)
                            cell:Style(item[column[3] .. "S"] or item.style or "dark")
                        end
                    else
                        cell:SetText(value or "")
                        for k, icon in ipairs(row.icons[n] or {}) do
                            local one = (item[column[3] .. "I"] or {})[k] or nil -- false deja el hueco
                            icon.item = one and { link = type(one[1]) == "string" and one[1] or "item:" .. one[1] }
                            icon:SetShown(one ~= nil)
                            if one then
                                icon.image:SetTexture(C_Item.GetItemIconByID(one[1]))
                                icon.count:SetText(tostring(one[2]))
                                icon.count:SetTextColor(W.rgb(one[3] or "ffffff"))
                            end
                        end
                        if column.art then
                            local link = item[column.art]
                            row.arts[n]:SetShown(link ~= nil)
                            local own = link and link:find("^Interface") -- los propios van sin marco ni recorte
                            local cut = own and 0 or 0.07
                            row.arts[n].edge:SetShown(not own)
                            row.arts[n].image:SetTexCoord(cut, 1 - cut, cut, 1 - cut)
                            row.arts[n].image:SetTexture(link and (link:find("^Interface") and link or C_Item.GetItemIconByID(link)) or nil)
                            if column.slide then
                                local left = link and rowH or 0
                                cell:SetPoint("TOPLEFT", row, "TOPLEFT", column.x + 10 + left, 0)
                                local room = not (link and link:find("^item")) and column.over and math.floor(column.over * w) or 0 -- la columna siguiente va vacía sin objeto
                                cell:SetWidth((link and column.w - 20 - left or column.w - 4) + room)
                            end
                        end
                        if column.sub then
                            row.subs[n]:SetText(item[column.sub] or "")
                            row.subs[n]:SetTextColor(W.rgb(item[column.sub .. "C"] or "soft"))
                        end
                        local color = item[column[3] .. "C"]
                        if type(color) == "table" then
                            cell:SetTextColor(color[1], color[2], color[3])
                        else
                            cell:SetTextColor(W.rgb(color or column.color or "text"))
                        end
                    end
                end
            end
        end
    end
    for i = 1, rows do
        local row = place(CreateFrame("Button", nil, frame), frame, 0, 33 + (i - 1) * rowH, w, rowH)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row.back = W.Fill(row, 0, 0, w, rowH - 1, "pick")
        W.Fill(row, 0, rowH - 1, w, 1, "row", "ARTWORK")
        row.cells, row.icons, row.subs, row.arts = {}, {}, {}, {}
        for n, column in ipairs(columns) do
            if column.button then
                row.cells[n] = W.Button(row, column.x + 10, 5, column.w - 20, rowH - 11, "dark", "", function() column.button(row.item) end)
            else
                local left = 0
                if column.art then
                    left = rowH
                    local art = W.Panel(row, column.x + 8, 3, rowH - 7, rowH - 7)
                    art.edge = W.Fill(art, 0, 0, rowH - 7, rowH - 7, "tabEdge")
                    art.image = place(art:CreateTexture(nil, "ARTWORK"), art, 1, 1, rowH - 9, rowH - 9)
                    art.image:SetTexCoord(0.07, 0.93, 0.07, 0.93)
                    row.arts[n] = art
                end
                row.subs[n] = column.sub and W.Text(row, column.x + 10 + left, 25, column.w - 12 - left, 18, "14", "soft") or nil
                row.cells[n] = W.Text(row, column.x + 10 + left, column.sub and 4 or 0, column.icons and column.text or column.w - 20 - left, column.sub and 22 or rowH - 1, column.bold and "16 bold" or "16", column.color or "text", "", column.align)
                row.icons[n] = {}
                for k = 1, column.icons or 0 do
                    local icon = W.Panel(row, column.x + 14 + column.text + (k - 1) * 27, 6, 26, 26)
                    icon:EnableMouse(true)
                    W.Fill(icon, 0, 0, 26, 26, "tabEdge")
                    icon.image = place(icon:CreateTexture(nil, "ARTWORK"), icon, 1, 1, 24, 24)
                    icon.image:SetTexCoord(0.07, 0.93, 0.07, 0.93)
                    icon.count = W.Text(icon, 0, 12, 25, 14, "12 bold", "ffffff", "", "RIGHT")
                    icon.count:SetFont(FONTS.bold, 13, "OUTLINE")
                    W.Hover(icon, function(self) return self.item end)
                    icon:SetScript("OnMouseUp", function()
                        if click and row.item then
                            click(row.item, "LeftButton", row)
                        end
                    end)
                    row.icons[n][k] = icon
                end
            end
        end
        row:SetScript("OnClick", function(self, mouse)
            if click and self.item then
                click(self.item, mouse, self)
            end
        end)
        W.Hover(row, function(self) return self.item end)
        frame.rows[i] = row
    end
    scroller(frame, w + 2, 33, rows * rowH, rows, draw)
    local original = {}
    function frame:Set(data)
        original, list = data, data
        if self.by then
            local key, place0 = self.by.sort, {}
            list = {}
            for i, item in ipairs(data) do
                list[i], place0[item] = item, i
            end
            table.sort(list, function(a, b)
                local x, y = a[key], b[key]
                if x == y then
                    return place0[a] < place0[b]
                elseif not x or not y then
                    return x ~= nil -- sin dato, siempre al final
                elseif self.up then
                    return x < y
                end
                return x > y
            end)
        end
        self.total = #data
        self:Scroll(self.offset)
    end
    function frame:SortBy(column)
        if self.by ~= column then
            self.by, self.up = column, false
        elseif not self.up then
            self.up = true
        else
            self.by, self.up = nil, false
        end
        for _, one in ipairs(columns) do
            one.head:SetText(ns.L(one[1]) .. (self.by == one and (self.up and " ↑" or " ↓") or ""))
            one.head:SetTextColor(W.rgb(self.by == one and "gold" or "soft"))
        end
        self.offset = 0
        self:Set(original)
    end
    return frame
end

-- Lista de tarjetas: título, detalle y una tercera línea opcional.
function W.Cards(parent, x, y, w, rows, cardH, gap, click)
    local frame = W.Panel(parent, x, y, w, rows * (cardH + gap))
    local cards, list = {}, {}
    local function draw()
        for i, card in ipairs(cards) do
            local item = list[i + frame.offset]
            card.item = item
            card:SetShown(item ~= nil)
            if item then
                card:Paint(item.pick and "cardOn" or "card", item.pick and "gold" or "line")
                card.name:SetText(item.name)
                if item.nameC then
                    card.name:SetTextColor(item.nameC[1], item.nameC[2], item.nameC[3])
                else
                    card.name:SetTextColor(W.rgb(item.color or "text"))
                end
                card.info:SetText(item.info or "")
                card.more:SetText(item.more or "")
                card.side:SetText(item.side or "")
                card.name:SetWidth(item.side and w - 76 or w - 24)
            end
        end
    end
    for i = 1, rows do
        local card = W.Box(frame, 0, (i - 1) * (cardH + gap), w, cardH, "card", "line", false, "Button")
        card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local single = cardH < 50
        card.name = W.Text(card, 12, single and 0 or 7, w - 24, single and cardH or 21, "16 medium", "text", "")
        card.info = W.Text(card, 12, 28, w - 24, 19, "14", "soft", "")
        card.more = W.Text(card, 12, 48, w - 24, 19, "14", "good", "")
        card.side = W.Text(card, 90, 0, w - 102, cardH, "14", "soft", "", "RIGHT")
        card:SetScript("OnClick", function(self, mouse) click(self.item, mouse, self) end)
        W.Hover(card, function(self) return self.item end)
        cards[i] = card
    end
    scroller(frame, w + 2, 0, rows * (cardH + gap) - gap, rows, draw)
    function frame:Set(data)
        list = data
        self.total = #data
        self:Scroll(self.offset)
    end
    return frame
end

-- Mes: flechas, días de la semana desde el lunes y 42 casillas de 31 x 30. Mide 218 x 232.
function W.Calendar(parent, x, y, turn, click)
    local frame = W.Panel(parent, x, y, 218, 232)
    frame.back = W.Button(frame, 0, 0, 32, 28, "dark", "<", function() turn(-1) end)
    frame.next = W.Button(frame, 186, 0, 32, 28, "dark", ">", function() turn(1) end)
    frame.title = W.Text(frame, 34, 0, 150, 28, "16 medium", "gold", "", "CENTER")
    frame.heads, frame.cells = {}, {}
    for i = 1, 7 do
        frame.heads[i] = W.Text(frame, (i - 1) * 31, 31, 31, 18, "13", "soft", "", "CENTER")
    end
    for i = 1, 42 do
        local cell = W.Box(frame, (i - 1) % 7 * 31 + 1, 51 + math.floor((i - 1) / 7) * 30 + 1, 29, 28, "card", "line", false, "Button")
        cell.label = W.Text(cell, 0, 0, 29, 28, "15", "text", "", "CENTER")
        cell:SetScript("OnClick", function(self)
            if self.item and self.item.d then
                click(self.item.d)
            end
        end)
        W.Hover(cell, function(self) return self.item end)
        frame.cells[i] = cell
    end
    -- key: AAAAMM. days[AAAAMMDD] = { raid =, tip = }. pick: el día elegido.
    function frame:Set(key, days, pick, today, older, newer)
        local year, month = tonumber(key:sub(1, 4)), tonumber(key:sub(5, 6))
        local first = date("!*t", time({ year = year, month = month, day = 1, hour = 12 })).wday
        local count = date("!*t", time({ year = year, month = month + 1, day = 0, hour = 12 })).day
        local skip = (first + 5) % 7 -- lunes primero
        self.title:SetText(ns.MonthName(key))
        self.back:Allow(older)
        self.next:Allow(newer)
        for i, head in ipairs(self.heads) do
            head:SetText(ns.DayLetter(i % 7 + 1))
        end
        for i, cell in ipairs(self.cells) do
            local n = i - skip
            local d = n >= 1 and n <= count and ("%s%02d"):format(key, n)
            local has = d and days[d]
            cell:SetShown(d and true or false)
            cell.item = has and { d = d, tip = has.tip } or nil
            if d then
                cell.label:SetText(n)
                cell:Paint(d == pick and "red" or has and (has.raid and "tabOn" or "card") or "back", d == pick and "gold" or has and (has.raid and "gold" or "tabEdge") or "back")
                cell.label:SetTextColor(W.rgb(d == today and "gold" or has and "text" or "dim"))
            end
        end
    end
    return frame
end

-- Cuadro propio: el juego solo compara con el equipo puesto en el suyo (GameTooltip), y aquí no hace falta.
local tip = CreateFrame("GameTooltip", "ImperialRaidersEPGPTooltip", UIParent, "GameTooltipTemplate")
tip:Hide()
ns.itemTip = tip

-- Descripción del juego al pasar el mouse por una fila o tarjeta con objeto (campos link y diff).
function W.Hover(frame, get)
    frame:SetScript("OnEnter", function(self)
        local item = get(self)
        if item and item.link then
            ns.hoverDifficulty = item.diff
            tip:SetOwner(self, "ANCHOR_RIGHT")
            tip:SetHyperlink(item.link)
            for i, line in ipairs(item.won and ns.WhyWon(item.won) or {}) do
                if i == 1 then
                    tip:AddLine(" ")
                    tip:AddLine(ns.L("Why %s won it", ns.Short(item.won.p)), 1, 0.82, 0)
                end
                tip:AddLine(line, 1, 1, 1, true)
            end
            tip:Show()
        elseif item and item.tip then
            tip:SetOwner(self, "ANCHOR_TOP")
            tip:SetText(item.tip, nil, nil, nil, nil, true)
            tip:Show()
        end
    end)
    frame:SetScript("OnLeave", function()
        ns.hoverDifficulty = nil
        tip:Hide()
    end)
end

-- Descripción fija dentro de la ventana, con los datos del juego y el ancho que haya. Sin las líneas de otros addons.
local panels = {}
function W.Item(parent, x, y, w)
    local panel = W.Box(parent, x, y, w, 60, "0b0b12", "tabEdge")
    local rows, icon = {}, panel:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -10)
    icon:SetSize(36, 36)
    local name = W.Text(panel, 54, 10, w - 64, 36, "17 medium", "item")
    name:SetWordWrap(true)
    panels[#panels + 1] = panel
    function panel:Item(link, difficulty)
        self.link, self.difficulty = link, difficulty
        self:Draw()
    end
    function panel:Draw()
        self:SetShown(self.link ~= nil)
        if not self.link then
            return
        end
        local data = C_TooltipInfo.GetHyperlink(self.link, nil, nil, true)
        self.instance = data and data.dataInstanceID
        icon:SetTexture(C_Item.GetItemIconByID(self.link))
        local lines, retry = {}, false
        for i, line in ipairs(data and data.lines or {}) do
            local left, right = ns.plain(line.leftText), ns.plain(line.rightText)
            if i == 1 then
                name:SetText(left or "")
                if line.leftColor then
                    name:SetTextColor(line.leftColor.r, line.leftColor.g, line.leftColor.b)
                end
            elseif left and line.type ~= Enum.TooltipDataLineType.SellPrice then
                lines[#lines + 1] = { left, right, line.leftColor, line.rightColor }
            end
        end
        local price = ns.Price(self.link, self.difficulty)
        if price then
            lines[#lines + 1] = { ns.L("EPGP price: %d GP", price), nil, { r = 1, g = 0.82, b = 0 } }
        end
        local top = 52
        for i = 1, math.max(#lines, #rows) do
            local row, line = rows[i], lines[i]
            if not row then
                row = { W.Text(panel, 10, 0, w - 20, 20, "14", "text", "", "LEFT", true), W.Text(panel, 10, 0, w - 20, 20, "14", "text", "", "RIGHT", true) }
                row[1]:SetSpacing(1)
                rows[i] = row
            end
            for n = 1, 2 do
                local text = line and line[n] or ""
                row[n]:SetText(text)
                row[n]:SetShown(text ~= "")
                local color = line and line[n + 2]
                if color then
                    row[n]:SetTextColor(color.r, color.g, color.b)
                else
                    row[n]:SetTextColor(W.rgb("text"))
                end
                row[n]:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -top)
            end
            if line then
                if strtrim(line[1]) == "" then
                    top = top + 8
                else
                    row[1]:SetHeight(0)
                    local high = row[1]:GetStringHeight()
                    retry = retry or high == 0
                    high = math.max(17, math.ceil(high))
                    row[1]:SetHeight(high)
                    top = top + high + 2
                end
            end
        end
        self:SetHeight(top + 8)
        if self.sized then
            self.sized(top + 8)
        end
        if retry then -- la letra aún no carga: medir de nuevo
            C_Timer.After(0.1, function() self:Draw() end)
        end
    end
    panel:Hide()
    return panel
end
ns.On("TOOLTIP_DATA_UPDATE", function(instance) -- el juego terminó de cargar un objeto
    for _, panel in ipairs(panels) do
        if panel.instance and panel.instance == instance and panel:IsVisible() then
            panel:Draw()
        end
    end
end)

-- Menú de nombres con barra de desplazamiento.
function W.Menu(owner, title, entries)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:SetScrollMode(420)
        if title then
            menu:CreateTitle(title)
        end
        for _, one in ipairs(entries) do
            if one.on ~= nil then
                menu:CreateRadio(one.text, function() return one.on end, one.click)
            else
                menu:CreateButton(one.text, one.click)
            end
        end
    end)
end

function W.Name(id)
    local r, g, b = ns.ClassColor(id)
    return ns.Short(id), { r, g, b }
end
