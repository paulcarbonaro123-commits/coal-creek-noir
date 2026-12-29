---
type: script
role: "Howard's notepad, his phone, and the questions he can only ask once he knows something. Desktop version"
status: review
aliases:
  - Desktop Case Kit
tags:
  - dialogue
  - hub
---

# Desktop Case Kit

What the desktop (Godot) version adds to [[The Case Notepad]], the phone and the conversations. Everything here is `review`. No dossier is to be changed to fit it.

> [!note] Where the rest comes from
> The conversations with Luther, Devin and Maeve are [[Level_1_Conversations]], word for word, copied out of `src/data/talks.js`. The first phone call is the browser's own. The suspects and
> clues are `src/data/suspects.js`. `npm run lore:godot` puts all of it, and this note, into `godot_project/data/lore.json`.

## Still under review

| New thing | Status |
| --- | --- |
| Wes has a conversation | review |
| Wes gives Howard the gray mitten to carry, and Luther finds out there are two | review. Both dossiers say that neither of them knows yet |
| Questions that need a tape, a clue or something in a pocket | review |
| Calls from Miles and Jess, and ringing any of them back | review |
| Howard's one line about each thing in his pockets, and about each person he has met | review |
| *Ridge Flurry*, the light end of a Ridge Whiteout, as a fourth kind of night on the desktop | review |
| Jess's die is in the second drawer of the trunk, at nine tapes, as the vault has it | canon, and new to the desktop |

## Questions

`Needs` is `-` for something Howard can ask from the start. Otherwise he has to know it first: `tape:`, `item:`, `clue:`, `favor:` and an id. The same id twice is one answer in two lines. `Lead` is what he writes
down afterward.

| Who | Id | Needs | Howard | They say | Lead |
| --- | --- | --- | --- | --- | --- |
| wes | street | - | "What are you filming at two in the morning?" | "An empty street. It does numbers, and I couldn't tell you why it scares me." | "Trimble films Coal Street at two in the morning. He doesn't know what he's got." |
| wes | drive | - | "The doorbell cameras go dark at two. Does yours?" | "No, sir. I've got eleven weeks of it on a drive, and I haven't watched most of it." | "Eleven weeks of the street at two, on a drive under his seat. The doorbells were all down for updates." |
| wes | car | - | "Where are you sleeping, son?" | "The hatchback. It's got a mattress topper, so it's basically a studio." | - |
| wes | bye | - | "Get something hot in you, Mr. Trimble." | "That's the nicest thing anybody's said to me off camera." | - |
| wes | mitten | tape:tape_bus | "You were out by the bus barn that fall. Find anything?" | "A mitten, gray, in the ditch. I turned the camera off first, and nobody ever believes that." | "One gray mitten, from the ditch by the bus barn. Trimble turned the camera off before he picked it up." |
| wes | mitten | tape:tape_bus | - | "You carry it, sir. All I know how to do is hold things up." | - |
| luther | sum | tape:tape_bus | "The Mayor has your four miles on tape. Your pencil, too." | "Then it's written down twice. That's the first time anybody ever checked my sum." | "The Mayor knew about the four miles the same week. Gaines hadn't told anybody but the ledger." |
| luther | mitten | item:mitten | "Somebody gave me this. It came out of a ditch by the bus barn." | "That's the left. I've had the right one in my pocket since September." | "Two gray mittens. Gaines has one and I have the other, and neither of us said whose." |
| luther | mitten | item:mitten | - | "You hold yours, and I'll hold mine. Somebody ought to be able to ask for both." | - |
| devin | card | clue:harlan_card | "The man in the cream gloves left me his card." | "Of course he did. A man like that signs the napkin." | - |
| devin | pipe | tape:tape_lamp | "Does that pipe under the bar ever answer back?" | "Maeve says so. Me, I turn the radio up, I'm usually holding a knife." | - |
| maeve | building | tape:tape_lamp | "The Mayor wants to buy your building, Mrs. Callahan." | "He's asked twice, with flowers. I put them in a bucket, and the bucket out the back." | "The Mayor has tried to buy the Damp Lamp twice, since the pipe under it started tapping." |

## Before and after

What somebody says when Howard first comes near, to his back, and when he comes back. Only Wes needs these. The others have theirs.

