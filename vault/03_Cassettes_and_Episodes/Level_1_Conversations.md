---
type: scene
role: "Who Howard can have a real conversation with on Coal Street, and what they remember"
status: review
level: 1
aliases:
  - Level 1 Conversations
tags:
  - scene
  - episode
---

# Level 1 Conversations

Three people on [[Coal Street]] have a job, and so they have a conversation: a driver, a cook and a landlady. Everybody else on the street only gets to be funny.

> [!note] This note and the game say the same words
> The game's copy is `src/data/talks.js`. Change both, or `npm test` fails.

## How it works

- Howard gets two to four things to say. What is on the card is what he says.
- He can walk away from anybody, at any point. They say something to his back. If he comes back, they pick up where he left.
- People remember. There are no points and no meters: each memory is one plain fact, and it is only ever added.
- A choice changes what he is told, what he is handed, or what is said about him later. It never closes off the case.

## What comes back

| If | Then |
| --- | --- |
| Howard paid for Jess's sandwich | Jess, later: "You paid Maeve for my sandwich. Now I owe a cop, and that's worse." |
| Howard was civil | Jess, later: "Devin Morales is telling people you've got manners. I told him it was a rumor." |
| Howard promised to bring back Bus 17's brass hook | Miles, later: "Mr. Gaines rang the annex about a brass hook, sir. He said you'd know." |
| Howard promised to bring back Bus 17's brass hook | At the [[Renewal Tow-Yard]] he takes the hook off Bus 17 along with the tape |
| Howard told him he has a daughter. In town he has told nobody else | Luther gives him his thermos of coffee |
| Howard was short with Devin | Devin tells him about the coupe and keeps the rest, until Howard says hello properly |

## Luther

[[Route 17 Bus Driver Luther Gaines|Luther Gaines]], beside a bus that is not his. Full page: [[Luther Gaines Wiki]].

- **Calls out, the first time Howard comes near:** "You're the detective. You've got the coat, and the look of a man who missed a bus."
- **To his back, if he walks away:** "Bench is for passengers."
- **When he comes back:** "Still here, Detective. So is the arithmetic."

### Luther: hello

*Remembers: Howard has heard about the four miles.*

> **Luther.** "Luther Gaines, Route 17. Thirty-one years, and I write down every mile in golf pencil, because ink freezes."
> **Luther.** "One Tuesday in October, Seventeen read twenty-two miles at midnight and twenty-six at dawn. I was in bed, and her engine was warm."

Then *ask*.

### Luther: ask


Howard can say:

1. "Four miles is two out and two back. What's two miles from here?" Goes to *depot*.
2. "You drove the Kowalski girl." Goes to *hannah*.
3. "What have you seen on this street tonight?" Goes to *street*.
4. "That's what I needed, Mr. Gaines." Goes to *hook* (always there).

Then *hook*.

### Luther: depot

> **Luther.** "The bus depot, by the old coal tunnel. I told the company, and the company took my bus."
> **Luther.** "This one's a spare with my number painted on. I'm polite to her, but she knows."

Then *ask*.

### Luther: hannah

> **Luther.** "Nine years of mornings. She kept time on the seat back with two fingers, and she was never once late."
> **Luther.** "The timetable gives a driver two minutes. That night I gave her six, and I've done the sum every way there is. It comes out at seven."
> **Luther.** "You got children, Detective?"

Howard can say:

1. "One. She's eleven, and she marks me in pen." Goes to *father* (remembers: he told him he has a daughter. In town he has told nobody else).
2. "That's not a question I answer on a street." Goes to *guarded*.

### Luther: father

*Hands over his thermos of coffee.*

> **Luther.** "Then you know what six minutes is."
> **Luther.** "Take this, it's coffee and it's hot. I don't need help staying awake."

Then *ask*.

### Luther: guarded

> **Luther.** "No. I don't suppose it is."

Then *ask*.

### Luther: street

> **Luther.** "A man in cream gloves went by. Tipped his hat like he was charging me for it."
> **Luther.** "And the young fella they pay to stand behind the bank. He walks up the alley to his barrel to get warm, regular as a stop."
> **Luther.** "Kessler's salt is still by his door, across the way. Otto never did charge for it."

Then *ask*.

### Luther: hook

> **Luther.** "One thing, and then I'll let you work. My Seventeen had a brass hook by the door, for whoever forgot a coat."
> **Luther.** "I put it there myself."

Howard can say:

