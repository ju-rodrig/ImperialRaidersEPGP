-- Imperial Raiders EPGP – TabsGuild.lua
-- Pestañas para todos: Standings, Past raids, Players, History, Rules y How it works.
local _, ns = ...
local W, L = ns.W, ns.L

local DIFF = { [14] = "Normal", [15] = "Heroic", [16] = "Mythic" }
local ROLES = { "Tank", "Healer", "DPS" }
local BIN = { de = "Disenchanted", bank = "To the guild bank" }
ns.BIN = BIN

local function answer(e)
    return ns.AnswerWords(e.a)
end

-- Standings ------------------------------------------------------------------------------
local function roleMenu(row, mouse, owner)
    if mouse ~= "RightButton" and not ns.IsOfficer() then
        ns.ShowPlayer(row.id)
        return
    end
    if not ns.IsOfficer() then
        return
    end
    local p = ns.Player(row.id)
    local function set(main, off)
        ns.Add("role", { p = p.id, m = main, o = off ~= main and off or nil })
    end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle(ns.Short(p.id))
        menu:CreateButton(L("Attendance"), function() ns.ShowPlayer(p.id) end)
        local main = menu:CreateButton(L("Main role"))
        for _, role in ipairs(ROLES) do
            main:CreateRadio(role, function() return p.main == role end, function() set(role, p.off) end)
        end
        if p.main then
            local off = menu:CreateButton(L("Off-spec"))
            off:CreateRadio(L("None"), function() return p.off == nil end, function() set(p.main, nil) end)
            for _, role in ipairs(ROLES) do
                if role ~= p.main then
                    off:CreateRadio(role, function() return p.off == role end, function() set(p.main, role) end)
                end
            end
            if p.off then
                menu:CreateButton(L("Swap them"), function() set(p.off, p.main) end)
            end
        end
    end)
end

