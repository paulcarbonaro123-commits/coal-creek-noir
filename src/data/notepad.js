// Case Notepad copy. `target` is where the compass leans, or null for no marker.
export const LEADS = {
  find_hatch: {
    title: 'The lot behind First Anthracite',
    body: "The bank failed two years ago. O'Connell's bookie says a man is paid to stand behind it, down the alley by the barrel fire. Find out what he's minding.",
    target: [-2.5, -24],
  },
  iced: {
    title: 'The storm hatch',
    body: 'Cellar bulkhead, iced shut. This town fought ice every winter for a hundred years. Somebody around here knew how.',
    target: [4.1, -23],
  },
  thawing: {
    title: 'The storm hatch',
    body: "Ice is letting go. Don't be standing in the open when it does.",
    target: [4.1, -23],
  },
  cellar: {
    title: 'The back-room cellar',
    body: "Hatch is loose. Novak's evidence trunk is down there, beside a cage of bank files he never got to read.",
    target: [4.1, -21],
  },
  cage: {
    title: 'The evidence cage',
    body: 'Files behind a heavy padlock. Need something with a stronger opinion than a .38.',
    target: [7.6, -13.6],
  },
  file: {
    title: 'The evidence cage',
    body: "Cage is open. Read what they didn't want read.",
    target: [8.1, -11.7],
  },
  done: {
    title: 'Lackawan Holdings, Inc.',
    body: "A shell company bought the bank for one dollar. Deliveries by the old coal tunnel, it says. There's a steel door at the back of the evidence cage.",
    target: [8.9, -12.7],
  },

  depot_jess: {
    title: 'Coal Creek Bus Depot',
    body: "The tunnel lets out at the depot. O'Connell's sedan is on the forecourt with the dome light on.",
    target: [-11.2, 15.1],
  },
  depot_gate: {
    title: "The dispatcher's room",
    body: 'Somebody writes the late runs. That somebody has a room inside the terminal with a magnet on the door.',
    target: [3.6, 3.7],
  },
  depot_power: {
    title: 'Dead gate, twitching board',
    body: "The gate and its keypad are dead. The departure board on the platform isn't quite. Something out there is still trying to feed it.",
    target: [2.4, -10],
  },
  depot_code: {
    title: 'Four digits',
    body: "The keypad's awake. So is the departure board. One of them asks and the other one can't shut up.",
    target: [3.6, 2.45],
  },
  depot_locker: {
    title: "The dispatcher's room",
    body: "I'm in. Lockers, a bench, a man's whole life in carbon paper. He left in a hurry.",
    target: [12.4, 5.6],
  },
  depot_bench: {
    title: "Novak's lamp",
    body: "A pocket lamp with a tired bulb, and a locomotive's signal ballast on the bench doing nothing.",
    target: [11.6, 6.8],
  },
  depot_cipher: {
    title: 'Writing on the walls',
    body: 'The lamp shows ink the eye skips. Somebody left directions for people who already knew to look.',
    target: null,
  },
  depot_road: {
    title: 'Charter 4417',
    body: 'Delivered to the tow-yard. No signature. Fresh tracks run out the service road, east side.',
    target: [31.5, -9],
  },

  yard_miles: {
    title: 'The Renewal Tow-Yard',
    body: "Novak said he'd be along the fence. He'll be the one apologizing to it.",
    target: [-17, 14.6],
  },
  yard_garage: {
    title: 'Under, not through',
    body: "The gate's chained. The side garage straddles the fence, but there's a man in it, and a floodlight on him. It all runs off one box by the road.",
    target: [16.7, 15],
  },
  yard_pit: {
    title: 'The grease pit',
    body: 'Drainage runs from the pit out into the yard. A junked sedan is parked on it, square as a lid.',
    target: [20.7, 9],
  },
  yard_ladder: {
    title: 'The crusher barn',
    body: 'Doors chained from inside. There is a loft door on the west wall, and a ladder they were careful to haul up.',
    target: [-15.5, -23.8],
  },
  yard_sal: {
    title: '"Big" Sal Vance',
    body: 'Twenty years in vice. Now he makes cars smaller. He knows this barn. He needs those lights to see me.',
    target: null,
  },
  yard_office: {
    title: "Sal's office",
    body: "He's done. His keys aren't.",
    target: [14.1, -15.4],
  },
  chapter_end: {
    title: 'The Collector',
    body: 'The letters are bookkeeping. One girl was set aside. Aside is a place.',
    target: null,
  },
};

/** The suspect page, before anybody has given him a name. */
export const NO_SUSPECTS = "Nobody yet. Somebody on this street sees everything. Somebody always does.";

// Newest last. Each level adds to it.
export const PHONE_LOG = [
  { from: 'Alexandra Suarez (NJ)', time: '7:42 PM', kind: 'MISSED CALL', text: '' },
  { from: 'Alexandra Suarez (NJ)', time: '7:44 PM', kind: 'TEXT', text: 'Recital is Friday at 6. She asked if you were coming. I said I would ask.' },
  { from: 'Alexandra Suarez (NJ)', time: '8:31 PM', kind: 'TEXT', text: 'I saw the news out there. Another girl. Call me, Howard. Any hour.' },
];

export const PHONE_LATE = {
  depot: [
    { from: 'Alexandra Suarez (NJ)', time: '11:52 PM', kind: 'TEXT', text: "She waited up. I told her you were working. She said, 'He's always working,' and it wasn't mean. That's worse." },
  ],
  towyard: [
    { from: 'Alexandra Suarez (NJ)', time: '2:31 AM', kind: 'TEXT', text: "Can't sleep. Are you still making her call this weekend? Saturday at ten. She's going to pretend she forgot. She has it on the calendar in pen." },
  ],
};

/** Slips tucked into the notepad, by level and by what has happened. */
export const NOTES = {
  depot: {
    from: 'Jess O\'Connell',
    text: 'Three vans, no plates on file. Bookie says $200 a head to drive and not look back. If I had hit that parlay I would have bought the bus line and burned it. J.',
  },
  towyard: {
    from: 'Miles Novak: DEEDS',
    text: 'Tow-Yard: Lackawan Holdings. Lackawan: owned by Harmon Pike, Judith Crane, R. Tolliver (all three gave the Mayor the legal maximum, twice). Same notary stamp. I checked it four times. Please be careful, sir. M.N.',
  },
  cipher: {
    from: 'Fleet manifest',
    text: 'CHARTER 4417. 02:10, 1 pkg. 02:35, 2 pkg. 03:15, 1 pkg. DELIVER: TOW-YARD. No signature required.',
  },
};

export const JESS_NOTE = {
  from: 'Jess O\'Connell',
  text: "Roarke: my guy at the Anthracite Room says the lookout behind the bank takes $12/hr and hates the cold. Lives at that barrel. Cost me forty on the Eagles to learn that, so use it. J.",
};

export const MILES_NOTE = {
  from: 'Miles Novak',
  text: 'Det. Roarke, I found the notary stamp!! It is the SAME stamp on eleven other buildings. I double-checked. Then I threw up. Then I checked again. M.N.',
};
