-- Imperial Raiders EPGP – Locale.lua
-- Las claves son los textos en inglés. Los nombres de las pestañas no se traducen.
local _, ns = ...

local ES = {
    -- pestañas de datos
    ["Player"] = "Jugador", ["Role"] = "Rol", ["Status"] = "Estado", ["Action"] = "Acción", ["Answer"] = "Respuesta", ["PR if won"] = "PR si gana",
    ["Rank"] = "Puesto", ["Time"] = "Hora", ["Reason"] = "Motivo", ["Boss"] = "Jefe", ["Bosses"] = "Jefes", ["Item"] = "Objeto", ["Won by"] = "Ganador",
    ["Date"] = "Fecha", ["Answer, GP"] = "Respuesta, GP", ["When"] = "Cuándo", ["What happened"] = "Qué pasó", ["Change"] = "Cambio", ["Changed by"] = "Hecho por",
    ["Raid"] = "Raid", ["Standby"] = "Banca", ["Tanks"] = "Tanks", ["Healers"] = "Healers", ["No role"] = "Sin rol", ["Attendance"] = "Asistencia",
    -- ventana
    ["%s. Last change: %s"] = "%s. Último cambio: %s", ["%s. No data yet"] = "%s. Aún sin datos", ["Raider"] = "Raider", ["Officer"] = "Officer",
    ["Join a guild to use Imperial Raiders EPGP."] = "Entra a una guild para usar Imperial Raiders EPGP.", ["Loading guild data..."] = "Cargando los datos de la guild...",
    ["Ctrl + mouse wheel here changes the size."] = "Ctrl + rueda del mouse aquí cambia el tamaño.",
    -- invitaciones
    ["In the raid: %d of %d"] = "En la raid: %d de %d",
    ["Ready to invite: %d. Invited: %d. Declined: %d. Offline: %d."] = "Por invitar: %d. Invitados: %d. Rechazaron: %d. Desconectados: %d.",
    ["Invite as they come online"] = "Invitar a medida que se conectan", ["On"] = "Sí", ["Off"] = "No",
    ["Invite everyone online (%d)"] = "Invitar a los conectados (%d)", ["Nobody left to invite"] = "Nadie más por invitar",
    ["Just came online"] = "Recién conectado", ["Online"] = "Conectado", ["Invited"] = "Invitado", ["Declined"] = "Rechazó", ["Offline"] = "Desconectado",
    ["In raid"] = "En la raid", ["In raid, no addon"] = "Raid, sin addon", ["Invite failed"] = "Falló la invitación",
    ["Invite"] = "Invitar", ["Invite again"] = "Reinvitar", ["Remove"] = "Quitar", ["Edit raid team"] = "Editar equipo de raid", ["Done"] = "Listo",
    ["Add player"] = "Agregar jugador", ["Add everyone in my raid"] = "Agregar a todos los de mi raid", ["Add back"] = "Devolver",
    ["Drag a player to another group: the addon remembers it. The raid leader's addon makes officers and guild tanks assistants."] = "Arrastra a un jugador a otro grupo y el addon lo recuerda. El addon del líder hace asistentes a los officers y a los tanks de la guild.",
    ["Reward for being ready"] = "Premio por llegar listo", ["Opens Raid check: the reward asks for enchants, flasks, potions and weapon oil."] = "Abre Raid check: el premio pide encantamientos, frascos, pociones y aceite de arma.", ["Rewarded"] = "Premiado",
    ["Reward %d ready players, +%d"] = "Premiar a %d listos, +%d", ["Ready players rewarded"] = "Listos ya premiados", ["Nobody ready to reward"] = "Nadie listo para premiar",
    ["EP for everyone who is Ready: enchanted, with flasks, potions and weapon oil. Once per night for each player. The Guild Master sets the amount in Rules."] = "EP para quien está Listo: encantado, con frascos, pociones y aceite de arma. Una vez por noche a cada jugador. El Guild Master fija la cantidad en Rules.",
    ["Test data: a raid night passes in half a minute. Watch Raid night."] = "Datos de prueba: una noche de raid pasa en medio minuto. Míralo en Raid night.",
    ["This is the order when it was awarded. The winner's PR went down afterwards."] = "Este es el orden del momento en que se entregó. El PR del ganador bajó después.",
    ["%s is also first for %s. After winning one, their PR drops to %.2f and the rest goes by the new order. Ask which one they prefer in All items."] = "%s también va primero en %s. Al ganar uno, su PR baja a %.2f y lo demás sigue el nuevo orden. Pregúntale cuál prefiere en Todos los objetos.",
    ["%s won another item during the roll, so the tie is over. Check the new order."] = "%s ganó otro objeto durante el roll y el empate ya no existe. Revisa el nuevo orden.",
    ["%s won two items at the same time from two officers. %s was decided with the old PR (%.2f, now %.2f): check who was next."] = "%s ganó dos objetos a la vez, de dos officers. %s se decidió con el PR viejo (%.2f, ahora %.2f): revisa quién seguía.",
    ["All items"] = "Todos los objetos",
    ["All items (%d)"] = "Todos los objetos (%d)",
    ["First in line"] = "Va primero",
    ["Next"] = "Sigue",
    ["Tied"] = "Empate",
    ["First for %d items"] = "Primero en %d",
    ["Waiting for their choice"] = "Esperando que elija",
    ["Answering, %d s"] = "Respondiendo, %d s",
    ["After %s"] = "Después de %s",
    ["Ask which one"] = "Preguntar cuál",
    ["Choose"] = "Elegir",
    ["Roll"] = "Roll",
    ["%s wants %s first."] = "%s quiere primero %s.",
    ["There is no loot waiting."] = "No hay botín pendiente.",
    ["I want this one"] = "Quiero este",
    ["Which one do you want first?"] = "¿Cuál quieres primero?",
    ["You are first in line, or tied for first, for all of these. When you win one, your PR goes from %.2f to about %.2f, and the others go to whoever is first then."] = "Vas primero o empatas en todos estos. Al ganar uno, tu PR pasa de %.2f a cerca de %.2f, y los demás van para quien quede primero.",
    ["The order updates after each award. If someone is first or tied for several items, ask which one they want: that one goes first, and the others follow the new order. Click an item to see everyone who wants it."] = "El orden se actualiza con cada entrega. Si alguien va primero o empata en varios, pregúntale cuál quiere: ese se entrega primero y los demás siguen el orden nuevo. Haz clic en un objeto para ver a todos los que lo quieren.",
    ["Ask in their addon: %s"] = "Preguntar en su addon: %s", ["%d players"] = "%d jugadores", ["%s wants %s"] = "%s quiere %s", ["Which one do they want first?"] = "¿Cuál quieren primero?", ["%d must choose"] = "Deben elegir %d", ["The others who tied chose another item first."] = "Los otros empatados eligieron primero otro objeto.",
    ["Raid Finder"] = "Buscador",
    ["Normal"] = "Normal",
    ["Heroic"] = "Heroico",
    ["Mythic"] = "Mítico",
    ["Upgrade: that slot is empty"] = "Mejora: esa ranura está vacía",
    ["Upgrade: +%d item levels"] = "Mejora: +%d de nivel",
    ["Better once upgraded"] = "Mejor cuando lo subas",
    ["Better once upgraded (%d now)"] = "Mejor cuando lo subas (%d hoy)",
    ["Same item level"] = "Mismo nivel",
    ["Not an upgrade: %d item levels"] = "No es mejora: %d de nivel",
    ["Both %s"] = "Ambos %s",
    ["Reaches %d, yours %d"] = "Llega a %d, el tuyo a %d",
    ["Loading..."] = "Cargando...",
    ["Cannot compare"] = "No se puede comparar",
    ["Click: see this boss in the Adventure Guide"] = "Clic: ver este jefe en la guía de aventuras", ["The Adventure Guide cannot be opened in combat."] = "La guía de aventuras no se puede abrir en combate.",
    ["The Adventure Guide is not available."] = "La guía de aventuras no está disponible.", ["%s is not in the Adventure Guide."] = "%s no está en la guía de aventuras.",
    ["What each icon means"] = "Qué significa cada ícono",
    ["Boss killed on the first pull"] = "Jefe derrotado al primer intento", ["First pull kill"] = "Jefe al primer intento", ["First pull kill, +%d"] = "Jefe al primer intento, +%d", ["Each boss killed on the first pull, extra"] = "Cada jefe al primer intento, extra",
    ["First kill ever, Normal"] = "Primera muerte en la guild, normal",
    ["First kill ever, Heroic"] = "Primera muerte en la guild, heroico",
    ["First kill ever, Mythic"] = "Primera muerte en la guild, mítico",
    ["First kill ever, by difficulty, extra"] = "Primera muerte en la guild: N / H / M, extra",
    ["First kill"] = "First kill",
    ["First kills"] = "First kills",
    ["First kill: %s"] = "First kill: %s",
    ["Killed"] = "Ya cayó",
    ["Not yet"] = "Pendiente",
    ["Only the guild's first kill gives extra EP: Normal +%d, Heroic +%d, Mythic +%d."] = "Solo la primera muerte de la guild da EP extra: normal +%d, heroico +%d, mítico +%d.",
    ["The first kill of %s was already rewarded."] = "El first kill de %s ya se premió.",
    ["%s has no first kill reward. Give +%d EP to the %d players who were there?"] = "%s no tiene premio de first kill. ¿Dar +%d EP a los %d que estuvieron?",
    ["Marked as already killed: %d"] = "Jefes marcados como ya derrotados: %d",
    ["Marked as not killed: %d"] = "Jefes marcados como pendientes: %d",
    ["It is added automatically. If a boss died without the addon, an officer can click it to mark it."] = "Se suma solo. Si un jefe cayó sin el addon, un officer puede hacer clic para marcarlo.",
    ["Announce in raid chat (1 = yes, 0 = no)"] = "Avisar en el chat de la raid (1 = sí, 0 = no)",
    ["Complete"] = "Completo", ["Oil"] = "Aceite", ["Own"] = "Propio", ["Weapon oil or stone"] = "Aceite o piedra", ["Weapon oils or stones, at least (0 = off)"] = "Aceites o piedras de arma, mínimo (0 = no)",
    ["Open the auction house to search for it."] = "Abre la casa de subastas para buscarlo.",
    ["You have everything for the raid."] = "Tienes todo para la raid.",
    ["For the raid"] = "Para la raid",
    ["Example, not your real list. Searching works, and buying spends real gold."] = "Es un ejemplo, no tu lista real. Buscar funciona, y comprar gasta oro de verdad.",
    ["Write /epgp shop to see the shopping list, or press its button in the auction house."] = "Escribe /epgp shop para ver la lista de compras, o pulsa su botón en la casa de subastas.",
    ["Raid list: %d missing"] = "Lista de raid: faltan %d", ["Raid list: ready"] = "Lista de raid: todo listo",
    ["The number is how many you have. Click to search. Open an item and the amount you are missing is filled in."] = "El número es cuántos tienes. Un clic lo busca. Al abrir un objeto, la cantidad que te falta queda escrita.",
    ["Gold frame: recommended for %s by Method (%s)."] = "Marco dorado: recomendado para %s por Method (%s).",
    ["Enchants"] = "Encantamientos",
    ["Ring"] = "Anillo",
    ["You are wearing"] = "Llevas puesto", ["Nothing in that slot"] = "Nada en ese lugar", ["This item does not say its slot"] = "Este objeto no dice su ranura", ["Choose an answer"] = "Elige una respuesta", ["Confirm: %s"] = "Confirmar: %s", ["Sent: %s"] = "Enviado: %s",
    ["Not sent yet. Press Confirm to send it."] = "Todavía no se envió. Pulsa Confirmar para enviarla.",
    ["Restore groups"] = "Restaurar grupos", ["Puts everyone back in their remembered group."] = "Devuelve a cada uno a su grupo recordado.", ["Only officers can move players."] = "Solo los officers pueden mover jugadores.",
    ["You need to be in the raid as leader or assistant."] = "Tienes que estar en la raid como líder o asistente.", ["Players cannot be moved in combat."] = "En combate no se puede mover a los jugadores.",
    ["Slot"] = "Ranura",
    ["Group %d"] = "Grupo %d", ["Total %d"] = "Total %d", ["Main tank"] = "Tank principal", ["Mark tanks (%d)"] = "Marcar tanks (%d)", ["Mark tanks"] = "Marcar tanks", ["Tanks marked"] = "Tanks marcados",
    ["Marks the raid's tanks as main tanks. The game asks for a click."] = "Marca a los tanks de la raid como tanks principales. El juego exige un clic.",
    ["Remove players who left. They stop appearing in Raid and Standings, but their history and points are kept."] = "Quita a quienes se fueron. Dejan de aparecer en Raid y Standings, pero su historial y sus puntos se conservan.",
    ["The raid team is empty. Click Edit raid team to add players."] = "El equipo de raid está vacío. Haz clic en Editar equipo de raid para agregar jugadores.",
    -- botín
    ["Boss loot"] = "Botín del jefe", ["Not awarded yet"] = "Sin entregar", ["Not asked yet"] = "Sin preguntar", ["Awarded to %s"] = "Entregado a %s", ["Delivered to %s"] = "En manos de %s",
    ["%s, %d GP"] = "%s, %d GP", ["Tier token"] = "Ficha de tier", ["Who wants it"] = "Quién lo quiere", ["%d of %d answered"] = "Respondieron %d de %d",
    ["Ask the raid (%d)"] = "Preguntar a la raid (%d)", ["Award to %s"] = "Entregar a %s", ["Undo"] = "Deshacer", ["Trade with %s"] = "Comerciar con %s", ["Awarded"] = "Entregado", ["Award"] = "Entregar",
    ["Equipped"] = "Equipado", ["EP / GP"] = "EP / GP", ["If won"] = "Si gana", ["Nobody wants it"] = "Nadie lo quiere", ["Disenchant it"] = "Desencantarlo", ["Send it to the guild bank"] = "Mandarlo al banco de la guild",
    ["Disenchanted"] = "Desencantado", ["To the guild bank"] = "Al banco de la guild", ["Nobody"] = "Nadie", ["Reason: %s"] = "Motivo: %s", ["Reason"] = "Motivo", ["Write the reason"] = "Escribe el motivo",
    ["%s is not first in line: %s is. Write why. Everyone will see it in History."] = "%s no va primero: va %s. Escribe el motivo. Todos lo verán en History.",
    ["The price is %d GP, not %d. Write why. Everyone will see it in History."] = "El precio es %d GP, no %d. Escribe el motivo. Todos lo verán en History.",
    ["Change my answer"] = "Cambiar mi respuesta", ["Ask again"] = "Preguntar otra vez", ["The raid is still answering."] = "La raid todavía está respondiendo.", ["Wait %d s"] = "Espera %d s", ["First in line: %s."] = "Va primero: %s.",
    ["%d min"] = "%d min", ["too late to trade"] = "ya no se comercia", ["%s can only be traded for %d more minutes."] = "%s solo se puede comerciar por %d minutos más.",
    ["Wait until the fight ends to ask the raid."] = "Espera a que termine la pelea para preguntar a la raid.", ["Seconds to answer for loot (0 = no limit)"] = "Segundos para responder (0 = sin límite)",
    ["Why %s won it"] = "Por qué lo ganó %s", ["Tied at %s PR. A roll decided it."] = "Empate con %s de PR. Lo decidió un roll.", ["did not roll"] = "no tiró", ["Round %d"] = "Vuelta %d",
    ["An officer chose %s. First in line was %s: %s, %s PR."] = "Un officer eligió a %s. Iba primero %s: %s, %s de PR.", ["Won by priority: %s, %s PR."] = "Ganó por prioridad: %s, %s de PR.",
    ["Next in line: %s, %s, %s PR."] = "Seguía %s: %s, %s de PR.", ["Nobody else wanted it: %s, %s PR."] = "Nadie más lo quería: %s, %s de PR.", ["Awarded by %s."] = "Entregado por %s.",
    ["Nobody is in the raid yet. Invite the players on the right."] = "Todavía no hay nadie en la raid. Invita a los jugadores de la derecha.", ["Missing: %d"] = "Faltan: %d", ["Nobody is missing."] = "No falta nadie.",
    ["No addon"] = "Sin addon", ["Guest"] = "Externo", ["Raid leader"] = "Líder de la raid", ["Assistant"] = "Asistente", ["Not in the raid team"] = "No es del equipo de raid",
    ["Start raid"] = "Iniciar raid", ["End raid"] = "Terminar raid", ["Points are running."] = "Los puntos están corriendo.", ["Starts the points: on time, time in the raid and bosses."] = "Hace correr los puntos: a la hora, tiempo en la raid y jefes.",
    ["End the raid? Automatic points stop for everyone."] = "¿Terminar la raid? Los puntos automáticos se detienen para todos.", ["The raid is not running: nothing is added automatically."] = "La raid no está iniciada: nada se suma solo.",
    ["The raid has not been started: no points are running. Press Start raid in /epgp."] = "La raid no se ha iniciado: no corren los puntos. Pulsa Iniciar raid en /epgp.",
    ["The raid has not been started, so %s gave no points. Start it now and count this boss?"] = "La raid no estaba iniciada, así que %s no dio puntos. ¿La inicias ahora y cuentas este jefe?",
    ["Whole raid"] = "Toda la raid", ["Raid started"] = "Raid iniciada", ["Raid ended"] = "Raid terminada",
    ["Rolling for %s: %d of %d."] = "Tirando por %s: %d de %d.", ["Roll in progress"] = "Tirada en curso", ["%d players are tied. A roll decides who gets it."] = "Hay %d jugadores empatados. Lo decide un roll.", ["Roll between %d players"] = "Roll entre %d jugadores",
    ["The game blocks rolls right now. Try again after the fight."] = "El juego bloquea las tiradas en este momento. Prueba después de la pelea.", ["Tie: roll for the item"] = "Empate: roll por el objeto", ["Tie again: roll once more"] = "Otro empate: tiren de nuevo",
    ["Your roll: %d"] = "Tu roll: %d", ["Only the tied players can roll."] = "Solo pueden tirar los empatados.", ["%s wins with %d!"] = "¡%s gana con %d!", ["Nobody rolled."] = "Nadie tiró.", ["The roll was stopped."] = "La tirada se canceló.",
    ["There is no roll now."] = "No hay ninguna tirada ahora.", ["Cancel the roll"] = "Cancelar la tirada", ["%d s"] = "%d s", ["Tie for testing"] = "Empate de prueba",
    ["Selected: %s. Cost in GP:"] = "Elegido: %s. Costo en GP:", ["%s won it for %d GP."] = "%s lo ganó por %d GP.",
    ["%s won it for %d GP. Open a trade: the item goes in by itself."] = "%s lo ganó por %d GP. Abre el comercio: el objeto entra solo.",
    ["Nobody has asked for it yet."] = "Nadie lo ha pedido todavía.", ["Add an answer by hand"] = "Anotar a mano",
    ["Everyone passes, the leader keeps the loot"] = "Todos pasan, el líder guarda el botín", ["Loot goes to %s. Everyone with the addon passes."] = "El botín va a %s. Todos los que tienen el addon pasan.",
    ["Automatic passing is off: the raid leader needs to be an officer with the addon."] = "Nadie pasa solo: el líder de la raid tiene que ser officer y tener el addon.",
    ["Automatic passing is off."] = "Nadie pasa solo: está apagado.", ["Only the raid leader can change this."] = "Solo el líder de la raid puede cambiar esto.",
    ["Upgrades for the main role come first, then minor upgrades, then off-spec. Within each group, the highest PR wins. Players below %d EP go last."] = "Primero van las mejoras para el rol principal, después las mejoras menores y al final el off-spec. En cada grupo gana el PR más alto. Quien tiene menos de %d EP va al final.",
    ["Loot from raid bosses appears here. You can also write /epgp add and shift-click an item."] = "Aquí aparece el botín de los jefes. También puedes escribir /epgp add y hacer Mayús-clic en un objeto.",
    ["Remove from the list"] = "Quitar de la lista", ["Below minimum"] = "Bajo el mínimo", ["Won"] = "Ganado", ["Minor (%d%%)"] = "Menor (%d%%)", ["Off-spec (%d%%)"] = "Off-spec (%d%%)",
    ["Upgrade"] = "Mejora", ["Minor upgrade"] = "Mejora menor", ["Minor"] = "Menor", ["Off-spec"] = "Off-spec", ["Transmog"] = "Transfiguración", ["Pass"] = "Pasar",
    ["%s is not in your bags or can no longer be traded."] = "%s no está en tus bolsas o ya no se puede comerciar.",
    ["Only officers can do that."] = "Solo los officers pueden hacer eso.", ["Write /epgp add and then shift-click the item."] = "Escribe /epgp add y luego haz Mayús-clic en el objeto.",
    ["That change is not valid and was not saved."] = "Ese cambio no es válido y no se guardó.", ["EPGP price: %d GP"] = "Precio EPGP: %d GP",
    -- tabla
    ["Main role first, off-spec second. Officers can click a role to change it. Ilvl is the last one saved when the player earned points."] = "Primero el rol principal, después el off-spec. Un officer puede hacer clic en un rol para cambiarlo. El ilvl es el último guardado al recibir puntos.",
    ["Load from website"] = "Cargar desde la página", ["Copy for website"] = "Copiar para la página", ["Main role"] = "Rol principal", ["None"] = "Ninguno", ["Set role"] = "Elegir rol", ["Swap them"] = "Invertirlos",
    ["No players yet. An officer adds them in Raid."] = "Aún no hay jugadores. Un officer los agrega en Raid.",
    -- noche
    ["EP tonight"] = "EP de esta noche", ["Give EP to the whole raid"] = "Dar EP a toda la raid", ["On time, +%d"] = "A la hora, +%d", ["Boss kill, +%d"] = "Jefe derrotado, +%d", ["Progress, +%d"] = "Progreso, +%d", ["Stayed to the end, +%d"] = "Se quedó hasta el final, +%d",
    ["On time and boss kills are added automatically."] = "Llegar a la hora y matar jefes se suman solos.",
    ["On time, boss kills and +%d EP every %d minutes are added automatically."] = "Se suman solos: a la hora, cada jefe y +%d EP cada %d minutos.", ["Next: %s server time."] = "Próximo: %s, hora del servidor.",
    ["Time in the raid"] = "Tiempo en la raid", ["Every %d minutes in the raid"] = "Cada %d minutos en la raid", ["Time spent in the raid"] = "Tiempo en la raid",
    ["For being in the raid, every so often"] = "Por estar en la raid, cada cierto tiempo", ["Minutes between those EP (0 = off)"] = "Cada cuántos minutos (0 = no dar)",
    ["On standby (same EP)"] = "En la banca (mismo EP)", ["Add to standby"] = "Agregar a la banca", ["Nobody"] = "Nadie",
    ["Enchants: %d of %d players have everything"] = "Encantamientos: %d de %d jugadores tienen todo", ["Missing enchant"] = "Le falta encantar", ["Not checked yet"] = "Sin comprobar",
    ["Checked"] = "Comprobado", ["Reported by their addon"] = "Lo informó su addon", ["Get closer to check"] = "Acércate para comprobarlo",
    ["Remind them"] = "Recordarles", ["You are not in a raid group."] = "No estás en un grupo de raid.",
    ["Addon not active: %d"] = "Sin el addon activo: %d", ["Everyone has the addon active."] = "Todos tienen el addon activo.", ["Tell them again"] = "Avisarles otra vez", ["Nothing yet tonight."] = "Todavía nada esta noche.",
    ["Head"] = "Cabeza", ["Shoulders"] = "Hombros", ["Chest"] = "Pecho", ["Legs"] = "Piernas", ["Feet"] = "Pies", ["Ring 1"] = "Anillo 1", ["Ring 2"] = "Anillo 2", ["Weapon"] = "Arma", ["Off-hand weapon"] = "Arma izquierda",
    -- revisión de la raid
    ["Flasks"] = "Frascos", ["Potions"] = "Pociones", ["Combat potions"] = "Pociones de combate", ["Ready"] = "Listo", ["Incomplete"] = "Le falta algo", ["Addon not active"] = "Sin addon activo", ["No data yet"] = "Aún sin datos",
    ["Fully enchanted"] = "Todo encantado", ["Ready: %d of %d players"] = "Listos: %d de %d jugadores", ["Short on flasks: %d, combat potions: %d, health potions: %d, weapon oil: %d. Missing enchants: %d."] = "Les faltan frascos: %d, pociones de combate: %d, de vida: %d, aceite: %d, encantamientos: %d.",
    ["Each addon reports its own bags. Health potions in red: too few. In orange: a stronger one exists. Oil: weapon oils, stones or ammo. Own: the class imbues its weapon."] = "Cada addon informa sus bolsas. Pociones de vida en rojo: pocas. En naranja: hay una más fuerte. Aceite: aceites, piedras o munición de arma; «Propio»: la clase imbuye su arma.",
    ["Raid check: what everyone brings"] = "Raid check: lo que trae cada uno", ["Flasks in bags, at least"] = "Frascos en las bolsas, mínimo", ["Health potions"] = "Pociones de vida", ["Health potions in bags, at least"] = "Pociones de vida, mínimo", ["Combat potions in bags, at least"] = "Pociones de combate, mínimo",
    ["Ilvl"] = "Ilvl", ["Click a player to see their gear, or Ilvl to sort."] = "Haz clic en un jugador para ver su equipo, o en Ilvl para ordenar.", ["Equipped item level: %.1f"] = "Nivel de objeto equipado: %.1f", ["Enchanted"] = "Encantado", ["Not enchanted"] = "Sin encantar", ["Missing enchants: %d"] = "Encantamientos que faltan: %d", ["Shirt"] = "Camisa", ["Tabard"] = "Tabardo",
    ["Neck"] = "Cuello", ["Back"] = "Espalda", ["Wrist"] = "Muñecas", ["Hands"] = "Manos", ["Waist"] = "Cintura", ["Trinket 1"] = "Abalorio 1", ["Trinket 2"] = "Abalorio 2", ["Off-hand"] = "Mano izquierda",
    ["Asking their addon..."] = "Preguntando a su addon...", ["Their addon is not active. Get closer to them, out of combat, to see their gear."] = "No tiene el addon activo. Acércate, fuera de combate, para ver su equipo.",
    ["You are not ready for the raid"] = "Te falta algo para la raid", ["%d more needed"] = "Faltan %d",
    -- raids pasadas y jugadores
    ["No raids yet."] = "Aún no hay raids.", ["%d players"] = "%d jugadores", ["%d items"] = "%d objetos", ["1 item"] = "1 objeto", ["Killed at %s, pull %d"] = "Derrotado a las %s, pull %d",
    ["Point at an item to see why it was won."] = "Pasa el mouse por un objeto para ver por qué se ganó.", ["No loot recorded."] = "Sin botín anotado.", ["Who was there: %d players"] = "Quiénes estuvieron: %d jugadores",
    ["Attendance: %d of %d nights (%d%%)"] = "Asistencia: %d de %d noches (%d%%)", ["Items won: %d"] = "Objetos ganados: %d", ["%d of %d"] = "%d de %d",
    ["Present"] = "Presente", ["Absent"] = "Ausente", ["Part on standby"] = "Parte en banca", ["Part of the raid"] = "Parte de la raid", ["Left the team"] = "Ya no está en el equipo",
    ["Amount"] = "Cantidad", ["Reason (optional)"] = "Motivo (opcional)", ["Give EP"] = "Dar EP", ["Add GP"] = "Sumar GP", ["Move history to another name"] = "Pasar el historial a otro nombre",
    ["%s will become %s. Points and history move to the new name."] = "%s pasará a ser %s. Los puntos y el historial van al nombre nuevo.", ["Confirm"] = "Confirmar", ["Cancel"] = "Cancelar", ["More"] = "Más",
    -- historial
    ["Whole raid (%d)"] = "Toda la raid (%d)", ["Whole guild"] = "Toda la guild", ["Boss kill: %s"] = "Jefe derrotado: %s", ["Boss kill"] = "Jefe derrotado", ["On time"] = "A la hora", ["Progress"] = "Progreso", ["Stayed to the end"] = "Se quedó hasta el final",
    ["Came prepared"] = "Llegó preparado", ["Came prepared (Raid check)"] = "Llegar preparado (Raid check)", ["Correction"] = "Corrección", ["Correction: %s"] = "Corrección: %s", ["Weekly decay"] = "Descuento semanal", ["-%s%% EP and GP"] = "-%s%% de EP y GP",
    ["Undone: %s"] = "Deshecho: %s", ["No points"] = "Sin puntos", ["Main role: %s"] = "Rol principal: %s", ["Main role: %s, off-spec: %s"] = "Rol principal: %s, off-spec: %s", ["Added to the raid team"] = "Agregado al equipo de raid",
    ["Removed from the raid team"] = "Quitado del equipo de raid", ["History moved to %s"] = "Historial pasado a %s", ["Rules: %s"] = "Reglas: %s", ["undone by %s"] = "deshecho por %s", ["Undo this change"] = "Deshacer este cambio", ["Item"] = "Objeto",
    ["Nothing is ever deleted: a correction is a new line, with the name of the officer who made it. \"Auto\" means the addon added it for that officer. Officers can right-click a line to undo it."] = "Nunca se borra nada: una corrección es una línea nueva, con el nombre del officer que la hizo. \"Auto\" significa que el addon lo anotó por ese officer. Los officers pueden deshacer una línea con clic derecho.",
    ["Everything"] = "Todo", ["Points"] = "Puntos", ["Other changes"] = "Otros cambios", ["Nothing of this kind that day."] = "Nada de este tipo ese día.", ["No raid"] = "Sin raid", ["Raid"] = "Raid", ["1 change"] = "1 cambio", ["%d changes"] = "%d cambios",
    ["Nothing yet."] = "Todavía nada.", ["%d players"] = "%d jugadores",
    -- reglas
    ["EP: what players earn"] = "EP: lo que se gana", ["GP: what items cost"] = "GP: lo que cuestan los objetos", ["On time: in the raid by (server time)"] = "A la hora: hora límite (servidor)", ["Progress night"] = "Noche de progreso",
    ["Minimum EP to have priority"] = "EP mínimo para tener prioridad", ["Starting GP"] = "GP inicial", ["Weekly decay (%)"] = "Descuento semanal (%)", ["Normal base price"] = "Precio base en normal", ["Heroic base price"] = "Precio base en heroico", ["Mythic base price"] = "Precio base en mítico",
    ["Minor upgrade cost (%)"] = "Costo de mejora menor (%)", ["Off-spec cost (%)"] = "Costo de off-spec (%)", ["Officers: this rank and above"] = "Officers: este rango y los superiores", ["Save"] = "Guardar", ["Discard"] = "Descartar",
    ["Only the Guild Master can change these numbers. Everyone can see them. A change applies from that moment on: EP already given and items already paid stay the same, and the change is saved in History."] = "Solo el Guild Master puede cambiar estos números. Todos pueden verlos. Un cambio vale desde ese momento: el EP ya dado y los objetos ya pagados quedan igual, y el cambio se guarda en History.",
    -- explicación
    ["How EPGP works in %s"] = "Cómo funciona el EPGP en %s",
    ["You earn |cff8fdc8fEP|r for raiding. You pay |cffffb37aGP|r when you win an item. Your priority is |cffffd100PR = EP / GP|r, and the highest PR goes first."] = "Ganas |cff8fdc8fEP|r por raidear. Pagas |cffffb37aGP|r cuando ganas un objeto. Tu prioridad es |cffffd100PR = EP / GP|r, y el PR más alto va primero.",
    ["How you earn EP"] = "Cómo ganas EP", ["What a Heroic item costs"] = "Cuánto cuesta un objeto heroico", ["Who gets the item"] = "Quién se lleva el objeto", ["Good to know"] = "Conviene saber",
    ["In the raid by %s server time"] = "Estar en la raid a las %s (hora del servidor)", ["In the raid by %s server time (%s for you)"] = "Estar en la raid a las %s del servidor (%s para ti)", ["Each boss killed"] = "Cada jefe derrotado", ["Staying to the end"] = "Quedarse hasta el final", ["Coming with enchants, flasks, potions and oil"] = "Encantado, con frascos, pociones y aceite",
    ["Two-hand weapon"] = "Arma a dos manos", ["Trinket, one-hand weapon"] = "Abalorio, arma de una mano", ["Head, chest, legs"] = "Cabeza, pecho, piernas", ["Shoulders, hands, waist, feet, off-hand"] = "Hombros, manos, cintura, pies, mano izquierda", ["Neck, back, wrist, ring"] = "Cuello, espalda, muñecas, anillo",
    ["1. Upgrades for your main role, full price.\n2. Minor upgrades, %d%% of the price.\n3. Off-spec, %d%% of the price.\nWithin each group, the highest PR wins, and ties are rolled. Players below %d EP go last. Transmog is free, if nobody needs the item."] = "1. Mejoras para tu rol principal, precio completo.\n2. Mejoras menores, %d%% del precio.\n3. Off-spec, %d%% del precio.\nEn cada grupo gana el PR más alto, y los empates van a roll. Quien tiene menos de %d EP va al final. La transfiguración es gratis, si nadie necesita el objeto.",
    ["Normal items start at %d GP and Mythic items at %d GP.\nEveryone starts with %d GP.\nEvery week, EP and GP go down by %d%%, so recent raids count more.\nStandby players earn the same EP.\nEveryone passes and the raid leader trades each item to its winner."] = "Los objetos normales empiezan en %d GP y los míticos en %d GP.\nTodos empiezan con %d GP.\nCada semana, el EP y el GP bajan un %d%%, así las raids recientes cuentan más.\nLos jugadores en la banca ganan el mismo EP.\nTodos pasan, y el líder de la raid le entrega cada objeto a su ganador.",
    ["|cffffd100Example:|r with 2000 EP and 500 GP you have 4.00 PR. If you win an item of %d GP, you drop to %.2f PR."] = "|cffffd100Ejemplo:|r con 2000 EP y 500 GP tienes 4.00 de PR. Si ganas un objeto de %d GP, bajas a %.2f de PR.",
    -- datos de prueba
    ["TEST DATA. Nothing is sent or saved"] = "DATOS DE PRUEBA. Nada se envía ni se guarda",
    ["Leave the raid group first. Test data only works outside a raid."] = "Sal primero del grupo de raid. Los datos de prueba solo funcionan fuera de una raid.",
    ["Test data is on. Nothing is sent or saved. Write /epgp demo again to go back to your real data."] = "Datos de prueba activados. Nada se envía ni se guarda. Escribe /epgp demo otra vez para volver a tus datos reales.",
    ["Test data is off. These are your real data."] = "Datos de prueba apagados. Estos son tus datos reales.",
    -- ventanas sueltas
    ["Do you want this item?"] = "¿Quieres este objeto?", ["Item %d of %d"] = "Objeto %d de %d", ["Free"] = "Gratis", ["Your PR: %.2f"] = "Tu PR: %.2f", ["Your PR: %.2f. If you win: %.2f"] = "Tu PR: %.2f. Si ganas: %.2f",
    ["You can change your answer with /epgp loot until the time runs out."] = "Puedes cambiar tu respuesta con /epgp loot hasta que se acabe el tiempo.", ["There is nothing to answer now."] = "No hay nada que responder ahora.",
    ["You are missing %d enchants"] = "Te faltan %d encantamientos", ["You are missing 1 enchant"] = "Te falta 1 encantamiento", ["Have everything ready before the first pull to get the +%d EP reward."] = "Ten todo listo antes del primer pull para recibir el premio de +%d EP.",
    ["This closes by itself when nothing is missing."] = "Esto se cierra solo cuando no falta nada.", ["You are missing enchants: %s"] = "Te faltan encantamientos: %s",
    ["Press Ctrl+C to copy this text, then paste it on the website."] = "Presiona Ctrl+C para copiar este texto y pégalo en la página.", ["Paste the text from the website here, then click Load."] = "Pega aquí el texto de la página y haz clic en Cargar.", ["Load"] = "Cargar",
    ["That text is not valid."] = "Ese texto no es válido.", ["%d new changes loaded."] = "%d cambios nuevos cargados.",
}

