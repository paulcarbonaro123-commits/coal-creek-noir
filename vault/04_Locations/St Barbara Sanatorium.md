---
type: location
role: "Level 6"
iq: n/a
testing_profile: n/a
ritual: "Somebody still squares the chairs on the porch"
faction: "The Collector"
voice_profile: none
kind: level
level: 6
level_id: sanatorium
chapter: ch2
season_state: ch2_dirty_slush_thaw
weather_open: ch2_dirty_slush_thaw
case_day: 12
clock: "Saturday, 8:05 PM"
color_lead: violet
suspect_in_play: "[[Dr Emmett Gable]]"
reward_6_of_6: "Night Orderly's Hold [T]"
status: blueprint
aliases:
  - The Sanatorium
tags:
  - location
  - level
  - chapter-2
---

# St Barbara Sanatorium

Level 6, and the end of Chapter 2. St. Barbara County Sanatorium, named for the patron saint of miners and condemned in
1983. [[The Collector]] keeps the book here. It's raining when Howard goes in. It isn't by the time he comes out.

**The level in one line.** The holes are not damage.

## R&D Tranche A: Civic Decay & Mechanical Puzzle

| | When it was a good place to raise a family | Now |
| --- | --- | --- |
| **The porch wards** | Sixty iron beds in the open air, for miners' lungs. Families came up on Sundays with cake | Sixty beds. Somebody has squared them |
| **The X-ray room** | Where a doctor showed a man his own chest, and was kind about it | The reading room. Eight light boxes, and they work |
| **The service lift** | Took the meals up and the night's bad news down | The only thing in the building that has been oiled |

