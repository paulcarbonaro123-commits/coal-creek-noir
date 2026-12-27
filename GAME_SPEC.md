# Coal Street: game spec

Working title. A three-chapter, first-person neo-noir detective game with the grit of an early Source title.

## Premise

Marrow Creek, Pennsylvania (working name): a quiet valley town near Appalachia. It used to be a good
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

**"Big" Sal Vance.** Twenty years in vice, a commendation pinned on by the Mayor, and now the keys to a
car crusher. Chapter 1 boss.

**The Collector.** Signs the letters. Writes like a bookkeeper, because the letters are bookkeeping.

**The Mayor.** Heard before seen. The hidden microcassettes are the Mayor's own dictated ledger.

## Campaign arc

Chapters are linear to semi-linear: a street block to read, a tactile puzzle interior, an area boss.

### Chapter 1: Coal Street (built)
- **Level 1, Coal Street:** the lookout, the liquor store, the iced hatch and the evidence cellar. The deed
  names a shell company. A coal tunnel leads out.
- **Level 2, Coal Creek Bus Depot & Railyard:** a dead terminal, charter 4417, and vans that come at two.
- **Level 3, the Mayor's Renewal Tow-Yard:** where the witnesses' cars go to be crushed.
- **Learns:** the vans, the yard and the cellar all belong to the same three donors.
- **Boss:** "Big" Sal Vance, among stacked cars under four worklights. Blind him, then shoot.
- **Evolutions:** Service .38 V1 -> Coal-Town .357 Custom V2. Forensic Pocket Lamp V1 -> Overclocked
  Arc-Lamp V2.
- **Ends on:** a child's charm bracelet, and a letter signed THE COLLECTOR.

### Chapter 2: Bad Odds & Burn Barrels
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
- **Evolution:** .357 V2 -> V3.
- **Ending:** Howard gets one surviving girl out and home. The ring is wounded, not finished. The ledger
  points south. Howard calls New Jersey, says less than he means to, and drives down South. Open-ended.

## Systems

### Guidance without hand-holding
- `Tab` flips up the Case Notepad: active lead, phone log, notes from Jess and Miles.
- An optional, subtle street-compass marker leans toward the active lead. It can be switched off.
- Props never announce themselves. The crosshair dot changes slightly within reach, nothing more.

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
| Revolver | Service .38 | Coal-Town .357 Custom: shatters heavy padlocks | Chapter 3: punches through thin cover |
| Lamp | Forensic Pocket Lamp | Overclocked Arc-Lamp: reads hidden ink, blows out lights within 15 m | Chapter 3: breaker lamp |
| Lockpick roll | Hairpin and hope | Tension set: quiet doors | Bypass kit: municipal locks |

### Pocket Keepsakes
Two trench-coat pockets, two keepsakes. No stats screen: each changes one thing you can feel.

- **Daughter's mitten:** hands stay steady after a sprint.
- **Alexandra's old house key:** the notepad opens on the thing you most recently missed.
- **Jess's poker chip:** one free mistake before a lookout is certain about you.
- **Miles's spare batteries:** tape-reel hums carry a little farther.

### Collectibles
The Mayor's Ledger Microcassettes. Hidden, never marked. Each gives off a soft, positional tape-reel
whir within five meters. Together they are the evidence that makes the ending stick.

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
