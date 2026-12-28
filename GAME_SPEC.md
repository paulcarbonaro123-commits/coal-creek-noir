# Coal Street: game spec

Working title. A three-chapter, first-person neo-noir detective game in stylized realism: painterly, rounded and softly lit, in a town that is none of those things.

## Premise

Marrow Creek, Pennsylvania (working name), March 2026: a quiet valley town near Appalachia. It used to be a good
place to raise a family. Then the new Mayor took office. Now the storefronts are boarded, meth has
hollowed out the side streets, and the only sign still lit on Coal Street says LIQUOR.

Teenage girls are going missing. Someone is leaving coded, Son of Sam-style letters at murder scenes.
The letters look like the work of one madman. They are bookkeeping: cover for an elite trafficking
ring that runs through the Mayor's office.

## Cast

**Detective Howard Roarke** (player). Divorced, a loner, dry. Narrates in short, tired sentences.
His jokes are how you can tell something bothers him.

**Alexandra Suarez.** Howard's ex-wife. A sharp corporate executive in New Jersey, raising their
daughter. Not a villain and not a prize: she is usually right, and she still calls. Their daughter is
close in age to the missing girls. Howard never says so out loud. The notepad does it for him.

**Jess O'Connell.** Task force. The best detective in the room and a heavy gambler. Her leads come from
late-night bookies and bartenders, and every one of them costs her something. She works from an unmarked sedan with a betting slip in her hand.

**Miles Novak.** Task force. A nervous, inexperienced forensics and records rookie. He finds the
municipal shell deeds that turn a murder case into a conspiracy, and proves his nerve under fire in
Chapter 3. Oversized parka, wire glasses, a municipal binder he holds like a shield.

**Harlan Cross.** Cross & Associates. A rival private eye with a burgundy coupe, cream gloves and a clove
cigarillo. He gets to the scene first and leaves an embossed card in the lock he picked.

**The town.** Luther Gaines drives Bus 17 and writes down every mile. Maeve Callahan runs the Damp Lamp.
Julian Mercer teaches history and kept the roster. "Boiler" Walt Kowalczyk listens to his pipes. Victor Hale
counts other people's houses. Each has a dossier in `vault/`, and so do the three missing students.

**Three who look guilty.** Travis "Hutch" Hutchins, 17, linebacker, scared. Julian Mercer, with a locked darkroom. "Boiler" Walt,
with a cot and a shelf of jars. None of them did it, and each of them saw something.

**Devin Morales**, 29, cooks at the Damp Lamp and notices everybody. **Evelyn Douglas** taught Home Ec and lives, or lived, at 414 Mulberry.

**"Big" Sal Vance.** Twenty years in vice, a commendation pinned on by the Mayor, and now the keys to a
car crusher. Chapter 1 boss.

**The Collector.** Signs the letters. Writes like a bookkeeper, because the letters are bookkeeping.

**The Mayor.** Heard before seen. The hidden microcassettes are the Mayor's own dictated ledger.

## Campaign arc

Chapters are linear to semi-linear: a street block to read, a tactile puzzle interior, an area boss.

### Chapter 1: Coal Street (built)
- **Level 1, Coal Street:** the lookout, the liquor store, the iced hatch and the evidence cellar. The deed
  names a shell company. A coal tunnel leads out.
- **Level 2, Coal Creek Bus Depot & Railyard:** a dead terminal, charter 4417, and vans that come at two. The
  back of Blackridge Valley High opens onto the yard: a gym lobby, a boiler room, and a room not on the plan.
- **Level 3, the Mayor's Renewal Tow-Yard:** where the witnesses' cars go to be crushed.
- **Learns:** the vans, the yard and the cellar all belong to the same three donors.
- **Boss:** "Big" Sal Vance, among stacked cars under four worklights. Blind him, then shoot.
- **Evolutions:** Service .38 V1 -> Coal-Town .357 Custom V2. Forensic Pocket Lamp V1 -> Overclocked
  Arc-Lamp V2.
- **Ends on:** a child's charm bracelet, and a letter signed THE COLLECTOR.

