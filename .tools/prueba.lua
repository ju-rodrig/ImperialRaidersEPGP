-- Prueba fuera del juego. Uso: lua5.1 .tools/prueba.lua (lógica) o lua5.1 .tools/prueba.lua <carpeta> <ruta de media> (dibujos)
local G = dofile(".tools/juego.lua")
local function member(n, rank, cls, role, realm, more) local t = more or {}; t.rank, t.cls, t.role, t.realm = rank, cls, role, realm; G.guild[n .. "-" .. realm] = t end
local Q, A = "Quel'Thalas", "Azralon"
Q = "QuelThalas"
member("Boss", 0, "WARRIOR", "TANK", Q)
member("Mira", 1, "PRIEST", "HEALER", Q)
member("Tomas", 1, "MAGE", "DAMAGER", A)
member("Lyn", 2, "DRUID", "DAMAGER", A, { locale = "esES", missing = { [1] = true, [11] = true } })
member("Kael", 2, "ROGUE", "DAMAGER", Q, { ilvl = 280, missing = { [17] = true } })
member("Nadie", 2, "PALADIN", "HEALER", Q)
member("Viejo", 2, "MAGE", "DAMAGER", Q, { online = false })
local n = 0
local function ok(v, what) n = n + 1; if not v then error("FALLA " .. n .. ": " .. what, 2) end end
local function detail(c, id) for _, o in ipairs(c.objects) do if o.item and o.item.loot and o.item.more and (not id or o.item.loot.id == id) and o:IsVisible() then o.scripts.OnClick(o, "LeftButton"); G.Run(1); return end end error("no hay tarjeta", 2) end
local function eq(a, b, what) ok(a == b, what .. ": " .. tostring(a) .. " en vez de " .. tostring(b)) end
local BOSS, MIRA, TOMAS, LYN, KAEL, NADIE, VIEJO = "Boss-" .. Q, "Mira-" .. Q, "Tomas-" .. A, "Lyn-" .. A, "Kael-" .. Q, "Nadie-" .. Q, "Viejo-" .. Q

local boss, mira, lyn = G.Client(BOSS), G.Client(MIRA), G.Client(LYN)
G.Run(130)
if not arg[1] then
eq(boss.ns.state.rules.tz, -180, "zona horaria del GM"); eq(lyn.ns.state.rules.tz, -180, "llega a la raider")
ok(boss.ns.IsOfficer() and mira.ns.IsOfficer() and not lyn.ns.IsOfficer(), "rangos")
eq(lyn.ns.Add("ep", { w = { LYN }, v = 999, r = "fix" }), nil, "una raider no agrega puntos")
eq(mira.ns.Add("rules", { set = { boss = 99 } }), nil, "un officer no cambia reglas")
-- addon modificado: raider que envía puntos, officer que envía reglas, y datos dañinos
lyn.ns.Send("GUILD", "E", { e = { { s = LYN .. "#a", n = 1, t = G.now, k = "ep", w = { LYN }, v = 9999, r = "fix" } } }, true)
mira.ns.Send("GUILD", "E", { e = { { s = MIRA .. "#b", n = 1, t = G.now, k = "rules", set = { boss = 999 } }, { s = BOSS .. "#c", n = 1, t = G.now, k = "gp", p = LYN, v = 1, l = "item:1|Hx|h" }, { s = MIRA .. "#b", n = 2, t = G.now, k = "nada" } } }, true)
G.Run(5)
eq(boss.ns.Player(LYN).ep, 0, "puntos falsos rechazados"); eq(boss.ns.state.rules.boss, 40, "reglas falsas rechazadas"); eq(boss.ns.state.players[LYN], nil, "enlace dañino rechazado")

