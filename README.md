# dps_jail

Jail for Qbox, on FiveM for GTAV Enhanced. The server keeps the sentence.

## What it is for

Police arrests someone and sends them to jail for a number of minutes. This script holds them
there for that long and lets them out when the time is served.

It is built so a prisoner's own game cannot help them. They cannot shorten the sentence, walk
out, or say they escaped.

## What it does today

- **One call puts a player in jail.** Police already makes it. No change to police is needed.
- **The server keeps the clock.** A prisoner's game is never asked how long is left.
- **Time counts only while the prisoner is in the city.** Logging out pauses it. It is saved
  with the character, so a restart does not lose it and logging back in carries on.
- **Nobody walks out.** Every few seconds the server measures where each prisoner is. Anyone
  found outside the walls is put back.
- **Everything a prisoner is carrying is taken on the way in and given back on release.** That
  means all of it: weapons, phone, ID, keys, food. The inventory holds it in the database under
  the character, so it outlasts a server restart in the middle of a sentence. A prisoner who is
  sentenced again while inside does not have their stored things overwritten.
- **No money is handed out.** The Qbox prison gave new cash on every jailing, which an officer
  and a friend could farm.
- **Release is automatic** when the time is served: their things come back and they are put
  outside the front gate.
- **Staff or police can let someone out early** with the release call.
- **Going in, coming out and being put back are reported** to
  [dps_core](https://github.com/DPS-Enhanced/dps_core), so a records screen can show them.

## How it is kept safe

The Qbox prison this is built on trusted the prisoner's own game in several places. Each one is
closed here.

| In the Qbox prison | Here |
|---|---|
| The prisoner's game told the server how much time was left | The server counts. The game is never asked. |
| The prisoner's game said "I escaped" and the sentence was cleared | No such event. The server measures the fence itself. |
| Any player could unlock any locked door on the server through the gate event | That event is not here |
| Any player could set the prison alarm off for everyone | That event is not here |
| A prisoner lost their job on the way in | They keep it |
| New cash was handed out on every jailing | None is |

There is **no net event at all** that jails or releases. Only a server script can, through the
two calls below.

## The calls

All on the server.

| Call | Returns | What it does |
|---|---|---|
| `exports.dps_jail:JailPlayer(source, minutes, by?)` | `true` or `false` | Puts a player in jail. `by` is the officer's citizen ID, for the record. |
| `exports.dps_jail:ReleasePlayer(source)` | `true` or `false` | Lets a player out early |
| `exports.dps_jail:TimeLeft(source)` | seconds | How long they still have. 0 when not in jail. |

`JailPlayer` and `ReleasePlayer` are for a server script that has already checked who is asking.
What goes in is believed. A sentence longer than the limit is cut to the limit. A call with
under 1 minute returns `false`.

The time left is saved every 30 seconds, in whole minutes, rounded up, in the character's
`injail` metadata.

The time left is also kept on the player's state as `dps_jail:left`, in seconds, for a screen to
read. It is empty when the player is not in jail.

**It answers to the old name.** A script that calls `exports.qbx_prison:JailPlayer(...)` or
checks that `qbx_prison` is running keeps working with no change.

## Reports

Sent through `dps_core`. With no `dps_core`, nothing is reported and nothing breaks.

| Report | Sent when | Details |
|---|---|---|
| `jail.entered` | A player is jailed | citizen, minutes, officer |
| `jail.released` | A player is let out | citizen, early |
| `jail.put_back` | A prisoner was found outside | citizen |

## Credit

Built on [qbx_prison](https://github.com/Qbox-project/qbx_prison) by the Qbox Project.

## Requirements

- [qbx_core](https://github.com/Qbox-project/qbx_core)
- [ox_lib](https://github.com/overextended/ox_lib)
- [ox_inventory](https://github.com/overextended/ox_inventory), or the
  [DPS inventory](https://github.com/DPS-Enhanced/dps_inventory), for taking and returning items
- [oxmysql](https://github.com/overextended/oxmysql)

Do not run it beside `qbx_prison`. It takes that script's place.

## Install

It comes with the pack. `ensure [dps]` starts it. On start the server console prints:

```
[dps_jail] v0.1.0 ready: 2 cell points, longest sentence 60 minutes
```

## Settings

All in `config/server.lua`. They live on the server only.

```lua
maxMinutes = 60,        -- the longest sentence one call can give
takeItems = true,       -- take everything on the way in, give it back on release
cells = { ... },        -- where a prisoner is put. A plain list of places.
release = vec4(...),    -- where a released prisoner is put
centre = vec3(...),     -- the middle of the prison
radius = 230.0,         -- how far from the middle a prisoner may be, in metres
fenceEvery = 5,         -- how often the server checks, in seconds
```

The places are for the Bolingbroke prison that ships with the game, in the yard, outdoors. A
server with a prison map of its own changes the list.

## What is planned

Not built yet.

- Time that also counts while logged out, as a setting.
- Prison work that takes time off a sentence, decided by the server.
- Break-outs, worked from the server. One function in `server/main.lua`, `foundOutside`,
  decides what happens when a prisoner is found outside the fence. Today it puts them back. A
  break-out changes that one function.
- A canteen, paid from the prisoner's own bank or with prison credit that cannot leave the gate.
  Never with new money.
- Booking at a desk with the target eye, in place of a command.
- The sentence written to the police record.
- Sentences for NPCs on the same record as players.
- Prison clothes.
- More than one prison.
- The time left, shown on the DPS HUD.

## Known limits

- The two cell points are outdoors in the yard and have not been stood on in game.
- A prisoner who dies and wakes at a hospital is put back by the fence check, up to five seconds
  later.
- There is nothing to do inside yet.
- The time left is not shown on screen. A prisoner is told on the way in, and on logging back in.

## Credit

Built on [qbx_prison](https://github.com/Qbox-project/qbx_prison) by the Qbox Project, GPL-3.0.
The two call names, the taking and returning of items and the places come from it. The clock and the fence are written fresh.

## Licence

GPL-3.0-or-later. See `LICENSE`.

## Recent changes

- **29 November 2026, v0.1.0.** First version: jail, release, a server clock that is saved with
  the character, the fence, items taken and returned, and reports.