1. "If I find her, I'll bring it back." Goes to *promised* (remembers: he promised to bring back Bus 17's brass hook).
2. "I'm looking for girls, Mr. Gaines. Not hooks." Goes to *refused*.

### Luther: promised

> **Luther.** "I'll hold you to that. I hold everybody to it, that's the job."

The end. After this they only have asides.

### Luther: refused

> **Luther.** "So am I, Detective. I just know which bus they were on."

The end. After this they only have asides.

## Devin

[[Devin Morales]], on his break under the red sign. Full page: [[Devin Morales Wiki]]. The polite way through is [[Encounter_Devin_Outside_Damp_Lamp]].

- **Calls out, the first time Howard comes near:** "Well, look at you."
- **To his back, if he walks away:** "I'm not nosy, I'm outdoors. Come back when you want to know something."
- **When he comes back:** "There he is. I was telling the sign about you."

### Devin: hello

> **Devin.** "Well, look at you. You're awful cute for a man dressed like last call."

Howard can say:

1. "The coat does most of it. Thank you, that's the nicest thing I've heard since Sunday." Goes to *offer* (remembers: he was civil).
2. "I'm working. Have you seen a burgundy coupe?" Goes to *brisk*.

### Devin: offer

> **Devin.** "I'm Devin. I'm off at ten, I know where there's pie, and my heater works."
> **Howard.** "That's a good offer, Devin, and you made it well. My heart's got a forwarding address in New Jersey."
> **Devin.** "Lucky New Jersey. Most men around here check over their shoulder before they say no."
> **Howard.** "Nothing back there I'm worried about. I'm looking for a burgundy coupe."

Then *tips*.

### Devin: tips

*On the suspect board: harlan_devin, hutch_devin.*

> **Devin.** "By the Rexall, lights off, twenty minutes. Cream gloves, and he never once looked cold."
> **Devin.** "And Hutch Hutchins, the linebacker, at the bus stop. He was stuffing something yellow in the trash drum."

Howard can say:

1. "You've got good eyes. Get yourself inside where it's warm." Goes to *warm*.
2. "You've got good eyes. Would you keep them on that bus stop for me?" Goes to *count* (remembers: he asked him to watch the bus stop).

### Devin: warm

> **Devin.** "Nice to me twice in one night. Careful, Detective, I'll tell people."

The end. After this they only have asides.

### Devin: count

> **Devin.** "I already do. I count the girls onto the late bus, every night since October."
> **Devin.** "The number's in the flour bin. So far it only goes the one way."

The end. After this they only have asides.

### Devin: brisk

*On the suspect board: harlan_devin.*

> **Devin.** "Straight to it. Okay."
> **Devin.** "By the Rexall, lights off, twenty minutes. Cream gloves, and he never once looked cold."
> **Devin.** "That's the one you asked about."

That is all for now. The next visit starts at *again*.

### Devin: again

> **Devin.** "You came back. Try it with a hello this time."

Howard can say:

1. "Hello, Devin. I had that coming." Goes to *hello_again* (remembers: he was civil).
2. "Was there anybody else on the street?" Goes to *still_brisk* (always there).

### Devin: hello_again

*On the suspect board: hutch_devin.*

> **Devin.** "You did. I'm Devin, I run the kitchen, and that's all the grudge I've got in me."
> **Devin.** "Hutch Hutchins, the linebacker, at the bus stop. He was stuffing something yellow in the trash drum."

The end. After this they only have asides.

### Devin: still_brisk

> **Devin.** "Plenty. I only tell the polite ones."

That is all for now. The next visit starts at *again*.

## Maeve

[[Maeve Callahan]], on the other side of a bolted door at [[The Damp Lamp Pub]]. Full page: [[Maeve Callahan Wiki]].

- **To his back, if he walks away:** "Mind yourself, Roarke."
- **When he comes back:** "Still on my step. You'll have the hinges talking."

### Maeve: hello

> **Maeve.** "That's Roarke. I know the knock, it apologizes."
> **Maeve.** "Whistle's gone, love, and the door's shut till it stops meaning anything. Have you eaten?"

Howard can say:

1. "Not since New Jersey." Goes to *soup*.
2. "I've eaten, Mrs. Callahan." Goes to *liar*.

### Maeve: soup

*Remembers: Howard took the soup.* *Hands over a jar of Tuesday soup.*

> **Maeve.** "Then stand where you are. It's called Tuesday, and it's coming through the letter slot in a jar."
> **Maeve.** "Don't thank me. It's rude, and it's free."

Then *ask*.

### Maeve: liar

> **Maeve.** "You have not. I've watched you forget a cup of coffee until it had a skin on it."

Then *ask*.

### Maeve: ask


Howard can say:

1. "Who's been past your window tonight?" Goes to *seen*.
2. "What does O'Connell owe you?" Goes to *tab*.
3. "That pipe in your wall. Does it always knock?" Goes to *pipe*.
4. "Good night, Mrs. Callahan." Goes to *night* (always there).

Then *night*.

### Maeve: seen

> **Maeve.** "A man in cream gloves, who tips like he's apologizing for something."
> **Maeve.** "And the lad they pay to stand behind the bank. He comes up the alley to that barrel to thaw, regular as a kettle."
> **Maeve.** "Twelve dollars an hour doesn't buy a coat. I'd not be hard on him."

Then *ask*.

### Maeve: tab

> **Maeve.** "A sandwich, tonight. Nine years of them before it, and the pair of us call it a tab."

Howard can say:

1. "Put tonight's on mine." Goes to *paid* (remembers: he paid for Jess's sandwich).
2. "Then she's in good hands." Goes to *hands*.

### Maeve: paid

> **Maeve.** "On a policeman's tab. That's the first thing anybody's paid for in here since October."

Then *ask*.

### Maeve: hands

> **Maeve.** "She's in debt, love. They're the same hands."

Then *ask*.

### Maeve: pipe

> **Maeve.** "Don't tap on that pipe. It has manners, and I don't like it."
> **Maeve.** "I tapped it once with a spoon, to be funny. After a moment it tapped back three."

Then *ask*.

### Maeve: night

> **Maeve.** "Go on, then. And eat the bread as well, it isn't a garnish."

The end. After this they only have asides.

## To write next

Jess at the depot and Miles at the tow-yard still talk the old way, in one go. They are the two people most worth a conversation.
