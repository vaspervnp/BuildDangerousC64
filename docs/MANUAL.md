# Build Dangerous — Manual

*Commodore 64 (PAL). REVIVE8BIT – 2026 – VASPER.*

![The title screen](img/title.png)

## The story

Thanos is a building inspector. He is also immortal, which is the only reason he still has the job.

Every building in town is about to open, and every owner has the same plan: cut the ribbon, let the crowd in, and hope nobody finds the live wires, the hungry guard ferret and the "NOT A COMPACTOR" room before the insurance runs out. Thanos's job is to find every trap first. Since nothing can kill him, the quickest way to make a trap safe is to walk up to it and set it off. Then he signs the room off and moves on, while the crowd outside gets more impatient by the second.

He is immortal. Unimpressed. On duty.

## Loading

**Disk**: put the disk in drive 8 and type

    LOAD"BD",8
    RUN

(`LOAD"*",8` works too.) There is a single file and no loading picture. The title appears as soon as the game is in, after about a minute and a half on a stock 1541, or a few seconds with a fast loader cartridge.

**Tape**: rewind the tape and type `LOAD` (or press SHIFT + RUN/STOP), then press **PLAY**. A small boot file loads at normal speed and finds the game; then a turbo loader reads the game itself, with the border flickering as the bits come in. Loading takes about two minutes, and the game starts on its own. If the border turns red, a block did not load: wind the tape back a little and press PLAY again.

## The title screen

| Key | |
|---|---|
| **SPACE** / Fire | Start the game |
| **L** | Switch between English and Greek (Ελληνικά) |
| **N** or **F1** | Music on or off |

The language applies to everything: the captions, the dialogue and the results.

## Controls

| Action | Keyboard | Joystick (port 2 or 1) |
|---|---|---|
| Walk left / right | Cursor keys or O / P | Left / Right |
| Climb stairs (at the foot / top of a flight) | Cursor up / down or Q / A | Up / Down |
| Jump (on a floor) | Up, with left / right to steer | Up |
| Duck (on a floor, hold) | Down | Down |
| Set off a trap (stand next to it) | SPACE | Fire |
| Sign off the room | M | Fire 2 |
| Leave the building (at the exit door) | Up | Up |
| Answer the phone | Up / Down to choose, SPACE to answer | Up / Down, Fire |
| Pause | RUN/STOP | Fire + Fire 2 together |
| Music on / off | N or F1 | — |
| Skip a scene / continue | SPACE | Fire |

On the C64 keyboard, cursor up and cursor left are the cursor keys with **SHIFT**.

**Fire 2** is the second button of a two-button joystick or joypad in port 2. With an ordinary one-button joystick, sign rooms off with **M** and pause with **RUN/STOP**.

Once you are on a flight of stairs, left and right follow it up or down. Escalators (in the mall and the hospital) carry you on their own: step on and enjoy the ride. You can't walk up a down escalator.

## How to play

![The owner welcomes everyone; the crowd waits](img/intro.png)

Each building starts outside. The owner makes a speech, the crowd waits behind the ribbon, and Thanos walks in. From then on the clock is running.

![Inside Sunny Vale Apartments](img/lobby.png)

### The screen

Along the top of the screen, from left to right:

- **Hard hats**: Thanos's energy (his reputation, really). There are eight hats, and a hat can be half gone.
- **Box and rooms**: the box is ticked when the room you are in has been signed off. Next to it is how many rooms are signed off, out of the building's total.
- **× and a number**: the Misses so far in this building.
- **Clock**: the crowd's patience, in seconds.
- **Score**.

Messages and captions appear on the line under it.

### Finding traps

Every trap shows a small **tell**: a socket throwing sparks, a lamp hanging by a frayed cord, a leaking pipe, an open bear trap, a cushion with something sharp in it, a gas pilot light, a frosted freezer handle, a leaking drum, a vent with no grille, a frayed lift cable, a door sensor glowing red, a sign that says "NOT A COMPACTOR".

![You are in front of a trap](img/hint.png)

Stand next to it and press **SPACE**. Thanos sets it off on purpose and lives through it, as always. That takes a few seconds, and the clock keeps running. The trap is then safe for good (+50 points).

The first three times you are within reach of a trap, a window tells you so. After the third, you're on your own — almost: whenever a trap is within reach, Thanos's sixth sense puts a blinking **?** over his head. And when you have set off every trap in a room, a window reminds you to sign it off with **M**, until the first time you do.

![The sixth sense: a trap is near](img/sense.png)

Not everything that looks dangerous is. Some sockets are perfectly safe, and some buildings have decoys. Pressing SPACE next to a safe one does nothing, so look closely at the tell.

![Gas leak meets pilot light. Medium-well.](img/trap_fire.png)

![Electrocuted: filed under E](img/trap_xray.png)

### Signing off rooms

When a room is clear, press **M** to sign it off (+100 points). The box at the top is ticked.

If you sign off a room that still has a live trap, that's a **Miss**: the border flashes, you lose **two hard hats** and 200 points, and the Miss goes on your record. The crowd will find that trap before you do.