local MONTHS = { en = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }, es = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic" } }
local DAYS = { en = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }, es = { "Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado" } }

function ns.SetLanguage(lang)
    ns.lang = lang or (GetLocale():sub(1, 2) == "es" and "es" or "en")
end

function ns.L(text, ...)
    local words = ns.lang == "es" and ES[text] or text
    return select("#", ...) > 0 and words:format(...) or words
end
ns.Spanish = ES

local function day(d)
    local month = MONTHS[ns.lang][d.month]
    return ns.lang == "es" and d.day .. " " .. month or month .. " " .. d.day
end

function ns.When(time)
    local d = ns.Date(time)
    return ("%s, %02d:%02d"):format(day(d), d.hour, d.min)
end

local LONG = { en = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" },
    es = { "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre" } }
function ns.MonthName(key) -- AAAAMM
    return LONG[ns.lang][tonumber(key:sub(5, 6))] .. " " .. key:sub(1, 4)
end

function ns.DayLetter(wday)
    return ns.lang == "es" and ({ "D", "L", "M", "X", "J", "V", "S" })[wday] or DAYS.en[wday]:sub(1, 2)
end

function ns.NightDate(key, long)
    local d = date("!*t", time({ year = tonumber(key:sub(1, 4)), month = tonumber(key:sub(5, 6)), day = tonumber(key:sub(7, 8)), hour = 12 }))
    if long then
        return ns.lang == "es" and DAYS.es[d.wday] .. " " .. day(d) or DAYS.en[d.wday] .. ", " .. day(d)
    end
    return day(d)
end