### Chapter 2: Bad Odds & Burn Barrels
First outline. The three-level blueprint in `vault/03_Cassettes_and_Episodes/Chapter_2_Episodes.md` is the newer plan. It is waiting for
sign-off, and nothing in it is built.
- **Street:** the courthouse square in bleak gray morning.
- **Interior:** the municipal records annex, a puzzle of pneumatic tubes, card catalogs and dumbwaiters.
- **Learns:** Miles traces the deeds. Half the boarded storefronts are owned by the Mayor's friends, and
  the houses are being used to move people. Jess's bookie turns out to be on the payroll.
- **Boss:** the Assessor, in the freight elevator, floor by floor.
- **Evolution:** Lockpick roll V1 -> V2.

### Chapter 3: The Valley Line
- **Street:** the mine road and the breaker building in heavy snow.
- **Interior:** the coal breaker, with conveyors, chutes and water-powered machinery.
- **Turn:** Miles, pinned down and terrified, holds the door anyway.
- **Boss:** the Mayor's fixer, who wrote the letters.
- **Evolution:** Arc-Lamp V2 -> V3.
- **Ending:** Howard gets one surviving girl out and home. The ring is wounded, not finished. The ledger
  points south. Howard calls New Jersey, says less than he means to, and drives down South. Open-ended.

## Systems

### Guidance without hand-holding
- `Tab` flips up the Case Notepad: active lead, phone log, notes from Jess and Miles.
- An optional, subtle street-compass marker leans toward the active lead. It can be switched off.
- Props never announce themselves. The crosshair dot changes slightly within reach, nothing more.

### The cold open
Black for a second, then snow in four depths, then one sodium lamp, the title and three buttons at 3.2 seconds. Any key or
click goes straight to the menu. The wind starts on the first touch, because browsers allow no sound before it.

### The opening scene
About two and a half minutes, before Level 1. Howard's voice over the town, then Jess and Miles by his car: who they are, why the bank, and where each of
them is going. It cannot be skipped the first time. The script is in `vault/03_Cassettes_and_Episodes/Chapter_1_Opening.md`.

### Conversations
People with a job have something to say, and Howard chooses how to answer: two to four replies on a card, and `Space` to walk away. They remember. Luther
gives his coffee to a man who admits he has a daughter. Devin tells a polite man twice as much. Maeve passes soup through the letter slot. What he said on
Coal Street has got to the depot and the tow-yard before he has. Nothing is scored, and no answer closes off the case.

### Suspects and red herrings
`K` opens the suspect page. A name goes from ACTIVE SUSPECT to CLEARED / RED HERRING to NEW LEAD as Howard looks at things
and talks to people, and never backward. All of it is optional.

| Suspect | Looks bad | Turns out | Points at |
| --- | --- | --- | --- |
| Hutch | Canary feathers in a trash drum and a dented locker, threats | Sold pills from his mother's cabinet | The hospital slip, and the van at 6:52 |
| Mr. Mercer | Locked darkroom, the girls' pictures, tunnel photos at 1 AM | Photographing whoever alters the test files | A print of the principal's office |
| Boiler Walt | A cot, jars of students' things, a still | Lost property, moonshine, nowhere else to sleep | The 9:00 PM pressure drop and the Mayor's tow-yard |
| Harlan Cross | His coupe outside the Rexall, lights off | Gets there first and takes nothing | A second client, in Level 3 |

### Found footage
A tape with a picture plays full screen on a tube set, in 4:3. It can be replayed from the notepad (`B`). The first is V-01, "DEC 25 — MULBERRY ST.":
Mrs. Douglas's Christmas dinner, set for four. The game never says what is wrong with it.

### Stealth
- Sound and sight, both physical. Noise travels, loses strength through walls, and changes with the
  surface underfoot. Fresh snow is quiet to land on but crunches. Metal is loud.
- Light matters. A burn barrel is warm, and it is also a spotlight.
- Getting caught or shot down is a setback, not a game over. Howard comes round at the last quiet place,
  and doors stay open.

### Gunfights
- From Level 2, guards are armed. Cover, distance, movement, crouching and darkness all spoil their aim.
- There is no health bar. The edges of the screen close in, and ease off when Howard is left alone.
- Bosses telegraph. Every blast can be sidestepped, and every arena has a trick that is fairer than aim.

### Evolutions (V1 -> V2 -> V3)
Each evolution changes the silhouette, gets a spinning wireframe cutscene, and adds one verb.

