-- Juego fingido para las pruebas: varios jugadores conectados a la misma guild y raid.
local G = { now = 1798750000, clock = 1000, timers = {}, clients = {}, guild = {}, raid = {}, lock = false, whispers = {}, bad = {} }
local function no() error("se usó un valor secreto", 2) end
G.secret = { __lt = no, __le = no, __add = no, __sub = no, __concat = no, __index = no, __eq = no }
local function hide(v) if G.hidden and v ~= nil then return setmetatable({}, G.secret) end return v end -- en combate el juego oculta identidades
local anchos = dofile(".tools/anchos.lua")
local FILES = {}
for line in io.lines("ImperialRaidersEPGP.toc") do if line:match("%.lua%s*$") then FILES[#FILES + 1] = line:match("%S+") end end

local function dump(v) -- guarda y recupera tablas como lo hace el juego
    if type(v) == "table" then
        local t = {}
        for k, x in pairs(v) do t[#t + 1] = "[" .. dump(k) .. "]=" .. dump(x) end
        return "{" .. table.concat(t, ",") .. "}"
    elseif type(v) == "string" then return ("%q"):format(v):gsub("\\\n", "\\n") end
    assert(type(v) ~= "function" and type(v) ~= "userdata")
    return tostring(v)
end
local function hex(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end
local function unhex(s) assert(#s % 2 == 0 and not s:find("[^%x]")); return (s:gsub("..", function(c) return string.char(tonumber(c, 16)) end)) end
local function clean(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|A.-|a", "##"):gsub("|T.-|t", "MM")) end
local function width(font, size, text)
    local w = 0
    for c in clean(text):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        local b, x = c:byte(1), c:byte(2)
        local code = b < 128 and b or b < 224 and (b - 192) * 64 + x - 128 or 88
        w = w + (anchos[font][code] or 0.5) * size
    end
    return w * 1.08 -- en las capturas del juego el texto sale así de ancho
end
local function lines(font, size, text, max)
    local n = 0
    for part in (clean(text) .. "\n"):gmatch("(.-)\n") do
        local x = 0; n = n + 1
        for word in part:gmatch("%S+") do
            local w = width(font, size, word)
            if x > 0 and x + w > max then n, x = n + 1, 0 end
            x = x + w + width(font, size, " ")
        end
    end
    return n
end
G.width, G.lines = width, lines

function G.After(delay, f, every) local t = { at = G.clock + delay, f = f, every = every }; G.timers[#G.timers + 1] = t; return t end
function G.Run(seconds)
    local stop = G.clock + seconds
    while true do
        local best, n
        for i, t in ipairs(G.timers) do if t.at <= stop and (not best or t.at < best.at) then best, n = t, i end end
        if not best then break end
        G.now, G.clock = G.now + math.max(0, best.at - G.clock), math.max(G.clock, best.at)
        if best.every then best.at = best.at + best.every else table.remove(G.timers, n) end
        if not best.dead then best.f() end
    end
    G.now, G.clock = G.now + stop - G.clock, stop
end

-- Salto largo: los relojes periódicos no corren en el medio, solo al llegar.
function G.Jump(seconds)
    G.now, G.clock = G.now + seconds, G.clock + seconds
    for _, t in ipairs(G.timers) do t.at = math.max(t.at, G.clock + (t.every and t.every > 1 and t.every or 0)) end
end

local ITEMS = dofile(".tools/objetos.lua")

function G.Client(name, saved)
    local me = G.guild[name]
    local env, objects, M = {}, {}, {}
    local client = { frames = {}, env = env, name = name, objects = objects, rolls = {}, printed = {}, invites = {}, trades = {}, inspected = {}, bags = {}, gear = {} }
    setmetatable(env, { __index = _G })
    env._G = env
    local function object(kind, parent)
        local o = { kind = kind, parent = parent, scripts = {}, shown = true, kids = {} }
        objects[#objects + 1] = o
        if parent then parent.kids[#parent.kids + 1] = o end
        return setmetatable(o, { __index = function(_, k) return M[k] end })
    end
    local function visible(o) while o do if not o.shown then return false end o = o.parent end return true end
    for _, k in ipairs({ "SetTexture", "SetTextureSliceMargins", "SetTextureSliceMode", "SetSpacing", "EnableMouse", "EnableMouseWheel", "SetMovable", "SetClampedToScreen", "RegisterForDrag", "SetToplevel",
        "SetAutoFocus", "SetMultiLine", "SetMaxLetters", "SetFontObject", "SetScrollChild", "HighlightText", "SetFrameLevel", "RegisterForClicks", "StartMoving", "StopMovingOrSizing", "EnableKeyboard", "SetPropagateKeyboardInput",
        "SetNumeric", "Raise", "ClearAllPoints", "SetDesaturated", "SetAtlas", "SetTexCoord" }) do M[k] = function() end end
    M.SetTexture = function(o, t) o.file = type(t) == "string" and t:match("[^\\]+$") or nil end
    M.SetFrameStrata = function(o, s) o.strata = s end
    M.GetFrameStrata = function(o) return o.strata or "HIGH" end
    M.GetFrameLevel = function() return 1 end
    M.SetScript = function(o, e, f) assert(e); o.scripts[e] = f end
    M.HookScript = function(o, e, f) local old = o.scripts[e]; o.scripts[e] = function(...) if old then old(...) end f(...) end end
    M.SetShown = function(o, s) assert(type(s) == "boolean", "SetShown pide sí o no"); if s ~= o.shown then local was = visible(o); o.shown = s; local f = o.scripts[s and "OnShow" or "OnHide"]; if f and (was or visible(o)) then f(o) end end end
    M.Show = function(o) o:SetShown(true) end
    M.Hide = function(o) o:SetShown(false) end
    M.IsShown = function(o) return o.shown end
    M.IsVisible = visible
    M.SetSize = function(o, w, h) assert(w >= 0 and h >= 0); o.w, o.h = w, h end
    M.SetWidth = function(o, w) o.w = w end
    M.SetHeight = function(o, h) o.h = h end
    M.GetWidth = function(o) return o == env.UIParent and 1920 or o.w end
    M.GetHeight = function(o) return o == env.UIParent and 1080 or o.h end
    M.GetTop = function() return 900 end
    M.SetAttribute = function(o, k, v) assert(not G.combat, "atributo en combate"); o.attr = o.attr or {}; o.attr[k] = v end
    M.GetLeft = function(o) local x = 0; while o do x = x + (o.x or 0); o = o.parent end return x end
    M.GetBottom = function() return 10 end
    do -- al ocultar un marco, el juego avisa también a los hijos que se veían
        local hide = M.Hide
        local function seen(o, list) for _, k in ipairs(o.kids) do if k.shown then list[#list + 1] = k; seen(k, list) end end return list end
        M.Hide = function(o) local list = visible(o) and seen(o, {}) or {}; hide(o); for _, k in ipairs(list) do if k.scripts.OnHide then k.scripts.OnHide(k) end end end
    end
    M.IsMouseOver = function(o) return G.over == o end
    M.GetEffectiveScale = function() return 1 end
    M.SetScale = function(o, s) o.scale = s end
    M.SetPoint = function(o, p, rel, relp, x, y) if p == "TOPLEFT" and type(rel) == "table" then o.x, o.y = x or 0, -(y or 0) end end
    M.SetAllPoints = function(o) o.x, o.y, o.all = 0, 0, true end
    M.CreateTexture = function(o, _, layer) local t = object("Texture", o); t.layer = layer; return t end
    M.CreateFontString = function(o) return object("FontString", o) end
    M.SetVertexColor = function(o, r, g, b) o.color = { r, g, b } end
    M.SetColorTexture = M.SetVertexColor
    M.SetTextColor = M.SetVertexColor
    M.SetAlpha = function(o, a) o.alpha = a end
    M.SetFont = function(o, f, s, flags) o.outline = flags == "OUTLINE"; o.font = f:find("SemiBold") and "bold" or f:find("Medium") and "medium" or "regular"; o.size = s end
    M.SetJustifyH = function(o, a) assert(a == "LEFT" or a == "RIGHT" or a == "CENTER"); o.align = a end
    M.SetJustifyV = function(o, a) o.valign = a end
    M.SetWordWrap = function(o, w) o.wrap = w end
    M.SetText = function(o, t) assert(t == nil or type(t) == "string" or type(t) == "number"); o.text = t and tostring(t) or ""; if o.scripts.OnTextChanged then o.scripts.OnTextChanged(o) end end
    M.GetText = function(o) return o.text or "" end
    M.GetStringWidth = function(o) if not o.measured then o.measured = true; return 0 end return width(o.font, o.size, o.text) end
    M.GetStringHeight = function(o) return lines(o.font, o.size, o.text, o.w) * (o.size * 1.2 + 4) end
    M.SetUnit = function(o, u) assert(u); o.unit = u; return not G.noModel end
    M.SetEnabled = function(o, e) o.disabled = not e end
    M.HasFocus = function(o) return o.focus or false end
    M.SetFocus = function(o) o.focus = true end
    M.ClearFocus = function(o) if o.focus then o.focus = false; if o.scripts.OnEditFocusLost then o.scripts.OnEditFocusLost(o) end end end
    M.RegisterEvent = function(o, e) if not o.events then o.events = {}; client.frames[#client.frames + 1] = o end; o.events[e] = true end
    M.GetName = function(o) return o.name end
    M.SetOwner, M.SetMinimumWidth, M.AddLine = function() end, function(o, w) o.w = w + 20 end, function(o, t) o.lines = o.lines or {}; table.insert(o.lines, t) end
    local post = {}
    M.SetHyperlink = function(o, link)
        o.lines = {}
        local item = ITEMS[tonumber(link:match("item:(%d+)"))]
        env[o.name .. "TextLeft1"] = env[o.name .. "TextLeft1"] or object("FontString")
        env[o.name .. "TextLeft1"].text = item[1]
        for _, l in ipairs(item.lines or {}) do table.insert(o.lines, l) end
        for _, f in ipairs(post) do f(o, { hyperlink = link }) end
    end
    env.UIParent = object("Frame"); env.UIParent.w, env.UIParent.h = 1920, 1080
    env.CreateFrame = function(kind, n, parent) local o = object(kind, parent); o.name = n; if n then env[n] = o end return o end
    env.GameTooltip, env.TradeFrame = object("GameTooltip"), object("Frame"); env.TradeFrame.shown = false; env.GameTooltip.name = "GameTooltip"
    env.GameTooltip_Hide = function() end
    function client.fire(e, ...) for i = 1, #client.frames do local o = client.frames[i]; if o.events[e] then o.scripts.OnEvent(o, e, ...) end end end
    -- básicos
    env.print = function(t) client.printed[#client.printed + 1] = t end
    env.issecretvalue = function(v) return getmetatable(v) == G.secret end
    env.strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
    env.strsplit = function(sep, s) local t = {}; for p in (s .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = p end return unpack(t) end
    env.wipe = function(t) for k in pairs(t) do t[k] = nil end end
    env.tContains = function(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
    env.date, env.time = os.date, os.time
    do -- guía de aventuras: dos expansiones, con la raid de la prueba en la nueva. { nombre, id en la guía, número del combate }
        local TIERS = { { [11] = { { "Old Boss", 501, 3001 } } }, { [21] = { { "World Thing", 601, 3100 } }, [22] = { { "Imperator Averzian", 701, 3201 }, { "Vorasius", 702, 3202 }, { "Vaelgor & Ezzorak", 704, 3204 } } } }
        local tier, inst = 1, nil
        local function ids() local t = {}; for id in pairs(TIERS[tier]) do t[#t + 1] = id end; table.sort(t); return t end
        env.EJ_GetCurrentTier = function() return tier end; env.EJ_GetNumTiers = function() return #TIERS end; env.EJ_SelectTier = function(t) tier = t end
        env.EJ_GetInstanceByIndex = function(i, raid) return raid and ids()[i] or nil end; env.EJ_SelectInstance = function(id) inst = id end
        env.EJ_GetEncounterInfoByIndex = function(i) local b = TIERS[tier][inst][i]; if b then return b[1], "", b[2] end end
        env.EJ_GetEncounterInfo = function(id) for _, t in ipairs(TIERS) do for raid, list in pairs(t) do for _, b in ipairs(list) do if b[2] == id then return b[1], "", id, 1, "", raid, b[3], 99 end end end end end
        env.EJ_GetInstanceInfo = function(id) return "Raid " .. id, "", 0, 0, 0, 0, 0, "", id ~= 21, 0 end
        env.AdventureGuideUtil = { IsAvailable = function() return not client.noguide end }
        env.EncounterJournal_LoadUI = function() if not env.EncounterJournal then env.EncounterJournal = env.CreateFrame("Frame", nil, nil); env.EncounterJournal.encounter = { info = { modelTab = { IsEnabled = function() return true end, Click = function() client.guideTab = "model" end } } } end; return true end
        env.EncounterJournal_OpenJournal = function(diff, raid, boss) client.guide, client.guideTab = { diff, raid, boss }, "overview" end
    end
    env.GetTime, env.GetServerTime = function() return G.clock end, function() return math.floor(G.now) end
    env.GetLocale = function() return me.locale or "enUS" end
    env.SlashCmdList, env.StaticPopup_Hide, env.InCombatLockdown = {}, function() end, function() return G.combat or false end
    env.IsControlKeyDown, env.GetCursorInfo = function() return false end, function() end
    local function after(d, f, every) local t = G.After(d, function() if not client.closed then f() end end, every); return t end -- cerrado el juego, sus relojes mueren
    env.C_Timer = { After = function(d, f) after(d, f) end, NewTicker = function(d, f) return after(d, f, d) end, NewTimer = function(d, f) local t = after(d, f); t.Cancel = function(s) s.dead = true end; return t end }
    env.C_DateAndTime = { GetCurrentCalendarTime = function() local d = os.date("!*t", math.floor(G.now) + (me.tz or -180) * 60); return { hour = d.hour, minute = d.min } end,
        GetSecondsUntilWeeklyReset = function() return 604800 - (math.floor(G.now) - 1798556400) % 604800 end }
    -- identidad: el nombre lleva servidor solo si es otro
    local function short(n) local a, r = n:match("^(.-)%-(.+)$"); return r == me.realm and a or n end
    env.GetNormalizedRealmName = function() return me.realm end
    env.IsInGuild, env.IsGuildLeader = function() return true end, function() return me.rank == 0 end
    env.GetGuildInfo = function() return "Imperial Raiders", "x", me.rank, nil end
    local order = {}
    for n in pairs(G.guild) do order[#order + 1] = n end
    table.sort(order)
    env.GetNumGuildMembers = function() return #order end
    env.GetGuildRosterInfo = function(i) local n = order[i]; local g = G.guild[n]; return n, ({ [0] = "Guild Master", "Officer", "Raider" })[g.rank], g.rank, 90, "", "", "", "", g.online ~= false, 0, g.cls, 0, 0, false end
    env.C_GuildInfo = { GuildRoster = function() G.After(0.1, function() client.fire("GUILD_ROSTER_UPDATE") end) end }
    local function inRaid() for _, n in ipairs(G.raid) do if n == name then return true end end return false end
    env.IsInRaid, env.IsInGroup = inRaid, inRaid
    env.GetNumGroupMembers = function() return inRaid() and #G.raid or 0 end
    env.GetRaidRosterInfo = function(i) local n = G.raid[i]; if not n then return end local g = G.guild[n]; return hide(short(n)), i == 1 and 2 or G.assist and G.assist[n] and 1 or 0, G.sub and G.sub[n] or math.floor((i - 1) / 5) + 1, 90, "", g.cls, "", g.online ~= false, false, G.marked and G.marked[n] and "MAINTANK" or "", false, g.role end
    local function who(u) if u == "player" then return name elseif u == "NPC" then return client.partner end return G.raid[tonumber(u:match("raid(%d+)"))] end
    env.UnitName = function(u) local n = who(u); if not n then return end local a, r = n:match("^(.-)%-(.+)$"); return hide(a), r ~= me.realm and hide(r) or nil end
    env.UnitFullName = env.UnitName
    env.UnitClass = function(u) return "", G.guild[who(u)].cls end
    env.UnitIsGroupLeader = function(u) return hide(inRaid() and G.raid[1] == who(u)) end
    env.UnitIsGroupAssistant = function() return G.assist and G.assist[name] or false end
    env.UnitLevel, env.GetMaxLevelForPlayerExpansion = function() return 90 end, function() return 90 end
    env.UnitGUID, env.CanInspect = function(u) return hide("guid:" .. who(u)) end, function(u) return not G.guild[who(u)].far end
    env.GetAverageItemLevel = function() return 290, me.ilvl or 288.44, 288 end
    env.C_PaperDollInfo = { GetInventorySlotInfo = function(n) return 1, 136516, false end, GetInspectItemLevel = function(u) return G.guild[who(u)].ilvl or 288.4 end }
    env.ITEM_QUALITY_COLORS = { [4] = { r = .64, g = .21, b = .93 } }
    env.NotifyInspect = function(u) client.inspected[#client.inspected + 1] = who(u); G.After(0.3, function() client.fire("INSPECT_READY", "guid:" .. who(u)) end) end
    env.ClearInspectPlayer = function() end
    env.GetInventoryItemLink = function(u, slot) local g = G.guild[who(u)]; local e = g.missing and g.missing[slot] and "" or "7000"; if slot == 17 and not g.missing or not ITEMS[9000 + slot] then return end
        return ("|cffa335ee|Hitem:%d:%s::::::::::|h[%s]|h|r"):format(9000 + slot, e, ITEMS[9000 + slot] and ITEMS[9000 + slot][1] or "x") end
    env.IsInInstance, env.GetInstanceInfo = function() return true, "raid" end, function() return "The Voidspire", "raid", G.diff or 15 end
    env.RAID_CLASS_COLORS = { WARRIOR = { r = .78, g = .61, b = .43 }, PRIEST = { r = 1, g = 1, b = 1 }, MAGE = { r = .25, g = .78, b = .92 }, DRUID = { r = 1, g = .49, b = .04 }, ROGUE = { r = 1, g = .96, b = .41 }, PALADIN = { r = .96, g = .55, b = .73 } }
    env.AUCTION_HOUSE_DEFAULT_FILTERS, env.AuctionHouseFrameDisplayMode = { [3] = false, [6] = true }, { Buy = {} }
    env.C_SpecializationInfo = { GetSpecialization = function() return 1 end, GetSpecializationInfo = function() return client.spec or 258, client.specName or "Sombra" end }
    env.C_AuctionHouse = { SendBrowseQuery = function(q) client.query = q end }
    client.open = function(id) -- elegir un objeto en los resultados: el juego pone 1 y pide los precios
        local b = env.AuctionHouseFrame.CommoditiesBuyFrame; b:Hide(); client.opened, client.amount = id, 1; b:Show(); if b.scripts.OnShow then b.scripts.OnShow(b) end; client.fire("COMMODITY_SEARCH_RESULTS_RECEIVED", id); G.Run(0.1); return client.amount
    end
    client.auction = function(on)
        if on then
            local f = env.AuctionHouseFrame or env.CreateFrame("Frame", nil, env.UIParent); env.AuctionHouseFrame = f; f:Show(); f.GetCategoriesList = function() return { SetSelectedCategory = function() end } end
            f.SearchBar = { SetSearchText = function(_, t) client.searchText = t end }; f.SetDisplayMode = function() end
            env.AuctionHouseFrameMixin = { Event = { CommoditiesQuantitySelectionChanged = "cantidad" } }; f.TriggerEvent = function(_, e, n) assert(e == "cantidad"); client.amount = n end
            if not f.CommoditiesBuyFrame then f.CommoditiesBuyFrame = env.CreateFrame("Frame", nil, f); f.CommoditiesBuyFrame:Hide(); f.CommoditiesBuyFrame.GetItemID = function() return client.opened end end; client.fire("AUCTION_HOUSE_SHOW")
        else env.AuctionHouseFrame:Hide(); client.fire("AUCTION_HOUSE_CLOSED") end
    end
    env.C_SpellBook = { IsSpellKnown = function(id) return client.spells and client.spells[id] or false end }
    env.Enum = { WeaponSlot = { MainHand = 1, OffHand = 2 }, SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3, ChannelThrottle = 8, AddOnMessageLockdown = 11 }, CompressionMethod = { Deflate = 0 }, CompressionLevel = { OptimizeForSize = 2 }, TooltipDataType = { Item = 0 },
        TooltipDataLineType = { SellPrice = 11, ItemEnchantmentPermanent = 15 }, ItemConsumableSubclass = { Flasksphials = 3, Potion = 1 }, AuctionHouseFilter = { CurrentExpansionOnly = 3 }, AuctionHouseSortOrder = { Price = 0 }, ItemClass = { ItemEnhancement = 8, Consumable = 0, Weapon = 2, Armor = 4, Miscellaneous = 15 }, ItemQuality = { Epic = 4 }, UITextureSliceMode = { Stretched = 0 } }
    env.C_EncodingUtil = { SerializeCBOR = dump, SerializeJSON = dump, CompressString = function(s) return "z" .. s end, EncodeBase64 = hex, DecodeBase64 = unhex, DecompressString = function(s) assert(s:sub(1, 1) == "z"); return s:sub(2) end,
        DeserializeCBOR = function(s) return assert(loadstring("return " .. s))() end, DeserializeJSON = function(s) return assert(loadstring("return " .. s))() end }
    env.C_ChatInfo = { RegisterAddonMessagePrefix = function() end, InChatMessagingLockdown = function() return G.lock end,
        SendChatMessage = function(t, kind, _, to) assert(#t <= 255 and not G.lock); if kind ~= "WHISPER" then assert(kind == "RAID" or kind == "RAID_WARNING"); client.said = client.said or {}; table.insert(client.said, t); return end G.whispers[#G.whispers + 1] = { from = name, to = to, text = t } end,
        SendAddonMessage = function(prefix, text, channel)
            assert(#text <= 255 and not text:find("[%z\n]"), "mensaje demasiado largo"); assert(not G.lock)
            client.sent = (client.sent or 0) + 1
            for _, c in ipairs(G.clients) do
                local there = channel == "GUILD"
                for _, n in ipairs(G.raid) do there = there or channel == "RAID" and n == c.name end
                if there and c.online ~= false then G.After(0.05, function() if c.online ~= false then c.fire("CHAT_MSG_ADDON", prefix, text, channel, name) end end) end
            end
            return 0
        end }
    env.TooltipDataProcessor = { AddTooltipPostCall = function(_, f) post[#post + 1] = f end }
    -- objetos
    local function item(l) return ITEMS[tonumber(l) or tonumber(tostring(l):match("item:(%d+)"))] end
    env.C_Item = { GetItemInfoInstant = function(l) local i = item(l); return tonumber(l) or tonumber(l:match("item:(%d+)")), "", "", i[2], 1, i[3] or 4, i[4] or 1 end, GetItemInfo = function(l) if client.raw then return end local i = item(l); return i[1], nil, 4, 1, 1, "", "", 1, i[2], 1, 1, i[3], i[4], 1, i.exp end,
        GetItemUpgradeInfo = function(l) local id = tonumber(l:match("item:(%d+)")); local g = G.grade[id]; if g then return { currentLevel = g[3], maxLevel = 6, maxItemLevel = g[2], trackString = g[4] } end; if id == 9016 then return end return { currentLevel = 6, maxLevel = 6, maxItemLevel = 289, trackString = id % 2 == 0 and "Hero" or "Mito" } end,
        GetItemNumSockets = function(l) return ITEMS[tonumber(l:match("item:(%d+)"))].sockets or 0 end, GetItemGemID = function(l, i) local g = ITEMS[tonumber(l:match("item:(%d+)"))].gems; return g and g[i] end,
        GetDetailedItemLevelInfo = function(l) local g = G.grade[tonumber(tostring(l):match("item:(%d+)"))]; return not client.raw and item(l) and (g and g[1] or 289) or nil end, GetItemSpell = function(l) local i = item(l); if i.spell then return "x", i.spell end end, GetItemNameByID = function(id) return ({ [243734] = "Thalassian Phoenix Oil", [241324] = "Flask of the Blood Knights", [271884] = "Concentrated Health" })[id] end, GetWeaponEnchantInfo = function(s) return s == 1 and client.coated ~= false and { { hasEnchant = true, timeLeft = 1000 } } or {} end, IsItemDataCachedByID = function(l) return not client.cold end, RequestLoadItemDataByID = function() client.cold = nil end, GetItemIconByID = function() return 135 end, GetItemQualityByID = function() return 4 end }
    for k, v in pairs({ INVTYPE_HEAD = "Head", INVTYPE_CHEST = "Chest", INVTYPE_TRINKET = "Trinket", INVTYPE_2HWEAPON = "Two-Hand", INVTYPE_WEAPON = "One-Hand", INVTYPE_CLOAK = "Back", INVTYPE_FINGER = "Finger", INVTYPE_SHOULDER = "Shoulder", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet", INVTYPE_SHIELD = "Off Hand", INVTYPE_ROBE = "Chest" }) do env[k] = v end
    env.GetLootRollItemLink = function(id) return G.roll[id] end
    env.GetLootRollItemInfo = function() return 1, "x", 1, 4, true, me.cls ~= "PRIEST", true, false, nil, nil, nil, nil, true end
    env.RollOnLoot = function(id, r) client.rolls[id] = r; if r > 0 then client.fire("CONFIRM_LOOT_ROLL", id, r) end end
    env.ConfirmLootRoll = function(id, r) client.confirmed = r end
    -- bolsas y comercio
    env.LE_EXPANSION_LEVEL_CURRENT = 11
    env.NUM_BAG_SLOTS, env.MAX_TRADE_ITEMS, env.ERR_TRADE_COMPLETE, env.BIND_TRADE_TIME_REMAINING = 4, 7, "Trade complete.", "You may trade this item with players that were also eligible to loot this item for the next %s."
    env.C_Container = { GetContainerNumSlots = function(b) return b == 0 and #client.bags or 0 end, GetContainerItemInfo = function(_, s) local b = client.bags[s]; return b and { hyperlink = b.link, itemID = tonumber(b.link:match("item:(%d+)")), stackCount = b.count or 1, itemName = b.name, isBound = b.bound, isLocked = false } end,
        PickupContainerItem = function(_, s) client.held = s end }
    env.C_TooltipInfo = { GetHyperlink = function(l) local i = ITEMS[tonumber(l:match("item:(%d+)"))]; local t = { { leftText = i[1], leftColor = { r = .64, g = .21, b = .93 } } }
            for _, x in ipairs(i.lines or {}) do local g = x:find("^<"); local a, b = x:gsub("<.->", ""):match("^(.-)%s%s+(.+)$"); t[#t + 1] = { leftText = a or x:gsub("<.->", ""), rightText = b, leftColor = g and { r = .1, g = 1, b = 0 } } end
            if l:match("item:%d+:7000") then t[#t + 1] = { type = 15, leftText = "Enchanted: Algo |A:Professions-ChatIcon-Quality-Tier3:17:17::1|a" } end
            return { dataInstanceID = 1, lines = t } end, GetBagItem = function(_, s) return { lines = { { leftText = client.bags[s].timer and "You may trade this item with players that were also eligible to loot this item for the next 1 hour." or "Soulbound" } } } end }
    env.ClickTradeButton = function(slot) client.trades[slot] = client.held end
    env.InitiateTrade = function(u) client.asked = who(u) end
    env.C_PartyInfo = { InviteUnit = function(n) client.invites[#client.invites + 1] = n end, ConvertToRaid = function() end, PromoteToAssistant = function(u) client.promoted = client.promoted or {}; table.insert(client.promoted, who(u)) end, ConfirmInviteUnit = function() end, ConfirmConvertToRaid = function() client.converted = true end, ConfirmInviteTravelPass = function(n) client.travel = n end }
    env.BNGetNumFriends, env.C_BattleNet = function() return 0 end, {}
    env.GetClassAtlas = function(c) assert(c == c:lower()); return "classicon-" .. c end
    env.GetMicroIconForRole = function(r) assert(r == "TANK" or r == "HEALER" or r == "DAMAGER"); return r end
    env.CreateAtlasMarkup = function() return "▣" end
    env.GetCursorPosition = function() return 0, 0 end
    local function subs() G.sub = G.sub or {}; for i, n in ipairs(G.raid) do G.sub[n] = G.sub[n] or math.floor((i - 1) / 5) + 1 end return G.sub end
    local function moved() G.moves = (G.moves or 0) + 1; G.After(0.3, function() G.All("GROUP_ROSTER_UPDATE") end) end
    env.SetRaidSubgroup = function(i, g) assert(not G.combat and (G.raid[1] == name or G.assist and G.assist[name]), "sin permiso"); local s, c = subs(), 0; for _, n in ipairs(G.raid) do if s[n] == g then c = c + 1 end end assert(c < 5, "grupo lleno"); s[G.raid[i]] = g; moved() end
    env.SwapRaidSubgroup = function(i, j) assert(not G.combat and (G.raid[1] == name or G.assist and G.assist[name]), "sin permiso"); local s, a, b = subs(), G.raid[i], G.raid[j]; s[a], s[b] = s[b], s[a]; moved() end
    env.UIErrorsFrame = { AddMessage = function(_, t) client.printed[#client.printed + 1] = t end }
    env.RANDOM_ROLL_RESULT = me.locale == "esES" and "%s tira los dados y obtiene %d (%d-%d)" or "%s rolls %d (%d-%d)"
    env.RandomRoll = function(a, b) G.Roll(name, table.remove(G.dice, 1), a, b) end
    env.ERR_DECLINE_GROUP_S, env.ERR_ALREADY_IN_GROUP_S = "%s declines your group invitation.", "%s is already in a group."
    local function menu(list) local m = { list = list }
        for _, k in ipairs({ "SetScrollMode", "CreateTitle" }) do m[k] = function() end end
        m.CreateButton = function(_, t, f) assert(t); local s = { text = t, click = f, sub = {} }; list[#list + 1] = s; local x = menu(s.sub); return x end
        m.CreateRadio = function(_, t, on, f) assert(type(on()) == "boolean"); list[#list + 1] = { text = t, click = f, on = on() } end
        return m end
    env.MenuUtil = { CreateContextMenu = function(_, f) client.menu = {}; f(nil, menu(client.menu)) end }
    env.SetItemRef = function(l) client.ref = l end
    -- cargar el addon
    env.ImperialRaidersEPGPDB = saved and assert(loadstring("return " .. saved))()
    local ns = {}
    client.ns = ns
    for _, f in ipairs(FILES) do local chunk = assert(loadfile(f)); setfenv(chunk, env); chunk("ImperialRaidersEPGP", ns) end
    G.clients[#G.clients + 1] = client
    setmetatable(env, { __index = function(_, k) if _G[k] == nil then G.bad[k] = true end return _G[k] end })
    client.fire("ADDON_LOADED", "ImperialRaidersEPGP")
    client.fire("PLAYER_ENTERING_WORLD")
    function client.saved() return dump(env.ImperialRaidersEPGPDB) end
    function client.quit() client.online, client.closed = false, true end
    -- botón visible con ese texto
    function client.click(text, mouse)
        for i = #objects, 1, -1 do local o = objects[i]
            if o.kind == "FontString" and o.text == text and visible(o) then
                local b = o.parent
                while b and not b.scripts.OnClick do b = b.parent end
                if b and not b.disabled then b.scripts.OnClick(b, mouse or "LeftButton"); return true end
            end
        end
        error("no hay botón: " .. text, 2)
    end
    function client.shows(text) for _, o in ipairs(objects) do if o.kind == "FontString" and o.text and o.text:find(text, 1, true) and visible(o) then return true end end return false end
    return client
end
G.dice = {}
G.grade = {} -- [objeto] = { nivel, tope, paso, línea }
function G.Roll(name, n, a, b)
    for _, c in ipairs(G.clients) do if c.online ~= false then
        local short, realm = name:match("^(.-)%-(.+)$")
        local text = c.env.RANDOM_ROLL_RESULT:format(realm == c.name:match("%-(.+)$") and short or name, n, a or 1, b or 100)
        G.After(0.05, function() c.fire("CHAT_MSG_SYSTEM", text) end)
    end end
end
function G.All(e, ...) for _, c in ipairs(G.clients) do if c.online ~= false then c.fire(e, ...) end end end

-- Dibujo de la ventana en HTML y aviso de textos que no caben.
local STRATA = { HIGH = 1, DIALOG = 2 }
function G.Html(client, file, cut)
    local out = { '<meta charset=utf8><style>@font-face{font-family:r;src:url(MEDIA/FiraSansCondensed-Regular.ttf)}@font-face{font-family:m;src:url(MEDIA/FiraSansCondensed-Medium.ttf)}@font-face{font-family:b;src:url(MEDIA/FiraSansCondensed-SemiBold.ttf)}body{margin:0;background:#3a4450}div{position:absolute;box-sizing:border-box}</style>' }
    local function css(c) return c and ("rgb(%d,%d,%d)"):format(c[1] * 255, c[2] * 255, c[3] * 255) or "#fff" end
    local function draw(o, x, y, pw, ph)
        if not o.shown then return end
        local ox, oy, w, h = x + (o.x or 0), y + (o.y or 0), o.all and pw or o.w or 0, o.all and ph or o.h or 0
        local box = ("left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;opacity:%s;"):format(ox, oy, w, h, o.alpha or 1)
        if o.kind == "Texture" then
            local f, r = o.file, nil
            if f and f:find("^i%-") then out[#out + 1] = ('<div style="%sbackground:url(ICONOS/%s.png) center/100%% 100%%"></div>'):format(box, f); return end
            r = f and (f:find("8") and "8px" or f:find("tab") and "6px 6px 0 0" or "4px") or "0"
            if f and f:find("line") then out[#out + 1] = ('<div style="%sborder:%s solid %s;border-radius:%s;%s"></div>'):format(box, f == "line8" and "2px" or "1px", css(o.color), r, f == "tabline" and "border-bottom:0;" or "")
            else out[#out + 1] = ('<div style="%sbackground:%s;border-radius:%s"></div>'):format(box, css(o.color), r) end
        elseif (o.kind == "FontString" or o.kind == "EditBox") and (o.text or "") ~= "" then
            local t = o.text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub("|cff(%x%x%x%x%x%x)", "<span style=color:#%1>"):gsub("|r", "</span>"):gsub("|T[^|]-(i%-%a+):%d+:%d+|t", "<img style='position:static;width:18px;height:18px;vertical-align:-4px' src='ICONOS/%1.png'>"):gsub("|A.-|a", "<b style=color:#e0b040;font-size:18px>&#11039;</b>"):gsub("\n", "<br>")
            local flex = o.wrap and o.valign == "TOP" and "" or "display:flex;align-items:center;justify-content:" .. (o.align == "RIGHT" and "flex-end" or o.align == "CENTER" and "center" or "flex-start") .. ";"
            out[#out + 1] = ('<div style="%s%sfont:%dpx/%.0fpx %s;color:%s;white-space:%s;text-align:%s;overflow:hidden"><span>%s</span></div>'):format(box, flex, o.size, o.size * 1.2 + (o.valign == "TOP" and 4 or 0), (o.font or "r"):sub(1, 1), css(o.color) .. (o.outline and ";text-shadow:0 0 2px #000,0 0 2px #000,0 0 3px #000" or ""), o.wrap and "normal" or "pre", (o.align or "LEFT"):lower(), t)
            if o.kind == "FontString" then
                if not o.wrap and width(o.font, o.size, o.text) > w + 1 or o.wrap and lines(o.font, o.size, o.text, w) * (o.size * 1.2 + (o.valign == "TOP" and 4 or 0)) > h + 5 then cut[#cut + 1] = file .. ": " .. clean(o.text) end
            end
        elseif o.kind == "GameTooltip" then
            local first = client.env[o.name .. "TextLeft1"]
            out[#out + 1] = ('<div style="left:%.1fpx;top:%.1fpx;width:%.1fpx;background:#0a0a14;border:1px solid #888;border-radius:4px;padding:10px;font:14px/20px r;color:#fff"><b style="color:#a335ee;font:16px m">%s</b><br>%s</div>'):format(ox, oy, w, (first and first.text or ""):gsub("|T.-|t", "[icono]"), table.concat(o.lines or {}, "<br>"))
        end
        for _, layer in ipairs({ "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }) do for _, k in ipairs(o.kids) do if k.kind == "Texture" and k.layer == layer then draw(k, ox, oy, w, h) end end end
        for _, k in ipairs(o.kids) do if k.kind == "FontString" then draw(k, ox, oy, w, h) end end
        for _, k in ipairs(o.kids) do if k.kind ~= "FontString" and k.kind ~= "Texture" then draw(k, ox, oy, w, h) end end
    end
    for s = 1, 2 do for _, o in ipairs(client.env.UIParent.kids) do if STRATA[o.strata] == s and o.shown then
        local x, y = 0, 0
        if s == 2 and client.ns.WindowShown() then x, y = (1120 - o.w) / 2, (800 - o.h) / 2 end
        draw(o, x, y)
    end end end
    local f = io.open(file, "w"); f:write((table.concat(out, "\n"):gsub("MEDIA", arg[2] or "media"):gsub("ICONOS", os.getenv("ICONOS") or "media"))); f:close()
end
return G