| Who | When | Line |
| --- | --- | --- |
| wes | hello | "Okay, we're live. No, wait, you've got that face, we're not live." |
| wes | back | "Still not live. I just like holding it." |
| wes | left | "No comment is still content, sir." |

## Phone calls

`When` is what has to have happened. A call that rings out is a missed call, and he can ring back.

| Call | From | When |
| --- | --- | --- |
| canberra | Alexandra Suarez | start |
| ledger | Miles Novak | tapes:2 |
| gloves | Jess O'Connell | clues:1 |
| noise | Alexandra Suarez | knockouts:1 |
| drawer | Miles Novak | tapes:5 |

| Loop | Who | Line |
| --- | --- | --- |
| call_ledger | MILES | "It's Miles Novak, sir, from the annex. It's nothing bad." |
| call_ledger | HOWARD | "Start with the not bad, Novak." |
| call_ledger | MILES | "Your tapes have ledger numbers, and the numbers go to thirty-one. That's not a coincidence, sir, that's a filing system." |
| call_ledger | HOWARD | "So he's lost one a day for a month." |
| call_ledger | MILES | "Or somebody's putting them where you'd look. I'd like it noted that I don't love that." |
| call_gloves | JESS | "Roarke. My guy says there's a burgundy coupe on your street, and you haven't got one." |
| call_gloves | HOWARD | "Cream gloves, cloves, and a business card. He's ahead of me by a cigarette." |
| call_gloves | JESS | "Harlan Cross charges by the hour, so somebody's paying for the cigarette. I'll give you odds it isn't one client." |
| call_gloves | HOWARD | "What odds?" |
| call_gloves | JESS | "Two to one. Mind the ice, since you won't say it to yourself." |
| call_noise | ALEXANDRA | "What was that noise?" |
| call_noise | HOWARD | "I sat down." |
| call_noise | ALEXANDRA | "From what height? Walk me through it, and skip the part where it's fine." |
| call_noise | HOWARD | "Man asked me to leave an alley. I'm by the car, I've got my hat, and I never wear the hat." |
| call_noise | ALEXANDRA | "I'm not worried, Howard. I'm early." |
| call_drawer | MILES | "Sir, I read the lockbox warranty. The second drawer opens at nine tapes, and I may have built it that way." |
| call_drawer | HOWARD | "What's in it?" |
| call_drawer | MILES | "Detective O'Connell asked me not to say. She said it only cheats for people it likes." |

## Ringing them

What he gets if he rings somebody up. Which one depends on what he's stuck on. Nobody tells him what to do about it.

| Loop | Who | Line |
| --- | --- | --- |
| dial_alexandra | HOWARD | "It's me. Nothing's wrong." |
| dial_alexandra | ALEXANDRA | "Then you're outdoors, and it's windy. She's asleep, or she's pretending very well." |
| dial_alexandra | HOWARD | "Which one has the light on?" |
| dial_alexandra | ALEXANDRA | "The one who says it's for the cat. Friday at six, Howard." |
| dial_miles_favor | MILES | "People are asking you for things, sir? I'd write it on the map, I'd forget otherwise." |
| dial_miles_favor | HOWARD | "You've never forgotten anything, Novak." |
| dial_miles_favor | MILES | "No, sir. It's mostly why I don't sleep." |
| dial_miles_tape | MILES | "There's still a gap in the ledger numbers, sir. Six to a neighborhood, if he's tidy." |
| dial_miles_tape | HOWARD | "He sounds tidy." |
| dial_miles_tape | MILES | "Then it's where a patient man would look twice, and I'm sorry, but that's you." |
| dial_miles_idle | MILES | "I'm fine, how are you? I alphabetized the deeds, it helps with the shaking." |
| dial_miles_idle | HOWARD | "Go home, Novak. Eat something." |
| dial_miles_idle | MILES | "She's already rung to say it's getting cold, sir. The kasha, not the weather." |
| dial_jess_favor | JESS | "You're doing favors? In this town that's a currency." |
| dial_jess_favor | HOWARD | "What's the exchange rate?" |
| dial_jess_favor | JESS | "Better than mine. Finish it, Roarke, people remember a man who comes back." |
| dial_jess_tape | JESS | "My bookie says the Mayor buys tapes by the dozen. Who does he think he's talking to?" |
| dial_jess_tape | HOWARD | "Me, lately." |
| dial_jess_tape | JESS | "Then keep listening. He's lying when he gets friendly." |
| dial_jess_idle | JESS | "I'm in a warm car with a cold sandwich. Tell me something that pays." |
| dial_jess_idle | HOWARD | "Mind the ice." |
| dial_jess_idle | JESS | "That's what I like about you. No upside." |
| phone_nobody | HOWARD | "One bar, and it's thinking about it." |

