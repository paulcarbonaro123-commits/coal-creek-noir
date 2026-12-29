---
type: script
role: "The field station where the desktop version begins, the file on the desk, and what the Captain thinks of gunfire"
status: review
aliases:
  - The Field Station
  - Precinct and Heat
tags:
  - dialogue
  - hub
---

# The Field Station

The desktop (Godot) version starts here now, after the opening: a coat-check with a desk in it, one conversation, one file, one name. Then the door. Everything here is `review`. No dossier is to be changed to fit it.

## Still under review

| New thing | Status |
| --- | --- |
| Captain Lorraine Stokes, 58, who runs the station, and since this morning the task force | review. [[Coal Creek Task Force]] says that nobody's in charge, and that there's a blank form for it. Somebody has filled in the form |
| Howard starting at the station, and being handed one name | review. See [[Villain_Hierarchy_and_Bootleg_Link]] |
| The Captain ringing about gunfire, and taking it out of his scrip | review |

## The Captain

She came up through traffic. She has a bad hip, a good memory and a fern. She doesn't raise her voice, because she's never had to. She thinks that Howard is worth the paperwork, and he'll never hear it from her.

| Who | Id | Needs | Howard | They say | Lead |
| --- | --- | --- | --- | --- | --- |
| captain | file | - | "What's in the folder, Captain?" | "Ambrose Tunn. Liquor by the pallet, on credit, and eleven families have signed a house over to him." | - |
| captain | file | - | - | "His vans go out at two. Three officers have written down the hour, and not one wrote down a plate." | "Tunn's vans go out at two. Three statements have the hour, and none has a plate." |
| captain | girls | - | "What's a bootlegger got to do with the girls?" | "Maybe nothing. But there's a white van in all three files, and he owns the only ones anybody admits to." | - |
| captain | rules | - | "Anything I should know about the street?" | "It's a public one. Every window that goes out on it comes off your scrip, and I'll ring to tell you so." | - |
| captain | bye | - | "I'll bring it back stamped." | "Bring yourself back. The form for the other thing is nine pages." | - |

| Who | When | Line |
| --- | --- | --- |
| captain | hello | "Roarke. Somebody filled in the form, so as of this morning I'm in charge of you." |
| captain | back | "I wasn't finished. Neither were you." |
| captain | left | "The file's on the desk. It won't walk there for you." |

| Loop | Who | Line |
| --- | --- | --- |
| captain | CAPTAIN | "Forty bulbs in this building, and nine that work. You're standing under two of them." |
| captain | CAPTAIN | "One man, one street. You can have the rest when you've brought me that." |
| captain | CAPTAIN | "The fern's older than your partner. Don't touch the fern." |
| captain | CAPTAIN | "You're on loan, Roarke. I'd like to give you back in one piece." |

## The room

The old coat-check. It has a half door with a counter, and people still hand them coats.

| Loop | Who | Line |
| --- | --- | --- |
| precinct_start | HOWARD | "The task force got the coat-check. I've been handed three coats since September, and I hung up every one." |
| precinct_not_yet | HOWARD | "Not without the file. She'd notice, she notices for a living." |
| precinct_gun | HOWARD | "In here? I'd be filling in forms till the thaw." |
| dossier | HOWARD | "Tunn, Ambrose. One man, one street, and a picture that somebody took through a windshield." |
| precinct_miles | MILES | "I've put one name in there, sir, and kept the rest in mine. You can have them when you've eaten." |
| precinct_miles | MILES | "I brought my own chair. It isn't a statement, it's my back." |
| precinct_miles | MILES | "The tickets go up to four hundred, so that's how we number the evidence." |
| precinct_jess | JESS | "One name, one street. Even my bookie lets you start with one horse." |
| precinct_jess | JESS | "He's proud of that two o'clock run. A proud man keeps a timetable." |
| precinct_jess | JESS | "I grew up under that union hall, Roarke. If the pipe knocks, it's only being polite." |
| look_board | HOWARD | "The back of a mattress box. Three posters, a street map, and a good deal of string that's mostly mine." |
| look_coats | HOWARD | "Two hundred hooks, and one umbrella. Nobody's come back for the umbrella." |
| look_statements | HOWARD | "Three statements, one white van, two in the morning. Somebody's written 'liquor' after each of them." |
| look_machine | HOWARD | "It makes coffee the way that a radiator makes music." |

## When the gun goes off in the street

The Captain rings a few seconds after the last shot, if it was loud, and if it was anywhere that people live. The suppressed one never gets her on the phone. Neither does a warehouse with nobody's name on the lease.
She takes the damage out of his scrip whether he answers or not. It goes up each time, and she cools off if he behaves.

| Call | From | When |
| --- | --- | --- |
| reprimand_1 | Captain Stokes | asked |
| reprimand_2 | Captain Stokes | asked |
| reprimand_3 | Captain Stokes | asked |

| Loop | Who | Line |
| --- | --- | --- |
| call_reprimand_1 | CAPTAIN | "This isn't a shooting gallery, Roarke. I've got four people on hold, and one of them's the Mayor." |
| call_reprimand_1 | HOWARD | "It was a short conversation, Captain." |
| call_reprimand_1 | CAPTAIN | "It was a loud one. The glass is coming out of your scrip." |
| call_reprimand_2 | CAPTAIN | "Again. That's a public street, and it's got the public on it." |
| call_reprimand_2 | HOWARD | "They ducked." |
| call_reprimand_2 | CAPTAIN | "Then I'm charging you for the glass, and for the ducking." |
| call_reprimand_3 | CAPTAIN | "There's a drawer here with your name on it, and it won't shut. Do you know why they make suppressors?" |
| call_reprimand_3 | HOWARD | "So that captains can sleep." |
| call_reprimand_3 | CAPTAIN | "Then buy me a night's sleep. Until you do, it's all on your tab." |
| dial_captain | HOWARD | "Captain. Nothing's on fire." |
| dial_captain | CAPTAIN | "Then why am I on the phone? Bring me something with a number on it." |
| dial_captain_hot | HOWARD | "Captain. About the noise." |
| dial_captain_hot | CAPTAIN | "I'm looking at the bill for the noise. Go and be quiet somewhere, for about a week." |

## The case, step by step

These come before the ones in [[World_1_The_Bottle]].

| Id | Act | Title | Step |
| --- | --- | --- | --- |
| briefed | 0 | The Coat-Check | The Captain wants a word. She's under the good lamp. |
| dossier | 0 | The Coat-Check | There's a file on the middle desk. |
| signed_out | 0 | The Coat-Check | The car's outside. So is Coal Street. |

## See also

[[Coal Creek Task Force]], [[Villain_Hierarchy_and_Bootleg_Link]], [[Desktop_Case_Kit]] for the rest of the phone, and [[Tools_and_Medicine]] for what he can buy to stay out of trouble.
