// Conversations with choices. Data bridge: plain data, played by src/world/talk.js.
// People with a job get one: a driver, a cook, a landlady. Everybody else on the street only gets to be funny.
//
// A talk is a set of beats.
//   say      what is said when Howard gets there. A string is the person talking; { who, text } is anybody else
//   replies  what Howard can answer. `text` is the line he says, word for word
//              to       the beat it leads to. Left out, the talk is over
//              keep     something this person will remember: a key of MEMORIES
//              clues    ids for the suspect board
//              gives    something handed over: a key of GIFTS
//              if, unless   only offered when a memory is, or is not, kept
//              again    can be asked more than once. Otherwise an answer is used up
//   next     where to go when nothing is left to answer
//   keep, clues, gives   the same, for getting to the beat at all
//   then     the talk is over, and this is where the next visit starts. Without it, later visits get asides
// Walking away is always allowed. `left` is what they say to his back, and `back` what they say when he returns.

export const TALKS = {
  /** Bus 17's driver, standing beside a bus that is not his. vault: Luther Gaines Wiki */
  luther: {
    who: 'luther',
    hail: "You're the detective. You've got the coat, and the look of a man who missed a bus.",
    back: "Still here, Detective. So is the arithmetic.",
    left: "Bench is for passengers.",
    start: 'hello',
    beats: {
      hello: {
        say: [
          "Luther Gaines, Route 17. Thirty-one years, and I write down every mile in golf pencil, because ink freezes.",
          "One Tuesday in October, Seventeen read twenty-two miles at midnight and twenty-six at dawn. I was in bed, and her engine was warm.",
        ],
        keep: 'luther_miles',
        next: 'ask',
      },
      ask: {
        replies: [
          { text: "Four miles is two out and two back. What's two miles from here?", to: 'depot' },
          { text: "You drove the Kowalski girl.", to: 'hannah' },
          { text: "What have you seen on this street tonight?", to: 'street' },
          { text: "That's what I needed, Mr. Gaines.", to: 'hook', again: true },
        ],
        next: 'hook',
      },
      depot: {
        say: [
          "The bus depot, by the old coal tunnel. I told the company, and the company took my bus.",
          "This one's a spare with my number painted on. I'm polite to her, but she knows.",
        ],
        next: 'ask',
      },
      hannah: {
        say: [
          "Nine years of mornings. She kept time on the seat back with two fingers, and she was never once late.",
          "The timetable gives a driver two minutes. That night I gave her six, and I've done the sum every way there is. It comes out at seven.",
          "You got children, Detective?",
        ],
        replies: [
          { text: "One. She's eleven, and she marks me in pen.", to: 'father', keep: 'luther_daughter' },
          { text: "That's not a question I answer on a street.", to: 'guarded' },
        ],
      },
      father: {
        say: [
          "Then you know what six minutes is.",
          "Take this, it's coffee and it's hot. I don't need help staying awake.",
        ],
        gives: 'thermos',
        next: 'ask',
      },
      guarded: {
        say: ["No. I don't suppose it is."],
        next: 'ask',
      },
      street: {
        say: [
          "A man in cream gloves went by. Tipped his hat like he was charging me for it.",
          "And the young fella they pay to stand behind the bank. He walks up the alley to his barrel to get warm, regular as a stop.",
          "Kessler's salt is still by his door, across the way. Otto never did charge for it.",
        ],
        next: 'ask',
      },
      hook: {
        say: [
          "One thing, and then I'll let you work. My Seventeen had a brass hook by the door, for whoever forgot a coat.",
          "I put it there myself.",
        ],
        replies: [
          { text: "If I find her, I'll bring it back.", to: 'promised', keep: 'luther_hook' },
          { text: "I'm looking for girls, Mr. Gaines. Not hooks.", to: 'refused' },
        ],
      },
      promised: { say: ["I'll hold you to that. I hold everybody to it, that's the job."] },
      refused: { say: ["So am I, Detective. I just know which bus they were on."] },
    },
  },

  /** The cook, on his break, under the red sign. vault: Encounter_Devin_Outside_Damp_Lamp */
  devin: {
    who: 'devin',
    hail: "Well, look at you.",
    back: "There he is. I was telling the sign about you.",
    left: "I'm not nosy, I'm outdoors. Come back when you want to know something.",
    start: 'hello',
    beats: {
      hello: {
        say: ["Well, look at you. You're awful cute for a man dressed like last call."],
        replies: [
          { text: "The coat does most of it. Thank you, that's the nicest thing I've heard since Sunday.", to: 'offer', keep: 'devin_kind' },
          { text: "I'm working. Have you seen a burgundy coupe?", to: 'brisk' },
        ],
      },
      offer: {
        say: [
          "I'm Devin. I'm off at ten, I know where there's pie, and my heater works.",
          { who: 'howard', text: "That's a good offer, Devin, and you made it well. My heart's got a forwarding address in New Jersey." },
          "Lucky New Jersey. Most men around here check over their shoulder before they say no.",
          { who: 'howard', text: "Nothing back there I'm worried about. I'm looking for a burgundy coupe." },
        ],
        next: 'tips',
      },
      tips: {
        say: [
          "By the Rexall, lights off, twenty minutes. Cream gloves, and he never once looked cold.",
          "And Hutch Hutchins, the linebacker, at the bus stop. He was stuffing something yellow in the trash drum.",
        ],
        clues: ['harlan_devin', 'hutch_devin'],
        replies: [
          { text: "You've got good eyes. Get yourself inside where it's warm.", to: 'warm' },
          { text: "You've got good eyes. Would you keep them on that bus stop for me?", to: 'count', keep: 'devin_watching' },
        ],
      },
      warm: { say: ["Nice to me twice in one night. Careful, Detective, I'll tell people."] },
      count: {
        say: [
          "I already do. I count the girls onto the late bus, every night since October.",
          "The number's in the flour bin. So far it only goes the one way.",
        ],
      },
      brisk: {
        say: [
          "Straight to it. Okay.",
          "By the Rexall, lights off, twenty minutes. Cream gloves, and he never once looked cold.",
          "That's the one you asked about.",
        ],
        clues: ['harlan_devin'],
        then: 'again',
      },
      again: {
        say: ["You came back. Try it with a hello this time."],
        replies: [
          { text: "Hello, Devin. I had that coming.", to: 'hello_again', keep: 'devin_kind' },
          { text: "Was there anybody else on the street?", to: 'still_brisk', again: true },
        ],
      },
      hello_again: {
        say: [
          "You did. I'm Devin, I run the kitchen, and that's all the grudge I've got in me.",
          "Hutch Hutchins, the linebacker, at the bus stop. He was stuffing something yellow in the trash drum.",
        ],
        clues: ['hutch_devin'],
      },
      still_brisk: { say: ["Plenty. I only tell the polite ones."], then: 'again' },
    },
  },

  /** The landlady, on the other side of a bolted door. vault: Maeve Callahan Wiki */
  maeve: {
    who: 'maeve',
    back: "Still on my step. You'll have the hinges talking.",
    left: "Mind yourself, Roarke.",
    start: 'hello',
    beats: {
      hello: {
        say: [
          "That's Roarke. I know the knock, it apologizes.",
          "Whistle's gone, love, and the door's shut till it stops meaning anything. Have you eaten?",
        ],
        replies: [
          { text: "Not since New Jersey.", to: 'soup' },
          { text: "I've eaten, Mrs. Callahan.", to: 'liar' },
        ],
      },
      soup: {
        say: [
          "Then stand where you are. It's called Tuesday, and it's coming through the letter slot in a jar.",
          "Don't thank me. It's rude, and it's free.",
        ],
        gives: 'soup',
        keep: 'maeve_fed',
        next: 'ask',
      },
      liar: {
        say: ["You have not. I've watched you forget a cup of coffee until it had a skin on it."],
        next: 'ask',
      },
      ask: {
        replies: [
          { text: "Who's been past your window tonight?", to: 'seen' },
          { text: "What does O'Connell owe you?", to: 'tab' },
          { text: "That pipe in your wall. Does it always knock?", to: 'pipe' },
          { text: "Good night, Mrs. Callahan.", to: 'night', again: true },
        ],
        next: 'night',
      },
      seen: {
        say: [
          "A man in cream gloves, who tips like he's apologizing for something.",
          "And the lad they pay to stand behind the bank. He comes up the alley to that barrel to thaw, regular as a kettle.",
          "Twelve dollars an hour doesn't buy a coat. I'd not be hard on him.",
        ],
        next: 'ask',
      },
      tab: {
        say: ["A sandwich, tonight. Nine years of them before it, and the pair of us call it a tab."],
        replies: [
          { text: "Put tonight's on mine.", to: 'paid', keep: 'maeve_tab' },
          { text: "Then she's in good hands.", to: 'hands' },
        ],
      },
      paid: {
        say: ["On a policeman's tab. That's the first thing anybody's paid for in here since October."],
        next: 'ask',
      },
      hands: {
        say: ["She's in debt, love. They're the same hands."],
        next: 'ask',
      },
      pipe: {
        say: [
          "Don't tap on that pipe. It has manners, and I don't like it.",
          "I tapped it once with a spoon, to be funny. After a moment it tapped back three.",
        ],
        next: 'ask',
      },
      night: { say: ["Go on, then. And eat the bread as well, it isn't a garnish."] },
    },
  },
};

