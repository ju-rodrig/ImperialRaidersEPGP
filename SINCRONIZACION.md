# Cómo se sincroniza Imperial Raiders EPGP

Registro del 2027-01-01, actualizado a la versión 0.8.0. Sale de leer el código (`Sync.lua`, `Ready.lua`, `Enchants.lua`, `Loot.lua`, `Roll.lua`, `Roster.lua`).
El intercambio real entre varios jugadores **todavía no se ha probado en el juego**.

## En breve

- Los addons se hablan por los mensajes ocultos del propio juego: no se ven en el chat.
- No se usa internet ni ningún servidor nuestro.
- Casi todo se envía en cuanto cambia, sin esperar un reloj.
- Cada jugador guarda una copia completa del historial de puntos.

## Canales

| Canal | Qué lleva | Quién lo recibe |
|---|---|---|
| Guild | Puntos, reglas, historial, lista de espera, quién está en la raid | Todo miembro conectado con el addon |
| Raid | Frascos, pociones, ilvl, encantamientos, equipo, loot | Quien está en la raid con el addon |

## Cada cuánto se actualiza

| Información | Cuándo se envía |
|---|---|
| Puntos y reglas | Al momento del cambio |
| Loot: objeto, respuestas y pieza equipada | Al momento; cada pregunta dura 60 s (regla `wait`) |
| Roll de un empate | Al momento; dura 30 s por vuelta |
| Frascos, pociones e ilvl | 3 s después de un cambio en las bolsas o en el ilvl, si el resultado cambió |
| Encantamientos propios | 2 s después de cambiarse el equipo, si el resultado cambió |
| Equipo completo de un jugador | Cuando un officer hace clic en él |
| Presentación del addon | Al entrar a la raid o recargar; los demás contestan en unos segundos (hasta unos 20) |
| Revisión del historial | Todos, 8 s después de cargar los datos de la guild; los officers, además, cada 10 minutos |

**Inspección:** además de lo que informa cada addon, el de un officer inspecciona a la raid. Solo lo hace con Raid night o
Raid check abiertas, fuera de combate y con jugadores cercanos, de a uno, y vuelve a mirar a cada uno pasado un minuto.
Así se ve el equipo de quien no tiene el addon. Sus bolsas no se pueden ver.

## Si alguien estaba desconectado

1. Al conectarse, su addon avisa a la guild hasta dónde tiene el historial.
2. Un officer conectado que tenga más espera entre 2 y 8 segundos y envía lo que falta. Si otro ya contestó, no lo repite.
3. Si no hay ningún officer conectado, lo recibe más tarde.

Si a alguien no le cuadran los puntos: `/epgp sync` vuelve a pedir lo que falta (`/reload` también).

## Límites del juego

- Cada mensaje admite 255 bytes. Los datos se comprimen y se reparten en varios mensajes si hace falta.
- Se pueden enviar unos 10 seguidos y luego uno por segundo. Un historial largo puede tardar varios minutos la primera vez.
- En peleas de jefe, y a veces durante más tiempo dentro de la instancia, Blizzard bloquea los mensajes. Quedan en espera,
  se reintenta cada 3 s y salen solos al levantarse el bloqueo. Un `/reload` borra esa espera, pero no los puntos guardados.
- Conviene mirar Raid check antes del pull.

## Seguridad

- El juego dice quién envió cada mensaje, y un addon no puede falsificarlo.
- Los cambios de puntos solo se aceptan si los envía un officer o el Guild Master. Un raider con el addon modificado no puede cambiar los de otros.
- Los officers también reenvían cambios hechos por otros, y en ese caso el nombre del autor lo informa quien reenvía.
  **Un officer con el addon modificado podría atribuir un cambio a otra persona, o hacer pasar una regla como del Guild Master.**
  Un officer sin modificar no puede: las reglas solo las cambia el Guild Master. El sistema confía en los officers.
- Frascos, pociones, ilvl y encantamientos los informa el addon de cada jugador: quien modifique el suyo podría mentir.
  La inspección permite comprobar el equipo y los encantamientos, pero no las bolsas.

## Roll de los empates

- Se usa el `/roll 1-100` del juego: el número lo sortea el servidor y lo ve toda la raid. Ningún addon puede inventarlo.
- El addon del officer que abrió el roll lee esos mensajes, decide y entrega. Solo vale la primera tirada de cada empatado.
- En peleas de jefe el juego oculta esos mensajes: no se puede abrir un roll, y si empieza una pelea se cancela.
- Quien no tiene el addon puede escribir `/roll` y cuenta igual.

## Versiones

Los addons viejos rechazan reglas o tipos de cambio que no conocen. Tras agregar alguno (0.8.0: regla `wait`, tipo `bin`; 0.11.0: tipo `raid`; 0.22.0: regla `shot`; 0.23.0: reglas `firstn`, `firsth`, `firstm` y tipo `had`; 0.24.0: regla `chat`; 0.25.0: regla `oil`), todos deben actualizar.

## Mensajes, para quien toque el código

| Letra | Canal | Contenido |
|---|---|---|
| V | Guild | Hasta dónde tengo el historial |
| S | Guild | Un officer ya está respondiendo |
| E | Guild | Cambios de puntos y reglas |
| B | Guild | Lista de espera |
| P | Guild | Grupo de raid recordado de cada jugador, con su hora: gana el más nuevo. Solo de officers. Al mover a alguien, o la lista completa (`a`) a un officer cuyo V trae una hora `p` más vieja |
| G | Guild | Quién está en la raid |
| I | Guild o raid | A quién se invita |
| H | Raid | Presentación del addon |
| K | Raid | Frascos, pociones e ilvl |
| U | Raid | Encantamientos que faltan |
| R | Raid | Un officer pide repetir el aviso de lo que falta |
| L / T | Raid | Pedir el equipo de alguien / su respuesta |
| M | Raid | El líder reparte el loot |
| Q / A | Raid | Objetos en reparto / respuesta de cada jugador con la pieza que lleva puesta (`p`: la anotó un officer por otro) |
| D / O | Raid | Abrir un roll entre empatados / cerrarlo con el resultado |
| W | Raid | Un officer pregunta a alguien cuál objeto quiere primero (`p`, `w`), y su respuesta (`c`) |
