// Two locals outside the liquor store. The loop ends where it starts, forever.
export const LOCALS = {
  walt: { name: 'WALT', color: '#d9b36c', pitch: 96 },
  denny: { name: 'DENNY', color: '#8fb4c9', pitch: 138 },
};

export const ARGUMENT = [
  { who: 'walt', text: "You still have my snowblower." },
  { who: 'denny', text: "I don't have your snowblower." },
  { who: 'walt', text: "You borrowed it in the winter of '91." },
  { who: 'denny', text: "I borrowed a thing that did not blow snow. That's not a snowblower. That's a heavy wheelbarrow." },
  { who: 'walt', text: "It blew snow when it left my garage." },
  { who: 'denny', text: "Lot of things worked when they left your garage. Your wife, for one." },
  { who: 'walt', text: "She got a job in Scranton." },
  { who: 'denny', text: "That's what I said." },
  { who: 'walt', text: "Mayor says they're plowing Tuesday." },
  { who: 'denny', text: "Mayor said that last Tuesday." },
  { who: 'walt', text: "He cut the ribbon on a plow. I saw the ribbon." },
  { who: 'denny', text: "I saw the ribbon too. Nobody has seen the plow." },
  { who: 'walt', text: "The Pruitt place is one of those houses now. Tinfoil on the windows." },
  { who: 'denny', text: "Meth house." },
  { who: 'walt', text: "I was being polite." },
  { who: 'denny', text: "Third one on the street. You know what they've got in that driveway?" },
  { who: 'walt', text: "Don't." },
  { who: 'denny', text: "Clean driveway. Edge to edge. Somebody over there owns a snowblower." },
  { who: 'walt', text: "...Is it red?" },
  { who: 'denny', text: "It's red." },
  { who: 'walt', text: "So you sold them my snowblower." },
  { who: 'denny', text: "I sold them a heavy wheelbarrow." },
  { who: 'walt', text: "Used to be a nice town." },
  { who: 'denny', text: "Used to be you'd get your things back." },
  { who: 'walt', text: "That is what I'm saying." },
  { who: 'denny', text: "Cold." },
  { who: 'walt', text: "It's not that cold." },
];

export const GUNSHOT_REACTION = [
  { who: 'walt', text: "That was a gunshot." },
  { who: 'denny', text: "That's the only thing on this street still opening on time." },
  { who: 'walt', text: "Anyway." },
];

// Howard's inner monologue. He describes what is wrong. He never says what to do about it.
export const HOWARD = {
  start: "Coal Street. I used to know a man who raised four kids off a shoe store here.",
  hatch_frozen: "Storm hatch. The latch is one solid fist of ice. Pull harder and I'll wake the county.",
  hatch_salted: "Forty-pound bag of the only thing this town still makes. Go on. Work.",
  hatch_thawing: "Ice is talking to itself. Give it a minute.",
  hatch_free: "There she goes.",
  hatch_open: "Smells like wet paper and somebody else's money.",
  salt_pickup: "No label. Heavy. Kessler kept a bag by the door every winter. Guess nobody told the bag he closed.",
  breaker_off: "Live wire in, dead wire out. Somebody threw this by hand.",
  breaker_on: "Subtle as a car crash.",
  breaker_done: "It's on. So is every light I didn't want.",
  dumpster_in: "Twenty-two years on the force.",
  dumpster_out: "I've had worse hotel rooms.",
  locked_padlock_v1: "Hardened steel. The .38 would just introduce itself.",
  padlock_ping_v1: "Scratched the paint. The lock seemed to enjoy it.",
  padlock_broken: "That's a different conversation.",
  trunk: "Novak's evidence trunk. The kid labeled the screwdrivers.",
  trunk_done: "Nothing left but labels.",
  evidence: "Deed of transfer. One bank, one dollar, sold to a company with no phone. Novak's going to love this. I don't.",
  liquor: "Not tonight. I'm working. One of those is a promise.",
  payphone: "I know the number in New Jersey. I know what time it is there, too.",
  poster: "MISSING. Fifteen years old. School picture. They always use the school picture.",
  tape: [
    "Microcassette. The Mayor's own voice, reading numbers like bedtime stories.",
    "Another one. A man who trusts nobody ends up talking to a machine.",
    "That's three. Somebody hid these so they'd be found. Just not by me.",
  ],
  caught: "He walks me back to the street. Says it's a cold night to be curious.",
  lookout_down: "He'll live. He'll also limp, and remember my face.",
  empty: "Click. The loneliest sound there is.",
};

export const LOOKOUT_BARKS = {
  suspicious: ["Hello?", "Somebody back there?", "Better be a raccoon."],
  sight: ["Hey. Hey!", "You. Stop right there."],
  lost: ["...Raccoon.", "Twelve bucks an hour for this."],
  barrel: ["Man, it's cold.", "Mind the hatch, he says. It's a hatch."],
  down: ["Ah! My leg! Who shoots a guy in the leg?"],
};
