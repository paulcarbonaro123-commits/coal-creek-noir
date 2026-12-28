---
type: location
role: "Level 5"
iq: n/a
testing_profile: n/a
ritual: "The hopper is filled at five, before anyone can ask what for"
faction: "Appalachian Renewal Charter"
voice_profile: none
kind: level
level: 5
level_id: slagmill
chapter: ch2
season_state: ch2_dirty_slush_thaw
weather_open: black_ice_thaw
case_day: 10
clock: "Thursday, 6:55 AM"
color_lead: verdigris
suspect_in_play: "[[Ricky Halvorsen]]"
reward_6_of_6: "Tipple Bar [4]"
status: blueprint
aliases:
  - The Mill
tags:
  - location
  - level
  - chapter-2
---

# Ridge Road Slag Mill

Level 5. A cinder mill at the top of a dirt road, and the houses along it with foil in the windows. It opens in the
last of the dark, on hard black ice. **Twenty minutes in, the sun comes up and the whole level starts to melt.**

**The level in one line.** The county pays to cinder a road that nobody lives on.

## R&D Tranche A: Civic Decay & Mechanical Puzzle

| | When it was a good place to raise a family | Now |
| --- | --- | --- |
| **The mill** | Crushed slag for the county's roads. Forty men and a softball team | One man on nights. The trophy is holding the door open |
| **The dirt road** | Company houses with gardens. Somebody won a ribbon for beans | Foil in the windows, a dog on a chain, burn barrels. People stay in and look out |
| **The scale** | Weighed every truck, printed every weight, settled every argument | Still prints. Nobody has remembered to stop it |

**The machine.** Hopper, belt, chute. It drops **cinders**, and cinders are what this town puts on ice.

| Underfoot | Grip | Noise |
| --- | --- | --- |
| Bare black ice | Almost none | Almost none |
| Cinders | Good | A crunch they can hear at the house |
| Mud, after sunrise | Slow | Quiet, and it keeps a footprint |

**The puzzle.** The player decides what the ground is made of.

1. **Lay a path.** Three chutes, one load at a time. Cinder the yard and Howard can run, and everybody hears him. Leave
   it bare and he crosses at a crawl, unheard.
2. **Open the ridge gate.** It has no lock. It has a **counterweight bucket** on a cable, hanging empty under the end of
   the belt. Fill the bucket and the gate lifts.
3. **Read the scale strip.** Up the ridge heavy, down again light, with the time on each. Match it to a set of ruts.

**The sunrise.** Eaves begin to drip and cover footsteps. The ice goes. The mud lets go of what it was holding: tire treads,
a survey stake and **three brass nails**, set before the freeze. See [[The Pit Charter and Brass Check-Tags]]. The easy
crossing is before dawn. The evidence is only there after it.

**The houses.** The lookouts are cold, underpaid and local. Nothing on the page or the screen shows what is being made in there, or
how. What the player sees is foil, a bad smell, and a kid's bicycle that's been brought indoors.

## UX Tranche B: Slush-Thaw Sensory Matrix

| Zone | Smell | Touch | 3D audio | Color pool |
| --- | --- | --- | --- | --- |
| **The culvert bridge** | Clove, cold mud | Ice under a skin of water | An engine that's supposed to be broken, purring | Oxblood: one coupe, and its tail-lights |
| **The dirt road** | Burning plastic, wet dog | Ruts frozen hard enough to turn an ankle | A barrel crackling, right. A chain dragged, stopping | Furnace Amber, at the barrels |
| **The mill yard** | Sulfur, grit | Cinders through a shoe sole | The belt, overhead, and then its echo | Verdigris floodlight |
| **The mill office** | Burnt coffee, ledger dust | A stove gone cold an hour ago | The scale printer, ticking like a thought | Amber, one lamp |
| **The yard at sunrise** | Thaw. Earth, for the first time this winter | Mud to the ankle | Every eave at once | Pale gold over slate. No neon anywhere |

**Forbidden clashes.** No Violet in this level until the brass nails. No Amber on the gate, because nobody is being kept
warm up there.

**Only in the slush.** The level changes its own floor. Wait for the drips and you lose the ice.

## Operations Tranche C: Catalysts, Roadblock & Twist

