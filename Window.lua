-- Imperial Raiders EPGP – Window.lua
-- Ventana principal: título, idioma y pestañas. Medidas del boceto: 1120 x 800.
local _, ns = ...
local W, L = ns.W, ns.L

local WIDTH, HEIGHT, TOP = 1120, 800, 108
ns.Tabs = {} -- [clave] = { name, officer, build(página), refresh(página) }
local ORDER = { "inv", "check", "loot", "table", "night", "raids", "players", "log", "rules", "how" }
-- Anchos fijos: al abrir por primera vez la letra aún no carga y el juego mide 0.
local WIDTHS = { inv = 83, check = 106, loot = 68, table = 104, night = 106, raids = 103, players = 87, log = 86, rules = 75, how = 124 }
local window, buttons, pages, current

function ns.WindowShown()
    return window and window:IsShown() or false
end
function ns.NightShown()
    return ns.WindowShown() and (current == "night" or current == "check")
end

-- Nunca más grande que la pantalla.
local function fit()
    local most = math.min((UIParent:GetHeight() - 20) / HEIGHT, (UIParent:GetWidth() - 20) / WIDTH)
    window:SetScale(math.min(ns.db.scale / 100, most))
end

function ns.SetScale(percent)
    ns.db.scale = math.max(50, math.min(130, math.floor(percent + 0.5)))
    if window then
        fit()
    end
end

local function allowed(key)
    return not ns.Tabs[key].officer or ns.IsOfficer()
end