![A Miss](img/miss.png)

### Leaving

The building's exit door is in the room where you came in. When **every room** is signed off, stand in front of the door and press **up**. If rooms are still unchecked, Thanos won't leave.

### How a building ends

- **You leave in time**: the ribbon is cut and the crowd cheers. You get the results and move on to the next building. The fewer Misses, the better the grade: *Clean sweep* (no Misses), *A few misses* or *Passed. Barely.*
- **Time runs out with at least half the rooms signed off**: the owner delays the opening. Not great, but you go on to the next building, unless it was the last one, where it ends the game.
- **Time runs out with fewer than half signed off**: the ribbon is cut anyway and the crowd goes in. Game over.
- **You run out of hard hats**: your contract is terminated. Game over.

Between buildings Thanos gets back three hard hats.

![The crowd cheers](img/outro.png)

![Results](img/results.png)

## Things that get in the way

### Tasha phones

![Tasha on the phone](img/phone.png)

Thanos's wife, Tasha, phones two or three times in every inspection, at random moments after the first twenty seconds. Her face appears in a window, away from Thanos, and he stops to talk. She asks; you pick the answer with **up / down** and say it with **SPACE**.

The right answer ends the call quickly (+50 points). The wrong answer, or saying nothing, makes it drag on — and Tasha has plenty more to say.

### Bambis, the owner's nephew

![Bambis takes a selfie](img/selfie.png)

Bambis is an influencer, and he is everywhere. He paces up and down a floor with his phone out. If he catches Thanos, he takes a selfie (two flashes and a caption) while the clock runs. A few seconds later he wants another.

**Jump over him.** He can't get his selfie while Thanos is in the air.

### Last-minute workers

![A worker raises his hammer](img/worker_windup.png)

The builders haven't quite finished, and they are not pleased to see the inspector. A worker paces his floor. When Thanos is on the same floor, he stops and raises a tool — that's your warning — and throws it:

- **Hammers**, and some **wrenches**, fly at head height: **duck** (hold down).
- **Nails** from the nail gun, and other wrenches, fly at foot height, and fast: **jump** (up).

A jump clears either kind. A hit costs **half a hard hat** and leaves Thanos dizzy for a moment. After a throw, a worker rests for about ten seconds before the next.

![Ducking a hammer](img/worker_ducked.png)

### The owner

From the Mall on, the owner himself walks some of the rooms. He has his reasons for wanting the traps to stay. If he passes a trap you've made safe in a room you **haven't signed off yet**, he sets it again: *"That was decorative!"* He won't do it in front of the inspector, though: while Thanos is close by, he just walks past. So sign each room off as soon as it's clear.

### Blackouts

![The lights are out](img/blackout.png)

The owner of every building after the first hasn't paid the electricity bill. Every 40 to 60 seconds the lights go out for five seconds. The walls and floors all but vanish and only a few things still show: Thanos and everyone else in the room, the hats, the sockets. The music stops too. The workers keep throwing in the dark.

## The buildings

Every building has its own music, made for the C64's SID chip.

**1. Sunny Vale Apartments**: four rooms, a gentle start, and a whistled tune.

**2. Big Box Mall**: six rooms, escalators, the food court, and bossa nova lift music.

![Big Box Mall](img/mall.png)

**3. Grand Hotel**: six rooms, a grand staircase, the suites, and a lounge waltz.

![Grand Hotel](img/hotel.png)

**4. Mega Hospital**: six rooms, escalators and decoys, with an uneasy organ over the heart monitor.

![Mega Hospital](img/hospital.png)

**5. Hard Knock Hotel & Casino**: six rooms of neon — slot machines, a stage, a rooftop pool — and hard rock.

![Hard Knock Hotel & Casino](img/hardknock.png)

**6. The Skyscraper**: eight rooms, the owner's own tower, and brass for the finale. Something is hidden under the boardroom stairs…

![The Skyscraper](img/skyscraper.png)

Finish the Skyscraper and the campaign is over. How it ends depends on whether Thanos found the owner's papers.

![The end](img/ending.png)

## Scoring

| | Points |
|---|---|
| Trap set off and made safe | 50 |
| Room signed off | 100 |
| Phone call answered right | 50 |
| The owner's papers | 500 |
| Miss | −200 |
| **When you leave a building in time:** | |
| Time bonus | 10 per second left |
| Energy bonus | 25 per half hat left |
| Clean sweep (no Misses) | 500 |

The best score since the C64 was switched on is shown on the title screen.

## Tips

- Plan your route. Every trap costs time, and so does walking back.
- Sign off each room as soon as it is clear. It's easy to forget one on the far side of the building.
- When a worker raises his tool, decide quickly: duck for the high ones, jump for the low ones. Or leave his floor.
- Answer Tasha well. It's quicker, and it's better for the marriage.
- If the clock is running out, make sure at least half the rooms are signed off.
- When the lights go out, stand still or walk a floor you know. They're back in five seconds.

## Credits

**Build Dangerous** — REVIVE8BIT – 2026 – VASPER. The Commodore 64 version: graphics redrawn for the C64 and music written for the SID.