| Beat | Internal need | External friction | Spark |
| --- | --- | --- | --- |
| **In** | Howard needs to be early, for once | A burgundy coupe, across the only bridge | Mud on its sill |
| **Turn** | Miles needs to be of use | The strip he wants is across an open yard | He's already walking |
| **Out** | Howard needs somebody cleverer than he is | A company inside a company | He rings [[Alexandra Suarez]], and asks |

**[[Harlan Cross]], the roadblock.** The coupe is broken down, with its engine running.

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `harlan_bridge.01.harlan` | Harlan | male | `harlan_velvet_male` | "Engine trouble, old man. She feels the damp." |
| `harlan_bridge.02.howard` | Howard | male | `howard_suave_baritone` | "It's running, Harlan." |
| `harlan_bridge.03.harlan` | Harlan | male | `harlan_velvet_male` | "Is it? You always had the better ear, shame about the knee." |
| `harlan_bridge.04.howard` | Howard | male | `howard_suave_baritone` | "There's mud on your sill." |
| `harlan_bridge.05.harlan` | Harlan | male | `harlan_velvet_male` | "So there is. How observant, and only three days late." |
| `harlan_bridge.06.howard` | Howard | male | `howard_suave_baritone` | "What's up that road?" |
| `harlan_bridge.07.harlan` | Harlan | male | `harlan_velvet_male` | "Nothing you'd want to hurry toward. So naturally you will." |

*Twice over:* no van can cross while he is sitting there. He's bought them an hour, and he's freezing.

**The red herring: [[Ricky Halvorsen]].**

| Stamp | What Howard writes down |
| --- | --- |
| ACTIVE SUSPECT | Cruiser tires in the mill yard, eleven nights deep. The thaw kept every one. |
| ACTIVE SUSPECT | The lookout waved at him. Nobody out here waves at a cop. |
| CLEARED | He parks there so they'll see a light bar. Bravest nap in the county. |
| NEW LEAD | Every van since November. Up the ridge road, only ever in bad weather. There's one building up there. |

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `halvorsen_ask.01.howard` | Howard | male | `howard_suave_baritone` | "These are your tires, Ricky. Eleven nights of them." |
| `halvorsen_ask.02.halvorsen` | Ricky | male | `halvorsen_drowsy_male` | "I park here so they'll see a light bar. Being parked is the one thing I'm good at." |
| `halvorsen_ask.03.howard` | Howard | male | `howard_suave_baritone` | "What did you write down?" |
| `halvorsen_ask.04.halvorsen` | Ricky | male | `halvorsen_drowsy_male` | "Every van. Time up, time down, and how low it rode." |
| `halvorsen_ask.05.howard` | Howard | male | `howard_suave_baritone` | "Would you read that out loud, in a room, if I stood next to you?" |
| `halvorsen_ask.06.halvorsen` | Ricky | male | `halvorsen_drowsy_male` | "Yes, sir. I've been awake since November." |

*The twist.* The laziest man in the valley has been standing guard since November. Nobody had ever asked him in a sentence
that he could be brave in. Now somebody has.

| lineId | speaker | gender | voicePreset | line |
| --- | --- | --- | --- | --- |
| `miles_scale.01.miles` | Miles | male | `miles_nerdy_tenor` | "The truck scale prints a strip, sir. Nobody told it to stop." |
| `miles_scale.02.howard` | Howard | male | `howard_suave_baritone` | "Can you get to it?" |
| `miles_scale.03.miles` | Miles | male | `miles_nerdy_tenor` | "It's across the open yard. I'd like it noted that I'm already walking." |

**6/6: Tipple Bar `[4]`.** The six tapes are in [[Chapter_2_Tapes]]. Four feet of mill iron, off the hopper. It pries
open what's rusted shut, and it swings once, slowly, like it means it.

**What he carries out.** The strip, Ricky's log, and one line from Alexandra: *find the retainer.*

**Links up the ridge.** Every heavy van went on to [[St Barbara Sanatorium]].

## Scrapbook Slot: OPEN

- **Object:** a camcorder on a tripod in the front window of the third house. It has been filming the road. Good for found footage that is **eerie.**
- **Street spot:** the second burn barrel, before sunrise. Good for an argument that has nothing to do with anything.
- Start from [[Scrapbook_Inbox_Template]].