/** What a person can remember about Howard. `carry` shows in the notepad, with what is in his pockets. */
export const MEMORIES = {
  luther_miles: { who: 'luther', carry: 'four miles nobody drove' },
  luther_daughter: { who: 'luther' },
  luther_hook: { who: 'luther', carry: 'a promise about a brass hook' },
  devin_kind: { who: 'devin' },
  devin_watching: { who: 'devin', carry: "a cook's count of the late bus" },
  maeve_fed: { who: 'maeve' },
  maeve_tab: { who: 'maeve', carry: "O'Connell's sandwich, on my tab" },
};

/** Things handed over. `heals` is how much better he feels, and `thought` a key of HOWARD in dialogue.js. */
export const GIFTS = {
  thermos: { heals: 65, thought: 'gift_thermos' },
  soup: { heals: 65, thought: 'gift_soup' },
};

/**
 * What comes back. Somebody in a later level says this first, if the memory was kept.
 * A level may also read a memory itself: the tow-yard does, for Luther's hook.
 */
export const CALLBACKS = [
  { level: 'depot', who: 'jess', if: 'maeve_tab', text: "You paid Maeve for my sandwich. Now I owe a cop, and that's worse." },
  { level: 'depot', who: 'jess', if: 'devin_kind', text: "Devin Morales is telling people you've got manners. I told him it was a rumor." },
  { level: 'towyard', who: 'miles', if: 'luther_hook', text: "Mr. Gaines rang the annex about a brass hook, sir. He said you'd know." },
];

/** The lines somebody has earned in this level, in order. */
export const callbacksFor = (level, who, kept) => CALLBACKS.filter((c) => c.level === level && c.who === who && kept(c.if)).map((c) => c.text);

/** Every line in a talk, in the order the file gives them: { id, who, text, reply }. */
export function talkLines(name) {
  const talk = TALKS[name];
  const out = [];
  for (const key of ['hail', 'back', 'left']) if (talk[key]) out.push({ id: `talk.${name}.${key}`, who: talk.who, text: talk[key] });
  for (const [beat, b] of Object.entries(talk.beats)) {
    (b.say ?? []).forEach((s, i) => out.push({ id: `talk.${name}.${beat}.${String(i + 1).padStart(2, '0')}`, who: s.who ?? talk.who, text: s.text ?? s }));
    (b.replies ?? []).forEach((r, i) => out.push({ id: `talk.${name}.${beat}.r${i + 1}`, who: 'howard', text: r.text, reply: true }));
  }
  return out;
}
