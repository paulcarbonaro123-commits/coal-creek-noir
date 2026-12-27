// Case Notepad copy. `target` is where the compass leans, or null for no marker.
export const LEADS = {
  find_hatch: {
    title: 'The lot behind Valley Savings',
    body: "Bank's been closed two years. Somebody's paying a man to stand behind it. Find out what he's minding.",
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
    body: 'Hatch is loose. Novak dropped an evidence trunk down there before they changed the locks on him.',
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
    body: 'A shell company bought the bank for one dollar. The notary works in the Mayor\'s office. Take it to Novak.',
    target: null,
  },
};

export const PHONE_LOG = [
  { from: 'Alexandra Suarez (NJ)', time: '7:42 PM', kind: 'MISSED CALL', text: '' },
  { from: 'Alexandra Suarez (NJ)', time: '7:44 PM', kind: 'TEXT', text: 'Recital is Friday at 6. She asked if you were coming. I said I would ask.' },
  { from: 'Alexandra Suarez (NJ)', time: '9:10 PM', kind: 'TEXT', text: 'I saw the news out there. Another girl. Call me, Howard. Any hour.' },
];

export const JESS_NOTE = {
  from: 'Jess O\'Connell',
  text: "Roarke: my guy at the Anthracite Room says the lookout behind the bank takes $12/hr and hates the cold. Lives at that barrel. Cost me forty on the Eagles to learn that, so use it. J.",
};

export const MILES_NOTE = {
  from: 'Miles Novak',
  text: 'Det. Roarke, I found the notary stamp!! It is the SAME stamp on eleven other buildings. I double-checked. Then I threw up. Then I checked again. M.N.',
};
