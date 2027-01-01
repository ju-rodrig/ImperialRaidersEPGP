# Imperial Raiders EPGP

EPGP loot points for a World of Warcraft guild: raid nights, loot, invites and history, in one window. For retail.

Players earn **EP** (effort points) for raiding and pay **GP** (gear points) for the items they win. Priority is EP divided by GP: whoever has the highest goes first.

## Features

- **Raid.** Invite the team, see it in its eight groups with roles and item levels, and start the raid officially.
- **Automatic EP.** For being on time, for time spent in the raid, for bosses killed on the first pull and for first kills. The guild master sets the amounts.
- **Loot.** Everyone answers from a small window, the list is sorted by priority, ties are rolled, and won items go into the trade window by themselves.
- **Raid check.** Enchants, flasks, potions, weapon oils and item level for each player.
- **History.** Every change with who made it, grouped by raid night, with a calendar. Past raids show who was there for each boss and who got each item.
- **Auction house list.** What you are missing for the raid. It only searches; buying is always up to you.
- **Languages.** English and Spanish.

## How to use

- `/epgp` opens the window.
- `/epgp demo` fills it with an invented guild so you can look around. Nothing is saved or sent.
- `/epgp shop` opens the shopping list.
- `/epgp sync` asks the guild for missing history.

Everyone can see the points and the history. Only officers can give points, and only the guild master can change the rules.

## Install by hand

Put this folder in `World of Warcraft/_retail_/Interface/AddOns/` with the name `ImperialRaidersEPGP`, then log in or type `/reload`.

## Known limitations

- Early version: it has not been through a full raid night yet.
- The game blocks addon messages during boss fights, so updates wait until the fight is over.
- Flasks and potions are only known for players who have the addon.
- Do not run it together with another loot distribution addon.
- Code comments are in Spanish. How syncing works is described in [SINCRONIZACION.md](SINCRONIZACION.md), also in Spanish.

## Tests

`lua5.1 .tools/prueba.lua` runs the logic outside the game with several simulated players.

## Credits

- Recommended enchants and consumables are based on the [Method](https://www.method.gg/guides) class guides.
- Font: Fira Sans Condensed, SIL Open Font License (`media/OFL.txt`).
- The addon's own icons and textures were drawn for it.

## License

[MIT](LICENSE). The font keeps its own license (SIL Open Font License, `media/OFL.txt`).

World of Warcraft is a trademark of Blizzard Entertainment. This addon is not affiliated with or endorsed by Blizzard or Method.
