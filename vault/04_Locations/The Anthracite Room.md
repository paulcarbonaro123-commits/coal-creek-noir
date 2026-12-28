---
type: location
role: "Level 4"
iq: n/a
testing_profile: n/a
ritual: "The last race is called to an empty room"
faction: "Lackawan Holdings"
voice_profile: none
kind: level
level: 4
level_id: anthracite
chapter: ch2
season_state: ch2_dirty_slush_thaw
weather_open: ch2_dirty_slush_thaw
case_day: 7
clock: "Monday, 4:45 PM"
color_lead: amber
suspect_in_play: "[[Jess O'Connell]]"
reward_6_of_6: "Brass Canister Lob [G]"
status: blueprint
aliases:
  - Off-Track
tags:
  - location
  - level
  - chapter-2
---

# The Anthracite Room

Level 4. The off-track parlor on the courthouse square, and the foreclosure archive that it's secretly plumbed into.
The ribbon was meant for the first Monday of the month and the slush put it off a week, so [[Mayor Elias Vance]] is on the courthouse steps with his scissors.

**The level in one line.** Somebody paid Jess's tab. Follow the receipt through the wall.

## R&D Tranche A: Civic Decay & Mechanical Puzzle

| | When it was a good place to raise a family | Now |
| --- | --- | --- |
| **The room** | The telegraph office. On paydays the wives waited here for the wire from the company | Off-track betting. The only business on the square with regulars |
| **The square** | Band concerts, a cannon, a skating rink flooded by the fire department | A municipal lot. The cannon has been assessed |
| **The archive** | County records, third floor of the annex. [[Babcia Halina Novak]] dusted it for thirty-one years | "Closed for inventory." The lights are on |

**The machine.** In 1926 the square was joined up by **pneumatic tubes**. One blower pulls three lines: *Cage* (the betting
counter), *Trust* ([[First Anthracite Savings and Trust]]), *Annex* (the archive). Everybody thinks it's dead. Every
few minutes something rattles through the wall toward a building that's closed.

**The puzzle.** Nothing tells the player any of this. It can all be seen or heard.

1. **Clear the line.** The thaw has filled the low bend with meltwater. A canister goes in, gurgles and stops. There's a
   bleed cock on the pipe in the alley. Opening it clears the bend and floods the alley, and by dark **that water is
   black ice, right where the guards walk.**
2. **Address the canister.** Each one has a brass collar with numbered rings. The tote board has a horse that has never
   finished and never been scratched: **race 4, post 4, 17 to 1.** It's 4417, the same four digits as everything else.
3. **Send it.** It lands in the archive and trips the counterweight on the **records hoist.** The hoist comes down
   open, and it's big enough for a ledger, or for one detective in a good coat.

**The quiet way in.** Up over the parlor roof and through the annex skylight. The eaves drip on tin the whole way, and
they cover a careful step. It needs the lockpick roll V2, found in the parlor's back room.

**What's in the archive.** The original of every foreclosure. [[Victor Hale]] keeps them because a man who keeps
originals expects a trial. The eleven withdrawn ones aren't there. In their place is a delivery docket for road
cinders, to [[Ridge Road Slag Mill]].

## UX Tranche B: Slush-Thaw Sensory Matrix