ns.Tabs.table = { name = "Standings", build = function(page)
    page.table = W.Table(page, 18, 14, 1074, 14, 41, { { "Rank", 0.08, "place", color = "soft" }, { "Player", 0.26, "name" }, { "Role", 0.2, "role" }, { "Ilvl", 0.1, "ilvl", align = "RIGHT" }, { "EP", 0.12, "ep", align = "RIGHT", color = "good" },
        { "GP", 0.12, "gp", align = "RIGHT", color = "gp" }, { "PR", 0.12, "pr", align = "RIGHT", color = "gold", bold = true } }, roleMenu)
    page.empty = W.Text(page, 60, 250, 1000, 40, "16", "soft", L("No players yet. An officer adds them in Raid."), "CENTER")
    page.note = W.Text(page, 18, 634, 620, 44, "15", "soft", L("Main role first, off-spec second. Officers can click a role to change it. Ilvl is the last one saved when the player earned points."), "LEFT", true)
    page.load = W.Button(page, 706, 634, 190, 44, "dark", L("Load from website"), function() ns.ShowText(true) end)
    page.copy = W.Button(page, 908, 634, 190, 44, "red", L("Copy for website"), function() ns.ShowText(false) end)
end, refresh = function(page)
    local rows = {}
    for i, p in ipairs(ns.Standings()) do
        local name, color = W.Name(p.id)
        rows[i] = { id = p.id, place = tostring(i), name = name, nameC = color, role = (p.main or "-") .. (p.off and " / " .. p.off or ""), ilvl = p.ilvl and ("%.1f"):format(p.ilvl / 10) or "-", ilvlC = not p.ilvl and "dim" or nil, ep = ("%d"):format(p.ep), gp = ("%d"):format(ns.GP(p)),
            pr = ("%.2f"):format(ns.PR(p)), prC = p.ep < ns.state.rules.min and "dim" or nil, pick = p.id == ns.me }
    end
    page.table:Set(rows)
    page.empty:SetShown(#rows == 0)
    page.load:SetShown(ns.IsOfficer())
    page.copy:SetShown(ns.IsOfficer())
end }

-- Past raids -----------------------------------------------------------------------------
local night, bossKey

local function count(set)
    local n = 0
    for _ in pairs(set) do
        n = n + 1
    end
    return n
end

ns.Tabs.raids = { name = "Past raids", build = function(page)
    page.nights = W.Cards(page, 16, 16, 218, 8, 76, 8, function(item)
        night, bossKey = item.d, nil
        ns.Refresh()
    end)
    W.Fill(page, 250, 0, 1, 690, "line", "ARTWORK")
    page.bosses = W.Cards(page, 266, 16, 218, 10, 58, 8, function(item)
        bossKey = item.key
        ns.Refresh()
        ns.OpenGuide(item.e.enc, item.e.name, item.e.diff)
    end)
    W.Fill(page, 500, 0, 1, 690, "line", "ARTWORK")
    page.title = W.Text(page, 518, 14, 420, 28, "20 bold", "gold")
    W.Button(page, 948, 10, 150, 32, "dark", ns.Mark("first") .. "  " .. L("First kills"), function() ns.ShowFirsts() end)
    page.info = W.Text(page, 518, 42, 580, 22, "15", "soft")
    page.items = W.Cards(page, 518, 74, 572, 5, 58, 8, function() end)
    page.none = W.Text(page, 518, 74, 270, 30, "16", "soft", L("No loot recorded."))
    W.Fill(page, 518, 418, 580, 1, "line", "ARTWORK")
    page.count = W.Text(page, 518, 428, 580, 26, "18 bold", "gold")
    page.who = {}
    for i = 1, 5 do
        page.who[i] = { W.Text(page, 518, 0, 90, 22, "15 medium", "soft", "", "LEFT", true), W.Text(page, 612, 0, 486, 22, "15", "text", "", "LEFT", true) }
    end
    page.empty = W.Text(page, 60, 300, 1000, 40, "16", "soft", L("No raids yet."), "CENTER")
end, refresh = function(page)
    local nights = ns.Nights()
    local raid = night and ns.state.raids[night] or nights[1]
    page.empty:SetShown(raid == nil)
    local cards = {}
    for i, one in ipairs(nights) do
        local kills, items = #one.bosses, 0
        for _, boss in ipairs(one.bosses) do
            items = items + #boss.drops
        end
        local first = one.bosses[1]
        cards[i] = { d = one.d, name = ns.NightDate(one.d, true), info = first and first.e.inst or "", more = ("%s: %d, %s"):format(L("Bosses"), kills, items == 1 and L("1 item") or L("%d items", items)), pick = one == raid }
    end
    page.nights:Set(cards)
    local boss
    cards = {}
    for i, one in ipairs(raid and raid.bosses or {}) do
        local key = ns.EntryId(one.e)
        if key == bossKey or not boss and not bossKey then
            boss = one
        end
        cards[i] = { e = one.e, tip = L("Click: see this boss in the Adventure Guide"), key = key, name = one.e.name, info = ("%s, %s"):format(DIFF[one.e.diff] or "", #one.drops == 1 and L("1 item") or L("%d items", #one.drops)) }
    end
    for _, card in ipairs(cards) do
        card.pick = boss and card.key == ns.EntryId(boss.e)
    end
    page.bosses:Set(cards)
    page.title:SetText(boss and boss.e.name or "")
    local d = boss and ns.Date(boss.e.t)
    page.info:SetText(boss and L("Killed at %s, pull %d", ("%02d:%02d"):format(d.hour, d.min), boss.e.pulls) .. (boss.e.pulls == 1 and " " .. ns.Mark("shot") or "") .. ". " .. L("Point at an item to see why it was won.") or "")
    cards = {}
    for i, one in ipairs(boss and boss.drops or {}) do
        cards[i] = { link = one.e.l, won = one.e, diff = one.e.diff, name = one.e.i or ns.LootName(one.e), color = "item",
            info = one.p and ("%s, %s, %d GP"):format(ns.Short(one.p), answer(one.e), one.e.v) or L(BIN[one.e.to]) }
    end
    page.items:Set(cards)
    page.none:SetShown(boss ~= nil and #cards == 0)
    page.count:SetText(boss and L("Who was there: %d players", count(boss.here)) or "")
    local groups = { { "Tanks", {} }, { "Healers", {} }, { "DPS", {} }, { "No role", {} }, { "Standby", {} } }
    local at = { Tank = 1, Healer = 2, DPS = 3 }
    for id in pairs(boss and boss.here or {}) do
        table.insert(groups[at[ns.Player(id).main] or 4][2], id)
    end
    for id in pairs(boss and boss.bench or {}) do
        table.insert(groups[5][2], id)
    end
    local y = 460
    for i, group in ipairs(groups) do
        local label, names = page.who[i][1], page.who[i][2]
        table.sort(group[2])
        for n, id in ipairs(group[2]) do
            local name, color = W.Name(id)
            group[2][n] = ("|cff%02x%02x%02x%s|r"):format(color[1] * 255, color[2] * 255, color[3] * 255, name)
        end
        label:SetShown(#group[2] > 0)
        names:SetShown(#group[2] > 0)
        if #group[2] > 0 then
            label:SetText(L(group[1]))
            names:SetText(table.concat(group[2], ", "))
            names:SetHeight(0)
            local high = names:GetStringHeight()
            if high == 0 then
                ns.Refresh() -- la letra aún no carga: medir de nuevo
            end
            local tall = math.max(22, math.ceil(high))
            names:SetHeight(tall)
            label:SetPoint("TOPLEFT", page, "TOPLEFT", 518, -y)
            names:SetPoint("TOPLEFT", page, "TOPLEFT", 612, -y)
            y = y + tall + 8
        end
    end
end }

-- Players --------------------------------------------------------------------------------
local person
function ns.ShowPlayer(id)
    person = id
    ns.OpenTab("players")
end

local STATUS = { Present = "good", Absent = "bad", Standby = "gold", ["Part on standby"] = "gold", ["Part of the raid"] = "gold" }

ns.Tabs.players = { name = "Players", build = function(page)
    page.list = W.Cards(page, 16, 16, 208, 15, 38, 6, function(item)
        person = item.id
        ns.Refresh()
    end)
    W.Fill(page, 240, 0, 1, 690, "line", "ARTWORK")
    page.name = W.Text(page, 258, 14, 330, 30, "24 bold", "gold")
    page.role = W.Text(page, 258, 44, 500, 22, "15", "soft")
    page.points = W.Text(page, 600, 14, 492, 30, "18 medium", "text", "", "RIGHT")
    page.came = W.Text(page, 258, 78, 500, 24, "18 bold", "gold")
    page.nights = W.Table(page, 258, 104, 834, 5, 36, { { "Date", 0.25, "date" }, { "Raid", 0.3, "raid", color = "soft" }, { "Bosses", 0.13, "bosses", align = "RIGHT" }, { "EP", 0.12, "ep", align = "RIGHT", color = "good" }, { "Status", 0.2, "status" } })
    page.count = W.Text(page, 258, 334, 500, 24, "18 bold", "gold")
    page.items = W.Table(page, 258, 360, 834, 6, 36, { { "Item", 0.3, "item", color = "item", art = "link" }, { "Slot", 0.12, "slot" }, { "Ilvl", 0.065, "level", color = "gold" }, { "Date", 0.1, "date", color = "soft" }, { "Boss", 0.205, "boss", color = "soft" }, { "Answer, GP", 0.21, "answer" } })
    -- Solo officers: corrección de puntos y cambio de nombre.
    page.admin = W.Panel(page, 258, 634, 540, 44)
    page.amount = W.Field(page.admin, 0, 2, 76, 40, L("Amount"), "RIGHT")
    page.reason = W.Field(page.admin, 84, 2, 184, 40, L("Reason (optional)"))
    local function give(fn)
        local amount = tonumber((page.amount:GetText():gsub(",", ".")))
        if amount and amount ~= 0 and person then
            fn(person, math.floor(amount), (page.reason:GetText():gsub("[|\n]", "")))
            page.amount:SetText("")
            page.reason:SetText("")
            page.amount:ClearFocus()
            page.reason:ClearFocus()
        end
    end
    W.Button(page.admin, 276, 0, 84, 44, "red", L("Give EP"), function() give(ns.GiveOne) end)
    W.Button(page.admin, 368, 0, 84, 44, "dark", L("Add GP"), function() give(ns.ChargeOne) end)
    W.Button(page.admin, 460, 0, 80, 44, "dark", L("More"), function(self)
        local old = person
        MenuUtil.CreateContextMenu(self, function(_, menu)
            menu:CreateTitle(ns.Short(old))
            local move = menu:CreateButton(L("Move history to another name"))
            move:SetScrollMode(420)
            for _, one in ipairs(ns.GuildNames(function(id) return id == old end, function(id)
                ns.Ask(L("%s will become %s. Points and history move to the new name.", ns.Short(old), ns.Short(id)), function()
                    person = id
                    ns.Add("ren", { p = old, q = id })
                end)
            end)) do
                move:CreateButton(one.text, one.click)
            end
        end)
    end)
end, refresh = function(page)
    local cards, all = {}, {}
    for id, p in pairs(ns.state.players) do
        all[#all + 1] = p
    end
    table.sort(all, function(a, b)
        if (a.left or false) ~= (b.left or false) then
            return not a.left
        end
        return a.id < b.id
    end)
    if not person or not ns.state.players[ns.Player(person).id] then
        person = ns.state.players[ns.me] and ns.me or all[1] and all[1].id
    end
    person = person and ns.Player(person).id
    for i, p in ipairs(all) do
        local name, color = W.Name(p.id)
        cards[i] = { id = p.id, name = name, nameC = color, side = p.main or "", pick = p.id == person }
    end
    page.list:Set(cards)
    page.admin:SetShown(ns.IsOfficer() and person ~= nil)
    if not person then
        return
    end
    local p = ns.Player(person)
    page.name:SetText(ns.Short(person))
    page.name:SetTextColor(ns.ClassColor(person))
    page.role:SetText((p.main or L("No role")) .. (p.off and " / " .. p.off or "") .. (p.left and ". " .. L("Left the team") or ""))
    page.points:SetText(("|cff8fdc8f%d EP|r    |cffffb37a%d GP|r    |cffffd100%.2f PR|r"):format(p.ep, ns.GP(p), ns.PR(p)))
    local list, came = ns.Attendance(person)
    page.came:SetText(L("Attendance: %d of %d nights (%d%%)", came, #list, #list > 0 and came / #list * 100 + 0.5 or 0))
    local rows = {}
    for i, one in ipairs(list) do
        local first = one.raid.bosses[1]
        rows[i] = { date = ns.NightDate(one.d, true), raid = first and first.e.inst or "", bosses = L("%d of %d", one.here, one.total), ep = ("%+d"):format(one.ep), status = L(one.status), statusC = STATUS[one.status] }
    end
    page.nights:Set(rows)
    local won = ns.Won(person)
    page.count:SetText(L("Items won: %d", #won))
    rows = {}
    for i, e in ipairs(won) do
        local level = e.l and ns.ItemLevel(e.l)
        rows[i] = { link = e.l, won = e, diff = e.diff, slot = e.l and ns.SlotName(e.l) or "", level = level and tostring(level) or "", item = e.i or ns.LootName(e), date = e.d and ns.NightDate(e.d) or ns.When(e.t), boss = e.boss or "", answer = ("%s, %d"):format(answer(e), e.v) }
    end
    page.items:Set(rows)
end }

-- History --------------------------------------------------------------------------------
local function rolled(e) -- «[dado] 87 vs 45, 12»
    local own = e.ro and e.ro[e.p]
    if not own then
        return ""
    end
    local others = {}
    for id, number in pairs(e.ro) do
        if id ~= e.p then
            others[#others + 1] = number
        end
    end
    table.sort(others, function(a, b) return a > b end)
    return ("  %s %d"):format(ns.Mark("roll"), own) .. (#others > 0 and " vs " .. table.concat(others, ", ", 1, math.min(3, #others)) or "")
end

local function describe(e)
    if e.k == "ep" then
        local who = #e.w == 1 and ns.Short(e.w[1]) or L("Whole raid (%d)", #e.w)
        local why = e.r == "fix" and e.x and L("Correction: %s", e.x) or e.r == "first" and e.x and L("First kill: %s", e.x) .. (DIFF[e.diff] and ", " .. L(DIFF[e.diff]) or "") or L(ns.REASONS[e.r] or e.r)
        return who, why, ("%+d EP"):format(e.v), e.v >= 0 and "good" or "bad"
    elseif e.k == "boss" then
        return L("Whole raid (%d)", #e.w + #e.b), L("Boss kill: %s", e.name), ("%+d EP"):format(e.v), "good"
    elseif e.k == "gp" then
        return ns.Short(e.p), e.i and e.i .. rolled(e) .. (e.x and ". " .. L("Reason: %s", e.x) or "") or e.x and L("Correction: %s", e.x) or L("Correction"), ("%+d GP"):format(e.v), "gp"
    elseif e.k == "raid" then
        return L("Whole raid"), L(e.on and "Raid started" or "Raid ended"), L("No points"), "soft"
    elseif e.k == "bin" then
        return L("Nobody"), (e.i or ns.LootName(e)) .. ", " .. L(BIN[e.to]), L("No points"), "soft"
    elseif e.k == "had" then
        return L("Whole guild"), L(e.on and "Marked as already killed: %d" or "Marked as not killed: %d", #e.w), L("No points"), "soft"
    elseif e.k == "decay" then
        return L("Whole guild"), L("Weekly decay"), L("-%s%% EP and GP", e.v), "bad"
    elseif e.k == "undo" then
        local old = ns.data.entries[e.ref]
        if not old then
            return "", L("Undone: %s", "?"), L("No points"), "soft"
        end
        local who, why = describe(old)
        local change, color = L("No points"), "soft"
        if old.k == "ep" or old.k == "boss" or old.k == "gp" then
            change, color = ("%+d %s"):format(-old.v, old.k == "gp" and "GP" or "EP"), "soft"
        end
        return who, L("Undone: %s", why), change, color
    elseif e.k == "role" then
        return ns.Short(e.p), e.o and L("Main role: %s, off-spec: %s", e.m, e.o) or L("Main role: %s", e.m), L("No points"), "soft"
    elseif e.k == "add" then
        return #e.list == 1 and ns.Short(e.list[1].p) or L("%d players", #e.list), L("Added to the raid team"), L("No points"), "soft"
    elseif e.k == "del" then
        return ns.Short(e.p), L("Removed from the raid team"), L("No points"), "soft"
    elseif e.k == "ren" then
        return ns.Short(e.p), L("History moved to %s", ns.Short(e.q)), L("No points"), "soft"
    end
    local parts = {}
    for _, rule in ipairs(ns.RULES) do
        local value = e.set[rule[1]]
        if value then
            parts[#parts + 1] = L(rule[2]) .. " " .. (rule[1] == "hour" and ns.Clock(value) or value)
        end
    end
    if e.set.rank then
        parts[#parts + 1] = L("Officers: this rank and above") .. " " .. e.set.rank
    end
    return L("Whole guild"), L("Rules: %s", table.concat(parts, ", ")), L("No points"), "soft"
end
ns.Describe = describe

-- Agrupado por noche de raid (de 6:00 a 6:00): a la izquierda los días, a la derecha lo que pasó en el elegido.
local day, kind = nil, "all"
local NOTE = "Nothing is ever deleted: a correction is a new line, with the name of the officer who made it. \"Auto\" means the addon added it for that officer. Officers can right-click a line to undo it."
local FILTERS = { { "all", "Everything" }, { "points", "Points" }, { "loot", "Loot" }, { "other", "Other changes" } }

local function kindOf(e)
    if e.k == "undo" then
        local old = ns.data.entries[e.ref]
        return old and old.k ~= "undo" and kindOf(old) or "other"
    elseif e.k == "bin" or e.k == "gp" and (e.l or e.i) then
        return "loot"
    end
    return (e.k == "ep" or e.k == "boss" or e.k == "gp" or e.k == "decay" or e.k == "raid") and "points" or "other"
end

-- El único jugador del cambio, para pintar su nombre con el color de su clase. nil si fueron varios.
local function onlyOne(e)
    local old = e.k == "undo" and ns.data.entries[e.ref]
    if old then
        return old.k ~= "undo" and onlyOne(old) or nil
    end
    return e.p or e.k == "ep" and #e.w == 1 and e.w[1] or e.k == "add" and #e.list == 1 and e.list[1].p or nil
end

ns.Tabs.log = { name = "History", build = function(page)
    local function open(d)
        day = d
        page.table.offset = 0
        ns.Refresh()
    end
    page.month = W.Calendar(page, 16, 14, function(step) -- al mes anterior o siguiente que tenga cambios, en su último día
        open(step < 0 and page.older or page.newer)
    end, open)
    page.days = W.Cards(page, 16, 258, 218, 5, 76, 8, function(item) open(item.d) end)
    W.Fill(page, 250, 0, 1, 690, "line", "ARTWORK")
    page.filters = {}
    for i, one in ipairs(FILTERS) do
        page.filters[one[1]] = W.Button(page, 266 + (i - 1) * 138, 14, 130, 36, "dark", L(one[2]), function()
            kind = one[1]
            page.table.offset = 0
            ns.Refresh()
        end)
    end
    page.count = W.Text(page, 830, 14, 260, 36, "15", "soft", "", "RIGHT")
    page.table = W.Table(page, 266, 58, 826, 12, 41, { { "Time", 0.075, "at", color = "soft" }, { "Player", 0.185, "who" }, { "What happened", 0.35, "why", art = "art", slide = true, over = 0.1 }, { "Answer", 0.105, "mark" }, { "Change", 0.12, "change", align = "RIGHT" }, { "Changed by", 0.165, "by" } }, function(row, mouse, owner)
        local e = row.e
        if mouse == "RightButton" and ns.IsOfficer() and e.k ~= "undo" and (e.k ~= "rules" or ns.IsGM()) and not ns.state.undone[ns.EntryId(e)] then
            W.Menu(owner, nil, { { text = L("Undo this change"), click = function() ns.Undo(e) end } })
        elseif mouse ~= "RightButton" and e.k == "boss" then
            ns.OpenGuide(e.enc, e.name, e.diff)
        end
    end)
    page.none = W.Text(page, 276, 100, 800, 30, "16", "soft", L("Nothing of this kind that day."))
    page.empty = W.Text(page, 60, 250, 1000, 40, "16", "soft", L("Nothing yet."), "CENTER")
    page.legend = W.Text(page, 276, 594, 816, 26, "15", "text", ns.Legend(ns.ANSWER_LEGEND))
    W.Text(page, 266, 634, 826, 48, "15", "soft", L(NOTE), "LEFT", true)
end, refresh = function(page)
    local days, order = {}, {}
    for i = #ns.state.log, 1, -1 do
        local e = ns.state.log[i]
        if not (e.k == "rules" and e.auto) then -- ajuste de horario de verano
            local d = e.d or ns.Night(e.t)
            if not days[d] then
                days[d] = {}
                order[#order + 1] = d
            end
            table.insert(days[d], e)
        end
    end
    table.sort(order, function(a, b) return a > b end)
    local now = day and days[day] and day or order[1]
    local month = (now or ns.Night()):sub(1, 6)
    local cards, marks, at = {}, {}, 1
    page.older, page.newer = nil, nil
    for _, d in ipairs(order) do -- del más nuevo al más viejo
        if d:sub(1, 6) < month then
            page.older = page.older or d
        elseif d:sub(1, 6) > month and (not page.newer or d:sub(1, 6) < page.newer:sub(1, 6)) then
            page.newer = d
        end
    end
    for _, d in ipairs(order) do
        if d:sub(1, 6) == month then
            local raid = ns.state.raids[d]
            local first = raid and raid.bosses[1]
            local held = raid and (first or raid.time)
            at = d == now and #cards + 1 or at
            cards[#cards + 1] = { d = d, name = ns.NightDate(d, true), info = held and (first and first.e.inst or L("Raid")) or L("No raid"), pick = d == now,
                more = (held and ("%s: %d, "):format(L("Bosses"), #raid.bosses) or "") .. (#days[d] == 1 and L("1 change") or L("%d changes", #days[d])) }
            local card = cards[#cards]
            marks[d] = { raid = held and true or false, tip = card.name .. "\n" .. card.info .. "\n" .. card.more }
        end
    end
    page.month:Set(month, marks, now, ns.Night(), page.older, page.newer)
    page.days:Set(cards)
    if page.seen ~= now then -- día nuevo: que su tarjeta quede a la vista
        page.seen = now
        page.days:Scroll(at > page.days.offset + 5 and at - 5 or math.min(page.days.offset, at - 1))
    end
    local rows = {}
    for _, e in ipairs(now and days[now] or {}) do
        if kind == "all" or kindOf(e) == kind then
            local who, why, change, color = describe(e)
            local undone, t = ns.state.undone[ns.EntryId(e)], ns.Date(e.t)
            local old = e.k == "undo" and ns.data.entries[e.ref] -- lo deshecho también muestra su objeto
            local one = onlyOne(e)
            rows[#rows + 1] = { e = e, whoC = one and select(2, W.Name(one)) or nil, mark = ns.Mark(e.k == "gp" and e.i and (e.a or "up") or old and old.k == "gp" and old.i and (old.a or "up")), art = e.l or old and old.l or ns.PointsIcon(old or e), link = e.l, won = e.l and e or nil, diff = e.diff, at = ("%02d:%02d"):format(t.hour, t.min), who = who, why = undone and why .. " (" .. L("undone by %s", ns.Short(undone)) .. ")" or why, whyC = undone and "dim" or nil,
                tip = not e.l and (e.k == "boss" and why .. "\n" .. L("Click: see this boss in the Adventure Guide") or why) or nil, change = change, changeC = undone and "dim" or color, by = ns.Short(ns.Author(e)) .. (e.auto and " (Auto)" or "") }
        end
    end
    page.table:Set(rows)
    page.count:SetText(now and ns.NightDate(now, true) or "")
    for key, button in pairs(page.filters) do
        button:Style(key == kind and "red" or "dark")
        button:SetShown(#order > 0)
    end
    page.none:SetShown(#order > 0 and #rows == 0)
    page.empty:SetShown(#order == 0)
end }

-- Rules ----------------------------------------------------------------------------------
local draft = {}

ns.Tabs.rules = { name = "Rules", build = function(page)
    page.fields = {}
    local function row(x, y, w, rule, low)
        local h = low and 29 or 36
        W.Text(page, x, y, w - 190, h + 3, "16", "text", L(rule[2]))
        W.Fill(page, x, y + (low and 32 or 45), w, 1, "row", "ARTWORK")
        local function current()
            return draft[rule[1]] or ns.state.rules[rule[1]]
        end
        local function put(value)
            value = math.max(rule[5], math.min(rule[6], value))
            draft[rule[1]] = value ~= ns.state.rules[rule[1]] and value or nil
            ns.Refresh()
        end
        local less = W.Button(page, x + w - 178, y + 1, 40, h, "dark", "-", function() put(current() - rule[4]) end)
        local edit = W.Field(page, x + w - 132, y + 1, 86, h, "", "CENTER")
        local more = W.Button(page, x + w - 40, y + 1, 40, h, "dark", "+", function() put(current() + rule[4]) end)
        edit:SetScript("OnEditFocusLost", function(self)
            local text = self:GetText()
            local h, m = text:match("^(%d+):(%d+)$")
            local value = rule[1] == "hour" and h and tonumber(h) * 60 + tonumber(m) or rule[1] ~= "hour" and tonumber(text)
            if value then
                put(math.floor(value))
            else
                ns.Refresh()
            end
        end)
        table.insert(page.fields, { rule = rule, edit = edit, less = less, more = more, current = current })
    end
    W.Text(page, 18, 14, 520, 28, "18 bold", "gold", L("EP: what players earn"))
    W.Text(page, 578, 14, 520, 28, "18 bold", "gold", L("GP: what items cost"))
    W.Text(page, 578, 392, 520, 28, "18 bold", "gold", L("Raid check: what everyone brings"))
    for i, rule in ipairs(ns.RULES) do
        if i <= 15 then
            row(18, 44 + (i - 1) * 34, 520, rule, true)
        elseif i > 22 then
            row(578, 424 + (i - 23) * 46, 520, rule)
        else
            row(578, 46 + (i - 16) * 48, 520, rule)
        end
    end
    W.Text(page, 18, 560, 330, 40, "16", "text", L("Officers: this rank and above"))
    page.rank = W.Button(page, 360, 562, 178, 36, "dark", "", function(self)
        local ranks, list = {}, {}
        for _, member in pairs(ns.members) do
            ranks[member.rank] = member.rankName
        end
        for rank = 1, 9 do
            if ranks[rank] then
                list[#list + 1] = { text = ranks[rank], on = (draft.rank or ns.state.rules.rank) == rank, click = function()
                    draft.rank = rank ~= ns.state.rules.rank and rank or nil
                    ns.Refresh()
                end }
            end
        end
        W.Menu(self, L("Officers: this rank and above"), list)
    end)
    W.Fill(page, 18, 618, 1080, 1, "line", "ARTWORK")
    W.Text(page, 18, 628, 740, 56, "15", "soft", L("Only the Guild Master can change these numbers. Everyone can see them. A change applies from that moment on: EP already given and items already paid stay the same, and the change is saved in History."), "LEFT", true)
    page.drop = W.Button(page, 776, 634, 150, 44, "dark", L("Discard"), function()
        wipe(draft)
        ns.Refresh()
    end)
    page.save = W.Button(page, 938, 634, 160, 44, "red", L("Save"), function()
        local set = { tz = ns.OwnTz() }
        for key, value in pairs(draft) do
            set[key] = value
        end
        wipe(draft)
        ns.Add("rules", { set = set })
        ns.Refresh()
    end)
end, refresh = function(page)
    local boss = ns.IsGM()
    for _, field in ipairs(page.fields) do
        local value = field.current()
        if not field.edit:HasFocus() then
            field.edit:SetText(field.rule[1] == "hour" and ns.Clock(value) or tostring(value))
        end
        field.edit:SetTextColor(W.rgb(draft[field.rule[1]] and "gold" or "text"))
        field.edit:SetEnabled(boss)
        field.less:SetShown(boss)
        field.more:SetShown(boss)
    end
    local rank = draft.rank or ns.state.rules.rank
    local name = tostring(rank)
    for _, member in pairs(ns.members) do
        if member.rank == rank then
            name = member.rankName
        end
    end
    page.rank:Say(name)
    page.rank:SetEnabled(boss)
    page.save:SetShown(boss)
    page.drop:SetShown(boss)
    page.save:Allow(next(draft))
    page.drop:Allow(next(draft))
end }

-- How it works ---------------------------------------------------------------------------
ns.Tabs.how = { name = "How it works", build = function(page)
    page.title = W.Text(page, 18, 14, 1080, 32, "24 bold", "gold")
    W.Text(page, 18, 50, 1080, 48, "17", "text", L("You earn |cff8fdc8fEP|r for raiding. You pay |cffffb37aGP|r when you win an item. Your priority is |cffffd100PR = EP / GP|r, and the highest PR goes first."), "LEFT", true)
    local function block(x, y, title, n)
        W.Text(page, x, y, 520, 26, "18 bold", "gold", L(title))
        local rows = {}
        for i = 1, n do
            local top = y + 28 + (i - 1) * 25
            rows[i] = { W.Text(page, x, top, 360, 24, "16", "text"), W.Text(page, x + 360, top, 160, 24, "16 medium", "good", "", "RIGHT") }
            W.Fill(page, x, top + 24, 520, 1, "row", "ARTWORK")
        end
        return rows
    end
    page.earn = block(18, 104, "How you earn EP", 8)
    page.cost = block(578, 104, "What a Heroic item costs", 5)
    W.Text(page, 18, 336, 520, 26, "18 bold", "gold", L("Who gets the item"))
    page.order = W.Text(page, 18, 368, 520, 200, "16", "text", "", "LEFT", true)
    W.Text(page, 578, 336, 520, 26, "18 bold", "gold", L("Good to know"))
    page.know = W.Text(page, 578, 368, 520, 200, "16", "text", "", "LEFT", true)
    W.Text(page, 18, 494, 520, 26, "18 bold", "gold", L("What each icon means"))
    W.Text(page, 18, 524, 1080, 26, "16", "text", ns.Legend(ns.ANSWER_LEGEND))
    W.Text(page, 18, 554, 1080, 26, "16", "text", ns.Legend({ { "fix", "Correction" }, { "decay", "Weekly decay" }, { "start", "Raid started" }, { "stop", "Raid ended" } }))
    local box = W.Box(page, 18, 596, 1080, 74, "cardOn", "tabEdge")
    page.example = W.Text(box, 16, 0, 1048, 74, "17", "text")
    page.example:SetWordWrap(true)
end, refresh = function(page)
    local r = ns.state.rules
    page.title:SetText(L("How EPGP works in %s", ns.guildName))
    local clock, own = ns.Clock(r.hour), nil
    local now, here = ns.Date(GetServerTime()), date("*t", GetServerTime())
    local gap = (here.hour * 60 + here.min - now.hour * 60 - now.min) % 1440
    own = ns.Clock((r.hour + gap) % 1440)
    local time = own == clock and L("In the raid by %s server time", clock) or L("In the raid by %s server time (%s for you)", clock, own)
    for i, one in ipairs({ { time, r.time }, { r.every > 0 and L("Every %d minutes in the raid", r.every) or L("Time spent in the raid"), r.every > 0 and r.stay or 0 }, { L("Each boss killed"), r.boss }, { L("Each boss killed on the first pull, extra"), r.shot }, { L("First kill ever, by difficulty, extra"), ("+%d / +%d / +%d EP"):format(r.firstn, r.firsth, r.firstm) }, { L("Progress night"), r.prog }, { L("Staying to the end"), r["end"] }, { L("Coming with enchants, flasks, potions and oil"), r.ench } }) do
        page.earn[i][1]:SetText(ns.Mark(({ "time", "stay", "boss", "shot", "first", "prog", "end", "ench" })[i]) .. "  " .. one[1])
        page.earn[i][2]:SetText(type(one[2]) == "string" and one[2] or ("+%d EP"):format(one[2]))
    end
    for i, one in ipairs(ns.WEIGHTS) do
        page.cost[i][1]:SetText(L(one[1]))
        page.cost[i][2]:SetText(("%d GP"):format(math.floor(r.h * one[2] + 0.5)))
        page.cost[i][2]:SetTextColor(W.rgb("gp"))
    end
    page.order:SetText(L("1. Upgrades for your main role, full price.\n2. Minor upgrades, %d%% of the price.\n3. Off-spec, %d%% of the price.\nWithin each group, the highest PR wins, and ties are rolled. Players below %d EP go last. Transmog is free, if nobody needs the item.", r.minor, r.off, r.min))
    page.know:SetText(L("Normal items start at %d GP and Mythic items at %d GP.\nEveryone starts with %d GP.\nEvery week, EP and GP go down by %d%%, so recent raids count more.\nStandby players earn the same EP.\nEveryone passes and the raid leader trades each item to its winner.", r.n, r.m, r.start, r.decay))
    page.example:SetText(L("|cffffd100Example:|r with 2000 EP and 500 GP you have 4.00 PR. If you win an item of %d GP, you drop to %.2f PR.", r.h, 2000 / (500 + r.h)))
end }
