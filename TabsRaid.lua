-- Imperial Raiders EPGP – TabsRaid.lua
-- Pestañas de officer: Raid, Raid check, Loot y Raid night.
local _, ns = ...
local W, L = ns.W, ns.L

local function guildNames(skip, click)
    local list = {}
    for id, member in pairs(ns.members) do
        if not skip(id, member) then
            list[#list + 1] = { id = id, online = member.online }
        end
    end
    table.sort(list, function(a, b)
        if a.online ~= b.online then
            return a.online
        end
        return a.id < b.id
    end)
    for _, one in ipairs(list) do
        one.text = ns.Short(one.id)
        one.click = function() click(one.id) end
    end
    return list
end
ns.GuildNames = guildNames

-- Raid (antes Invites) --------------------------------------------------------------------------------
local STATUS = { fresh = { "Just came online", "text" }, online = { "Online", "text" }, failed = { "Invite failed", "bad" }, declined = { "Declined", "bad" },
    invited = { "Invited", "gold" }, offline = { "Offline", "dim" }, raid = { "In raid", "good" } }
local editing = false

local function newcomer(id)
    local member = ns.members[id]
    return { p = id, c = ns.ClassOf(id), m = ns.group[id] and ns.group[id].role or nil }
end

-- El mismo botón en Raid y en Raid night.
local function raidButton(parent, x, y, w)
    return W.Button(parent, x, y, w, 44, "green", "", function()
        if ns.Running() then
            ns.Ask(L("End the raid? Automatic points stop for everyone."), ns.EndRaid)
        else
            ns.StartRaid()
        end
    end)
end
local function drawButton(button)
    local raid = ns.Running()
    button:Say(L(raid and "End raid" or "Start raid"))
    button:Style(raid and "dark" or "green")
    button:Allow(raid or ns.InRaid())
    button.tip = L(raid and "Points are running." or "Starts the points: on time, time in the raid and bosses.")
end

local drawRaid
local function inviteClick(one)
    if editing then
        ns.Add("del", { p = one.id })
    else
        ns.Invite({ one.id })
    end
end

local ROLE = { Tank = "TANK", Healer = "HEALER", DPS = "DAMAGER" }
local function roleMark(role) -- el ícono del rol, dentro del texto
    return ROLE[role] and CreateAtlasMarkup(GetMicroIconForRole(ROLE[role]), 16, 16) .. " " or ""
end

local WIDE, TALL, TOP = 176, 46, 78
-- Arrastrar: el nombre sigue al mouse y se ilumina el lugar donde caería.
local function under(page)
    for _, cell in ipairs(page.cells) do
        if cell:IsVisible() and cell:IsMouseOver() then
            return cell
        end
    end
end
local function startDrag(page, cell)
    if editing or not cell.id then
        return
    end
    local why = ns.CannotMove()
    if why then
        ns.Print(why)
        return
    end
    local ghost = page.ghost
    ghost.id, ghost.from = cell.id, cell.sub
    ghost.name:SetText(ns.Short(cell.id))
    ghost.name:SetTextColor(ns.ClassColor(cell.id))
    ghost:Show()
end
local function stopDrag(page)
    local ghost = page.ghost
    local target = ghost:IsShown() and under(page)
    ghost:Hide()
    if target and target.sub ~= ghost.from then
        ns.MovePlayer(ghost.id, target.sub, target.id)
    end
end
local function ghostMoves(ghost)
    local page, x, y = ghost.page, GetCursorPosition()
    local scale = ghost:GetEffectiveScale()
    ghost:ClearAllPoints()
    ghost:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    local target = under(page)
    for _, cell in ipairs(page.cells) do
        cell.glow:SetShown(cell == target and cell.sub ~= ghost.from)
    end
end

local function raidCell(page, n)
    local cell = CreateFrame("Button", nil, page)
    cell:SetSize(WIDE - 6, TALL - 4)
    cell.back = W.Fill(cell, 0, 0, WIDE - 6, TALL - 4, "ffffff")
    cell.edge = W.Fill(cell, 0, 0, 4, TALL - 4, "ffffff", "ARTWORK")
    cell.icon = cell:CreateTexture(nil, "ARTWORK")
    cell.icon:SetPoint("TOPLEFT", cell, "TOPLEFT", 10, -9)
    cell.icon:SetSize(24, 24)
    cell.name = W.Text(cell, 40, 2, 92, 21, "15 medium", "text")
    cell.side = W.Text(cell, 40, 22, 128, 18, "13", "soft")
    cell.glow = W.Fill(cell, 0, 0, WIDE - 6, TALL - 4, "gold", "ARTWORK")
    cell.glow:SetAlpha(0.25)
    cell.glow:Hide()
    cell.sub = math.floor((n - 1) / 5) + 1
    cell:RegisterForDrag("LeftButton")
    cell:SetScript("OnDragStart", function(self) startDrag(page, self) end)
    cell:SetScript("OnDragStop", function() stopDrag(page) end)
    cell.signs = {}
    for k = 1, 2 do -- líder o asistente, y tank principal
        cell.signs[k] = cell:CreateTexture(nil, "OVERLAY")
        cell.signs[k]:SetPoint("TOPLEFT", cell, "TOPLEFT", 166 - k * 17, -4)
        cell.signs[k]:SetSize(16, 16)
    end
    cell:SetScript("OnClick", function(self)
        if editing and self.id and not self.guest then
            inviteClick({ id = self.id })
        end
    end)
    W.Hover(cell, function(self) return self.tip and { tip = self.tip } end)
    page.cells[n] = cell
    return cell
end

local function fillCell(cell, one, noAddon)
    local member, r, g, b = ns.group[one.id], ns.ClassColor(one.id)
    local away, cls = member and member.online == false, ns.ClassOf(one.id) or ""
    cell.id, cell.guest = one.id, one.guest
    cell.back:SetVertexColor(r, g, b)
    cell.back:SetAlpha(away and 0.06 or 0.2)
    cell.edge:SetVertexColor(r, g, b)
    cell.icon:SetShown(cls ~= "")
    if cls ~= "" then
        cell.icon:SetAtlas(GetClassAtlas(cls:lower()))
    end
    cell.name:SetText(one.id:match("^[^%-]+")) -- el servidor, al pasar el mouse
    cell.name:SetTextColor(W.rgb(away and "dim" or "text"))
    local level = ns.ilvl[one.id] and ("%.1f"):format(ns.ilvl[one.id])
    local text, color = level, "gold"
    if editing and not one.guest then
        text, color = L("Remove"), "bad"
    elseif away then
        text, color = L("Offline"), "dim"
    elseif noAddon then
        text, color = L("No addon"), "gp"
    elseif one.guest then
        text, color = L("Guest"), "soft"
    end
    cell.side:SetText(roleMark(one.role) .. (text or ""))
    cell.side:SetTextColor(W.rgb(color))
    local rank, marked = member and member.rank or 0, member and member.marked
    local signs = { rank == 2 and "UI-Group-LeaderIcon" or rank == 1 and "UI-Group-AssistantIcon" or nil }
    signs[#signs + 1] = marked and "UI-Group-MainTankIcon" or nil
    for k, sign in ipairs(cell.signs) do
        sign:SetShown(signs[k] ~= nil)
        if signs[k] then
            sign:SetTexture("Interface\\GroupFrame\\" .. signs[k])
        end
    end
    cell.tip = ns.Short(one.id) .. (one.role and "\n" .. one.role or "") .. (rank == 2 and "\n" .. L("Raid leader") or rank == 1 and "\n" .. L("Assistant") or "") .. (marked and "\n" .. L("Main tank") or "")
        .. (level and "\n" .. L("Ilvl") .. " " .. level or "") .. (one.guest and "\n" .. L("Not in the raid team") or "") .. (noAddon and "\n" .. L("Addon not active") or "")
end

-- Los ocho grupos de la raid, cuatro arriba y cuatro abajo, con los huecos libres a la vista.
local ROLES = { Tank = 1, Healer = 2, DPS = 3 }
function drawRaid(page, inside)
    local groups, count, bare = {}, { 0, 0, 0 }, {}
    for n = 1, 8 do
        groups[n] = {}
    end
    for _, id in ipairs(ns.WithoutAddon()) do
        bare[id] = true
    end
    table.sort(inside, function(a, b)
        local x, y = ROLES[a.role] or 3, ROLES[b.role] or 3
        if x ~= y then
            return x < y
        end
        return a.id < b.id
    end)
    local loose = {}
    for _, one in ipairs(inside) do
        local role, member = ROLES[one.role] or 3, ns.group[one.id]
        count[role] = count[role] + 1
        local group = member and groups[member.sub or 0]
        table.insert(group and #group < 5 and group or loose, one)
    end
    for _, one in ipairs(loose) do -- sin grupo conocido: al primer hueco
        for n = 1, 8 do
            if #groups[n] < 5 then
                table.insert(groups[n], one)
                break
            end
        end
    end
    for n = 1, 8 do
        local x, y = 18 + (n - 1) % 4 * WIDE, TOP + (n > 4 and 274 or 0)
        page.heads[n]:SetShown(#inside > 0)
        for k = 1, 5 do
            local index, one = (n - 1) * 5 + k, groups[n][k]
            local cell = page.cells[index] or raidCell(page, index)
            cell:SetPoint("TOPLEFT", page, "TOPLEFT", x, -(y + 26 + (k - 1) * TALL))
            cell:SetShown(#inside > 0)
            if one then
                fillCell(cell, one, bare[one.id] and one.id ~= ns.me)
            else
                cell.id, cell.tip = nil, nil
                cell.back:SetVertexColor(1, 1, 1)
                cell.back:SetAlpha(0.03)
                cell.icon:Hide()
                cell.name:SetText("")
                cell.side:SetText("")
                cell.signs[1]:Hide()
                cell.signs[2]:Hide()
            end
            cell.edge:SetShown(one ~= nil)
        end
    end
    for k = 1, 3 do
        page.roles[k]:SetText(page.roles[k].mark .. count[k])
    end
    page.total:SetText(L("Total %d", #inside))
end

-- Marcar tanks principales: el juego solo lo acepta desde un botón seguro y con un clic.
-- Ese botón no puede ser hijo de la ventana ni ir anclado a ella, porque en combate el juego bloquearía la ventana entera.
-- Por eso es uno invisible, suelto sobre la pantalla, que se coloca encima del que se ve y se quita al empezar un combate.
local secure
local function tankMacro()
    local lines = {}
    for _, id in ipairs(ns.UnmarkedTanks()) do
        lines[#lines + 1] = (SLASH_MAINTANKON1 or "/maintank") .. " [@" .. ns.group[id].unit .. "]"
    end
    return table.concat(lines, "\n")
end

local function coverTanks(button)
    if InCombatLockdown() then
        return
    end
    if not secure then
        secure = CreateFrame("Button", "ImperialRaidersEPGPMarkTanks", UIParent, "SecureActionButtonTemplate")
        secure.under = button
        secure:SetFrameStrata("HIGH")
        secure:RegisterForClicks("AnyUp", "AnyDown")
        secure:SetAttribute("type", "macro")
        secure:SetScript("PreClick", function(self)
            if not InCombatLockdown() then
                self:SetAttribute("macrotext", tankMacro())
            end
        end)
        secure:SetScript("OnEnter", function() button:GetScript("OnEnter")(button) end)
        secure:SetScript("OnLeave", function() button:GetScript("OnLeave")(button) end)
    end
    local x, y = button:GetLeft(), button:GetBottom()
    if not button:IsVisible() or not button.ready or ns.demo or not x then
        secure:Hide()
        return
    end
    local scale = button:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if secure.x ~= x or secure.y ~= y or secure.scale ~= scale then
        secure.x, secure.y, secure.scale = x, y, scale
        secure:SetScale(scale)
        secure:SetSize(button:GetWidth(), button:GetHeight())
        secure:ClearAllPoints()
        secure:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    end
    secure:SetFrameLevel(button:GetFrameLevel() + 10)
    secure:Show()
end
ns.On("PLAYER_REGEN_DISABLED", function() -- llega justo antes del bloqueo
    if secure and not InCombatLockdown() then
        secure:Hide()
        secure.under:Allow(false)
    end
end)
ns.On("PLAYER_REGEN_ENABLED", function() ns.Refresh() end)

ns.Tabs.inv = { name = "Raid", officer = true, build = function(page)
    page.title = W.Text(page, 18, 16, 176, 24, "20 bold", "gold")
    page.info = W.Text(page, 18, 42, 402, 22, "15", "soft")
    page.all = W.Button(page, 902, 18, 196, 44, "red", "", ns.InviteOnline)
    page.auto = W.Button(page, 826, 18, 60, 44, "dark", "", function()
        ns.auto = not ns.auto
        ns.Fire("ROSTER")
    end)
    page.start = raidButton(page, 424, 18, 138)
    W.Text(page, 566, 18, 250, 44, "16", "text", L("Invite as they come online"), "RIGHT")
    page.roles = W.Box(page, 194, 10, 220, 30, "card", "tabEdge") -- cuántos hay de cada rol, y el total
    for k, role in ipairs({ "Tank", "Healer", "DPS" }) do
        page.roles[k] = W.Text(page.roles, 8 + (k - 1) * 46, 0, 46, 30, "15 medium", "text")
        page.roles[k].mark = roleMark(role)
    end
    W.Fill(page.roles, 146, 5, 1, 20, "line", "ARTWORK")
    page.total = W.Text(page.roles, 150, 0, 64, 30, "15 bold", "gold", "", "CENTER")
    -- A la izquierda la raid por grupos, cada uno con el color de su clase; a la derecha quienes faltan.
    page.heads = {}
    for n = 1, 8 do
        page.heads[n] = W.Text(page, 18 + (n - 1) % 4 * WIDE, TOP + (n > 4 and 274 or 0), WIDE - 6, 24, "15 bold", "gold", L("Group %d", n))
    end
    page.cells = {}
    page.ghost = W.Box(page, 0, 0, WIDE - 6, 30, "tabOn", "gold")
    page.ghost:SetFrameStrata("TOOLTIP")
    page.ghost.page = page
    page.ghost.name = W.Text(page.ghost, 6, 0, WIDE - 18, 30, "15 medium", "text", "", "CENTER")
    page.ghost:SetScript("OnUpdate", ghostMoves)
    page.ghost:SetScript("OnHide", function(self)
        self:Hide()
        for _, cell in ipairs(page.cells) do
            cell.glow:Hide()
        end
    end)
    page.ghost:Hide()
    page.nobody = W.Text(page, 18, 250, 690, 60, "16", "soft", L("Nobody is in the raid yet. Invite the players on the right."), "CENTER", true)
    W.Fill(page, 722, 78, 1, 546, "line", "ARTWORK")
    page.missing = W.Text(page, 738, 78, 350, 26, "16 bold", "gold")
    page.rest = W.Table(page, 738, 104, 350, 10, 48, { { "Player", 0.58, "name", sub = "status" }, { "Action", 0.42, "action", button = inviteClick } })
    page.full = W.Text(page, 748, 146, 330, 30, "16", "good", L("Nobody is missing."))
    page.empty = W.Text(page, 60, 250, 1000, 40, "16", "soft", L("The raid team is empty. Click Edit raid team to add players."), "CENTER")
    W.Fill(page, 18, 632, 1080, 1, "line", "ARTWORK")
    page.note = W.Text(page, 18, 640, 520, 44, "15", "soft", "", "LEFT", true)
    page.restore = W.Button(page, 548, 640, 180, 44, "dark", L("Restore groups"), ns.RestoreGroups)
    page.restore.tip = L("Puts everyone back in their remembered group.")
    page.edit = W.Button(page, 928, 640, 170, 44, "dark", "", function()
        editing = not editing
        ns.Refresh()
    end)
    page.tanks = W.Button(page, 738, 640, 180, 44, "dark", "", function() end)
    page.tanks:SetScript("OnUpdate", coverTanks) -- sigue a la ventana si la mueven
    page.tanks:SetScript("OnHide", coverTanks)
    page.add = W.Button(page, 772, 640, 146, 44, "dark", L("Add player"), function(self)
        local entries = guildNames(function(id) return ns.Player(id).team end, function(id) ns.Add("add", { list = { newcomer(id) } }) end)
        if ns.InRaid() then
            table.insert(entries, 1, { text = "|cffffd100" .. L("Add everyone in my raid") .. "|r", click = function()
                local list = {}
                for id in pairs(ns.group) do
                    if ns.members[id] and not ns.Player(id).team then
                        list[#list + 1] = newcomer(id)
                    end
                end
                if #list > 0 then
                    ns.Add("add", { list = list })
                end
            end })
        end
        W.Menu(self, L("Add player"), entries)
    end)
    page.back = W.Button(page, 626, 640, 136, 44, "dark", L("Add back"), function(self)
        local entries = {}
        for id, p in pairs(ns.state.players) do
            if p.left then
                entries[#entries + 1] = { text = ns.Short(id), click = function() ns.Add("add", { list = { newcomer(id) } }) end }
            end
        end
        table.sort(entries, function(a, b) return a.text < b.text end)
        W.Menu(self, L("Add back"), entries)
    end)
end, refresh = function(page)
    local list, count = ns.InviteList()
    local ready = count.fresh + count.online
    page.title:SetText(L("In the raid: %d of %d", count.raid, #list))
    page.info:SetText(L("Ready to invite: %d. Invited: %d. Declined: %d. Offline: %d.", ready, count.invited, count.declined + count.failed, count.offline))
    drawButton(page.start)
    page.all:Say(ready > 0 and L("Invite everyone online (%d)", ready) or L("Nobody left to invite"))
    page.all:Allow(ready > 0)
    page.auto:Say(L(ns.auto and "On" or "Off"))
    page.auto:Style(ns.auto and "green" or "dark")
    local rows, inside, known = {}, {}, {}
    for _, one in ipairs(list) do
        known[one.id] = true
        if one.status == "raid" then
            inside[#inside + 1] = { id = one.id, role = ns.group[one.id] and ns.group[one.id].role or one.p.main }
        else
            local name, color = W.Name(one.id)
            local action = editing and L("Remove") or (one.status == "fresh" or one.status == "online") and L("Invite") or (one.status == "declined" or one.status == "failed") and L("Invite again") or nil
            rows[#rows + 1] = { id = one.id, name = name, nameC = one.status == "offline" and "dim" or color, status = roleMark(one.p.main) .. L(STATUS[one.status][1]), statusC = STATUS[one.status][2],
                action = action, style = editing and "remove" or one.status == "offline" and "dark" or "red", pick = one.status == "fresh" }
        end
    end
    for id, one in pairs(ns.group) do -- quienes están en la raid sin ser del equipo
        if not known[id] and not known[ns.Player(id).id] then
            inside[#inside + 1] = { id = id, role = one.role, guest = true }
        end
    end
    page.rest:Set(rows)
    page.missing:SetText(L("Missing: %d", #rows))
    page.full:SetShown(#rows == 0 and #list > 0)
    page.empty:SetShown(#list == 0 and #inside == 0)
    page.rest:SetShown(#list > 0)
    page.nobody:SetShown(#list > 0 and #inside == 0)
    drawRaid(page, inside)
    page.edit:Say(L(editing and "Done" or "Edit raid team"))
    local tanks, some = #ns.UnmarkedTanks(), false
    for id in pairs(ns.group) do
        some = some or ns.IsTank(id)
    end
    page.tanks.ready = tanks > 0
    page.tanks:Say(tanks > 0 and L("Mark tanks (%d)", tanks) or L(some and ns.InRaid() and ns.group[ns.me] and ns.group[ns.me].rank > 0 and not ns.demo and "Tanks marked" or "Mark tanks"))
    page.tanks:Allow(tanks > 0 and not InCombatLockdown())
    page.tanks.tip = L("Marks the raid's tanks as main tanks. The game asks for a click.")
    page.tanks:SetShown(not editing)
    page.restore:SetShown(not editing)
    page.restore:Allow(#ns.Misplaced() > 0 and not ns.CannotMove())
    coverTanks(page.tanks)
    page.add:SetShown(editing)
    page.back:SetShown(editing)
    local left = false
    for _, p in pairs(ns.state.players) do
        left = left or p.left
    end
    page.back:Allow(left)
    page.note:SetText(L(editing and "Remove players who left. They stop appearing in Raid and Standings, but their history and points are kept."
        or "Drag a player to another group: the addon remembers it. The raid leader's addon makes officers and guild tanks assistants."))
end }

-- Raid check -----------------------------------------------------------------------------
local READY = { ready = { "Ready", "good" }, bad = { "Incomplete", "bad" }, bare = { "No addon", "gp" }, open = { "No data yet", "dim" } }

ns.Tabs.check = { name = "Raid check", officer = true, build = function(page)
    page.title = W.Text(page, 18, 14, 1080, 26, "20 bold", "gold")
    page.info = W.Text(page, 18, 42, 1080, 22, "16", "soft")
    page.table = W.Table(page, 18, 72, 1074, 14, 38, { { "Player", 0.155, "name" }, { "Role", 0.062, "role", color = "soft" }, { "Ilvl", 0.06, "ilvl", color = "gold", sort = "ilvlN" },
        { "Flasks", 0.148, "flask", sort = "flaskN", icons = 4, text = 36 }, { "Combat potions", 0.155, "pot", sort = "potN", icons = 4, text = 56 }, { "Potions", 0.12, "other", icons = 4, text = 12 }, { "Oil", 0.075, "oil", icons = 1, text = 44 },
        { "Missing enchant", 0.12, "miss" }, { "Status", 0.105, "status" } }, function(row) ns.ShowGear(row.id) end)
    page.empty = W.Text(page, 60, 250, 1000, 40, "16", "soft", L("You are not in a raid group."), "CENTER")
    page.note = W.Text(page, 18, 642, 630, 44, "15", "soft", L("Each addon reports its own bags. Health potions in red: too few. In orange: a stronger one exists. Oil: weapon oils, stones or ammo. Own: the class imbues its weapon."), "LEFT", true)
    page.reward = W.Button(page, 668, 642, 230, 42, "green", "", ns.RewardPrepared)
    page.reward.tip = L("EP for everyone who is Ready: enchanted, with flasks, potions and weapon oil. Once per night for each player. The Guild Master sets the amount in Rules.")
    page.remind = W.Button(page, 908, 642, 190, 42, "red", L("Remind them"), function() ns.RemindEnchants(true) end)
end, refresh = function(page)
    local list, n = ns.ReadyList()
    if not ns.InRaid() then
        list = {}
    end
    page.title:SetText(L("Ready: %d of %d players", n.ready, #list))
    page.info:SetText(L("Short on flasks: %d, combat potions: %d, health potions: %d, weapon oil: %d. Missing enchants: %d.", n.flask, n.pot, n.heal, n.oil, n.ench) .. " " .. L("Click a player to see their gear, or Ilvl to sort."))
    local rules, rows = ns.state.rules, {}
    local due, paid = ns.Prepared()
    due = ns.InRaid() and #due or 0
    page.reward:Say(due > 0 and L("Reward %d ready players, +%d", due, rules.ench) or L(next(paid) and "Ready players rewarded" or "Nobody ready to reward"))
    page.reward:Allow(due > 0 and rules.ench > 0)
    for i, one in ipairs(list) do
        local name, color = W.Name(one.id)
        local names = {}
        for k, slot in ipairs(one.miss or {}) do
            names[k] = L(ns.SLOTS[slot])
        end
        local others = one.bags and ns.OtherPotions(one.bags)
        local miss = #names > 0 and table.concat(names, ", ") or nil
        local short = {} -- lo que le falta, al pasar el mouse
        for _, need in ipairs({ { "Flasks", one.flask, rules.flask }, { "Combat potions", one.pot, rules.pot }, { "Health potions", one.heal, rules.heal }, { "Weapon oil or stone", one.bags and not one.bags.x and one.bags.w, rules.oil } }) do
            if need[2] and need[2] < need[3] then
                short[#short + 1] = ("%s: %d / %d"):format(L(need[1]), need[2], need[3])
            end
        end
        if miss then
            short[#short + 1] = L("Missing enchant") .. ": " .. miss
        end
        rows[i] = { id = one.id, ilvl = one.ilvl and ("%.1f"):format(one.ilvl) or "-", ilvlC = not one.ilvl and "dim" or nil, name = name, nameC = color, role = ns.state.players[ns.Player(one.id).id] and ns.Player(one.id).main or one.role or "-",
            flask = one.flask and ("%d / %d"):format(one.flask, rules.flask) or "-", flaskC = not one.flask and "dim" or one.flask >= rules.flask and "good" or "bad",
            pot = one.pot and ("%d / %d"):format(one.pot, rules.pot) or "-", potC = not one.pot and "dim" or one.pot >= rules.pot and "good" or "bad",
            ilvlN = one.ilvl, flaskN = one.flask, potN = one.pot, flaskI = one.bags and ns.ByKind(one.bags.lf), potI = one.bags and ns.ByKind(one.bags.lp), otherI = others,
            oil = not (one.bags and one.bags.w) and "-" or one.bags.x and L("Own") or ("%d / %d"):format(one.bags.w, rules.oil), oilC = not (one.bags and one.bags.w) and "dim" or (one.bags.x or one.bags.w >= rules.oil) and "good" or "bad", oilI = one.bags and one.bags.lw,
            other = others and "" or "-", otherC = "dim",
            miss = miss or L(one.miss and "Complete" or "Not checked yet"), missC = miss and "bad" or one.miss and "good" or "dim", tip = #short > 0 and table.concat(short, "\n") or nil,
            status = paid[ns.Player(one.id).id] and L("Rewarded") or L(READY[one.state][1]), statusC = paid[ns.Player(one.id).id] and "gold" or READY[one.state][2] }
    end
    page.table:Set(rows)
    page.empty:SetShown(#rows == 0)
    page.remind:Allow(n.flask + n.pot + n.heal + n.oil + n.ench > 0 and #rows > 0)
end }

-- Loot -----------------------------------------------------------------------------------
local picked, chosen, typed -- objeto, jugador elegido y costo escrito a mano

local function answerText(a)
    local rules = ns.state.rules
    return a == "minor" and ns.Mark(a) .. " " .. L("Minor (%d%%)", rules.minor) or a == "off" and ns.Mark(a) .. " " .. L("Off-spec (%d%%)", rules.off) or ns.AnswerWords(a)
end

local function lootName(item)
    return item.i or C_Item.GetItemInfo(item.l) or "..."
end
ns.LootName = lootName

local function slotName(link)
    local slot = select(4, C_Item.GetItemInfoInstant(link))
    return slot and slot ~= "" and _G[slot] or L("Tier token")
end

ns.SlotName = slotName

-- Nivel del objeto, en dorado. Vacío mientras el juego lo carga.
local waiting
local function plainLevel(link)
    local level = C_Item.GetDetailedItemLevelInfo(link)
    if not level and not C_Item.GetItemInfo(link) then -- al preguntar por él, el juego lo carga y avisa
        waiting = true
    end
    return level and level > 1 and level or nil
end
ns.ItemLevel = plainLevel
local function itemLevel(link)
    local level = plainLevel(link)
    return level and ("|cffffd100%d|r  "):format(level) or ""
end
ns.On("GET_ITEM_INFO_RECEIVED", function()
    if waiting then
        waiting = nil
        ns.Refresh()
    end
end)

local function shareAnswer(self)
    local item = picked
    local names = {}
    for id in pairs(ns.group) do
        names[#names + 1] = id
    end
    if #names == 0 then
        for id, p in pairs(ns.state.players) do
            if p.team then
                names[#names + 1] = id
            end
        end
    end
    table.sort(names)
    MenuUtil.CreateContextMenu(self, function(_, menu)
        menu:SetScrollMode(420)
        for _, id in ipairs(names) do
            local sub = menu:CreateButton(ns.Short(id))
            for _, a in ipairs({ "up", "minor", "off", "mog", "pass" }) do
                sub:CreateButton(ns.AnswerWords(a), function() ns.AnswerFor(item, id, a) end)
            end
        end
    end)
end

-- Lo que lleva puesto: en rojo si ya es igual o mejor que el objeto, en verde si mejora.
local function wornIcons(links, item)
    local new, list = C_Item.GetDetailedItemLevelInfo(item.l), {}
    for i, link in ipairs(links) do
        local level = C_Item.GetDetailedItemLevelInfo(link)
        waiting = waiting or not level
        list[i] = { link, level or "", level and new and (level >= new and "bad" or "good") or nil }
    end
    return list
end

local function binMenu(owner, item)
    W.Menu(owner, L("Nobody wants it"), { { text = L("Disenchant it"), click = function() ns.Bin(item, "de") end }, { text = L("Send it to the guild bank"), click = function() ns.Bin(item, "bank") end } })
end

-- Vista de todos los objetos juntos. nil: se abre sola si hay más de uno sin entregar.
local whole
local PLAN = { open = { "Not asked yet", "dim" }, none = { "Nobody wants it", "dim" }, tie = { "Tied", "gold" }, many = { "First for %d items", "gp" }, sent = { "Waiting for their choice", "gp" }, ready = { "Ready", "good" } }
local function planClick(row, owner)
    local plan = row.plan
    if plan.act == "award" then
        local one = plan.claim[1]
        ns.Award(plan.item, one.id, one.cost, nil, nil, #plan.top > 1 and L("The others who tied chose another item first.") or nil)
    elseif plan.act == "roll" then
        ns.StartRoll(plan.item)
    elseif plan.act == "bin" then
        binMenu(owner, plan.item)
    elseif plan.act == "ask" then
        local ask, names, seen, list = {}, {}, {}, {}
        for _, other in ipairs(ns.LootPlan()) do -- un clic pregunta a todos los que deben elegir, no solo a los de esta fila
            for _, who in ipairs(other.pending or {}) do
                if not seen[who.id] and (ns.demo or who.id == ns.Player(ns.me).id or ns.HasAddon(who.id)) then
                    seen[who.id] = true
                    ask[#ask + 1], names[#names + 1] = who, ns.Short(who.id)
                end
            end
        end
        if ask[1] then
            list[1] = { text = "|cffffd100" .. L("Ask in their addon: %s", #names > 3 and L("%d players", #names) or table.concat(names, ", ")) .. "|r", click = function()
                for _, who in ipairs(ask) do
                    ns.AskWish(who.id, who.items)
                end
            end }
        end
        for _, who in ipairs(plan.pending) do
            for _, item in ipairs(who.items) do
                list[#list + 1] = { text = L("%s wants %s", ns.Short(who.id), lootName(item)), click = function() ns.SetWish(who.id, item) end }
            end
        end
        W.Menu(owner, L("Which one do they want first?"), list)
    end
end

local function drawPlan(page, plan)
    local rows = {}
    local function who(one)
        local name, color = W.Name(one.id)
        return name, color, ("%.2f PR  %s"):format(one.pr, one.low and one.a ~= "mog" and L("Below minimum") or ns.AnswerWords(one.a))
    end
    for i, one in ipairs(plan) do
        local item, level = one.item, ns.ItemLevel(one.item.l)
        local row = { plan = one, link = item.l, diff = item.diff, item = lootName(item), info = L("%s, %d GP", slotName(item.l), item.p) .. (level and ", " .. L("Ilvl") .. " " .. level or "") }
        local lead = one.claim[1] or one.list[1] -- entre empatados, primero quien lo quiere ahora
        if lead then
            row.first, row.firstC, row.firstS = who(lead)
        end
        local after = one.claim[2]
        for _, other in ipairs(one.list) do
            after = after or other ~= lead and other or nil
        end
        if after then
            row.next, row.nextC, row.nextS = who(after)
        end
        local state = PLAN[one.why]
        row.state = one.why == "wait" and L("Answering, %d s", one.left) or one.why == "after" and L("After %s", lootName(one.other)) or one.why == "many" and (#one.pending > 1 and L("%d must choose", #one.pending) or L(state[1], #one.many)) or L(state[1])
        row.stateC = state and state[2] or "soft"
        row.act = one.act and not ns.Rolling() and L(({ award = "Award", roll = "Roll", ask = "Ask which one", bin = "Choose" })[one.act]) or nil
        row.style = one.act == "ask" and "green" or one.act == "bin" and "dark" or "red"
        row.pick = one.why == "ready"
        rows[i] = row
    end
    page.plan:Set(rows)
    page.planEmpty:SetShown(#rows == 0)
end

ns.Tabs.loot = { name = "Loot", build = function(page)
    page.whole = W.Button(page, 16, 6, 188, 30, "dark", "", function()
        whole = true
        ns.Refresh()
    end)
    page.cards = W.Cards(page, 16, 42, 188, 7, 74, 8, function(item, mouse, card)
        if mouse == "RightButton" then
            if ns.IsOfficer() then
                local list = { { text = L("Remove from the list"), click = function() ns.RemoveLoot(item.loot) end } }
                if not ns.Winner(item.loot) then
                    table.insert(list, 1, { text = L("Nobody wants it"), click = function() binMenu(card, item.loot) end })
                end
                W.Menu(card, nil, list)
            end
        else
            picked, chosen, typed, whole = item.loot, nil, nil, false
            ns.Refresh()
        end
    end)
    page.ask = W.Button(page, 16, 636, 188, 44, "red", "", function()
        if not ns.IsOfficer() then
            ns.ShowQuestion(true)
        elseif #ns.Unasked() > 0 then
            whole = nil
            ns.AskRaid()
        elseif picked then
            ns.AskRaid(picked)
        end
    end)
    W.Fill(page, 220, 0, 1, 690, "line", "ARTWORK")
    page.board = CreateFrame("Frame", nil, page)
    page.board:SetPoint("TOPLEFT", page, "TOPLEFT", 222, 0)
    page.board:SetSize(892, 690)
    W.Text(page.board, 16, 14, 500, 26, "20 bold", "gold", L("All items"))
    page.plan = W.Table(page.board, 16, 46, 858, 11, 50, { { "Item", 0.28, "item", color = "item", art = "link", sub = "info" }, { "First in line", 0.2, "first", sub = "firstS" }, { "Next", 0.2, "next", sub = "nextS" },
        { "Status", 0.16, "state" }, { "Action", 0.16, "act", button = function(row) planClick(row, page.plan) end } }, function(row)
        picked, chosen, typed, whole = row.plan.item, nil, nil, false
        ns.Refresh()
    end)
    page.planEmpty = W.Text(page.board, 16, 120, 858, 30, "16", "soft", L("There is no loot waiting."), "CENTER")
    W.Text(page.board, 16, 636, 858, 44, "15", "soft", L("The order updates after each award. If someone is first or tied for several items, ask which one they want: that one goes first, and the others follow the new order. Click an item to see everyone who wants it."), "LEFT", true)
    local side = W.Panel(page, 0, 0, 1114, 690) -- el detalle de un objeto; se oculta al ver todos
    page.side = side
    page.item = W.Item(side, 237, 16, 280)
    W.Fill(side, 532, 0, 1, 690, "line", "ARTWORK")
    W.Text(side, 551, 14, 300, 26, "20 bold", "gold", L("Who wants it"))
    page.count = W.Text(side, 860, 14, 238, 26, "15", "soft", "", "RIGHT")
    page.table = W.Table(side, 551, 46, 540, 9, 41, { { "Player", 0.195, "name" }, { "Answer", 0.235, "answer" }, { "Equipped", 0.155, "worn", icons = 2, text = 0 }, { "EP / GP", 0.18, "epgp", align = "RIGHT" },
        { "PR", 0.11, "pr", align = "RIGHT", color = "gold", bold = true }, { "If won", 0.125, "after", align = "RIGHT", color = "soft" } }, function(row)
        if ns.IsOfficer() and not ns.Winner(picked) then
            chosen, typed = row.id, nil
            ns.Refresh()
        end
    end)
    page.none = W.Text(side, 561, 88, 520, 30, "16", "soft", "")
    page.note = W.Text(side, 551, 456, 540, 66, "15", "soft", "", "LEFT", true)
    page.hand = W.Button(side, 551, 526, 172, 36, "dark", L("Add an answer by hand"), shareAnswer)
    page.pass = W.Button(side, 1031, 526, 60, 36, "dark", "", function()
        ns.data.collect = ns.data.collect == false
        ns.TellMaster(true)
        ns.Refresh()
    end)
    page.passText = W.Text(side, 726, 526, 296, 36, "15", "text", L("Everyone passes, the leader keeps the loot"), "RIGHT")
    page.master = W.Text(side, 551, 568, 540, 42, "15", "soft", "", "LEFT", true)
    W.Fill(side, 551, 618, 547, 1, "line", "ARTWORK")
    page.status = W.Text(side, 551, 626, 262, 58, "16", "text", "", "LEFT", true)
    page.cost = W.Field(side, 740, 634, 64, 40, "", "RIGHT")
    page.cost:SetNumeric(true)
    page.cost:SetScript("OnEditFocusLost", function(self)
        typed = tonumber(self:GetText())
        ns.Refresh()
    end)
    page.undo = W.Button(side, 814, 634, 86, 44, "dark", L("Undo"), function()
        local won = ns.Winner(picked)
        if won then
            picked.done = nil
            ns.Undo(won)
        end
    end)
    page.award = W.Button(side, 908, 634, 190, 44, "red", "", function()
        local won = ns.Winner(picked)
        if won then
            ns.StartTrade(won.p)
        elseif page.tied then
            ns.StartRoll(picked)
        elseif page.target then
            local item, id, cost = picked, page.target, page.cost:GetText() ~= "" and tonumber(page.cost:GetText()) or 0
            if id ~= page.first then
                ns.AskReason(L("%s is not first in line: %s is. Write why. Everyone will see it in History.", ns.Short(id), ns.Short(page.first)), function(why) ns.Award(item, id, cost, nil, nil, why) end)
            elseif cost ~= page.price then
                ns.AskReason(L("The price is %d GP, not %d. Write why. Everyone will see it in History.", page.price, cost), function(why) ns.Award(item, id, cost, nil, nil, why) end)
            else
                ns.Award(item, id, cost)
            end
        elseif picked then
            binMenu(page.award, picked)
        end
    end)
end, refresh = function(page)
    local cards, night, here = {}, ns.Night(), false
    for i = #ns.data.loot, 1, -1 do
        local item = ns.data.loot[i]
        if item.d == night or not ns.Winner(item) then
            local won = ns.Winner(item)
            here = here or item == picked
            local left = ns.TradeLeft(item)
            local time = left and (left > 0 and L("%d min", left) or L("too late to trade"))
            local state = won and (won.p and L(item.done and "Delivered to %s" or "Awarded to %s", ns.Short(won.p)) or L(ns.BIN[won.to])) or L(item.asked and "Not awarded yet" or "Not asked yet")
            cards[#cards + 1] = { loot = item, name = lootName(item), color = "item", info = itemLevel(item.l) .. L("%s, %d GP", slotName(item.l), item.p),
                more = state .. (time and ", " .. (left <= 30 and "|cffffb37a" .. time .. "|r" or time) or "") }
        end
    end
    if not here then
        picked, chosen, typed = cards[1] and cards[1].loot, nil, nil
    end
    for _, card in ipairs(cards) do
        card.pick = card.loot == picked
    end
    page.cards:Set(cards)
    local officer, open = ns.IsOfficer(), #ns.Unasked()
    local plan = officer and ns.LootPlan() or {}
    local board = officer and whole ~= false and (whole or #plan > 1)
    page.whole:Say(officer and L("All items (%d)", #plan) or L("Boss loot"))
    page.whole:Allow(officer)
    page.whole:Style(board and "red" or "dark")
    page.board:SetShown(board and true or false)
    page.side:SetShown(not board)
    if board then
        drawPlan(page, plan)
    end
    local wait = picked and ns.WaitLeft(picked) or 0
    local again = open == 0 and picked and picked.asked and not ns.Winner(picked)
    page.ask:Say(not officer and L("Change my answer") or again and L("Ask again") or L("Ask the raid (%d)", open))
    page.ask:Allow(not officer or ns.InRaid() and (open > 0 or again and wait == 0))
    page.hand:SetShown(officer)
    page.pass:SetShown(officer)
    page.passText:SetShown(officer)
    if page.shownItem ~= picked then
        page.shownItem = picked
        page.item:Item(picked and picked.l, picked and picked.diff)
    end
    local master = ns.Master()
    page.pass:Say(L(ns.data.collect ~= false and "On" or "Off"))
    page.pass:Style(ns.data.collect ~= false and "green" or "dark")
    page.pass:Allow(not ns.InRaid() or ns.AmLeader())
    page.pass.tip = L("Only the raid leader can change this.")
    page.master:SetText(master and L("Loot goes to %s. Everyone with the addon passes.", ns.Short(master))
        or L(ns.data.collect == false and "Automatic passing is off." or "Automatic passing is off: the raid leader needs to be an officer with the addon."))
    page.note:SetText(L("Upgrades for the main role come first, then minor upgrades, then off-spec. Within each group, the highest PR wins. Players below %d EP go last.", ns.state.rules.min))
    local rows, won = {}, picked and ns.Winner(picked)
    local list, total = {}, 0
    if picked then
        list, total = ns.Candidates(picked)
    end
    -- Sin elegir a mano, siempre quien va primero ahora mismo: el orden cambia con cada respuesta.
    local target, pick = chosen, nil
    if not target and not won and list[1] then
        target = list[1].id
    end
    -- Empate en el primer lugar: lo decide una tirada, salvo que se elija a alguien de fuera del empate.
    local tied, among = picked and not won and ns.Tied(picked) or nil, false
    for _, one in ipairs(tied or {}) do
        among = among or one.id == target
    end
    tied = among and tied or nil
    local rolling = ns.Rolling()
    page.tied = tied
    page.target, page.first, page.price = target, list[1] and list[1].id, nil
    for i, c in ipairs(list) do
        local name, color = W.Name(c.id)
        local mark = won and won.p and ns.Player(won.p).id == c.id or false
        rows[i] = { id = c.id, name = name, nameC = color, answer = c.low and c.a ~= "mog" and L("Below minimum") or answerText(c.a), epgp = ("%d / %d"):format(c.ep, c.gp), wornI = wornIcons(c.eq, picked), pr = ("%.2f"):format(c.pr),
            after = mark and L("Won") or ("%.2f"):format(c.after), pick = mark or not won and (c.id == target or tied and i <= #tied) }
        if c.id == target then
            pick = c
            page.price = c.cost
        end
    end
    page.table:Set(rows)
    page.none:SetText(not picked and L("Loot from raid bosses appears here. You can also write /epgp add and shift-click an item.") or #rows == 0 and L("Nobody has asked for it yet.") or "")
    -- Quien va primero en varios objetos baja al ganar uno: se avisa antes de entregar.
    local also = officer and picked and not won and list[1] and list[1].cost > 0 and ns.AlsoFirst(picked, list[1].id) or {}
    if won and won.p and #rows > 0 then
        page.note:SetText(L("This is the order when it was awarded. The winner's PR went down afterwards."))
    elseif #also > 0 then
        local names = {}
        for i, item in ipairs(also) do
            names[i] = lootName(item)
        end
        local want = ns.Wish(list[1].id)
        page.note:SetText(want and L("%s wants %s first.", ns.Short(list[1].id), lootName(want)) or L("%s is also first for %s. After winning one, their PR drops to %.2f and the rest goes by the new order. Ask which one they prefer in All items.", ns.Short(list[1].id), table.concat(names, ", ", 1, math.min(2, #names)) .. (#names > 2 and ", +" .. #names - 2 or ""), list[1].after))
    end
    page.note:SetTextColor(W.rgb(#also > 0 and "gp" or "soft"))
    local size = 0
    for _ in pairs(ns.group) do
        size = size + 1
    end
    page.count:SetText(picked and size > 0 and L("%d of %d answered", total, size) .. (wait > 0 and (", %d s"):format(wait) or "") or "")
    page.hand:Allow(picked and not won)
    page.undo:Allow(won)
    page.undo:SetShown(officer)
    page.cost.box:SetShown(pick ~= nil and not won and not tied and not rolling and officer and wait == 0)
    page.award:SetShown(officer or won and won.p and #ns.ToDeliver(won.p) > 0 and not picked.done or false)
    if won and not won.p then
        page.status:SetText(L(ns.BIN[won.to]))
        page.award:Say(L("Awarded"))
        page.award:Allow(false)
    elseif won then
        local mine = #ns.ToDeliver(won.p) > 0 and not picked.done
        page.status:SetText(L(mine and "%s won it for %d GP. Open a trade: the item goes in by itself." or "%s won it for %d GP.", ns.Short(won.p), won.v))
        page.award:Say(mine and L("Trade with %s", ns.Short(won.p)) or L("Awarded"))
        page.award:Allow(mine and ns.group[won.p])
    elseif rolling then
        local got = 0
        for _ in pairs(rolling.got) do
            got = got + 1
        end
        page.status:SetText(L("Rolling for %s: %d of %d.", rolling.i or "", got, #rolling.w))
        page.award:Say(L("Roll in progress"))
        page.award:Allow(false)
    elseif wait > 0 then
        page.status:SetText(L("The raid is still answering."))
        page.award:Say(L("Wait %d s", wait))
        page.award:Allow(false)
    elseif tied then
        page.status:SetText(L("%d players are tied. A roll decides who gets it.", #tied))
        page.award:Say(L("Roll between %d players", #tied))
        page.award:Allow(ns.InRaid())
    elseif pick and not officer then
        page.status:SetText(L("First in line: %s.", ns.Short(pick.id)))
    elseif pick then
        page.status:SetText(L("Selected: %s. Cost in GP:", ns.Short(pick.id)))
        if not page.cost:HasFocus() then
            page.cost:SetText(tostring(typed or pick.cost))
        end
        page.award:Say(L("Award to %s", ns.Short(pick.id)))
        page.award:Allow(true)
    else
        page.status:SetText("")
        page.award:Say(L(picked and picked.asked and "Nobody wants it" or "Award"))
        page.award:Allow(picked and picked.asked)
    end
    page.status:SetWidth((won or tied or rolling or wait > 0 or not officer) and 255 or 180)
end }

C_Timer.NewTicker(1, function() -- cuenta regresiva de las respuestas
    if picked and picked.till and ns.WindowShown() and GetServerTime() <= picked.till + 1 then
        ns.Fire("LOOT")
    end
end)

-- Raid night -----------------------------------------------------------------------------
local REASONS = { first = "First kill", shot = "First pull kill", time = "On time", stay = "Time in the raid", boss = "Boss kill", prog = "Progress", ["end"] = "Stayed to the end", ench = "Came prepared", fix = "Correction" }
ns.REASONS = REASONS
-- Ícono de cada motivo de puntos.
function ns.PointsIcon(e)
    local key = e.k == "ep" and e.r or e.k == "gp" and not e.l and not e.i and "fix" or e.k == "raid" and (e.on and "start" or "stop") or (e.k == "boss" or e.k == "decay") and e.k
    return key and (REASONS[key] or key == "decay" or key == "start" or key == "stop") and ns.Icon(key) or nil
end

ns.Tabs.night = { name = "Raid night", officer = true, build = function(page)
    W.Text(page, 18, 14, 740, 26, "18 bold", "gold", L("EP tonight"))
    page.events = W.Table(page, 18, 44, 748, 6, 41, { { "Time", 0.1, "at" }, { "Reason", 0.5, "why", art = "art", slide = true }, { "Player", 0.22, "who" }, { "EP", 0.18, "ep", align = "RIGHT", color = "good" } }, function(row)
        if row.e.k == "boss" then
            ns.OpenGuide(row.e.enc, row.e.name, row.e.diff)
        end
    end)
    page.nothing = W.Text(page, 28, 84, 700, 30, "16", "soft", L("Nothing yet tonight."))
    W.Fill(page, 18, 336, 756, 1, "line", "ARTWORK")
    page.title = W.Text(page, 18, 348, 740, 26, "18 bold", "gold")
    page.enchants = W.Table(page, 18, 378, 748, 5, 41, { { "Player", 0.26, "name" }, { "Missing enchant", 0.42, "miss" }, { "Status", 0.32, "status", color = "soft" } })
    page.reward = W.Button(page, 18, 632, 220, 44, "red", L("Reward for being ready"), function() ns.OpenTab("check") end)
    page.reward.tip = L("Opens Raid check: the reward asks for enchants, flasks, potions and weapon oil.")
    page.remind = W.Button(page, 248, 632, 130, 44, "dark", L("Remind them"), ns.RemindEnchants)
    local x = 798
    page.start = raidButton(page, x, 14, 300)
    W.Text(page, x, 66, 300, 22, "15 medium", "soft", L("Give EP to the whole raid"))
    page.give = {}
    for i, one in ipairs({ { "time", "On time, +%d" }, { "boss", "Boss kill, +%d" }, { "shot", "First pull kill, +%d" }, { "prog", "Progress, +%d" }, { "end", "Stayed to the end, +%d" } }) do
        local button = W.Button(page, x, 88 + (i - 1) * 33, 300, 30, "red", "", function() ns.GiveRaid(one[1]) end)
        page.give[i] = { button, one[1], one[2] }
    end
    page.auto = W.Text(page, x, 252, 300, 70, "15", "soft", "", "LEFT", true)
    W.Text(page, x, 324, 300, 22, "15 medium", "soft", L("On standby (same EP)"))
    page.bench = W.Cards(page, x, 350, 288, 3, 34, 4, function(item) ns.SetStandby(item.id, false) end)
    page.nobody = W.Text(page, x, 350, 288, 34, "16", "soft", L("Nobody"))
    page.add = W.Button(page, x, 468, 300, 40, "dark", L("Add to standby"), function(self)
        local bench = {}
        for _, id in ipairs(ns.Standby()) do
            bench[id] = true
        end
        local entries = {}
        for id, p in pairs(ns.state.players) do
            if p.team and not bench[id] and not ns.group[id] then
                entries[#entries + 1] = { text = ns.Short(id), click = function() ns.SetStandby(id, true) end }
            end
        end
        table.sort(entries, function(a, b) return a.text < b.text end)
        W.Menu(self, L("Add to standby"), entries)
    end)
    page.bare = W.Text(page, x, 526, 300, 22, "15 medium", "soft")
    page.names = W.Text(page, x, 552, 300, 72, "16", "gp", "", "LEFT", true)
    page.tell = W.Button(page, x, 632, 300, 44, "dark", L("Tell them again"), function() ns.WarnWithoutAddon(true) end)
end, refresh = function(page)
    local rows, night = {}, ns.Night()
    for i = #ns.state.log, 1, -1 do
        local e = ns.state.log[i]
        if (e.k == "ep" or e.k == "boss") and e.d == night and not ns.state.undone[ns.EntryId(e)] then
            local d = ns.Date(e.t)
            rows[#rows + 1] = { e = e, tip = e.k == "boss" and L("Click: see this boss in the Adventure Guide") or nil, art = ns.PointsIcon(e), at = ("%02d:%02d"):format(d.hour, d.min), why = e.k == "boss" and L("Boss kill: %s", e.name) or e.r == "first" and e.x and L("First kill: %s", e.x) or L(REASONS[e.r] or e.r),
                who = #e.w == 1 and e.k == "ep" and ns.Short(e.w[1]) or L("%d players", #e.w + (e.b and #e.b or 0)), ep = ("%+d"):format(e.v) }
        end
    end
    page.events:Set(rows)
    page.nothing:SetShown(#rows == 0)
    for _, one in ipairs(page.give) do
        one[1]:Say(ns.Mark(one[2]) .. "  " .. L(one[3], ns.state.rules[one[2]]))
        one[1]:Allow(next(ns.group))
    end
    local rules = ns.state.rules
    local _, next_ = ns.StayTurn()
    drawButton(page.start)
    page.auto:SetText(not ns.Running() and L("The raid is not running: nothing is added automatically.") or next_
        and L("On time, boss kills and +%d EP every %d minutes are added automatically.", rules.stay, rules.every) .. " " .. L("Next: %s server time.", ns.TurnClock(next_))
        or L("On time and boss kills are added automatically."))
    local done, bad, open = ns.EnchantList()
    page.title:SetText(L("Enchants: %d of %d players have everything", #done, #done + #bad + #open))
    local list = {}
    for _, one in ipairs(bad) do
        local names = {}
        for i, slot in ipairs(one.miss) do
            names[i] = L(ns.SLOTS[slot])
        end
        local name, color = W.Name(one.id)
        list[#list + 1] = { name = name, nameC = color, miss = table.concat(names, ", "), status = L(ns.enchants[one.id].seen and "Checked" or "Reported by their addon") }
    end
    for _, id in ipairs(open) do
        local name, color = W.Name(id)
        list[#list + 1] = { name = name, nameC = color, miss = L("Not checked yet"), missC = "dim", status = L("Get closer to check") }
    end
    page.enchants:Set(list)
    page.remind:Allow(#bad > 0)
    local bench = {}
    for _, id in ipairs(ns.Standby()) do
        local name, color = W.Name(id)
        bench[#bench + 1] = { id = id, name = name, nameC = color, side = L("Remove") }
    end
    page.bench:Set(bench)
    page.nobody:SetShown(#bench == 0)
    local bare = ns.InRaid() and ns.WithoutAddon() or {}
    local names = {}
    for i, id in ipairs(bare) do
        names[i] = ns.Short(id)
    end
    page.bare:SetText(ns.InRaid() and (#bare > 0 and L("Addon not active: %d", #bare) or L("Everyone has the addon active.")) or "")
    page.names:SetText(table.concat(names, ", "))
    page.tell:SetShown(#bare > 0)
end }