| Item | V1 | V2 | V3 |
| --- | --- | --- | --- |
| Revolver | Service .38 | Coal-Town .357 Custom: shatters heavy padlocks | Ported Subsonic Cylinder: a shot the next street does not hear. Eighteen tapes |
| Lamp | Forensic Pocket Lamp | Overclocked Arc-Lamp: reads hidden ink, blows out lights within 15 m | Chapter 3: breaker lamp |
| Under the coat | - | - | Sawed-Off "Coachman" 12-Gauge: all six Level 3 tapes. Two shells, a wide spread, heavy padlocks |
| Lockpick roll | Hairpin and hope | Tension set: quiet doors | Bypass kit: municipal locks |

### Pocket Keepsakes
Two trench-coat pockets, two keepsakes. No stats screen: each changes one thing you can feel.

- **Maya's Turnpike Token** (from the start): he gets his breath back sooner.
- **Chipped St. Christopher** (from the start): takes the one that would have put him down. Once a night.
- **Jess's Shaved Brass Die** (nine tapes): the last round in the cylinder staggers whoever it finds.

### Climbing
Howard is a tired man in a heavy coat. He jumps a curb, not a rooftop. Standpipes are the way up: too slick
with bare hands, climbable with a lineman's gloves. Holding on climbs, letting go slides. Pipes lead to tapes
and hook boards, never to a main objective.

### The trunk
His own sedan is parked at the edge of every level, with a lockbox in the trunk. Three tapes open the first
drawer (the gloves), nine the second (the die), eighteen the third (Tape 00 and the subsonic cylinder).

### Six tapes, one move
Each level hides six tapes, and the set teaches Howard something he used to know:

- **Breaching Boot-Kick** (`V`, Level 1): nailed doors and crates come apart, and men go backward into walls.
- **Jersey Collar-Hook & Disarm** (`Q`, Level 2): quiet, at arm's length. The weapon or the flashlight hits the floor.
- **Sawed-Off "Coachman"** (slot `3`, Level 3).

They open shortcuts and small rooms, never the way forward and never another tape.

### Seasons
The case runs eighteen days, March 3 to March 20, 2026, from the last hard freeze to the first morning of spring:
Anthracite Freezing Fog (Chapter 1), Dirty Slush Thaw (Chapter 2), Ridge Whiteout (Chapter 3), and a clear gold
morning with birds on the wires once the case is closed. Dates and titles are in `src/data/episodes.js`.

### Weather in Chapter 1
Level 1 is Anthracite Freezing Fog. Level 2 is a Sleet-Needle Squall that turns to Black-Ice Thaw once the
generator has run a while. Level 3 is a Ridge Whiteout. Weather changes how far anyone sees, how far a footstep
carries and how well shoes hold.

### Voices
Every line knows who says it and in which voice. Until actors record them, the browser's own speech reads them
(on by default, switched off in Settings).

### What the town hangs up
Red cloth on a rail and rock salt on a sill are the town's: old mine wards, still kept. An upside-down miner's
lamp with three brass nails is the ring's: a building marked for use. In a few hidden places there is a hook
board from the No. 9 mine. A tag left on its hook used to mean a miner had not come up. The old
shift whistle blows at nine again: the Mayor had it serviced and called it heritage. See `vault/02_Lore_and_Rituals`.

### Collectibles
The Mayor's Ledger Microcassettes. Hidden, never marked. Each gives off a soft, positional tape-reel
whir within five meters. Found tapes play back in the notepad (`J`). Together they are the evidence that makes
the ending stick.

## Level notes: Chapter 1

**Level 1.** The hatch has a quiet solution (rock salt) and a loud one (follow the cable to a breaker).

**Level 2.** The dispatcher's gate is magnetic, dead, and locked by a keypad. Two ways past it:
- **Loud:** follow the yellow conduit across the tracks to the generator shed. Fuel valve, then starter. The
  noise brings a guard. Power wakes the departure board, and the board shows the charter's number.
- **Quiet:** roll the heavy luggage cart under the open transom and climb. The gate has a push bar inside.

**Level 3.** The barn is chained from inside. Blow the junction box to draw the guard out of the garage,
raise the junked sedan off the drain, crawl under the fence, shoot the lock off the counterweight ladder.

## Tone

Deadpan, humane, wintry. The town is the victim. Comedy comes from people being stubborn in the cold.
The crimes themselves are never shown. See the content guardrails in `CLAUDE.md`.
