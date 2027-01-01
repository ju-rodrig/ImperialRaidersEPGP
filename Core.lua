-- Imperial Raiders EPGP – Core.lua
-- Eventos, datos guardados, nombres con servidor, fechas y el comando /epgp.
local addonName, ns = ...

ns.version = "0.29.0"

function ns.Print(message)
    print("|cffffd100Imperial Raiders EPGP|r: " .. message)
end

-- Un valor secreto no se puede comparar ni usar en un if. plain() lo convierte en nil.
function ns.plain(value)
    if issecretvalue(value) then
        return nil
    end
    return value
end

local frame = CreateFrame("Frame")
local handlers = {}

function ns.On(event, handler)
    frame:RegisterEvent(event)
    handlers[event] = handlers[event] or {}
    table.insert(handlers[event], handler)
end

frame:SetScript("OnEvent", function(_, event, ...)
    for _, handler in ipairs(handlers[event]) do
        handler(...)
    end
end)

-- Mensajes internos entre módulos: ns.Fire("STATE") avisa a quien se anotó con ns.Listen.
local listeners = {}
function ns.Listen(name, handler)
    listeners[name] = listeners[name] or {}
    table.insert(listeners[name], handler)
end
function ns.Fire(name, ...)
    for _, handler in ipairs(listeners[name] or {}) do
        handler(...)
    end
end

-- Cada jugador se identifica por Nombre-Servidor, sin espacios, guiones ni apóstrofos en el servidor.
local function cleanRealm(realm)
    return (realm:gsub("[%s'%-]", ""))
end

function ns.Id(name, realm)
    name = ns.plain(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    local short, own = name:match("^([^%-]+)%-(.+)$")
    realm = own or ns.plain(realm)
    if not realm or realm == "" then
        realm = GetNormalizedRealmName() or ns.realm
    end
    if not realm then
        return nil
    end
    return (short or name) .. "-" .. cleanRealm(realm)
end

-- Para mostrar: el servidor solo aparece si no es el propio.
function ns.Short(id)
    local name, realm = tostring(id):match("^([^%-]+)%-(.+)$")
    return realm and realm == ns.realm and name or id
end

-- Fechas en la hora del servidor del Guild Master (regla tz, minutos desde UTC).
function ns.Tz()
    return ns.state and ns.state.rules.tz or ns.OwnTz()
end

function ns.OwnTz()
    local now = C_DateAndTime.GetCurrentCalendarTime()
    local utc = date("!*t", GetServerTime())
    local gap = (now.hour * 60 + now.minute) - (utc.hour * 60 + utc.min)
    gap = math.floor(gap / 15 + 0.5) * 15
    if gap > 840 then
        gap = gap - 1440
    elseif gap <= -720 then
        gap = gap + 1440
    end
    return gap
end

function ns.Date(time)
    return date("!*t", time + ns.Tz() * 60)
end

-- La noche de raid cambia de fecha a las 6 de la mañana, no a medianoche.
function ns.Night(time)
    return date("!%Y%m%d", (time or GetServerTime()) + ns.Tz() * 60 - 21600)
end

function ns.Clock(minutes)
    return ("%02d:%02d"):format(math.floor(minutes / 60) % 24, minutes % 60)
end

ns.On("ADDON_LOADED", function(name)
    if name ~= addonName then
        return
    end
    ImperialRaidersEPGPDB = ImperialRaidersEPGPDB or {}
    ns.db = ImperialRaidersEPGPDB
    ns.db.guilds = ns.db.guilds or {}
    ns.db.scale = ns.db.scale or 100
    ns.SetLanguage(ns.db.lang)
    C_ChatInfo.RegisterAddonMessagePrefix(ns.PREFIX)
end)

-- La guild tarda un momento en estar disponible tras entrar.
function ns.FindGuild()
    ns.realm = ns.realm or (GetNormalizedRealmName() and cleanRealm(GetNormalizedRealmName()))
    ns.me = ns.me or ns.Id(UnitName("player"))
    if not ns.me or not IsInGuild() then
        return
    end
    local guild, _, _, realm = GetGuildInfo("player")
    if not guild then
        return
    end
    local key = guild .. "-" .. (realm and cleanRealm(realm) or ns.realm)
    if key ~= ns.guildKey then
        ns.guildKey, ns.guildName = key, guild
        ns.db.guilds[key] = ns.db.guilds[key] or {}
        ns.OpenLedger(ns.db.guilds[key])
        ns.Fire("GUILD")
    end
end

ns.On("PLAYER_ENTERING_WORLD", function()
    ns.FindGuild()
    if IsInGuild() then
        C_GuildInfo.GuildRoster()
    end
end)
ns.On("PLAYER_GUILD_UPDATE", function()
    if not IsInGuild() then
        ns.guildKey, ns.data = nil, nil
        ns.Fire("STATE")
        return
    end
    ns.FindGuild()
end)

SLASH_IMPERIALRAIDERSEPGP1 = "/epgp"
SlashCmdList["IMPERIALRAIDERSEPGP"] = function(message)
    message = strtrim(message or "")
    local word, rest = message:match("^(%S+)%s*(.*)$")
    word = word and word:lower()
    if word == "add" then
        ns.AddLootByHand(rest)
    elseif word == "loot" then
        ns.ShowQuestion(true)
    elseif word == "shop" then
        ns.ShowShop()
    elseif word == "roll" then
        ns.ShowRoll()
    elseif word == "scale" and tonumber(rest) then
        ns.SetScale(tonumber(rest))
    elseif word == "demo" then
        ns.ToggleDemo()
    elseif word == "sync" then
        ns.AskForHistory(true)
    elseif word == "status" then
        ns.PrintStatus()
    else
        ns.ToggleWindow()
    end
end

function ImperialRaidersEPGP_OnAddonCompartmentClick()
    ns.ToggleWindow()
end