| Zone | Smell | Touch | 3D audio | Color pool |
| --- | --- | --- | --- | --- |
| **The square** | Wet wool, diesel, old snow | Ankle-deep and gray. Socks are lost at once | Polite applause, from too few hands. A plow idling, left | Slate, one Oxblood ribbon |
| **The parlor** | Cigar, floor wax, soup | Too warm. The windows sweat | A race call from a tinny speaker, high. Rattling in the wall, moving right | Furnace Amber |
| **The alley** | Rust, wet brick | Bare metal that burns, then slick underfoot | Drips on tin, five of them, none in time | Verdigris off the pipework |
| **The roof** | Coal smoke, thaw | Rotten snow that gives way at the edges | [[The Nine O'Clock Curfew Whistle]], four hours early | Violet, on tar, from the parlor sign |
| **The archive** | Paper, mice, lemon polish | Dry and cool. The first dry room of the day | The blower, breathing. A canister landing like a cough | Amber desk lamps, with Violet stamps on the files |

**Forbidden clashes.** Oxblood and Verdigris at equal strength: it reads as Christmas. Amber and Violet on one face: a
person is being looked after or being watched. Choose.

**Only in the slush.** Water the player lets out at five o'clock is ice by six.

## Operations Tranche C: Catalysts, Roadblock & Twist

| Beat | Internal need | External friction | Spark |
| --- | --- | --- | --- |
| **In** | Jess needs to owe somebody she can name | A room full of people who won't look at her | "Somebody paid my tab" |
| **Turn** | Howard needs it not to be Jess | Her handwriting, in the bookie's drawer | His own name, at nine to one |
| **Out** | Jess needs to say what she saw in June | Six o'clock. City Hall's phone is ringing, and it's her father | A docket for cinders, to a road with nobody on it |

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `vance_ribbon.01.vance` | Vance | male | `vance_civic_male` | "Detective Roarke. We're so grateful, the whole town is." |
| `vance_ribbon.02.howard` | Howard | male | `howard_suave_baritone` | "We've met, Mr. Mayor. I never forget a voice." |
| `vance_ribbon.03.vance` | Vance | male | `vance_civic_male` | "I give so many speeches." |
| `vance_ribbon.04.howard` | Howard | male | `howard_suave_baritone` | "These were shorter." |
| `vance_ribbon.05.vance` | Vance | male | `vance_civic_male` | "Mind the step. We've budgeted for salt." |

*Howard knows the voice from eighteen tapes. The handshake lasts one second too long.*

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `bell_counter.01.howard` | Howard | male | `howard_suave_baritone` | "Four dollars on Civic Pride. Race four, post four." |
| `bell_counter.02.bell` | Augie | male | `bookie_quick_male` | "That horse has never finished, pal." |
| `bell_counter.03.howard` | Howard | male | `howard_suave_baritone` | "Never been scratched, either." |
| `bell_counter.04.bell` | Augie | male | `bookie_quick_male` | "Seventeen to one. Take your slip, and don't read it in here." |

**[[Harlan Cross]], the roadblock.** He has told [[Augie Bell]] that a policeman is on his way, so the front door is shut
to Howard. Jess goes in alone and sits down to lose. Howard goes round by the alley. Her voice, coming up through the
floor, tells him where everyone in the room is standing. *Twice over:* the Mayor's man was at the bar, waiting to see
which face came in.

**The red herring: Jess.**

| Stamp | What Howard writes down |
| --- | --- |
| ACTIVE SUSPECT | Sixty-two hundred, paid in full on Friday. The notary's stamp is on it, and the e sits low. |
| ACTIVE SUSPECT | Her matchbook, in the bookie's drawer. Odds on all of us, and I'm nine to one. |
| CLEARED | She didn't sell anybody. Somebody bought her tab so there'd be something to hold. |
| NEW LEAD | City Hall logs a call every evening at six. Declan, worried about the ground under Number Nine. |

*The twist.* There's a leak, and it's at her own kitchen table. It's [[Declan O'Connell]], ringing City Hall about the
ground. See [[Jess O'Connell Tranches]].

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `bell_cleared.01.bell` | Augie | male | `bookie_quick_male` | "Two hundred a week, to keep her losing. I took it, all right?" |
| `bell_cleared.02.howard` | Howard | male | `howard_suave_baritone` | "You sold somebody a policewoman, Augie." |
| `bell_cleared.03.bell` | Augie | male | `bookie_quick_male` | "I sold him a tab. The vans at two, I gave her that for free." |

**6/6: Brass Canister Lob `[G]`.** The six tapes are in [[Chapter_2_Tapes]]. Throw a canister and somebody goes to look.
He carries one, and he can pick it up again. It rings on stone, thuds in slush and is silent in snow.

**What he carries out.** The docket, and a receipt with a notary's stamp on it.

## Scrapbook Slot: OPEN

- **Object:** the television over the bar. Between races it shows whatever Augie last taped over. Good for found footage that is **funny.**
- **Street spot:** the bench by the courthouse cannon. Good for one person with one opinion.
- Start from [[Scrapbook_Inbox_Template]].