local function refresh()
    if not ns.WindowShown() then
        return
    end
    local ready = ns.state and ns.guildKey
    window.empty:SetShown(not ready)
    window.empty:SetText(IsInGuild() and L("Loading guild data...") or L("Join a guild to use Imperial Raiders EPGP."))
    local who = L(ns.IsGM() and "Guild Master" or ns.IsOfficer() and "Officer" or "Raider")
    local last = ready and ns.state.log[#ns.state.log]
    window.who:SetText(last and L("%s. Last change: %s", who, ns.When(last.t)) or L("%s. No data yet", who))
    if ns.demo then
        window.who:SetText("|cffffb37a" .. L("TEST DATA. Nothing is sent or saved") .. "|r")
    end
    local x = 18
    for _, key in ipairs(ORDER) do
        local button, on = buttons[key], ready and allowed(key)
        button:SetShown(on and true or false)
        if on then
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", window, "TOPLEFT", x, -63)
            x = x + button.width + 6
        end
        button.fill:SetVertexColor(W.rgb(key == current and "tabOn" or "tab"))
        button.label:SetTextColor(W.rgb(key == current and "gold" or "soft"))
    end
    if ready and not allowed(current) then
        ns.OpenTab("table")
        return
    end
    for key, page in pairs(pages) do
        page:SetShown(ready and key == current or false)
    end
    if ready then
        ns.Tabs[current].refresh(pages[current])
    end
end

-- Muchos avisos seguidos se dibujan una sola vez.
local due
function ns.Refresh()
    if not due then
        due = true
        C_Timer.After(0.05, function()
            due = nil
            refresh()
        end)
    end
end
for _, name in ipairs({ "STATE", "ROSTER", "GROUP", "LOOT", "ROLL", "NIGHT", "ENCHANTS", "GUILD" }) do
    ns.Listen(name, ns.Refresh)
end

function ns.OpenTab(key)
    current = key
    if not pages[key] then
        pages[key] = W.Panel(window, 2, TOP, WIDTH - 4, HEIGHT - TOP - 2)
        ns.Tabs[key].build(pages[key])
    end
    refresh()
end

local function tabButton(key)
    local button = CreateFrame("Button", nil, window)
    button.label = W.Text(button, 0, 0, WIDTHS[key], 44, "16 medium", "soft", ns.Tabs[key].name, "CENTER")
    button.width = WIDTHS[key]
    button:SetSize(button.width, 44)
    for _, part in ipairs({ { "fill", "tab", "BACKGROUND" }, { "line", "tabline", "BORDER" } }) do
        local texture = button:CreateTexture(nil, part[3])
        texture:SetTexture("Interface\\AddOns\\ImperialRaidersEPGP\\media\\" .. part[2])
        texture:SetTextureSliceMargins(6, 6, 6, 6)
        texture:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
        texture:SetAllPoints(button)
        button[part[1]] = texture
    end
    button.line:SetVertexColor(W.rgb("tabEdge"))
    button:SetScript("OnClick", function() ns.OpenTab(key) end)
    return button
end

local function build()
    window = W.Box(UIParent, 0, 0, WIDTH, HEIGHT, "back", "edge", true)
    window:ClearAllPoints()
    window:SetPoint("CENTER")
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    local bar = W.Panel(window, 2, 2, WIDTH - 4, 47)
    W.Fill(bar, 0, 0, WIDTH - 4, 46, "title")
    W.Fill(bar, 0, 46, WIDTH - 4, 1, "edge", "ARTWORK")
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() window:StartMoving() end)
    bar:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
    bar:EnableMouseWheel(true)
    bar:SetScript("OnMouseWheel", function(_, delta)
        if IsControlKeyDown() then
            ns.SetScale(ns.db.scale + delta * 5)
        end
    end)
    bar:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L("Ctrl + mouse wheel here changes the size."))
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", GameTooltip_Hide)
    W.Text(bar, 16, 0, 300, 46, "20 bold", "gold", "Imperial Raiders EPGP")
    window.who = W.Text(bar, 500, 0, 470, 46, "14", "soft", "", "RIGHT")
    local lang = W.Panel(bar, 984, 0, 70, 46)
    local button = CreateFrame("Button", nil, lang)
    button:SetAllPoints(lang)
    W.Text(button, 0, 0, 70, 46, "15", "gold", ns.lang == "es" and "English" or "Español", "CENTER")
    button:SetScript("OnClick", function()
        ns.db.lang = ns.lang == "es" and "en" or "es"
        ns.SetLanguage(ns.db.lang)
        ns.RebuildWindow()
    end)
    local close = CreateFrame("Button", nil, bar)
    close:SetPoint("TOPLEFT", bar, "TOPLEFT", WIDTH - 50, 0)
    close:SetSize(44, 46)
    W.Text(close, 0, 0, 44, 46, "24", "ff8a7a", "×", "CENTER")
    close:SetScript("OnClick", function() window:Hide() end)
    window.empty = W.Text(window, 60, 300, WIDTH - 120, 60, "18", "soft", "", "CENTER")
    buttons, pages = {}, {}
    for _, key in ipairs(ORDER) do
        buttons[key] = tabButton(key)
    end
    W.Fill(window, 2, TOP - 1, WIDTH - 4, 1, "tabEdge", "ARTWORK")
    window:SetScript("OnShow", function()
        fit()
        if IsInGuild() then
            C_GuildInfo.GuildRoster()
        end
        ns.Refresh()
    end)
    -- Escape la cierra sin tocar la lista compartida del juego. En combate no escucha el teclado, para no tragarse teclas.
    if not InCombatLockdown() then
        window:SetPropagateKeyboardInput(true)
    end
    window:EnableKeyboard(not InCombatLockdown())
    window:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then
            return
        end
        self:SetPropagateKeyboardInput(key ~= "ESCAPE")
        if key == "ESCAPE" then
            self:Hide()
        end
    end)
    window:Hide()
end

ns.On("PLAYER_REGEN_DISABLED", function()
    if window then
        window:SetPropagateKeyboardInput(true)
        window:EnableKeyboard(false)
    end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    if window then
        window:EnableKeyboard(true)
    end
end)

function ns.ShowWindow(tab)
    if not window then
        build()
        ns.OpenTab(tab or allowed("inv") and "inv" or "table")
    elseif tab then
        ns.OpenTab(tab)
    end
    window:Show()
    refresh()
end

function ns.LowerWindow(low) -- al nivel de las ventanas del juego, para que la guía se vea
    if window then
        window:SetFrameStrata(low and "MEDIUM" or "HIGH")
    end
end

function ns.ToggleWindow()
    if ns.WindowShown() then
        window:Hide()
    else
        ns.ShowWindow()
    end
end

function ns.RebuildWindow() -- al cambiar de idioma
    local tab = current
    window:Hide()
    window = nil
    ns.Fire("LANGUAGE")
    build()
    ns.OpenTab(tab)
    window:Show()
    refresh()
end
