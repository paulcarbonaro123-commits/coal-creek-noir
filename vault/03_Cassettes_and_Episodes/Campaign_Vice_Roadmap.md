---
type: script
role: "Seven places, seven vices: how the desktop version's campaign fits together, and the big set pieces that come after World 1. A plan, and nothing in it is built"
status: review
aliases:
  - Campaign Vice Roadmap
  - The seven vices
tags:
  - index
  - setting
---

# Campaign Vice Roadmap

Where the desktop (Godot) version is going after [[World_1_The_Bottle]]. All of it is `review`, and **none of it is built**. No dossier is to be changed to fit it, and where it disagrees with
[[Coal_Creek_Master_Bible]] or [[Marrow Creek 2026]], they win.

## The idea in five lines

1. Every place on the folding map is living on one bad habit, and somebody sells it wholesale.
2. The seller works for [[Lackawan Holdings]] or thinks he does. None of them has met [[The Collector]]. Who they all are is in [[Villain_Hierarchy_and_Syndicate_Spine]].
3. Howard clears a place by finding out how the habit pays. The man at the end of it is only where the paper stops.
4. What Howard does himself feeds one side or the other. Each place looks at a different ledger.
5. The missing girls are never the prize, the bait or the scenery. They are the reason, through posters, paper and the people who still set a place. See the house rules in the Bible.

## The seven

| World | Vice | Where | Who sells it | What Howard's own ledger does there |
| --- | --- | --- | --- | --- |
| 1 | Gluttony | [[Marrow Creek]], [[Coal Street]] | Ambrose Tunn, the Bottle Foreman | **Built.** Table winnings feed him. Honest pay doesn't |
| 2 | Sloth | [[New_Marrow_Creek]], and the bog past it | Norbert Vail, the Deputy for Pending | Favors left open make the ground softer |
| 3 | Greed | The freight line to the depot | Cornelius Rusk, the Conductor | Scrip carried on him has weight |
| 4 | Wrath | The ridge road, and the race on it | Brock Tansey, who has a sponsor | Being filmed makes him faster |
| 5 | Lust | The hotel at the county line | Odette Sayre, the Listener | `lust_boss_advantage`: if he flirted with Vera, she knows how he does it |
| 6 | Envy | Sovereign Ridge | The Holloways | Clues shared, or kept to himself |
| 7 | Pride | City Hall and the estate | The last name in the ledger | `shot_first_ledger`: every man he shot mid-sentence is a gun in the room before he gets there |

[[Mayor Elias Vance]], [[Harlan Cross]] and [[Big Sal Vance]] keep the parts the vault has already given them. Which of the seven answers to whom is a question for the user, and is left open here.

## Ledgers that are already being kept

World 1 writes these into the save. Nothing reads the last two yet.

| In the save | Moves when | Read by |
| --- | --- | --- |
| `gambling_scrip_earned`, `honest_scrip_earned` | He's paid at a table, or for anything else | Tunn. Past 60 off the tables, and more than he has earned, Tunn has 40% more in him, hits faster and has another spotter |
| `family_loyalty` | Vera | Calls home, now |
| `lust_boss_advantage` | He flirts back | World 5 |
| `shot_first_ledger` | He shoots a man who is still talking | That fight, now: no weakness. World 7: an ambush |

## Set pieces, in the order they would be built

### 1. The train (Milestone 3)

A moving freight, seven cars long, played from the caboose to the engine. The cars are the level and the country goes past. Three ways along each car: through it, over it, or down the side on the
rungs. Curves lean the roof, a tunnel clears it, and coupling gaps are jumps with a real drop.

- **Reuses:** stamina, crumbling footing, the hook, whistles that carry car to car.
- **Needs first:** a moving frame of reference for people and loose things, and a nav plan for each car.
- **Ends with:** uncoupling the last car with the ledger still on it.

### 2. The bog, and the man who knows it (Milestone 3)

Black water, dead birches and a boardwalk that somebody took up. Stand still and he sinks: ankle, knee, waist, and then he wakes by the car. A guide lives out there because the camp asked him to
leave. He walks ahead and doesn't look round, and the way is wherever he put his feet.

- **Reuses:** weather, voices that fade with distance, coffee against the cold.
- **Rule:** the guide is a person and not a punchline. What he did is told once, by him.

### 3. The race (Milestone 4)

One lap of the ridge road against somebody with a microphone in his car who never stops talking. Arcade handling, early-2000s, in a 2009 sedan with two heater settings. Gus is on the passenger
side, and has an opinion about corners.

- **Needs first:** a vehicle body, a road the length of a real level, and a rival that cheats only a little.
- **Rule:** no pedestrians on the course.

### 4. The street that watches (Milestone 4)

A dream, after the worst knockout of the story. [[Coal Street]] exactly as it is, silent, and longer than it was. Everybody on it has stopped and is looking at him. A thin line on the ground to
follow, a phone ringing in a house that isn't there, and his own voice on the subtitles, a second early.

- **Already built:** `CaseState.nightmare_stare_mode`. Everybody turns, slowly, and nobody says a word.
- **Rule:** no girl is in it. The empty chairs are enough.

### 5. The door by the hardware store (the end)

The door with the light on, from the first minute of World 1. By then he has the key, and has had it for some time. Somebody he trusted is in there, with the kettle on, in a kitchen that has been
copied from memory. It is a betrayal and not a twist: every line Howard says at that door on the way past is true.

- **Already built:** the door, the light, the two rattles, and three lines.
- **Proposed:** who, and why the lamp is familiar, in [[Villain_Hierarchy_and_Syndicate_Spine#The door by the hardware store]]. It's under review, and it isn't in the game's data.

## Questions for the user

1. Is it who [[Villain_Hierarchy_and_Syndicate_Spine]] says it is, behind the door?
2. Do the seven sellers know about each other?
3. Is World 2 the camp itself, or only the bog past it? The camp has no vice in it as written, and is better for that.
4. Does Vera come back?

## See also

[[World_1_The_Bottle]] for what is built. [[Hub_Street_Lines]] for the folding map.