## What is in his pockets

One line for each, when he takes it out and looks at it. `When` is `always`, or what has to have happened.

| Id | Name | When | Howard |
| --- | --- | --- | --- |
| token | Maya's Turnpike Token | always | "Good for one toll on a road that quit taking them. She said it was for the way back." |
| medal | Chipped St. Christopher | always | "He's down to about half a saint. So am I." |
| lighter | A lighter with no fluid in it | always | "Quit the day she was born. I still like the noise." |
| mitten | A gray child's mitten | item:mitten | "Gray wool, left hand. It isn't mine to put down." |
| thermos | Luther's thermos | item:thermos | "Luther's coffee. It's better than mine, and so is he." |
| soup | A jar of Tuesday soup | item:soup | "Barley, onion, and something she won't name. Still warm." |
| die | Jess's Shaved Brass Die | item:die | "One face shaved by a hair. She says it isn't magic, it's just rude." |
| gloves | Lineman's Pipe-Grip Gloves | gloves | "WALT, in the cuff. Somebody else's hands have already done the hard part." |
| arc_lamp | Overclocked Arc-Lamp | gear:lamp:2 | "Violet glass. It shows you what people wrote when they thought nobody would." |
| loupe | Usher's Loupe | gear:loupe:1 | "An usher's glass, for reading tickets in the dark. I've been to worse shows." |
| battery | A spare battery | gear:battery:1 | "It fits the lamp. He asked me not to ask." |
| decoys | Weighted brass tokens | decoys | "A slug with good manners. It goes where I'm not." |

## Small things

Maeve's, and the one about the die, are said already in the browser version. What he thinks of the weather is new. The valley's own words for it are in [[Coal Creek Weather Patterns]].

| Loop | Who | Line |
| --- | --- | --- |
| pub_door | MAEVE | "Kitchen's closed, love. Come at seven, and I'll do you eggs." |
| pub_door | MAEVE | "I heard nothing tonight, and I'll tell you what it was." |
| pub_door | MAEVE | "Go on and find them, Roarke. The soup will keep." |
| weather_sleet | HOWARD | "She's throwing needles. Around here that's a forecast, and it's also an accusation." |
| weather_thaw | HOWARD | "Nice thaw. That's the most serious thing anybody in this valley ever says." |
| weather_flurry | HOWARD | "The ridge is coming down for a look. Last week's snow has company." |
| die | HOWARD | "O'Connell's brass die, shaved. She says it only cheats for people it likes." |

## Field notes

What he has written down about each person. A page appears once he has spoken to them, one way or another.

| Id | Howard's note |
| --- | --- |
| howard_roarke | "On loan, six weeks. That was September." |
| alexandra_suarez | "Half past eight. She can hear what I'm standing in." |
| maya_roarke | "Sixty-one percent on capitals. She thinks I'm trying." |
| jess_oconnell | "Best detective in any room she's in. Owes most rooms money." |
| miles_novak | "Reads paper the way I read people. Apologizes to both." |
| luther_gaines | "Thirty-one years, golf pencil, four miles he never drove. I believe the pencil." |
| devin_morales | "Counts the late bus every night, and jokes till it matters. Watch where he looks." |
| maeve_callahan | "Hasn't opened the door. Has fed me through it." |
| wes_trimble | "Films everything, watches none of it. He isn't a joke, and he knows people think so." |

## See also

[[Hub_Street_Lines]] for what everybody says when nobody is asking. [[New_Marrow_Creek]] for the other end of the road. [[Precinct_and_Heat]] for the station where it starts. [[World_1_The_Bottle]] for the case itself, Gus, and the man in the lockup.
