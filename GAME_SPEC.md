# Coal Street: game spec

Working title. A three-chapter, first-person neo-noir detective game in the visual language of 1998.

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
late-night bookies and bartenders, and every one of them costs her something.

**Miles Novak.** Task force. A nervous, inexperienced forensics and records rookie. He finds the
municipal shell deeds that turn a murder case into a conspiracy, and proves his nerve under fire in
Chapter 3.

**The Mayor.** Heard before seen. The hidden microcassettes are the Mayor's own dictated ledger.

## Campaign arc

Chapters are linear to semi-linear: a street block to read, a tactile puzzle interior, an area boss.

### Chapter 1: Coal Street
- **Street:** Coal Street at night. The lookout, the liquor store, the lot behind Valley Savings.
- **Interior:** the evidence cellar, then the shuttered Majestic theater.
- **Learns:** the letters use a records-office filing code. The bank's cellar belongs to a shell company.
- **Boss:** the Projectionist, who fights from the dark side of the theater's light beam.
- **Evolution:** Service .38 V1 -> Coal-Town .357 Custom V2.

### Chapter 2: The Paper Town
- **Street:** the courthouse square and the rail yard, in bleak gray morning.
- **Interior:** the municipal records annex, a puzzle of pneumatic tubes, card catalogs and dumbwaiters.
- **Learns:** Miles traces the deeds. Half the boarded storefronts are owned by the Mayor's friends, and
  the houses are being used to move people. Jess's bookie turns out to be on the payroll.
- **Boss:** the Assessor, in the freight elevator, floor by floor.
- **Evolution:** Flashlight V1 -> V2 (reads indented writing and scrubbed ink).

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
- Getting caught is a setback, not a game over: Howard is walked back to the street.

### Evolutions (V1 -> V2 -> V3)
Each evolution changes the silhouette, gets a spinning wireframe cutscene, and adds one verb.

| Item | V1 | V2 | V3 |
| --- | --- | --- | --- |
| Revolver | Service .38 | Coal-Town .357 Custom: shatters heavy padlocks | Chapter 3: punches through thin cover |
| Flashlight | Dented two-cell | Raking light: reads indented and scrubbed writing | Breaker lamp: stuns in the dark |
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

## Milestone v0.1: Coal Street Night Block

One block, playable start to finish:

1. Read the street. Two locals are arguing outside the liquor store. A barrel is burning in the alley.
2. Get past the lookout, using the dumpster, the fire escape, or timing.
3. Open the iced-shut storm bulkhead. There are two solutions:
   - **Quiet:** the unlabeled bag of rock salt outside the closed hardware store.
   - **Loud:** follow the humming cable from the fire escape to a dead breaker box. Throwing it powers
     the heat tape on the hatch, lights the back lot and brings the lookout.
4. In the cellar, evolve the revolver at the rookie workbench trunk.
5. Shoot the padlock off the evidence cage and read the deed.

## Tone

Deadpan, humane, wintry. The town is the victim. Comedy comes from people being stubborn in the cold.
The crimes themselves are never shown. See the content guardrails in `CLAUDE.md`.