[[Declan O'Connell]] had a bed on the second porch for one winter. His name's still on the rail in pencil. [[Jess O'Connell]]
stops there, reads it, and moves on.

**The machine: a lift that runs on weather.** It's a water-balance lift. A tank on the roof fills a cistern under the car: the
car goes down when it's heavy and up when it drains. All winter the tank was a block of ice. **The thaw turned the lift
back on.** Three valves, one on each landing, decide who has the weight.

**The puzzle: the light boxes.** The Collector's pages are ruled, inked and punched with pinholes. On a lit box they are
only pinholes. Two other sheets in the building fit over them.

| Sheet | Where it comes from |
| --- | --- |
| The Collector's page | The ledger, in the reading room |
| The 1911 mine map | [[Miles Novak]]'s pocket. It has been to number nine and back since Chapter 1 |
| A carbon copy, folded in thirds | [[Babcia Halina Novak]]. It was under his plate on Friday night |

Squared up on the glass, the holes land on the map. Eight of them are shafts that everyone knows. **The ninth is under the
breaker**, and it has a hook number beside it. The player squares them by hand and nobody says when it's right. The
light simply comes through.

## UX Tranche B: Slush-Thaw Sensory Matrix

| Zone | Smell | Touch | 3D audio | Color pool |
| --- | --- | --- | --- | --- |
| **The ridge road** | Pine, rain, nothing else. It's almost pleasant | Cinders, freshly laid | Rain on the coat. The valley's one plow, far below | Slate |
| **The porch wards** | Wet iron, mildew | Wind on one side only | Sixty bed-springs humming, very slightly | Verdigris, with the valley's Amber far off and small |
| **The dispensary** | Alcohol, peppermint, warm dust | A heater. The first warmth since the car | A typewriter, stopping as you reach the door | Amber, green-shaded |
| **The reading room** | Ink, cotton, cold glass | Dry. Everything's at right angles | The hum of eight ballasts, one of them flat | Phosphor Violet |
| **The service lift** | Oil, tank water | A floor that isn't quite still | Water moving overhead, then under you | Oxblood, from one emergency lamp a floor |

**Forbidden clashes.** No Amber in the reading room at all. Nobody has ever been warm in there. No Oxblood until
[[The Assessor]] speaks.

**Only in the slush.** The lift. And when the boss is done and Howard steps onto the roof, the drip off the gutter
**stops.** It's the last thing the thaw does. The first flakes come in sideways: `ch3_ridge_blizzard`.

## Operations Tranche C: Catalysts, Roadblock & Twist

| Beat | Internal need | External friction | Spark |
| --- | --- | --- | --- |
| **In** | Howard needs a face to put on the letters | A warm room, a Selectric and a man in cotton gloves | The typing stops |
| **Turn** | Miles needs to know why it wasn't him | A drawer of cards, filed by surname | N |
| **Out** | Howard needs to ring home by half past eight | No signal on the ridge, and a lift with somebody in it | He gets one bar, on the roof, at 9:40 |

**The red herring: [[Dr Emmett Gable]].**

| Stamp | What Howard writes down |
| --- | --- |
| ACTIVE SUSPECT | A Selectric, a ledger and cotton gloves behind a locked door. The e sits low. |
| ACTIVE SUSPECT | A shelf of bottles with no names on them. This man has never got a name wrong. |
| CLEARED | He isn't the Collector. He's who the Collector borrows a typewriter from. |
| NEW LEAD | A mile of ribbon, in order. The last thing typed on it is a weather report for the ridge. |

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `gable_ribbon.01.howard` | Howard | male | `howard_suave_baritone` | "A typewriter, a ledger and cotton gloves. I've been looking for you all winter." |
| `gable_ribbon.02.gable` | Gable | male | `gable_soft_male` | "Not for me, Detective. He borrows my machine, and he squares it to the wall after." |
| `gable_ribbon.03.howard` | Howard | male | `howard_suave_baritone` | "Then you've seen him." |
| `gable_ribbon.04.gable` | Gable | male | `gable_soft_male` | "I took my glasses off. It's the only brave thing I ever did backwards." |
| `gable_ribbon.05.howard` | Howard | male | `howard_suave_baritone` | "What have you got, Emmett?" |
| `gable_ribbon.06.gable` | Gable | male | `gable_soft_male` | "The ribbon. It only runs through once, so everything he typed is still on it." |

*The twist.* Everything says he's the Collector, down to the gloves. He's a frightened pharmacist whose typewriter gets
borrowed. The Collector is still an office with nobody in it, and Howard has shouted at an old man.

**The drawer.** See [[Miles Novak Tranches]].

**[[Harlan Cross]], the roadblock.** The reading room is locked from the inside. He has taken one page down off the glass
before Howard can see it, and he doesn't pretend otherwise.

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `harlan_check.01.harlan` | Harlan | male | `harlan_velvet_male` | "You picked a lock. I'm touched, I thought you only kicked." |
| `harlan_check.02.howard` | Howard | male | `howard_suave_baritone` | "You locked one. That's new." |
| `harlan_check.03.harlan` | Harlan | male | `harlan_velvet_male` | "There's a page in there with your name on it. I'd skip it." |
| `harlan_check.04.howard` | Howard | male | `howard_suave_baritone` | "Is that help, Harlan?" |
| `harlan_check.05.harlan` | Harlan | male | `harlan_velvet_male` | "God, no. It's professional contempt." |
| `harlan_check.06.howard` | Howard | male | `howard_suave_baritone` | "Who signs your checks?" |
| `harlan_check.07.harlan` | Harlan | male | `harlan_velvet_male` | "Elias signs them. Turn it over, and see whose account it comes out of." |
| `harlan_check.08.howard` | Howard | male | `howard_suave_baritone` | "First Anthracite, escrow. That's the families' money." |
| `harlan_check.09.harlan` | Harlan | male | `harlan_velvet_male` | "I don't care to be tipped by widows. Keep it, I never cashed it." |
| `harlan_check.10.howard` | Howard | male | `howard_suave_baritone` | "And your other client?" |
| `harlan_check.11.harlan` | Harlan | male | `harlan_velvet_male` | "Forty dollars. You'll excuse me, I'm late." |

| Stamp | What Howard writes down |
| --- | --- |
| NEW LEAD | His retainer, never cashed. Drawn on First Anthracite escrow, a bank that's been dead two years. |

**The boss: [[The Assessor]], floor by floor.** He has the lift, two men and a pocket full of price tags. He rides, they
shoot from the landings, and he ties a tag to every door he's finished with. The arena's trick is the water. Drain the cistern
and the lift stops between floors. **Beat him by leaving him there,** with his folding rule, assessing a shaft.

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `tolliver_barks.01` | The Assessor | male | `assessor_level_male` | "Detective, one. Fair condition, some settling." |
| `tolliver_barks.02` | The Assessor | male | `assessor_level_male` | "I'll need access to all floors." |
| `tolliver_barks.03` | The Assessor | male | `assessor_level_male` | "That's a write-down." |
| `tolliver_barks.04` | The Assessor | male | `assessor_level_male` | "I put a dollar on this town, and nobody bid two." |

**6/6: Night Orderly's Hold `[T]`.** The six tapes are in [[Chapter_2_Tapes]]. From behind, crouched, both arms. He sits
down and stays down. It's how they used to do it here, gently, to men who were trying to walk home.

**What he carries out.** The ninth shaft, an uncashed check, and one voicemail. See [[Maya Roarke Tranches]].

## Scrapbook Slot: OPEN

- **Object:** a film projector in the day room, threaded, with the reel still on it. Good for found footage that is **kind.** The level needs one kind thing.
- **Street spot:** none. Nobody should be up here by accident.
- Start from [[Scrapbook_Inbox_Template]].