-- equipo e invitaciones, con otro servidor
mira.ns.Add("add", { list = { { p = BOSS, c = "WARRIOR", m = "Tank" }, { p = MIRA, c = "PRIEST", m = "Healer" }, { p = TOMAS, c = "MAGE", m = "DPS" }, { p = LYN, c = "DRUID", m = "DPS" }, { p = KAEL, c = "ROGUE", m = "DPS" }, { p = VIEJO, c = "MAGE", m = "DPS" } } })
G.Run(3)
eq(#boss.ns.Standings(), 6, "equipo recibido")
G.raid = { BOSS }; G.All("GROUP_ROSTER_UPDATE")
boss.ns.InviteOnline(); G.Run(5)
table.sort(boss.invites); eq(table.concat(boss.invites, " "), table.concat({ KAEL, LYN, MIRA, TOMAS }, " "), "invita solo a conectados, con servidor")
boss.fire("CHAT_MSG_SYSTEM", "Kael declines your group invitation."); eq(boss.ns.invited[KAEL], "declined", "rechazo")
G.guild[VIEJO].online = true; boss.ns.auto = true; boss.invites = {}; boss.fire("GUILD_ROSTER_UPDATE"); G.Run(3)
eq(boss.invites[1], VIEJO, "invita al conectarse"); eq(#boss.invites, 1, "no insiste con quien rechazó")
boss.ns.auto = false
boss.fire("INVITE_TRAVEL_PASS_CONFIRMATION", "Tomas", "g", true, false); eq(boss.travel, "Tomas", "confirma la invitación entre servidores")
G.Run(10); boss.travel = nil; boss.fire("INVITE_TRAVEL_PASS_CONFIRMATION", "Otro", "g"); eq(boss.travel, nil, "no confirma invitaciones ajenas")
boss.invites = {}; mira.ns.Invite({ TOMAS }); G.Run(5); eq(boss.invites[1], TOMAS, "officer fuera del grupo pide al líder")

-- la raid
lyn.coated = false; G.raid = { BOSS, MIRA, TOMAS, LYN, KAEL }; G.All("GROUP_ROSTER_UPDATE"); G.Run(30)
table.sort(boss.promoted); eq(table.concat(boss.promoted, " "), MIRA .. " " .. TOMAS, "solo los officers, aún sin otro tank")
do -- marcar tanks con el botón seguro
    local was, count = G.guild[LYN].role, #boss.promoted; G.guild[LYN].role = "TANK"; G.All("GROUP_ROSTER_UPDATE"); G.Run(1); eq(#boss.promoted, count + 1, "tank asistente"); G.All("GROUP_ROSTER_UPDATE"); G.Run(1); eq(#boss.promoted, count + 1, "una sola vez")
    boss.ns.ShowWindow("inv"); G.Run(1); local b, list = boss.env.ImperialRaidersEPGPMarkTanks, boss.ns.UnmarkedTanks(); ok(#list > 0 and b.shown, "botón seguro encima"); eq(b.parent, boss.env.UIParent, "suelto")
    b.scripts.PreClick(b); ok(b.attr.macrotext:find("/maintank [@raid4]", 1, true), "macro: " .. b.attr.macrotext); ok(#b.attr.macrotext < 256, "largo")
    G.All("PLAYER_REGEN_DISABLED"); ok(not b.shown, "se quita al pelear"); G.combat = true; boss.ns.Refresh(); G.Run(1); ok(not b.shown, "sigue quitado"); G.combat = false; G.All("PLAYER_REGEN_ENABLED"); G.Run(1)
    boss.ns.ShowWindow("inv"); G.Run(1); ok(b.shown, "vuelve"); G.marked = {}; for _, id in ipairs(list) do G.marked[id] = true end; G.All("GROUP_ROSTER_UPDATE"); G.Run(1); eq(#boss.ns.UnmarkedTanks(), 0, "marcados"); ok(boss.shows("Tanks marked") and not b.shown, "ya marcados")
    eq(#lyn.ns.UnmarkedTanks(), 0, "un raider no marca"); G.marked, G.guild[LYN].role = nil, was; G.All("GROUP_ROSTER_UPDATE"); G.Run(1); boss.ns.ToggleWindow(); ok(not b.shown, "cerrada")
end
eq(#boss.ns.WithoutAddon(), 0, "todavía no acusa"); G.Run(40)
eq(table.concat(boss.ns.WithoutAddon(), " "), KAEL .. " " .. TOMAS, "quién no tiene el addon")
eq(#G.whispers, 2, "un aviso a cada uno"); G.Run(300); eq(#G.whispers, 2, "no repite")
do -- aviso al entrar
    local function all() return lyn.shows("Te falta algo para la raid") and lyn.shows("Frascos") and lyn.shows("Pociones de combate") and lyn.shows("Pociones de vida") and lyn.shows("Aceite o piedra") end
    ok(all(), "al entrar avisa de todo"); if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/entrada.html", {}) end
    local function close() for _, o in ipairs(lyn.objects) do if o.rows and o.note and #o.rows == 13 and o:IsVisible() then o:Hide() end end end
    close(); G.Run(20); ok(not all(), "cerrado a mano, no insiste"); lyn.fire("PLAYER_ENTERING_WORLD"); G.Run(6); ok(all(), "otra vez al cruzar el portal"); close(); lyn.fire("PLAYER_ENTERING_WORLD"); G.Run(6); ok(not all(), "una sola vez por noche")
    lyn.coated = true; lyn.ns.warnAll(); lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); ok(lyn.shows("Te falta algo para la raid") and not lyn.shows("Aceite o piedra"), "con el aceite puesto ya no lo pide")
end
ok(boss.ns.IsRunner() and not mira.ns.IsRunner(), "solo uno lleva la raid")
-- hora: 21:00 en UTC-3
local d = os.date("!*t", G.now - 10800); local wait = (1260 - d.hour * 60 - d.min) % 1440 * 60; G.Jump(wait - 600); G.Run(300); ok(not boss.ns.Running(), "sin iniciar"); eq(lyn.ns.StartRaid(), nil, "una raider no la inicia"); boss.ns.ShowWindow("inv"); G.Run(1); boss.click("Start raid"); G.Run(3); ok(lyn.ns.Running() and boss.shows("End raid"), "iniciada para todos"); eq(boss.said[1], "Raid started, EP is running / Raid iniciada, ya corren los EP", "aviso en la raid"); ok(not lyn.said and not mira.said, "lo escribe uno solo"); boss.ns.ToggleWindow(); eq(lyn.ns.Player(LYN).ep, 0, "antes de la hora, nada"); G.Run(420)
eq(lyn.ns.Player(LYN).ep, 50, "EP a la hora, una vez"); G.Run(600); eq(mira.ns.Player(LYN).ep, 50, "no se repite")
-- jefe, con mensajes bloqueados
mira.ns.SetStandby(VIEJO, true); G.Run(2)
for _, rule in ipairs(boss.ns.RULES) do if rule[1]:find("^first") then rule[3] = 0 end end boss.ns.Changed(); G.Run(1) -- el first kill se prueba en su bloque
G.lock = true; G.All("ENCOUNTER_START", 3001, "Imperator Averzian", 15); G.All("ENCOUNTER_END", 3001, "Imperator Averzian", 15, 20, 0); G.All("ENCOUNTER_START", 3001, "Imperator Averzian", 15); G.All("ENCOUNTER_END", 3001, "Imperator Averzian", 15, 20, 1)
local heard = #boss.said; ok(table.concat(boss.said, "\n"):find("+50 EP: on time / a la hora (", 1, true), "a la hora, en el chat")
G.Run(5); eq(lyn.ns.Player(LYN).ep, 50, "bloqueado: aún no llega"); eq(#boss.said, heard, "ni se habla en la pelea"); G.lock = false; G.Run(10)
eq(boss.said[heard + 1], "+40 EP: Imperator Averzian (Heroic). boss kill / jefe 40", "el jefe, al terminar el bloqueo")
eq(lyn.ns.Player(LYN).ep, 90, "EP del jefe"); eq(lyn.ns.Player(VIEJO).ep, 40, "banca, mismo EP"); eq(lyn.ns.Nights()[1].bosses[1].e.pulls, 2, "pulls")
G.All("ENCOUNTER_END", 3002, "LFR", 17, 20, 1); G.Run(3); eq(#boss.ns.Nights()[1].bosses, 1, "el buscador no cuenta")
-- botín: todos pasan, el líder tira
local CROWN, TRINKET = "|cffa335ee|Hitem:101:::::::1:90:250::5:1:9999|h[Crown of the Fallen Star]|h|r", "|cffa335ee|Hitem:102:::::::1:90:250::5:1:9999|h[Starving Void Trinket]|h|r"
G.roll = { [1] = CROWN, [2] = TRINKET }
G.All("START_LOOT_ROLL", 1); G.All("START_LOOT_ROLL", 2); G.Run(1)
eq(boss.rolls[1], 1, "el líder tira necesidad"); eq(boss.confirmed, 1, "confirma"); eq(mira.rolls[1], 0, "officer pasa"); eq(lyn.rolls[2], 0, "raider pasa")
G.All("ENCOUNTER_LOOT_RECEIVED", 3001, 101, CROWN, 1, "Boss", "WARRIOR"); G.All("ENCOUNTER_LOOT_RECEIVED", 3001, 102, TRINKET, 1, "Boss", "WARRIOR")
eq(#boss.ns.data.loot, 2, "sin duplicados"); eq(boss.ns.data.loot[1].p, 130, "precio heroico"); eq(boss.ns.data.loot[2].p, 163, "abalorio")
boss.ns.AskRaid(); G.Run(3)
eq(#mira.ns.data.loot, 2, "el otro officer no duplica"); eq(#lyn.ns.questions, 2, "pregunta a la raider")
ok(lyn.shows("¿Quieres este objeto?"), "ventana en español")
ok(lyn.shows("Llevas puesto") and lyn.shows("Helm of the Fallen Star"), "lo que lleva puesto"); ok(lyn.shows("Elige una respuesta"), "sin elegir"); do local q = lyn.ns.questions[1]; lyn.click("Mejora, 130 GP"); eq(q.mine, nil, "elegir no envía"); ok(lyn.shows("Todavía no se envió"), "lo dice"); lyn.click("Pasar"); lyn.click("Mejora, 130 GP"); G.Run(1); do -- ¿es mejora?
            local id = tonumber(q.l:match("item:(%d+)")); local mine = tonumber(lyn.ns.Wearing(q.l)[1]:match("item:(%d+)"))
            local function case(new, old, head, more) G.grade[id], G.grade[mine] = new, old; lyn.ns.Fire("QUESTION"); ok(lyn.shows(head), head); ok(lyn.shows(more), more) end
            case({ 308, 321, 1, "Hero" }, { 289, 308, 1, "Champion" }, "Mejora: +19 de nivel", "Normal > Heroico. Llega a 321, el tuyo a 308")
            if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/mejora.html", {}) end
            case({ 305, 321, 1, "Hero" }, { 308, 308, 6, "Champion" }, "Mejor cuando lo subas (-3 hoy)", "Normal > Heroico"); if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/luego.html", {}) end
            case({ 289, 308, 1, "Champion" }, { 305, 321, 1, "Héroe" }, "No es mejora: -16 de nivel", "Heroico > Normal"); case({ 305, 321, 1, "Hero" }, { 305, 321, 1, "Hero" }, "Mismo nivel", "Ambos Heroico")
            local real = lyn.ns.Wearing; lyn.ns.Wearing = function() return {}, true end; eq((lyn.ns.Compare(q.l)), "empty", "ranura vacía"); lyn.ns.Wearing = function() return {}, false end; eq(lyn.ns.Compare(q.l), nil, "ficha de tier"); lyn.ns.Wearing = real
            G.grade = {}; lyn.ns.Fire("QUESTION")
        end; ok(lyn.shows("Confirmar: Mejora, 130 GP"), "se puede cambiar antes"); if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/confirma.html", {}) end; lyn.click("Confirmar: Mejora, 130 GP"); eq(q.mine, "up", "confirmado") end
ok(lyn.shows("Elige una respuesta"), "el siguiente empieza sin elegir"); lyn.click("Pasar"); lyn.click("Confirmar: Pasar"); ok(not lyn.shows("¿Quieres este objeto?"), "se cierra al responder")
G.Run(3)
boss.ns.AnswerFor(boss.ns.data.loot[1], KAEL, "minor"); boss.ns.AnswerFor(boss.ns.data.loot[1], TOMAS, "mog")
local item = boss.ns.data.loot[1]
local list, total = boss.ns.Candidates(item); eq(list[1].id, LYN, "mejora primero"); eq(list[2].cost, 65, "menor, mitad"); eq(list[3].cost, 0, "transfiguración gratis"); eq(total, 3, "respuestas")
mira.ns.Award(mira.ns.data.loot[1], LYN, 130); G.Run(3)
G.Run(2); do local who = boss.ns.Author(boss.ns.Winner(item)) == BOSS and boss or mira; local last = who.said and who.said[#who.said] or "nada"; ok(last:find(boss.ns.Short(LYN), 1, true) == 1 and last:find(" wins / gana .+%(upgrade / mejora, PR [%d.]+, 130 GP%)$"), "ganadora en el chat: " .. last) end ok(not table.concat(lyn.printed or {}, " "):find("130 GP"), "sin aviso privado"); eq(boss.ns.Winner(item).p, LYN, "ganadora"); eq(lyn.ns.GP(lyn.ns.Player(LYN)), 230, "GP cobrado"); eq(boss.ns.Award(item, KAEL, 65), nil, "no se entrega dos veces")
-- comercio: entra la copia que se puede comerciar, no la propia ligada
boss.bags = { { link = CROWN, bound = true }, { link = CROWN:gsub(":250:", ":71:"), bound = true, timer = true } }
boss.partner = KAEL; boss.env.TradeFrame.shown = true; boss.fire("TRADE_SHOW"); G.Run(2); eq(boss.trades[1], nil, "a otro jugador no le pone nada")
boss.partner = LYN; boss.fire("TRADE_SHOW"); G.Run(2); eq(boss.trades[1], 2, "el objeto entra solo al comercio")
boss.env.TradeFrame.shown = false; boss.fire("TRADE_CLOSED"); boss.fire("UI_INFO_MESSAGE", 1, "Trade complete."); ok(item.done, "entregado"); eq(#boss.ns.ToDeliver(), 0, "nada pendiente")
-- deshacer y volver a entregar
mira.ns.Undo(mira.ns.Winner(mira.ns.data.loot[1])); G.Run(3); eq(lyn.ns.GP(lyn.ns.Player(LYN)), 100, "deshecho"); eq(boss.ns.Winner(item), nil, "queda libre")
boss.ns.Award(item, LYN, 130); G.Run(3); eq(#lyn.ns.Won(LYN), 1, "ganó uno"); eq(#lyn.ns.Nights()[1].bosses[1].drops, 1, "el objeto queda en su jefe")
-- el líder lo apaga: nadie pasa
boss.ns.data.collect = false; boss.ns.TellMaster(true); G.Run(2); lyn.rolls, boss.rolls = {}, {}; G.All("START_LOOT_ROLL", 1); G.Run(1); eq(lyn.rolls[1], nil, "apagado: no pasa"); eq(boss.rolls[1], nil, "ni tira")
boss.ns.data.collect = true; boss.ns.TellMaster(true); G.Run(2)
-- líder que no es officer
G.raid = { KAEL, BOSS, MIRA, TOMAS, LYN }; G.All("GROUP_ROSTER_UPDATE"); G.All("START_LOOT_ROLL", 1); G.Run(8); eq(lyn.rolls[1], nil, "líder sin rango: nadie pasa")
G.raid = { BOSS, MIRA, TOMAS, LYN, KAEL }; G.All("GROUP_ROSTER_UPDATE"); G.Run(20)
-- encantamientos
ok(lyn.shows("Te faltan 2 encantamientos"), "aviso a la jugadora")
boss.ns.ShowWindow("night"); G.guild[TOMAS].far = true; G.Run(40)
local done, bad, open = boss.ns.EnchantList(); eq(#done, 3, "completos: el escudo no cuenta"); eq(#bad, 1, "le falta a Lyn"); eq(#open, 1, "Tomas lejos, sin comprobar")
eq(#boss.ns.Prepared(), 0, "encantado sin frascos ni pociones: no"); do local was = {}; for _, id in ipairs({ BOSS, MIRA, LYN }) do was[id] = boss.ns.ready[id] or false; boss.ns.ready[id] = { f = 2, p = 20, h = { 1, id == MIRA and 19 or 20 }, lf = {}, lp = {} } end
    eq(table.concat(boss.ns.Prepared(), " "), BOSS, "Mira con 19 de vida y Lyn sin encantar no entran"); boss.ns.ready[MIRA].h[2] = 20; local ep = lyn.ns.Player(MIRA).ep; eq(boss.ns.RewardPrepared(), 2, "premia a los listos"); G.Run(1); eq(boss.ns.RewardPrepared(), 0, "una vez por noche"); eq(lyn.ns.Player(MIRA).ep, ep + 20, "sumado"); boss.ns.Add("ep", { w = { KAEL }, v = 20, r = "fix", x = "sin addon, a mano" })
    for id, old in pairs(was) do boss.ns.ready[id] = old or nil end end
G.guild[LYN].missing = nil; lyn.fire("PLAYER_EQUIPMENT_CHANGED", 1); G.Run(3); ok(not lyn.shows("Te faltan"), "se cierra sola")
-- Raid check: cada addon cuenta sus bolsas
do
    local function bag(...) local t = {}; for _, p in ipairs({ ... }) do t[#t + 1] = { link = "|Hitem:" .. p[1] .. "::|h", count = p[2] } end return t end
    local function row(c, id) local list, k = c.ns.ReadyList(); for _, r in ipairs(list) do if r.id == id then return r, k end end end
    local old = boss.bags
    lyn.cold = true; lyn.bags = bag({ 241324, 1 }, { 701, 5 }, { 241334, 9 }, { 241308, 12 }, { 241304, 40 }, { 241300, 9 }, { 703, 4 }, { 704, 8 }, { 241302, 6 }, { 241296, 1 }, { 241288, 1 }, { 702, 1 }); lyn.fire("BAG_UPDATE_DELAYED"); G.Run(12)
    local r, k = row(boss, LYN); eq(r.flask, 1, "no cuenta frascos viejos ni de JcJ"); eq(r.pot, 15, "pociones de combate, no de vida"); eq(r.state, "bad", "le falta"); eq(r.bags.lf[1][1], 241324, "qué frasco"); eq(#r.bags.lp, 4, "qué pociones"); local o = boss.ns.OtherPotions(r.bags); eq(#o, 3, "vida, maná y la Fleeting; ni invisibilidad ni la vieja"); eq(o[1][1], 241304, "vida primero"); eq(o[1][3], "gp", "en naranja, hay mejor"); eq(o[2][1], 241300, "maná"); eq(o[3][1], 241294, "la Fleeting cuenta como la normal"); eq(r.bags.lp[1][1], 241308, "la más abundante primero"); local k4 = boss.ns.ByKind({ { 241324, 1 }, { 245931, 2 }, { 241322, 5 }, { 241326, 1 }, { 241320, 1 } }); eq(#k4, 4, "cuatro tipos de frasco"); eq(k4[2][2], 3, "suma calidades del mismo tipo"); eq(r.bags.h[1], 241304, "poción de vida"); ok(not boss.ns.StrongHealth(241304) and boss.ns.StrongHealth(271884), "cuál es la fuerte"); eq(row(boss, KAEL).state, "bare", "sin addon")
    boss.ns.ShowWindow("check"); G.Run(1); ok(boss.shows("15 / 20"), "se ve en la pestaña"); ok(not lyn.shows("Te falta algo"), "no molesta sin recordatorio")
    boss.click("Remind them"); G.Run(3); ok(lyn.shows("Te falta algo para la raid") and lyn.shows("Faltan 5"), "recordatorio")
    local sent = lyn.sent; G.lock = true; for i = 1, 5 do lyn.bags[4].count = 12 - i; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(4) end; G.lock = false; G.Run(15); ok(lyn.sent > sent and lyn.sent <= sent + 3, "en pelea no acumula: un solo aviso, de hasta tres partes"); eq(row(boss, LYN).pot, 10, "número final")
    lyn.bags = bag({ 241324, 1 }, { 700, 1 }, { 241308, 20 }, { 271884, 12 }); lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); local r2 = row(boss, LYN); eq(r2.state, "bad", "faltan pociones de vida"); eq(boss.ns.OtherPotions(r2.bags)[1][3], "bad", "en rojo"); eq(boss.ns.OtherPotions({ lo = { { 241300, 1 } } })[1], false, "hueco si no lleva"); lyn.bags[4].count = 12; lyn.bags[5] = { link = "|Hitem:241304::|h", count = 8 }; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); eq(row(boss, LYN).state, "ready", "completa"); ok(not lyn.shows("Te falta algo"), "el aviso se cierra solo")
    lyn.bags[3].count = 19; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); ok(not lyn.shows("Te falta algo"), "gastar una poción no abre el aviso")
    local saved = mira.saved(); mira.quit(); for i, c in ipairs(G.clients) do if c == mira then table.remove(G.clients, i) end end; mira = G.Client(MIRA, saved); G.Run(60); eq(row(mira, LYN).pot, 19, "tras /reload recupera los números")
    do -- aceite o piedra de arma
        local cls = G.guild[LYN].cls; lyn.bags = bag({ 241324, 2 }, { 241308, 20 }, { 271884, 20 }); lyn.coated = false; lyn.fire("WEAPON_ENCHANT_CHANGED"); G.Run(6)
        local r, k = row(boss, LYN); eq(r.state, "bad", "sin aceite, le falta"); eq(r.bags.w, 0, "ninguno"); ok(k.oil >= 1, "contada"); boss.ns.OpenTab("check"); G.Run(1); ok(boss.shows("0 / 1"), "columna del aceite")
        boss.click("Remind them"); G.Run(3); ok(lyn.shows("Aceite o piedra") and lyn.shows("Te falta algo para la raid"), "en el aviso")
        lyn.coated = true; lyn.fire("WEAPON_ENCHANT_CHANGED"); G.Run(6); eq(row(boss, LYN).state, "ready", "puesto en el arma, sirve"); ok(not lyn.shows("Te falta algo"), "y se cierra")
        lyn.coated = false; lyn.bags[4] = { link = "|Hitem:237371::|h", count = 3 }; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); eq(row(boss, LYN).bags.w, 3, "piedra en la bolsa, sirve"); eq(row(boss, LYN).state, "ready", "lista")
        lyn.bags[4] = { link = "|Hitem:243733::|h", count = 2, name = "Thalassian Phoenix Oil" }; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); eq(row(boss, LYN).bags.w, 2, "otra calidad, por su nombre")
        lyn.bags[4] = nil; G.guild[LYN].cls = "SHAMAN"; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); eq(row(boss, LYN).state, "ready", "chamán: no lo necesita"); boss.ns.Refresh(); ok(boss.shows("Own"), "se indica")
        G.guild[LYN].cls = "PALADIN"; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); eq(row(boss, LYN).state, "bad", "paladín sin rito, sí"); lyn.spells = { [433583] = true }; lyn.fire("BAG_UPDATE_DELAYED"); G.Run(6); eq(row(boss, LYN).state, "ready", "con rito, no")
        G.guild[LYN].cls, lyn.spells, lyn.coated = cls, nil, true
    end
    do -- casa de subastas
        local function pick(id) for _, o in ipairs(lyn.objects) do if o.id == id and o.art and o:IsVisible() then o.scripts.OnClick(o); return true end end end
        lyn.bags = bag({ 241324, 1 }, { 241308, 25 }, { 271884, 12 }); lyn.coated = true; lyn.auction(true); G.Run(1); ok(not lyn.shows("Para la raid"), "no se abre sola"); lyn.click("Lista de raid: faltan 2"); ok(lyn.shows("Para la raid") and lyn.shows("1 / 2") and lyn.shows("12 / 20"), "lo que falta"); ok(lyn.shows("25 / 20") and lyn.shows("1 / 1"), "y también lo que ya tiene, para comprar más")
        ok(pick(241308) ~= nil and pick(241324), "íconos de todo"); eq(lyn.query.searchString, "Flask of the Blood Knights", "lo busca por nombre"); eq(lyn.query.itemClassFilters, nil, "en todo"); eq(#lyn.query.filters, 2, "solo esta expansión"); eq(lyn.searchText, "Flask of the Blood Knights", "se ve en el buscador")
        lyn.fire("AUCTION_HOUSE_SHOW_COMMODITY_WON_NOTIFICATION", "Concentrated Health", 5); ok(lyn.shows("17 / 20"), "suma lo comprado"); lyn.fire("AUCTION_HOUSE_SHOW_COMMODITY_WON_NOTIFICATION", "Concentrated Health", 30); ok(lyn.shows("47 / 20") and lyn.shows("Lista de raid: faltan 1"), "se puede comprar de más"); lyn.fire("MAIL_CLOSED")
        lyn.click("Anillo"); eq(lyn.query.searchString, "", "encantamiento: por parte del cuerpo, aunque no falte"); eq(lyn.query.itemClassFilters[1].subClassID, 10, "anillos"); eq(lyn.query.itemClassFilters[1].classID, 8, "mejoras de objeto")
        do -- recomendado por especialización, y cuántos tengo en cada ícono
            local function at(id) for _, o in ipairs(lyn.objects) do if o.id == id and o.art and o:IsVisible() then return o end end end
            eq(tonumber(at(241308).have.text), 25, "cuántas tengo"); eq(tonumber(at(241324).have.text), 1, "un frasco"); eq(tonumber(at(241326).have.text), 0, "ninguno de ese")
            if lyn.ns.PICKS_TEXT then -- la versión pública no trae recomendaciones
            ok(at(241324).gold.shown and at(241322).gold.shown and not at(241326).gold.shown, "frascos de sombra"); ok(at(243981) and at(243963) and at(243977) and at(240133) and at(244009) and at(243957) and at(243973) and at(244031), "encantamientos de sombra"); eq(at(244029), nil, "no los de otra")
            lyn.spec, lyn.specName = 264, "Restauración"; lyn.bags = bag({ 241325, 3 }, { 241324, 1 }, { 241309, 4 }); lyn.fire("PLAYER_SPECIALIZATION_CHANGED", "player"); G.Run(1)
            ok(at(243971) and at(243987) and not at(243973), "cambia con la especialización"); eq(tonumber(at(241324).have.text), 4, "suma calidades"); eq(tonumber(at(241308).have.text), 4, "y la otra calidad sola"); ok(lyn.shows("Restauración"), "dice para cuál")
            lyn.spec = 9999; lyn.fire("PLAYER_SPECIALIZATION_CHANGED", "player"); G.Run(1); ok(not at(243971) and not lyn.shows("Marco dorado"), "sin guía, sin marcas"); lyn.spec, lyn.specName = nil, nil
            else ok(not at(241324).gold.shown and not lyn.shows("Marco dorado"), "sin recomendaciones, sin marcas") end
            local specs = 0; for id, one in pairs(lyn.ns.PICKS) do specs = specs + 1; ok(one.chest and one.ring and one.flask and one.head, "guía completa " .. id) end; eq(specs, lyn.ns.PICKS_TEXT and 40 or 0, "las 40; ninguna en la versión pública")
        end
        do -- la cantidad que falta queda escrita al abrir el objeto
            lyn.bags = bag({ 241324, 1 }, { 241308, 5 }, { 271884, 20 }); lyn.fire("BAG_UPDATE_DELAYED")
            eq(lyn.open(241308), 15, "pociones que faltan"); eq(lyn.open(241309), 15, "con la otra calidad también"); eq(lyn.open(271884), 1, "nada que completar: lo del juego"); eq(lyn.open(241300), 1, "lo que no es de la lista no se toca")
            lyn.open(241308); lyn.amount = 7; lyn.fire("COMMODITY_SEARCH_RESULTS_RECEIVED", 241308); G.Run(0.1); eq(lyn.amount, 7, "no pisa lo que escribe el jugador")
            lyn.fire("AUCTION_HOUSE_SHOW_COMMODITY_WON_NOTIFICATION", "Light's Potential", 10); lyn.fire("MAIL_CLOSED"); G.guild[LYN].missing = { [11] = true, [12] = true }; eq(lyn.open(243957), 2, "un encantamiento por anillo"); eq(lyn.open(243977), 1, "pecho ya encantado"); G.guild[LYN].missing = nil
            lyn.ns.HideShop(); eq(lyn.open(241308), 1, "con la lista cerrada no toca nada"); lyn.env.AuctionHouseFrame.CommoditiesBuyFrame:Hide(); lyn.ns.ShowShop()
        end
        lyn.auction(false); ok(not lyn.shows("Para la raid"), "se cierra con la casa"); G.guild[LYN].missing = { [1] = true, [11] = true, [16] = true }; lyn.coated = false; lyn.bags = {}; lyn.auction(true); G.Run(1); lyn.click("Lista de raid: faltan 7")
        if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/subasta.html", {}) end
        lyn.click("Lista de raid: faltan 7"); ok(not lyn.shows("Para la raid"), "el botón también la cierra"); lyn.env.SlashCmdList.IMPERIALRAIDERSEPGP("shop"); ok(lyn.shows("Para la raid"), "y con el comando")
        lyn.auction(false); G.guild[LYN].missing = nil; lyn.bags = bag({ 241324, 2 }, { 241308, 20 }, { 271884, 20 }); lyn.coated = true; lyn.auction(true); G.Run(1); lyn.click("Lista de raid: todo listo"); ok(lyn.shows("2 / 2") and lyn.shows("Tienes todo"), "con todo listo, la lista sigue completa"); lyn.auction(false)
    end
    G.Run(12) -- que lleguen los avisos de bolsas pendientes
    lyn.ns.Send("RAID", "K", { f = -1, p = "x" }); lyn.ns.Send("RAID", "K", { f = 3, p = 19, lf = { { "|Hx", 2 }, 7, { 241324, 3 } }, lp = "x", h = { -1, 2 } }); G.Run(2); local b = row(boss, LYN).bags; eq(b.p, 19, "datos dañinos rechazados"); eq(#b.lf, 1, "solo el frasco válido"); eq(b.h, nil, "poción dañina rechazada")
    lyn.bags = {}; boss.bags = old; G.Run(5)
    eq(row(boss, LYN).ilvl, 288.4, "ilvl informado"); eq(row(boss, KAEL).ilvl, 280, "ilvl por inspección, sin addon")
    boss.ns.ShowWindow("check"); G.Run(1); boss.ns.gear[LYN] = nil; boss.click("Lyn-" .. A); ok(boss.shows("Asking their addon"), "pregunta"); G.Run(3); ok(boss.shows("289 (6/6)") and boss.shows("(6/6) 289") and boss.shows("Quality-Tier3:20:20") and boss.shows("Equipped item level: 288.4"), "ficha con equipo"); do local hit; for _, o in ipairs(boss.objects) do if o.item and o.item.link and o.scripts.OnEnter and o:IsVisible() and not hit then hit = true; o.scripts.OnEnter(o); ok(boss.ns.itemTip.shown and boss.ns.itemTip.lines, "descripción en el cuadro propio"); eq(boss.env.GameTooltip.lines, nil, "no usa el del juego, que compara"); o.scripts.OnLeave(o); ok(not boss.ns.itemTip.shown, "se cierra al salir") end end; ok(hit, "hay objetos") end; eq(boss.ns.NeedsEnchant(1, boss.ns.gear[LYN][1]), false, "ya encantado")
    boss.ns.ShowGear(KAEL); G.Run(1); ok(boss.shows("289 (6/6)"), "equipo por inspección"); G.noModel = true; boss.ns.ShowGear(BOSS); G.noModel = nil; ok(boss.shows("289 (6/6)"), "el propio, aunque no se vea el modelo")
    sent = lyn.sent; mira.ns.Send("RAID", "L", { p = "Otro-X" }); G.Run(2); eq(lyn.sent, sent, "solo contesta el preguntado")
    lyn.ns.Send("RAID", "T", { g = { "1=item:1|Hx", "99", "2=item:5::" } }); G.Run(2); eq(boss.ns.gear[LYN][1], nil, "enlace dañino rechazado"); eq(boss.ns.gear[LYN][2], "item:5::", "y el bueno queda")
    boss.ns.gear[LYN] = nil
    for _, o in ipairs(boss.env.UIParent.kids) do if o.strata == "DIALOG" then o:Hide() end end; eq(boss.ns.gearOf, nil, "ficha cerrada")
end
-- el ilvl queda guardado al dar puntos
do
    boss.ns.GiveRaid("prog"); G.Run(3); local e = boss.ns.state.log[#boss.ns.state.log]; eq(lyn.ns.Player(LYN).ilvl, 2884, "ilvl guardado y enviado a todos"); eq(mira.ns.Player(KAEL).ilvl, 2800, "también sin addon, por inspección"); eq(e.v, 20, "es la última entrada")
    boss.ns.GiveRaid("prog"); G.Run(3); eq(boss.ns.state.log[#boss.ns.state.log].il, nil, "sin cambios no repite")
    G.guild[LYN].ilvl = 291; lyn.fire("PLAYER_AVG_ITEM_LEVEL_UPDATE"); G.Run(6); eq(boss.ns.Player(LYN).ilvl, 2884, "no cambia hasta dar puntos"); e = boss.ns.GiveOne(LYN, 5, ""); G.Run(3); eq(lyn.ns.Player(LYN).ilvl, 2910, "se actualiza"); boss.ns.Undo(e); G.Run(3); eq(boss.ns.Player(LYN).ilvl, 2910, "deshacer puntos no borra el ilvl")
    boss.ns.ShowWindow("table"); G.Run(1); ok(boss.shows("291.0"), "se ve en Standings"); ok(not boss.ns.ValidEntry({ s = BOSS .. "#a", n = 1, t = G.now, k = "ep", w = { LYN }, v = 1, r = "fix", il = { [LYN] = "x" } }), "ilvl dañino rechazado"); boss.ns.ShowWindow("night"); G.guild[LYN].ilvl = nil
end
-- nombre con ícono de calidad: se puede entregar igual
do
    local gem = "|cffa335ee|Hitem:101:::::::1:90:250::5:1:9999|h[Martyr's Waistwrap |A:Professions-ChatIcon-Quality-Tier5:17:17::1|a]|h|r"
    boss.ns.AddLootByHand(gem); local it = boss.ns.data.loot[#boss.ns.data.loot]; eq(it.i, "Martyr's Waistwrap", "nombre limpio"); local e = boss.ns.Award(it, TOMAS, 10); ok(e, "se entrega"); boss.ns.Undo(e); boss.ns.RemoveLoot(it); G.Run(2)
end
-- jefe con identidades ocultas: se usa la última lista buena
local before2 = boss.ns.Player(LYN).ep; G.hidden, G.combat = true, true; G.All("PLAYER_REGEN_DISABLED"); G.All("GROUP_ROSTER_UPDATE"); G.Run(20); G.All("ENCOUNTER_START", 3009, "Chimaerus", 15); G.All("ENCOUNTER_END", 3009, "Chimaerus", 15, 20, 1); G.Run(3)
eq(boss.ns.Player(LYN).ep, before2 + 50, "EP con nombres ocultos"); G.hidden, G.combat = false, false; G.All("PLAYER_REGEN_ENABLED"); G.Run(3)
do -- jefe al primer intento
    G.Run(20); local function shots() local n, last = 0, nil; for _, e in ipairs(boss.ns.state.log) do if e.k == "ep" and e.r == "shot" then n, last = n + 1, e end end return n, last end
    local n, e = shots(); eq(n, 1, "un solo premio, y no el jefe con dos intentos"); eq(e.v, 10, "10 EP"); ok(e.key:find("3009"), "por ese jefe"); local m = 0; for _, x in ipairs(lyn.ns.state.log) do if x.r == "shot" then m = m + 1 end end; eq(m, 1, "llega a todos")
    G.All("ENCOUNTER_END", 3010, "Sin inicio", 15, 20, 1); G.Run(3); eq((shots()), 1, "si no vio empezar el intento, no lo da")
    boss.ns.Add("rules", { set = { shot = 0 } }); G.Run(2); G.All("ENCOUNTER_START", 3011, "Otro", 15); G.All("ENCOUNTER_END", 3011, "Otro", 15, 20, 1); G.Run(3); eq((shots()), 1, "en 0 queda apagado"); boss.ns.Add("rules", { set = { shot = 10 } }); G.Run(2)
    for _, x in ipairs(boss.ns.state.log) do if x.k == "boss" and (x.enc == 3010 or x.enc == 3011) then boss.ns.Undo(x) end end; G.Run(20)
end
do -- first kill de la guild
    local function firsts() local n, last = 0, nil; for _, e in ipairs(boss.ns.state.log) do if e.k == "ep" and e.r == "first" and not boss.ns.state.undone[boss.ns.EntryId(e)] then n, last = n + 1, e end end return n, last end
    local function kill(enc, name, diff) G.All("ENCOUNTER_START", enc, name, diff); G.All("ENCOUNTER_END", enc, name, diff, 20, 1); G.Run(3) end
    local list = boss.ns.RaidBosses(); eq(#list, 3, "jefes de la temporada, sin los del mundo"); eq(list[1].enc, 3201, "con su número")
    local d = lyn.ns.state.rules; ok(d.firstn == 20 and d.firsth == 50 and d.firstm == 100, "20, 50 y 100 de fábrica"); boss.ns.Add("rules", { set = { firstn = 20, firsth = 50, firstm = 100 } }); G.Run(3)
    local n = firsts(); kill(3202, "Vorasius", 16); local m, e = firsts(); eq(m, n + 1, "se da solo"); eq(e.v, 100, "mítico 100"); eq(e.diff, 16, "con su dificultad"); eq(boss.said[#boss.said], "+150 EP: Vorasius (Mythic). boss kill / jefe 40, first pull / primer intento 10, FIRST KILL 100", "todo en una línea")
    do local n = #boss.said; boss.ns.Add("rules", { set = { chat = 0 } }); G.Run(2); boss.ns.GiveRaid("prog"); G.Run(3); eq(#boss.said, n, "el GM lo apaga"); boss.ns.Undo(boss.ns.state.log[#boss.ns.state.log]); boss.ns.Add("rules", { set = { chat = 1 } }); G.Run(2); boss.ns.GiveOne(LYN, 5, "x"); G.Run(3); eq(#boss.said, n, "una corrección no se anuncia"); boss.ns.Undo(boss.ns.state.log[#boss.ns.state.log]); G.Run(3) end
    boss.ns.Add("had", { w = { "3204:14" }, on = true }); G.Run(3); ok(lyn.ns.state.had["3204:14"], "marcado para todos")
    kill(3202, "Vorasius", 16); eq((firsts()), n + 1, "una sola vez"); kill(3204, "Vaelgor", 14); eq((firsts()), n + 1, "marcado: no es first kill")
    kill(3204, "Vaelgor", 15); m, e = firsts(); eq(m, n + 2, "otra dificultad, otro first kill"); eq(e.v, 50, "heroico 50"); kill(3202, "Vorasius", 14); m, e = firsts(); eq(e.v, 20, "normal 20")
    boss.ns.Add("rules", { set = { firstm = 0 } }); G.Run(2); kill(3204, "Vaelgor", 16); eq((firsts()), n + 3, "en 0 queda apagado"); boss.ns.Add("rules", { set = { firstm = 100 } }); G.Run(2)
    ok(not boss.ns.ValidEntry({ k = "had", s = e.s, n = 1, t = e.t, w = { "x" }, on = true }), "marca inventada, rechazada")
    boss.ns.ShowFirsts(); G.Run(1); ok(boss.shows("It is added automatically"), "ventana de first kills")
    for _, x in ipairs(boss.ns.state.log) do if (x.k == "boss" and x.enc > 3200 and x.enc < 3210 or x.r == "first" or x.r == "shot" and x.key:find(":320%d:")) and not boss.ns.state.undone[boss.ns.EntryId(x)] then boss.ns.Undo(x) end end; G.Run(60); kill(3009, "Chimaerus", 15)
end
-- empates: roll
do
    local function new() boss.ns.AddLootByHand("|cffa335ee|Hitem:101:::::::1:90:250::5:1:9999|h[Crown of the Fallen Star]|h|r"); boss.ns.AskRaid(); G.Run(3); return boss.ns.data.loot[#boss.ns.data.loot] end
    local it = new(); for _, id in ipairs({ LYN, TOMAS, KAEL }) do boss.ns.AnswerFor(it, id, "up") end
    eq(boss.ns.Tied(it), nil, "sin empate")
    local function level(id, pr) local p = boss.ns.Player(id); local v = pr * boss.ns.GP(p) - p.ep; if math.abs(v) > 1e-9 then boss.ns.Add("ep", { w = { id }, v = v, r = "fix" }) end end
    level(LYN, 9); level(KAEL, 9); level(TOMAS, 9.3); G.Run(3); eq(boss.ns.Tied(it), nil, "el primero no empata"); level(TOMAS, 9); G.Run(3); eq(#boss.ns.Tied(it), 3, "tres empatados")
    lyn.ns.StartRoll(it); eq(lyn.ns.roll, nil, "una raider no abre tiradas")
    lyn.ns.Answer(lyn.ns.questions[#lyn.ns.questions], "up"); G.Run(2)
    boss.ns.ShowWindow("loot"); G.Run(1); ok(boss.shows("Answering, "), "en la vista de todos también se espera"); detail(boss, it.id); ok(boss.shows("Wait "), "no se entrega mientras responden"); ok(mira.ns.data.loot[#mira.ns.data.loot].ans[KAEL] == "up", "lo anotado a mano lo ven todos")
    lyn.ns.ShowWindow("loot"); G.Run(1); ok(lyn.shows("Quién lo quiere") or lyn.shows("Crown of the Fallen Star"), "la raider ve Loot"); ok(lyn.shows("Cambiar mi respuesta"), "y puede cambiar su respuesta"); ok(not lyn.shows("Preguntar a la raid") and not lyn.shows("Agregar respuesta"), "sin botones de officer"); eq(#boss.ns.Worn(it, LYN), 1, "pieza puesta, de su addon"); ok(boss.ns.Worn(it, LYN)[1]:find("item:9001"), "la del mismo lugar"); eq(#boss.ns.Worn(it, KAEL), 1, "sin addon, por inspección")
    if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/raider-loot.html", {}) end
    lyn.ns.Send("RAID", "A", { id = it.id, a = "up", p = MIRA }); G.Run(2); eq(it.ans[MIRA], nil, "una raider no responde por otra")
    G.Run(70); lyn.ns.Answer(lyn.ns.questions[#lyn.ns.questions], "pass"); G.Run(2); eq(it.ans[LYN], "up", "fuera de tiempo no cambia"); boss.click("Roll between 3 players"); G.Run(2)
    ok(lyn.shows("Empate: roll por el objeto"), "ventana a la raider"); ok(mira.shows("Only the tied players can roll."), "quien no empata mira"); ok(not mira.ns.CanRoll(), "y no tira"); ok(#boss.said >= 3, "anuncio en la raid")
    ok(boss.shows("Roll in progress"), "en curso"); boss.ns.StartRoll(it); eq(boss.ns.roll.n, 1, "una a la vez")
    G.dice = { 55 }; lyn.click("Roll"); G.Run(1); if os.getenv("DIBUJO") then G.Html(boss, os.getenv("DIBUJO") .. "/tirada.html", {}) end eq(boss.ns.roll.got[LYN], 55, "anotado, con el juego en otro idioma"); ok(lyn.shows("Tu roll: 55"), "se lo muestra"); eq(mira.ns.roll.got[LYN], 55, "todos lo ven")
    G.Roll(LYN, 99); G.Roll(MIRA, 100); G.Roll(KAEL, 88, 1, 1000); G.Run(1); eq(boss.ns.roll.got[LYN], 55, "solo la primera"); eq(boss.ns.roll.got[MIRA], nil, "solo empatados"); eq(boss.ns.roll.got[KAEL], nil, "solo de 1 a 100")
    G.Roll(KAEL, 55); G.Roll(TOMAS, 12); G.Run(2); eq(boss.ns.roll.n, 2, "otro empate: segunda vuelta"); eq(#lyn.ns.roll.w, 2, "solo ellos dos"); ok(lyn.ns.CanRoll(), "tira otra vez")
    G.Roll(KAEL, 7); G.dice = { 8 }; lyn.click("Roll"); G.Run(3)
    eq(boss.ns.Winner(it).p, LYN, "gana y se asigna solo"); eq(boss.ns.Winner(it).v, 130, "paga el precio"); eq(lyn.ns.roll.winner, LYN, "lo ve la raider"); ok(lyn.shows("gana con 8"), "anuncio"); eq(mira.ns.Winner(it).ro[KAEL], 7, "números guardados")
    local why = table.concat(lyn.ns.WhyWon(lyn.ns.Winner(it)), "\n"); ok(why:find("Empate con 9.00 de PR") and why:find("Vuelta 1: Kael") and why:find("Lyn 55") and why:find("Tomas 12") and why:find("Vuelta 2: Lyn 8, Kael") and why:find("Entregado por Boss"), "motivo del roll, con todas las vueltas: " .. why)
    boss.ns.ShowWindow("log"); G.Run(1); ok(boss.shows("|t 8 vs 7"), "en History"); G.Run(20); eq(lyn.ns.roll, nil, "se cierra sola"); ok(not lyn.shows("Empate: roll"), "cerrada")
    -- nadie tira; pelea; tirada falsa de una raider; otro officer a la vez
    boss.ns.Undo(boss.ns.Winner(it)); G.Run(3); boss.ns.StartRoll(it); G.Run(40); eq(boss.ns.Winner(it), nil, "nadie tira, no se entrega"); ok(lyn.shows("Nadie tiró"), "lo dice"); G.Run(20)
    boss.ns.StartRoll(it); G.Run(2); G.lock = true; G.Run(3); eq(boss.ns.Rolling(), nil, "una pelea la cancela"); G.lock = false; G.Run(20); eq(lyn.ns.Rolling(), nil, "y a todos")
    lyn.ns.Send("RAID", "D", { id = it.id, l = it.l, s = 30, n = 1, w = { LYN, KAEL } }); G.Run(2); eq(boss.ns.roll, nil, "tirada falsa rechazada")
    boss.ns.StartRoll(it); mira.ns.StartRoll(mira.ns.data.loot[#mira.ns.data.loot]); G.Run(2); eq(mira.ns.roll and mira.ns.roll.host, BOSS, "gana la del primero por nombre"); eq(lyn.ns.roll.host, BOSS, "en todos"); G.Roll(TOMAS, 90); G.Run(35); eq(boss.ns.Winner(it).p, TOMAS, "quien no tira pierde"); ok(table.concat(boss.ns.WhyWon(boss.ns.Winner(it)), " "):find("did not roll", 1, true), "y queda anotado"); G.Run(20)
    boss.ns.Undo(boss.ns.Winner(it)); G.Run(3); boss.ns.RemoveLoot(it); for _, q in ipairs(lyn.ns.questions) do q.mine = q.mine or "pass" end; lyn.ns.Fire("QUESTION")
end
-- la misma persona va primera en dos objetos
do
    local function drop(n, name) boss.ns.AddLootByHand("|cffa335ee|Hitem:" .. n .. ":::::::1:90:250::5:1:9999|h[" .. name .. "]|h|r"); return boss.ns.data.loot[#boss.ns.data.loot] end
    local one, two = drop(101, "Crown of the Fallen Star"), drop(102, "Starving Void Trinket"); boss.ns.AskRaid(); G.Run(3)
    for _, it in ipairs({ one, two }) do boss.ns.AnswerFor(it, LYN, "up"); boss.ns.AnswerFor(it, TOMAS, "up") end; G.Run(3)
    local undo = {}; local function level(id, pr) local p = boss.ns.Player(id); undo[#undo + 1] = boss.ns.Add("ep", { w = { id }, v = pr * boss.ns.GP(p) - p.ep, r = "fix" }) end
    level(LYN, 12); level(TOMAS, 11); G.Run(70)
    local function at(c, it, i) for _, o in ipairs(c.ns.data.loot) do if o.id == it.id then return c.ns.Candidates(o)[i].id end end end
    eq(at(boss, one, 1), LYN, "primera en uno"); eq(at(boss, two, 1), LYN, "y en el otro"); eq(boss.ns.AlsoFirst(one, LYN)[1], two, "se sabe antes")
    boss.ns.ShowWindow("loot"); G.Run(1); ok(boss.shows("is also first for"), "aviso al officer"); if os.getenv("DIBUJO") then G.Html(boss, os.getenv("DIBUJO") .. "/dos.html", {}) end
    -- todos juntos, y Lyn elige
    do
        local function row(it) for _, r in ipairs(boss.ns.LootPlan()) do if r.item == it then return r end end end
        local function press(c, it, words) for _, o in ipairs(c.objects) do if o.item and (o.item.plan and o.item.plan.item == it or o.item.loot and o.item.loot.id == it.id and o.item.act) and o:IsVisible() and o.cells then for _, cell in ipairs(o.cells) do if cell.label and cell.label.text == words and cell:IsVisible() and not cell.disabled then cell.scripts.OnClick(cell, "LeftButton"); return true end end end end end
        local kept = {}; for i = #boss.ns.data.loot, 1, -1 do local o = boss.ns.data.loot[i]; if o ~= one and o ~= two and not boss.ns.Winner(o) then kept[#kept + 1] = table.remove(boss.ns.data.loot, i) end end
        eq(row(one).why, "many", "primera en varios"); eq(#row(one).many, 2, "en dos"); eq(row(two).act, "ask", "se pregunta")
        boss.ns.OpenTab("rules"); boss.ns.OpenTab("loot"); boss.click("All items (2)"); G.Run(1); ok(boss.shows("First for 2 items") and boss.shows("Next"), "vista de todos"); if os.getenv("DIBUJO") then G.Html(boss, os.getenv("DIBUJO") .. "/todos.html", {}) end
        ok(press(boss, one, "Ask which one"), "botón"); ok(#boss.menu >= 3, "menú: " .. #boss.menu); boss.ns.AskWish(LYN, row(one).many); G.Run(3)
        ok(lyn.shows("¿Cuál quieres primero?"), "ventanita"); ok(not mira.shows("Which one do you want first?"), "solo a ella"); eq(row(one).why, "sent", "esperando"); if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/elige.html", {}) end
        ok(press(lyn, two, "Quiero este"), "elige"); G.Run(3); ok(not lyn.shows("¿Cuál quieres primero?"), "se cierra"); eq(row(two).act, "award", "ese primero"); eq(row(one).why, "after", "el otro espera"); eq(row(one).act, nil, "sin botón"); ok(boss.shows("After Starving Void Trinket"), "lo dice")
        mira.ns.ShowWindow("loot"); eq(mira.ns.Wish(LYN) and mira.ns.Wish(LYN).id, two.id, "lo saben todos los officers"); mira.ns.ToggleWindow()
        ok(press(boss, two, "Award"), "entregar"); G.Run(3); eq(boss.ns.Winner(two).p, LYN, "ganó el que quería"); eq(row(one).list[1].id, TOMAS, "el otro pasa a quien sigue"); eq(row(one).act, "award", "listo para entregar"); ok(press(boss, one, "Award"), "entregar"); G.Run(3); eq(boss.ns.Winner(one).p, TOMAS, "a Tomas"); eq(#boss.ns.LootPlan(), 0, "nada pendiente")
        boss.ns.Undo(boss.ns.Winner(one)); boss.ns.Undo(boss.ns.Winner(two)); G.Run(3)
        -- a mano; respuesta falsa de otra persona; pelea
        boss.ns.SetWish(LYN, one); G.Run(2); eq(row(one).act, "award", "anotado a mano"); eq(mira.ns.Wish(LYN).id, one.id, "compartido"); lyn.ns.Send("RAID", "W", { p = TOMAS, c = two.id }, true); G.Run(2); eq(boss.ns.Wish(TOMAS), nil, "una raider no elige por otro"); lyn.ns.Send("RAID", "W", { p = MIRA, w = { one.id, two.id } }, true); G.Run(2); ok(not mira.shows("Which one do you want first?"), "ni pregunta")
        mira.ns.AskWish(LYN, { one, two }); G.Run(2); ok(lyn.shows("¿Cuál quieres primero?"), "otra vez"); G.combat = true; lyn.fire("PLAYER_REGEN_DISABLED"); ok(not lyn.shows("¿Cuál quieres primero?"), "se esconde al pelear"); G.combat = false; lyn.fire("PLAYER_REGEN_ENABLED"); ok(lyn.shows("¿Cuál quieres primero?"), "y vuelve")
        boss.ns.Award(one, LYN, 130); G.Run(3); ok(not lyn.shows("¿Cuál quieres primero?"), "queda uno: se cierra"); boss.ns.Undo(boss.ns.Winner(one)); G.Run(5)
        -- empatados: también van primero en varios
        do
            level(TOMAS, 12); G.Run(5); boss.ns.Fire("LOOT"); eq(#(boss.ns.Tied(one) or {}), 2, "empatan"); eq(row(one).why, "many", "se pregunta aunque haya empate"); eq(#row(one).pending, 1, "a Tomas; Lyn ya eligió"); eq(row(one).pending[1].id, TOMAS, "Tomas"); eq(#boss.ns.AlsoFirst(one, TOMAS), 1, "el detalle también lo sabe")
            boss.ns.SetWish(LYN, one); eq(row(one).act, "ask", "falta Tomas"); boss.ns.SetWish(TOMAS, two); eq(row(one).act, "award", "cada uno quiere otro: sin roll"); eq(row(one).claim[1].id, LYN, "uno a Lyn"); eq(row(two).claim[1].id, TOMAS, "otro a Tomas"); G.Run(2)
            boss.ns.SetWish(TOMAS, one); eq(row(one).act, "roll", "quieren el mismo"); eq(#row(one).claim, 2, "los dos"); eq(row(two).why, "after", "el otro espera"); eq(row(two).act, nil, "sin botón"); G.Run(2)
            boss.ns.Award(one, LYN, 130); G.Run(3); eq(row(two).act, "award", "el otro sale del empate"); eq(row(two).claim[1].id, TOMAS, "para quien perdió"); boss.ns.Undo(boss.ns.Winner(one)); G.Run(3)
            boss.ns.AnswerFor(two, LYN, "pass"); boss.ns.SetWish(TOMAS, two); eq(row(two).act, "award", "solo Tomas quiere el segundo"); eq(row(one).act, "award", "y Tomas lo tiene seguro: el primero va a Lyn"); eq(row(one).claim[1].id, LYN, "Lyn"); boss.ns.AnswerFor(two, LYN, "up"); level(TOMAS, 11); G.Run(5)
        end
        for i = #kept, 1, -1 do table.insert(boss.ns.data.loot, 1, kept[i]) end; boss.ns.Fire("LOOT"); G.Run(1)
    end
    -- seguidos: el segundo va a quien sigue, y el primero conserva su orden
    boss.ns.Award(one, LYN, 130); G.Run(3); eq(at(boss, one, 1), LYN, "entregado: conserva el orden de ese momento"); eq(boss.ns.Candidates(one)[1].key, 1200, "con su PR de entonces"); eq(at(boss, two, 1), TOMAS, "el otro sigue el orden nuevo"); eq(at(mira, one, 1), LYN, "igual en el otro officer")
    boss.ns.Undo(boss.ns.Winner(one)); G.Run(3); eq(at(boss, two, 1), LYN, "deshacer lo devuelve")
    -- a la vez, dos officers
    local theirs; for _, o in ipairs(mira.ns.data.loot) do if o.id == two.id then theirs = o end end
    local b0, m0 = #boss.printed, #mira.printed; boss.ns.Award(one, LYN, 130); mira.ns.Award(theirs, LYN, 130); G.Run(6)
    ok(table.concat(boss.printed, " ", b0 + 1):find("two items at the same time"), "aviso a uno"); ok(table.concat(mira.printed, " ", m0 + 1):find("two items at the same time"), "y al otro"); boss.ns.Undo(boss.ns.Winner(one)); boss.ns.Undo(boss.ns.Winner(two)); G.Run(40)
    -- el segundo ya sabía del primero: no avisa
    b0 = #boss.printed; boss.ns.Award(one, LYN, 130); G.Run(5); mira.ns.Award(theirs, LYN, 130); G.Run(5); ok(not table.concat(boss.printed, " ", b0 + 1):find("at the same time"), "sin falsa alarma"); boss.ns.Undo(boss.ns.Winner(one)); boss.ns.Undo(boss.ns.Winner(two)); G.Run(3)
    -- roll con alguien que gana otra cosa en medio; ganar EP en medio no molesta
    level(TOMAS, 12); G.Run(3); eq(#boss.ns.Tied(one), 2, "empate"); boss.ns.StartRoll(one); G.Run(2); boss.ns.Add("ep", { w = { LYN, TOMAS }, v = 10, r = "stay" }); mira.ns.Award(theirs, LYN, 130); G.Run(2); G.Roll(LYN, 90); G.Roll(TOMAS, 10); G.Run(5)
    eq(boss.ns.Winner(one), nil, "ganó otro objeto: el roll no vale"); eq(boss.ns.Rolling(), nil, "cancelado"); G.Run(20); boss.ns.Undo(boss.ns.Winner(two)); G.Run(3)
    level(TOMAS, 12); level(LYN, 12); G.Run(3); boss.ns.StartRoll(one); G.Run(2); boss.ns.Add("ep", { w = { LYN, TOMAS }, v = 10, r = "stay" }); G.Roll(LYN, 90); G.Roll(TOMAS, 10); G.Run(5); eq(boss.ns.Winner(one) and boss.ns.Winner(one).p, LYN, "el EP no cancela el roll"); G.Run(20); boss.ns.Undo(boss.ns.Winner(one)); G.Run(3)
    for _, e in ipairs(undo) do boss.ns.Undo(e) end; for _, e in ipairs(boss.ns.state.log) do if e.k == "ep" and e.r == "stay" and not e.auto and not boss.ns.state.undone[boss.ns.EntryId(e)] then boss.ns.Undo(e) end end
    boss.ns.RemoveLoot(one); boss.ns.RemoveLoot(two); G.Run(40); eq(boss.ns.Pending(), 0, "cola vacía"); for _, q in ipairs(lyn.ns.questions) do q.mine = q.mine or "pass" end; lyn.ns.Fire("QUESTION"); G.Run(3)
end
-- motivo, nadie lo quiere, aviso para comerciar, preguntar otra vez
do
    boss.ns.AddLootByHand("|cffa335ee|Hitem:102:::::::1:90:250::5:1:9999|h[Starving Void Trinket]|h|r"); boss.ns.AskRaid(); G.Run(3); local it = boss.ns.data.loot[#boss.ns.data.loot]
    ok(lyn.shows("¿Quieres este objeto?"), "pregunta")
    local bar; for _, o in ipairs(lyn.objects) do if o.Time and o.ends and o:IsVisible() then bar = o end end; ok(bar, "barra de tiempo"); G.Run(20); bar.scripts.OnUpdate(bar); local w = bar.fill.w; ok(w > 400 and w < 500, "va por dos tercios: " .. w); if os.getenv("DIBUJO") then G.Html(lyn, os.getenv("DIBUJO") .. "/barra.html", {}) end
    G.Run(30); bar.scripts.OnUpdate(bar); ok(bar.fill.w < 140, "casi vacía"); G.Run(15); ok(not lyn.shows("¿Quieres este objeto?"), "se cierra al acabar el tiempo")
    for i = #boss.ns.data.loot, 1, -1 do if boss.ns.data.loot[i] ~= it then table.remove(boss.ns.data.loot, i) end end; boss.ns.ShowWindow("loot"); G.Run(1); boss.click("Starving Void Trinket"); G.Run(1)
    boss.click("Ask again"); G.Run(2); ok(lyn.shows("¿Quieres este objeto?"), "otra vez"); lyn.click("Mejora menor, 82 GP"); lyn.click("Confirmar: Mejora menor, 82 GP"); boss.ns.AnswerFor(it, TOMAS, "up"); G.Run(70); do local n = 0; for _, x in ipairs(lyn.ns.data.loot) do n = n + (x.id == it.id and 1 or 0) end; eq(n, 1, "sin duplicar") end
    eq(boss.ns.Candidates(it)[1].id, TOMAS, "primero Tomas"); it.eq[LYN] = nil; boss.ns.gear[LYN] = { [13] = "item:5::", [14] = "item:9001::" }; eq(#boss.ns.Worn(it, LYN), 2, "sus dos abalorios"); boss.ns.gear[LYN] = nil; boss.click("Lyn-" .. A); G.Run(1); boss.click("Award to Lyn-" .. A); ok(boss.shows("is not first in line"), "pide el motivo"); eq(boss.ns.Winner(it), nil, "aún no")
    local edit; for _, o in ipairs(boss.objects) do if o.kind == "EditBox" and o:IsVisible() and o.hint.text == "Write the reason" then edit = o end end
    if os.getenv("DIBUJO") then G.Html(boss, os.getenv("DIBUJO") .. "/motivo.html", {}) end edit:SetText("  a|"); local quiet = pcall(boss.click, "Confirm"); eq(boss.ns.Winner(it), nil, "motivo vacío no sirve"); edit:SetText("Only tank|\n upgrade"); boss.click("Confirm"); G.Run(3)
    eq(lyn.ns.Winner(it).x, "Only tank upgrade", "motivo guardado"); eq(lyn.ns.Winner(it).p, LYN, "entregado"); local why = table.concat(boss.ns.WhyWon(boss.ns.Winner(it)), " "); ok(why:find("First in line was Tomas") and why:find("Reason: Only tank upgrade"), "motivo del officer: " .. why)
    do local e = boss.ns.Winner(it); boss.ns.Undo(e); G.Run(3); boss.ns.Award(it, TOMAS, 163); G.Run(3); why = table.concat(lyn.ns.WhyWon(lyn.ns.Winner(it)), " "); ok(why:find("Ganó por prioridad: Mejora, 9%.%d%d de PR%. Seguía Lyn: Mejora menor, 9%.%d%d"), "motivo por PR: " .. why)
        lyn.ns.ShowWindow("raids"); G.Run(1); local hit; for _, o in ipairs(lyn.objects) do if o.item and o.item.won and o.item.won.p == TOMAS and o:IsVisible() and o.scripts.OnEnter then o.scripts.OnEnter(o); hit = o end end
        if hit then ok(table.concat(lyn.env.ImperialRaidersEPGPTooltip.lines, " "):find("Por qué lo ganó Tomas", 1, true), "al pasar el mouse"); hit.scripts.OnLeave(hit) end
        lyn.ns.ShowWindow("players"); lyn.ns.ShowPlayer(TOMAS); G.Run(1); hit = nil; for _, o in ipairs(lyn.objects) do if o.item and o.item.won and o:IsVisible() and o.scripts.OnEnter then o.scripts.OnEnter(o); hit = o end end; ok(hit and table.concat(lyn.env.ImperialRaidersEPGPTooltip.lines, " "):find("Por qué lo ganó Tomas", 1, true), "en su ficha"); hit.scripts.OnLeave(hit); lyn.ns.ToggleWindow()
        boss.ns.Undo(boss.ns.Winner(it)); G.Run(3); boss.ns.Award(it, LYN, 82, nil, nil, "Only tank upgrade"); G.Run(3) end
    ok(not boss.ns.ValidEntry({ s = BOSS .. "#a", n = 1, t = G.now, k = "gp", p = LYN, v = 1, y = { s = "|Hx" } }), "motivo dañino rechazado"); boss.ns.ShowWindow("log"); G.Run(1); ok(boss.shows("Reason: Only tank upgrade"), "en History")
    -- aviso de comercio
    it.h = BOSS; it.t = G.now - 7200 + 29 * 60; G.Run(25); ok(table.concat(boss.printed, " "):find("can only be traded for 2%d more minutes"), "avisa a los 30"); local n = #boss.printed; G.Run(300); eq(#boss.printed, n, "una vez"); it.t = G.now - 7200 + 500; G.Run(25); ok(#boss.printed > n, "y a los 10")
    -- nadie lo quiere
    boss.ns.Undo(boss.ns.Winner(it)); G.Run(3); local players = 0; for _ in pairs(boss.ns.state.players) do players = players + 1 end
    eq(lyn.ns.Bin(it, "de"), nil, "una raider no"); boss.ns.Bin(it, "de"); G.Run(3); eq(lyn.ns.Winner(it).to, "de", "a desencantar"); local after = 0; for _ in pairs(boss.ns.state.players) do after = after + 1 end; eq(after, players, "sin jugadores de más"); eq(#boss.ns.ToDeliver(), #boss.ns.ToDeliver(LYN), "nada que entregar"); eq(boss.ns.TradeLeft(it), nil, "sin reloj")
    for _, tab in ipairs({ "log", "raids", "players", "loot" }) do boss.ns.ShowWindow(tab); G.Run(1); lyn.ns.ShowWindow(tab); G.Run(1) end; ok(boss.shows("Disenchanted"), "se ve en Loot"); lyn.ns.ToggleWindow()
    ok(not boss.ns.ValidEntry({ s = BOSS .. "#a", n = 1, t = G.now, k = "bin", to = "x", key = "k" }), "destino falso rechazado")
    G.combat = true; boss.ns.AddLootByHand("|cffa335ee|Hitem:101:::::::1:90:250::5:1:9999|h[Crown of the Fallen Star]|h|r"); boss.ns.AskRaid(); eq(#boss.ns.Unasked() > 0, true, "en pelea no pregunta"); G.combat = false; boss.ns.RemoveLoot(boss.ns.data.loot[#boss.ns.data.loot]); G.Run(2)
end
-- EP por tiempo en la raid
do
    local function stays() local n = 0; for _, e in ipairs(boss.ns.state.log) do if e.r == "stay" then n = n + 1 end end return n end
    local function begun() return boss.ns.state.raids[boss.ns.Night()].start end
    local function to(minutes) G.Run(begun() + minutes * 60 - G.now - 5) end
    local late = (G.now - begun()) / 60; ok(late < 200, "noche en curso: " .. late)
    local turn = (math.floor(late / 20) + 1) * 20; to(turn)
    local n, ep = stays(), lyn.ns.Player(LYN).ep; G.Run(40); eq(stays(), n + 1, "un turno, una vez"); eq(lyn.ns.Player(LYN).ep, ep + 10, "+10 a quien está, visto por todos")
    G.Run(600); eq(stays(), n + 1, "nada entre turnos"); eq(mira.ns.GiveRaid("stay", true, ("stay:%s:%s"):format(boss.ns.Night(), boss.ns.TurnClock(turn))) ~= nil, true, "otro officer lo repite"); G.Run(3); eq(lyn.ns.Player(LYN).ep, ep + 10, "y no cuenta dos veces")
    boss.ns.Undo(boss.ns.state.log[#boss.ns.state.log]); G.Run(3); to(turn + 20); G.Run(40); local after = stays(); eq(after, n + 2, "el turno siguiente")
    G.diff = 17; to(turn + 40); G.Run(400); eq(stays(), after, "el buscador de raids no cuenta"); G.diff = nil; G.Run(300); eq(stays(), after, "ni se paga tarde")
    boss.ns.Add("rules", { set = { every = 15, stay = 25 } }); G.Run(3); local l = math.floor((G.now - begun()) / 60); G.Run(30); after = stays(); ep = lyn.ns.Player(LYN).ep; to((math.floor(l / 15) + 1) * 15); G.Run(40); eq(stays(), after + 1, "cada 15"); eq(lyn.ns.Player(LYN).ep, ep + 25, "+25")
    boss.ns.Add("rules", { set = { every = 0 } }); G.Run(4000); eq(stays(), after + 1, "0 = apagado"); eq(boss.ns.StayTurn(), nil, "sin turnos")
    -- terminar: nada corre; un jefe sin iniciar pregunta y se puede contar
    boss.ns.Add("rules", { set = { every = 20, stay = 10 } }); G.Run(3); mira.ns.EndRaid(); G.Run(3); ok(not boss.ns.Running(), "terminada por otro officer"); after = stays(); G.Run(3000); eq(stays(), after, "no corre el tiempo")
    ep = lyn.ns.Player(LYN).ep; G.All("ENCOUNTER_END", 3055, "Olvidado", 15, 20, 1); G.Run(3); eq(lyn.ns.Player(LYN).ep, ep, "jefe sin iniciar: no suma"); ok(boss.shows("has not been started, so Olvidado"), "pregunta a quien lleva la raid"); ok(not lyn.shows("Olvidado"), "solo a esa persona")
    boss.click("Confirm"); G.Run(3); eq(lyn.ns.Player(LYN).ep, ep + 90, "contado, y es first kill"); ok(boss.ns.Running(), "y la raid queda iniciada"); boss.ns.Undo(boss.ns.state.log[#boss.ns.state.log - 1]); boss.ns.Undo(boss.ns.state.log[#boss.ns.state.log]); G.Run(3)
    boss.ns.StartRaid(); mira.ns.StartRaid(); G.Run(3); G.Run(6 * 3600); eq(boss.ns.Running(), nil, "a las 6 horas se detiene sola"); boss.ns.StartRaid(); G.Run(3); ok(mira.ns.Running() and lyn.ns.Running(), "se puede iniciar otra vez")
end
-- quitar y devolver
mira.ns.Add("del", { p = KAEL }); G.Run(2); eq(#boss.ns.Standings(), 5, "fuera de la tabla"); local inv = boss.ns.InviteList(); eq(#inv, 5, "fuera de invitaciones"); ok(boss.ns.Player(KAEL).ep > 0, "queda su historial")
boss.ns.GiveRaid("prog"); G.Run(2); ok(not boss.ns.Player(KAEL).team, "ganar EP no lo devuelve"); mira.ns.Add("del", { p = TOMAS }); G.Run(1); local size = #boss.ns.state.log; G.All("ENCOUNTER_END", 3003, "Vorasius", 15, 20, 1); G.Run(3); ok(not boss.ns.Player(TOMAS).team, "matar un jefe tampoco"); eq(#boss.ns.state.log, size + 2, "jefe y first kill, ni anota altas de más"); mira.ns.Add("add", { list = { { p = TOMAS } } })
mira.ns.Add("add", { list = { { p = KAEL } } }); G.Run(2); eq(#boss.ns.Standings(), 6, "devuelto")
-- cambio de nombre
local before, came = boss.ns.Player(KAEL).ep, select(2, boss.ns.Attendance(KAEL)); ok(came > 0, "tenía asistencia"); boss.ns.Add("ren", { p = KAEL, q = NADIE }); G.Run(2); eq(lyn.ns.Player(NADIE).ep, before, "historial al nombre nuevo"); eq(lyn.ns.state.players[KAEL], nil, "sin duplicado"); eq((select(2, lyn.ns.Attendance(NADIE))), came, "asistencia")
-- alguien que estuvo ausente se pone al día por un officer
G.guild[TOMAS].far = nil
local m0 = boss.sent + mira.sent; local tomas = G.Client(TOMAS); G.Run(400); do local n = 0; for _ in pairs(tomas.ns.data.entries) do n = n + 1 end; print("SYNC", n .. " cambios", boss.sent + mira.sent - m0 .. " mensajes"); eq(boss.ns.Pending() + mira.ns.Pending(), 0, "cola vacía") end
local function same(a, b) for id, p in pairs(a.ns.state.players) do local q = b.ns.state.players[id]; if not q or math.abs(p.ep - q.ep) > 1e-6 or math.abs(p.gp - q.gp) > 1e-6 then return false end end return true end
ok(same(boss, tomas) and same(tomas, boss), "Tomas al día"); eq(boss.ns.WithoutAddon()[1], KAEL, "solo falta Kael"); eq(#boss.ns.WithoutAddon(), 1, "Tomas ya tiene el addon")
-- descuento semanal, dos officers a la vez, una sola vez
G.raid = {}; G.All("GROUP_ROSTER_UPDATE")
local ep, gp = boss.ns.Player(LYN).ep, boss.ns.Player(LYN).gp
G.Jump(604800); G.Run(1300); eq(math.floor(boss.ns.Player(LYN).ep * 100 + .5), math.floor(ep * 90 + .5), "descuento de EP"); eq(boss.ns.Player(LYN).gp, gp * .9, "descuento de GP"); ok(same(boss, tomas) and same(boss, lyn), "todos iguales")
local decay; for _, e in ipairs(boss.ns.state.log) do if e.k == "decay" then decay = e end end
boss.ns.Undo(decay); G.Run(1300); eq(boss.ns.Player(LYN).ep, ep, "descuento deshecho, no vuelve solo")
-- recargar conserva todo; perder los datos también
do -- mover de grupo y recordar
    local function at(c, id) return c.ns.group[id].sub end
    local before = G.raid; G.raid = { BOSS, MIRA, TOMAS, LYN, KAEL }; G.assist = { [MIRA] = true }; G.All("GROUP_ROSTER_UPDATE"); G.Run(3)
    ok(not lyn.ns.MovePlayer(KAEL, 3), "una raider no mueve"); ok(mira.ns.MovePlayer(KAEL, 3), "mueve una asistente"); G.Run(8); eq(at(lyn, KAEL), 3, "movido para todos"); eq(boss.ns.data.seats[KAEL][1], 3, "el líder lo recuerda")
    ok(boss.ns.MovePlayer(LYN, 3, KAEL), "intercambio"); G.Run(8); eq(at(boss, LYN), 3, "cambio 1"); eq(at(boss, KAEL), 1, "cambio 2"); eq(mira.ns.data.seats[KAEL][1], 1, "recordado por ambos")
    G.sub[LYN] = 2; G.All("GROUP_ROSTER_UPDATE"); G.Run(20); eq(at(boss, LYN), 2, "a mano en el juego: no se insiste"); eq(#boss.ns.Misplaced(), 1, "fuera de lugar")
    mira.ns.RestoreGroups(); G.Run(10); eq(at(boss, LYN), 3, "Restore groups, de un officer que no lleva la raid")
    -- sale y vuelve: el juego la deja en otro grupo y el addon la devuelve
    local all = G.raid; G.raid = { BOSS, MIRA, TOMAS, KAEL }; G.All("GROUP_ROSTER_UPDATE"); G.Run(5); G.sub[LYN] = 1; G.raid = all; G.combat = true; G.All("GROUP_ROSTER_UPDATE"); G.Run(10); eq(G.sub[LYN], 1, "en combate no"); G.combat = false; G.All("PLAYER_REGEN_ENABLED"); G.Run(10); eq(at(boss, LYN), 3, "al entrar vuelve a su grupo")
    -- grupo lleno: cambia con alguien que no es de ahí
    for _, id in ipairs({ BOSS, MIRA, TOMAS, KAEL, LYN }) do boss.ns.data.seats[id] = nil; G.sub[id] = 1 end; G.sub[LYN] = 2; G.raid = { BOSS, MIRA, TOMAS, LYN, KAEL, NADIE }; G.sub[NADIE] = 1; boss.ns.data.seats[LYN] = { 1, G.now }; G.All("GROUP_ROSTER_UPDATE"); G.Run(5); boss.ns.RestoreGroups(); G.Run(10); eq(at(boss, LYN), 1, "entra al grupo lleno"); local c = 0; for _, id in ipairs(G.raid) do if G.sub[id] == 1 then c = c + 1 end end; eq(c, 5, "siguen cinco")
    local moves = G.moves; G.Run(120); eq(G.moves, moves, "y se queda quieto")
    -- lista completa a un officer que no la tiene; basura rechazada
    mira.ns.data.seats = {}; mira.ns.AskForHistory(true); G.Run(20); eq((mira.ns.data.seats[LYN] or {})[1], 1, "lista completa"); lyn.ns.Send("GUILD", "P", { g = { [KAEL] = { 8, G.now } } }, true); G.Run(5); eq((boss.ns.data.seats[KAEL] or { 1 })[1], 1, "de un raider no vale")
    mira.ns.Send("GUILD", "P", { g = { [KAEL] = { 9, G.now }, [BOSS] = { 2.5, G.now } } }, true); G.Run(5); eq((boss.ns.data.seats[KAEL] or { 1 })[1], 1, "grupo 9 no"); eq(boss.ns.data.seats[BOSS], nil, "ni 2,5")
    boss.ns.data.seats, mira.ns.data.seats, G.sub, G.assist, G.raid = {}, {}, nil, nil, before; G.All("GROUP_ROSTER_UPDATE"); G.Run(3)
end
local saved = boss.saved(); boss.quit(); table.remove(G.clients, 1)
boss = G.Client(BOSS, saved); G.Run(120); ok(same(boss, mira), "tras /reload")
local e = boss.ns.Add("ep", { w = { LYN }, v = 5, r = "fix", x = "prueba" }); G.Run(3); boss.quit(); table.remove(G.clients)
boss = G.Client(BOSS); G.Run(400); ok(same(boss, mira), "datos perdidos: los recupera"); boss.ns.Add("ep", { w = { LYN }, v = 5, r = "fix" }); G.Run(3); ok(same(boss, mira) and same(boss, lyn), "y sigue anotando sin repetir números")
-- texto de la página
eq(mira.ns.ImportText("basura"), nil, "texto malo"); eq(mira.ns.ImportText(boss.ns.ExportText()), 0, "ida y vuelta")
-- reglas en la ventana
boss.ns.ShowWindow("rules"); G.Run(1); boss.click("+"); G.Run(1); boss.click("Save"); G.Run(3); local r = lyn.ns.state.rules; eq(r.oil, 2, "el GM cambia una regla y llega a todos")

end

-- modo de prueba: no envía, no guarda, no invita, no susurra; al salir todo queda igual
G.raid = {}; G.All("GROUP_ROSTER_UPDATE"); G.Run(700)
do
    lyn.ns.ReadGroup(); local before, sent, inv, whis = lyn.saved(), lyn.sent or 0, #lyn.invites, #G.whispers
    local slash = lyn.env.SlashCmdList.IMPERIALRAIDERSEPGP; G.Run(2); sent = lyn.sent or 0
    slash("demo"); G.Run(1); ok(lyn.shows("DATOS DE PRUEBA"), "avisa que son datos de prueba")
    for id, e in pairs(lyn.ns.data.entries) do ok(lyn.ns.ValidEntry(e), "entrada de prueba válida " .. id .. " " .. e.k) end
    eq(#lyn.ns.Standings(), 21, "equipo inventado"); eq(#lyn.ns.Nights(), 6, "noches"); ok(not lyn.ns.Running(), "la demo empieza sin iniciar"); ok(lyn.ns.Standings()[21].ep < 500, "alguien bajo el mínimo"); lyn.ns.OpenTab("night"); G.Run(1); if arg[1] then G.Html(lyn, arg[1] .. "/demo-antes.html", {}) end
    do local ep = lyn.ns.Player(lyn.ns.me).ep; lyn.click("Iniciar raid"); G.Run(2); ok(lyn.shows("Terminar raid"), "iniciada en la demo"); eq(lyn.ns.Player(lyn.ns.me).ep, ep, "aún nada"); G.Run(4); eq(lyn.ns.Player(lyn.ns.me).ep, ep + 50, "a la hora"); G.Run(8); eq(lyn.ns.Player(lyn.ns.me).ep, ep + 60, "tiempo"); lyn.ns.EndRaid(); G.Run(30); eq(lyn.ns.Player(lyn.ns.me).ep, ep + 60, "terminada: se detiene")
        lyn.ns.StartRaid(); G.Run(32); eq(lyn.ns.Player(lyn.ns.me).ep, ep + 120, "otra vez: jefe y otro turno, sin repetir"); eq(#lyn.ns.Nights(), 7, "la noche de hoy") end local _, rk = lyn.ns.ReadyList(); ok(rk.ready > 5 and rk.flask > 0 and rk.pot > 0 and rk.ench > 0, "raid check de prueba"); lyn.ns.OpenTab("check"); G.Run(1)
    do
        local function shown() local t = {}; for _, o in ipairs(lyn.objects) do if o.item and o.item.ilvlN ~= nil and o:IsVisible() then t[#t + 1] = o.item.ilvlN end end return t end
        local function first() for _, o in ipairs(lyn.objects) do if o.item and o.item.status and o:IsVisible() then return o.item end end end
        local was = first().id; lyn.click("Ilvl"); local t = shown(); ok(#t > 5, "hay filas"); for i = 2, #t do ok(t[i - 1] >= t[i], "de mayor a menor") end; G.Run(1); lyn.ns.Refresh(); G.Run(1); ok(first().ilvlN == t[1], "se mantiene al actualizar"); if arg[1] then G.Html(lyn, arg[1] .. "/demo-orden.html", {}) end
        lyn.click("Ilvl ↓"); t = shown(); for i = 2, #t do ok(t[i - 1] <= t[i], "de menor a mayor") end; lyn.click("Ilvl ↑"); eq(first().id, was, "vuelve al orden original")
    end lyn.ns.ShowGear(lyn.ns.demo.raid[8]); G.Run(1); ok(lyn.shows("Sin encantar") and lyn.shows("289 (6/6)"), "ficha de prueba"); if arg[1] then G.Html(lyn, arg[1] .. "/demo-equipo.html", {}) end; for _, o in ipairs(lyn.env.UIParent.kids) do if o.strata == "DIALOG" then o:Hide() end end
    for _, tab in ipairs({ "inv", "check", "loot", "table", "night", "raids", "players", "log", "rules", "how" }) do lyn.ns.OpenTab(tab); G.Run(1); if arg[1] then G.Html(lyn, arg[1] .. "/demo-" .. tab .. ".html", {}) end end
    do -- lista de compras de ejemplo
        slash("shop"); G.Run(1); ok(lyn.shows("Es un ejemplo") and lyn.shows("0 / 20") and lyn.shows("12 / 20"), "lista de ejemplo"); lyn.click("Anillo"); ok(lyn.ns.demo, "sin la casa abierta solo avisa")
        lyn.ns.HideShop(); lyn.auction(true); G.Run(1); lyn.click("Lista de raid: faltan 7"); ok(lyn.shows("Es un ejemplo"), "sale con el botón"); lyn.query = nil; lyn.click("Anillo"); eq(lyn.query.itemClassFilters[1].subClassID, 10, "y busca de verdad"); lyn.auction(false); ok(not lyn.shows("Es un ejemplo"), "se cierra")
    end
    do -- lista de first kills
        lyn.ns.ShowFirsts(); G.Run(1); ok(lyn.shows("First kills"), "ventana de first kills"); if arg[1] then G.Html(lyn, arg[1] .. "/demo-first.html", {}) end
        for _, o in ipairs(lyn.objects) do if o.none and o.note and o.table then o:Hide() end end
    end
    do -- Invites: raid por grupos, externos y raid de 30
        local n = 0; lyn.ns.OpenTab("inv"); G.Run(1); ok(lyn.shows("▣ 2") and lyn.shows("▣ 11") and lyn.shows("Total 17") and lyn.shows("Grupo 1") and lyn.shows("Grupo 8") and lyn.shows("Faltan: 4"), "cuenta por rol"); ok(lyn.shows("▣ Sin addon"), "sin addon")
        for i = 1, 13 do lyn.ns.group["Pug" .. i .. "-Otro"] = { sub = i < 4 and 4 or i < 9 and 5 or 6, rank = 0, cls = ({ "MAGE", "ROGUE", "DRUID" })[i % 3 + 1], online = i ~= 4, role = i < 4 and "Healer" or "DPS" } end
        lyn.ns.Fire("GROUP"); G.Run(1); ok(lyn.shows("▣ 7") and lyn.shows("▣ 21") and lyn.shows("Total 30") and lyn.shows("▣ Externo") and lyn.shows("▣ Desconectado"), "externos"); for _, o in ipairs(lyn.objects) do if o.edge and o.signs and o:IsVisible() then n = n + (o.id and 1 or 0); ok(o.y + 42 <= 626 and o.x + 170 <= 722, "cabe") end end; eq(n, 30, "los 30")
        if arg[1] then G.Html(lyn, arg[1] .. "/demo-inv30.html", {}) end; for i = 1, 13 do lyn.ns.group["Pug" .. i .. "-Otro"] = nil end; lyn.ns.Fire("GROUP"); G.Run(1)
    end
    do -- mover en la demo
        lyn.ns.OpenTab("inv"); G.Run(1); local from, to; for _, o in ipairs(lyn.objects) do if o.signs and o:IsVisible() then if o.sub == 1 and o.id == lyn.ns.me then from = o elseif o.sub == 7 and not o.id then to = to or o end end end
        from.scripts.OnDragStart(from); G.over = to; from.scripts.OnDragStop(from); G.over = nil; G.Run(1); eq(lyn.ns.group[lyn.ns.me].sub, 7, "arrastrada al grupo 7"); eq(lyn.ns.data.seats[lyn.ns.me][1], 7, "recordado")
    end
    do -- clic en un jefe: guía de aventuras
        local ns = lyn.ns; ns.OpenGuide(3204, "Otro nombre", 15); eq(lyn.guide[2] .. "-" .. lyn.guide[3] .. "-" .. lyn.guide[1], "22-704-15", "por su número, aunque cambie el idioma"); eq(lyn.guideTab, "model", "abre en el modelo"); eq(lyn.env.EJ_GetCurrentTier(), 1, "deja la guía en su expansión")
        ns.OpenGuide(3001, "Old Boss", 14); eq(lyn.guide[3], 501, "también en expansiones viejas"); lyn.guide = nil; ns.OpenGuide(999, "Nadie", 15); eq(lyn.guide, nil, "no existe"); ok(table.concat(lyn.printed, " "):find("Nadie no está en la guía"), "lo dice")
        G.combat = true; ns.OpenGuide(3204, "x", 15); eq(lyn.guide, nil, "en combate no"); G.combat = false
        ns.OpenTab("raids"); G.Run(1); local card; for _, o in ipairs(lyn.objects) do if o.item and o.item.e and o.item.e.k == "boss" and o.item.key and o.item.name == "Vaelgor & Ezzorak" and o:IsVisible() then card = o end end; ok(card, "tarjeta del jefe"); card.scripts.OnClick(card, "LeftButton"); G.Run(1); eq(lyn.guide and lyn.guide[3], 704, "Past raids"); ok(card.item.pick, "y queda elegido")
        lyn.guide = nil; ns.OpenTab("log"); G.Run(1); for _, o in ipairs(lyn.objects) do if o.item and o.item.change and o.item.e.k == "boss" and o:IsVisible() then o.scripts.OnClick(o, "RightButton"); eq(lyn.guide, nil, "clic derecho: deshacer"); o.scripts.OnClick(o, "LeftButton"); break end end; eq(lyn.guide and lyn.guide[3], 704, "History")
        lyn.guide = nil; ns.OpenTab("night"); G.Run(1); for _, o in ipairs(lyn.objects) do if o.item and o.item.ep and o.item.e and o.item.e.k == "boss" and o:IsVisible() then o.scripts.OnClick(o, "LeftButton"); break end end; eq(lyn.guide and lyn.guide[3], 704, "Raid night")
        local function level() for _, o in ipairs(lyn.env.UIParent.kids) do if o.shown and o.strata == "MEDIUM" then return "baja" end end return "alta" end
        eq(level(), "baja", "la ventana no tapa la guía"); lyn.env.EncounterJournal:Hide(); eq(level(), "alta", "al cerrar la guía vuelve arriba")
    end
    do -- Players: ícono, ranura e ilvl
        lyn.ns.ShowPlayer(lyn.ns.me); G.Run(1); ok(#lyn.ns.Won(lyn.ns.me) > 0 and lyn.shows("Ranura") and lyn.shows("289"), "ranura e ilvl"); local n = 0; for _, o in ipairs(lyn.objects) do if o.image and not o.count and o:IsVisible() then n = n + 1 end end; ok(n >= #lyn.ns.Won(lyn.ns.me), "íconos: " .. n)
    end
    do -- History por día y con filtros
        lyn.ns.OpenTab("log"); G.Run(1); local function rows() local t = {}; for _, o in ipairs(lyn.objects) do if o.item and o.item.change and o:IsVisible() then t[#t + 1] = o.item.e end end return t end
        do -- calendario
            local function cells() local t = {}; for _, o in ipairs(lyn.objects) do if o.label and o.w == 29 and o:IsVisible() then t[#t + 1] = o end end return t end
            local ns = lyn.ns; local today = ns.Night(); ok(lyn.shows(ns.MonthName(today:sub(1, 6))), "mes de hoy")
            local function days(key) return os.date("!*t", os.time({ year = tonumber(key:sub(1, 4)), month = tonumber(key:sub(5, 6)) + 1, day = 0, hour = 12 })).day end
            eq(#cells(), days(today), "días del mes"); local last, empty; for _, o in ipairs(cells()) do if o.item and o.item.d ~= today then last = o.item.d elseif not o.item then empty = o end; if o.label.text == tonumber(today:sub(7, 8)) then eq(o.item.d, today, "hoy tiene cambios") end end
            if empty then empty.scripts.OnClick(empty); G.Run(1); eq(rows()[1].d or ns.Night(rows()[1].t), today, "un día vacío no hace nada") end
            if last then for _, o in ipairs(cells()) do if o.item and o.item.d == last then o.scripts.OnClick(o); break end end; G.Run(1); eq(rows()[1].d or ns.Night(rows()[1].t), last, "el clic abre ese día") end
            table.insert(ns.state.log, 1, { s = ns.me .. "#x", n = 1, t = 1793500000, d = "20240229", k = "decay", v = 10 }); ns.Refresh(); G.Run(1)
            local moved = 0; while moved < 12 and pcall(lyn.click, "<") do moved = moved + 1; G.Run(1); ok(#rows() > 0, "mes con cambios") end; ok(moved >= 1, "mes anterior"); ok(lyn.shows("Febrero 2024"), "salta los meses vacíos"); eq(#cells(), 29, "bisiesto"); eq(cells()[1].x, 3 * 31 + 1, "el 1 cayó jueves")
            while moved > 0 and pcall(lyn.click, ">") do moved = moved - 1; G.Run(1) end; eq(moved, 0, "y vuelve"); eq(rows()[1].d or ns.Night(rows()[1].t), today, "a hoy"); table.remove(ns.state.log, 1); ns.Refresh(); G.Run(1)
        end
        local today = rows(); ok(#today > 5, "hoy"); for _, e in ipairs(today) do eq(e.d or lyn.ns.Night(e.t), lyn.ns.Night(), "solo hoy") end
        local function filter(name) for _, o in ipairs(lyn.objects) do if o.label and o.label.text == name and o.w == 130 and o:IsVisible() then o.scripts.OnClick(o) end end G.Run(1) end
        do local seen = {}; for _, o in ipairs(lyn.objects) do local i = o.item; if o.arts and i and i.change and o:IsVisible() then local e = i.e; if e.k == "ep" or e.k == "boss" or e.k == "raid" or e.k == "gp" then ok(i.art and i.art:find("media\\i%-%a+$") and io.open("media/" .. i.art:match("[^\\]+$") .. ".tga"), "ícono de puntos: " .. e.k .. " " .. tostring(e.r)); seen[i.art] = true end end end; local n = 0; for _ in pairs(seen) do n = n + 1 end; ok(n >= 5, "distintos: " .. n); for key in pairs(lyn.ns.REASONS) do ok(lyn.ns.PointsIcon({ k = key == "boss" and "boss" or "ep", r = key }), "motivo con ícono: " .. key) end end; filter("Loot"); eq(#rows(), 0, "hoy aún no se entregó loot"); ok(lyn.shows("Nada de este tipo ese día."), "lo dice"); filter("Todo")
        local other; for _, o in ipairs(lyn.objects) do local n = type(o.text) == "string" and o:IsVisible() and o.text:match("^Jefes: (%d+), %d+ cambios$"); if n and tonumber(n) >= 5 then other = other or o.text end end
        ok(other, "hay otra noche"); lyn.click(other); G.Run(1); filter("Loot"); ok(#rows() > 0, "hay loot"); for _, e in ipairs(rows()) do eq(e.k, "gp", "solo loot") end; do local n = 0; for _, o in ipairs(lyn.objects) do if o.arts and o.item and o.item.change and o:IsVisible() then for _, art in pairs(o.arts) do eq(art:IsShown() and true or false, true, "ícono en cada entrega"); n = n + 1 end end end; ok(n > 0, "íconos en History"); for _, o in ipairs(lyn.objects) do local i = o.item; if o.arts and i and i.change and o:IsVisible() and i.e.k == "gp" then ok(i.mark:find("i%-" .. i.e.a .. ":"), "ícono de la respuesta"); ok(i.mark ~= "" and not i.why:find("Mejora"), "ícono en vez de palabra"); eq(i.whoC[1], (lyn.ns.ClassColor(i.e.p)), "color de clase") end end; ok(lyn.shows("|t Mejora menor") and lyn.shows("|t Roll"), "qué significa cada uno"); for _, o in ipairs(lyn.objects) do local i = o.item; if o.arts and i and i.change and i.e.ro and i.e.ro[i.e.p] and o:IsVisible() then ok(i.why:find("i%-roll.*|t %d+") and not i.why:find("roll %d"), "dado: " .. i.why) end end end; if arg[1] then G.Html(lyn, arg[1] .. "/demo-log-loot.html", {}) end; filter("Todo"); ok(#rows() > 5, "otro día"); ok(rows()[1].d ~= lyn.ns.Night(), "cambia de día")
    end
    lyn.ns.OpenTab("loot"); lyn.ns.AskRaid(); G.Run(10); local item = lyn.ns.data.loot[1]; local list = lyn.ns.Candidates(item); ok(#list > 5, "la raid inventada responde")
    if arg[1] then G.Html(lyn, arg[1] .. "/demo-pregunta.html", {}) end
    do for _, o in ipairs(lyn.env.UIParent.kids) do if o.strata == "DIALOG" then o:Hide() end end; G.Run(70); lyn.ns.OpenTab("loot"); G.Run(1); ok(lyn.shows("Va primero"), "todos los objetos en la demo"); if arg[1] then G.Html(lyn, arg[1] .. "/demo-todos.html", {}) end; for _, it in ipairs(lyn.ns.data.loot) do it.till = lyn.env.GetServerTime() + 60 end end
    do -- quien usa la demo pide los cuatro, y va primero o empatado en todos
        for k = 1, 12 do
            local ns = lyn.ns; for _, it in ipairs(ns.data.loot) do local w = ns.Winner(it); if w then ns.Undo(w) end end; G.Run(1)
            for _, it in ipairs(ns.data.loot) do it.till = nil; it.ans[ns.me] = "up" end; ns.Fire("LOOT"); ns.OpenTab("loot"); G.Run(1)
            local mine, asks = nil, 0; for _, row in ipairs(ns.LootPlan()) do if row.act == "ask" then asks = asks + 1 end; for _, who in ipairs(row.pending or {}) do if who.id == ns.me then mine = who end end end
            if k == 1 then ok(mine and #mine.items >= 3, "a mí también me pregunta"); ok(asks >= 3, "las filas con empate preguntan: " .. asks); lyn.click("Todos los objetos (4)"); G.Run(1); if arg[1] then G.Html(lyn, arg[1] .. "/demo-empates.html", {}) end end
            local turns = 0
            while #ns.LootPlan() > 0 do
                turns = turns + 1; ok(turns < 40, "no se traba"); local did
                for _, row in ipairs(ns.LootPlan()) do
                    if row.act == "ask" then did = true; for _, who in ipairs(row.pending) do ns.SetWish(who.id, who.items[math.random(#who.items)]) end; break
                    elseif row.act == "roll" then did = true; ns.StartRoll(row.item); eq(#ns.Rolling().w, #row.claim, "solo quienes lo quieren"); ns.Award(row.item, row.claim[math.random(#row.claim)].id, row.claim[1].cost); ns.StopRoll(); G.Run(14); break
                    elseif row.act == "award" then did = true; ns.Award(row.item, row.claim[1].id, row.claim[1].cost); G.Run(1); break
                    elseif row.act == "bin" then did = true; ns.Bin(row.item, "de"); G.Run(1); break end
                end
                ok(did, "siempre hay algo que hacer")
            end
        end
        for _, it in ipairs(lyn.ns.data.loot) do local w = lyn.ns.Winner(it); if w then lyn.ns.Undo(w) end end; G.Run(20)
    end
    do -- anillo: salen los dos puestos
        local ring; for _, q in ipairs(lyn.ns.questions) do if #(lyn.ns.Wearing(q.l)) == 2 then ring = q end end; ok(ring, "anillo en la demo")
        for _, q in ipairs(lyn.ns.questions) do if q ~= ring then q.mine = "pass" end end; ring.mine = nil; ring.till = lyn.env.GetServerTime() + 50; lyn.ns.Fire("QUESTION"); G.Run(1); ok(lyn.shows("¿Quieres este objeto?"), "pregunta por el anillo"); local n = 0; for _, o in ipairs(lyn.objects) do if o.level and o.image and o.link and o.w == 322 and o:IsVisible() then n = n + 1 end end; eq(n, 2, "los dos anillos"); if arg[1] then G.Html(lyn, arg[1] .. "/demo-anillo.html", {}) end
        for _, q in ipairs(lyn.ns.questions) do q.mine = nil end
    end
    do
        for _, q in ipairs(lyn.ns.questions) do lyn.ns.Answer(q, q.id == item.id and "up" or "pass") end; lyn.ns.Fire("QUESTION"); G.Run(1); eq(#lyn.ns.Tied(item), 3, "empate de prueba"); lyn.ns.StartRoll(item); G.Run(2); lyn.click("Roll"); G.Run(0.3); if arg[1] then G.Html(lyn, arg[1] .. "/demo-roll.html", {}) end
        G.Run(33); ok(lyn.ns.Winner(item) or lyn.ns.roll, "se resuelve"); G.Run(60); if lyn.ns.Winner(item) then lyn.ns.Undo(lyn.ns.Winner(item)); G.Run(1) end; list = lyn.ns.Candidates(item)
    end
    for _, q in ipairs(lyn.ns.questions) do q.mine = "pass" end; lyn.ns.OpenTab("loot"); G.Run(1); detail(lyn); ok(lyn.shows("Entregar a " .. lyn.ns.Short(lyn.ns.Candidates(lyn.ns.data.loot[#lyn.ns.data.loot])[1].id)), "elegido: quien va primero, no quien respondió primero"); ok(lyn.shows("|cffffd100289|r"), "ilvl en las tarjetas de Loot"); lyn.raw = true; lyn.ns.Refresh(); G.Run(1); ok(not lyn.shows("|cffffd100289|r"), "sin cargar"); lyn.raw = nil; lyn.fire("GET_ITEM_INFO_RECEIVED", 1, true); G.Run(1); ok(lyn.shows("|cffffd100289|r"), "aparece al cargar")
    lyn.ns.Award(item, list[1].id, list[1].cost); G.Run(1); ok(lyn.ns.Winner(item), "entrega"); lyn.ns.StartTrade(list[1].id); ok(item.done, "comercio inventado"); lyn.ns.Undo(lyn.ns.Winner(item)); G.Run(1)
    lyn.ns.InviteOnline(); G.Run(6); local _, c = lyn.ns.InviteList(); eq(c.declined, 1, "una rechaza"); eq(c.raid, 19, "los otros entran")
    lyn.ns.WarnWithoutAddon(true); lyn.ns.RemindEnchants(); ok(lyn.shows("Te faltan 2"), "muestra el aviso"); lyn.ns.RemindEnchants(true); ok(lyn.shows("Te falta algo para la raid"), "aviso completo"); if arg[1] then G.Html(lyn, arg[1] .. "/demo-aviso.html", {}) end; lyn.ns.GiveRaid("prog"); lyn.ns.RewardPrepared(); lyn.ns.Add("rules", { set = { boss = 77 } }); G.Run(1300)
    eq(lyn.sent or 0, sent, "no envía nada"); eq(#lyn.invites, inv, "no invita"); eq(#G.whispers, whis, "no susurra"); eq(boss.ns.state.rules.boss, 40, "la guild no se entera")
    lyn.ns.OpenTab("table"); slash("demo"); G.Run(2); eq(#lyn.saved(), #before, "los datos reales quedan iguales"); ok(not lyn.ns.IsOfficer() and not lyn.ns.state.players["Tharion-" .. A], "vuelve a ser raider")
    slash("demo"); G.Run(1); G.raid = { BOSS, LYN }; G.All("GROUP_ROSTER_UPDATE"); G.Run(1); eq(lyn.ns.demo, nil, "se apaga al entrar a una raid"); ok(lyn.ns.group[BOSS], "y lee la raid real")
    G.raid = {}; G.All("GROUP_ROSTER_UPDATE"); G.Run(1)
end

-- dibujos y textos cortados
if arg[1] then
    local out, cut = arg[1], {}
    G.guild[VIEJO].online = true
    G.raid = { BOSS, MIRA, TOMAS, LYN, KAEL }; G.All("GROUP_ROSTER_UPDATE"); G.Run(20)
    local names = {}
    for i = 1, 22 do local nn = ({ "Tharion", "Seraphine", "Kaeldrin", "Mooncleave", "Isolde", "Brakthar" })[i % 6 + 1] .. string.char(96 + i) .. "-" .. (i % 5 == 0 and A or Q); names[i] = nn end
    local L2, night = {}, boss.ns.Night()
    for i, nn in ipairs(names) do L2[i] = { p = nn, c = ({ "WARRIOR", "PRIEST", "MAGE", "DRUID", "ROGUE", "PALADIN" })[i % 6 + 1], m = i < 3 and "Tank" or i < 7 and "Healer" or "DPS" } end
    boss.ns.Add("add", { list = L2 }); boss.ns.Add("role", { p = names[1], m = "Tank", o = "DPS" })
    for b, bn in ipairs({ "Imperator Averzian", "Vorasius", "Fallen-King Salhadaar", "Vaelgor & Ezzorak", "Lightblinded Vanguard", "Crown of the Cosmos" }) do
        boss.ns.Add("boss", { w = names, b = { VIEJO }, v = 400, enc = 4000 + b, name = bn, diff = 15, d = night, inst = "The Voidspire", pulls = b, key = "boss:x" .. b, auto = true }); G.Run(60)
    end
    G.raid = { BOSS, MIRA, TOMAS, LYN, KAEL }; G.All("GROUP_ROSTER_UPDATE"); G.guild[LYN].missing = { [1] = true, [3] = true, [11] = true, [12] = true }; lyn.fire("PLAYER_EQUIPMENT_CHANGED", 1)
    G.guild[NADIE].online = false
    G.Run(60); G.All("ENCOUNTER_END", 4006, "Crown of the Cosmos", 15, 20, 1)
    for i = 101, 104 do boss.ns.AddLootByHand(("|cffa335ee|Hitem:%d:::::::1:90:250::5:1:9999|h[%s]|h|r"):format(i, dofile(".tools/objetos.lua")[i][1])) end
    boss.ns.AskRaid(); G.Run(2); G.Html(lyn, out .. "/pregunta.html", cut); local L = boss.ns.data.loot; local it = L[#L]
    for i = 1, 11 do boss.ns.AnswerFor(it, names[i], ({ "up", "minor", "off", "mog", "up", "pass" })[i % 6 + 1]) end
    boss.ns.Award(L[#L - 1], names[4], 260); boss.ns.Award(L[#L - 2], names[1], 163); G.Run(2)
    boss.ns.ShowWindow("inv")
    for _, c in ipairs({ boss }) do for _, lang in ipairs({ "en", "es" }) do
        if lang == "es" then c.click("Español") end
        for _, q in ipairs(c.ns.questions) do q.mine = q.mine or "pass" end
        for _, tab in ipairs({ "inv", "check", "loot", "table", "night", "raids", "players", "log", "rules", "how" }) do
            if tab == "players" then c.ns.ShowPlayer(names[1]) else c.ns.OpenTab(tab) end
            G.Run((tab == "night" or tab == "check") and 30 or 1); for _, o in ipairs(c.env.UIParent.kids) do if o.strata == "DIALOG" then o.shown = false end end
            G.Html(c, out .. "/" .. lang .. "-" .. tab .. ".html", cut)
            if tab == "inv" then c.click(lang == "es" and "Editar equipo de raid" or "Edit raid team"); G.Run(1); G.Html(c, out .. "/" .. lang .. "-inv-edit.html", cut); c.click(lang == "es" and "Listo" or "Done") end
        end
    end end
    G.Html(lyn, out .. "/aviso.html", cut)
    for _, t in ipairs(cut) do print("NO CABE  " .. t) end
end
-- textos sin traducir
local es = boss.ns.Spanish
for f in io.lines("ImperialRaidersEPGP.toc") do if f:match("%.lua") and not f:match("Locale") then local s = io.open((f:gsub("%s", ""))):read("*a"); for t in s:gmatch('[%s%(%.]L%("(.-[^\\])"') do t = t:gsub('\\"', '"'):gsub("\\n", "\n"); if not es[t] then print("SIN TRADUCIR  " .. t) end end end end
for k, v in pairs(es) do local a, b = {}, {}; for x in k:gmatch("%%[%d%.%+]*%a") do a[#a + 1] = x end; for x in v:gmatch("%%[%d%.%+]*%a") do b[#b + 1] = x end; eq(table.concat(b), table.concat(a), "huecos de: " .. k) end
for k in pairs(G.bad) do print("GLOBAL QUE NO EXISTE EN LA PRUEBA  " .. k) end
print(n .. " comprobaciones, todo bien")
