// The suspect board in Howard's notepad. Plain data: src/world/suspects.js works out who stands where.
// Dossiers: vault/05_Red_Herrings/Red_Herring_Web.md

/** The three stamps, in the only order they come in. */
export const STAGES = {
  active: { stamp: 'ACTIVE SUSPECT' },
  cleared: { stamp: 'CLEARED / RED HERRING' },
  lead: { stamp: 'NEW LEAD' },
};
export const STAGE_ORDER = ['active', 'cleared', 'lead'];

export const SUSPECTS = {
  hutch: { name: 'Travis "Hutch" Hutchins', who: 'Senior, linebacker, Blackridge High' },
  mercer: { name: 'Julian Mercer', who: 'Teaches history. Runs the Film Club' },
  walt: { name: '"Boiler" Walt Kowalczyk', who: 'Janitor, forty years' },
  harlan: { name: 'Harlan Cross', who: 'Cross & Associates' },
};

/** What Howard finds, and which stamp it is worth. Text is his handwriting: a line or two. */
export const CLUES = {
  harlan_devin: { suspect: 'harlan', to: 'active', text: 'Burgundy coupe by the Rexall, lights off, twenty minutes. Cream gloves. Devin has good eyes.' },
  harlan_card: { suspect: 'harlan', to: 'active', text: "His card in the lock at Gable's. He picks it, then he signs it." },
  harlan_school: { suspect: 'harlan', to: 'cleared', text: "First through the school, and took nothing. He opens doors. He isn't the one closing them." },
  harlan_coupe: { suspect: 'harlan', to: 'lead', text: 'His tires at the tow-yard gate, older than the snow. Somebody else is paying him, and they knew first.' },

  hutch_devin: { suspect: 'hutch', to: 'active', text: 'Stuffing something yellow in the drum by the bus stop. Linebacker, in a hurry.' },
  hutch_drum: { suspect: 'hutch', to: 'active', text: 'Feathers in the drum. Dyed yellow, off a costume. The school has a canary.' },
  hutch_locker: { suspect: 'hutch', to: 'active', text: "More of Cinder's feathers, and notes: PAY FRIDAY. I KNOW WHERE YOUR BUS STOPS." },
  hutch_talk: { suspect: 'hutch', to: 'cleared', text: "The threats are pill money. The feathers are a joke he can't take back. Seventeen, and scared." },
  hutch_slip: { suspect: 'hutch', to: 'lead', text: "County General, 6:10 to 9:40. The van left at 6:52. The pill bottle is Gable's, with a seat number for a name." },

  mercer_hutch: { suspect: 'mercer', to: 'active', text: 'Hutch says he is down in that tunnel every night with a camera.' },
  mercer_photos: { suspect: 'mercer', to: 'active', text: "Locked darkroom. Three missing girls' school pictures on a wire, dates in red pencil." },
  mercer_tunnel: { suspect: 'mercer', to: 'active', text: 'Eleven nights of prints of the steam tunnel, one in the morning. Same nights ringed on a calendar.' },
  mercer_talk: { suspect: 'mercer', to: 'cleared', text: "It's roll call. He has been building a case with a long lens and nobody to give it to." },
  mercer_print: { suspect: 'mercer', to: 'lead', text: 'Pendelton, a pencil, three perfect scores marked down to average. Envelope to the Renewal Charter.' },

  walt_cot: { suspect: 'walt', to: 'active', text: 'Says nobody sleeps down here. Made bed, reading lamp, second pair of boots.' },
  walt_jars: { suspect: 'walt', to: 'active', text: "Mason jars of kids' things, a year on every lid. Three are new." },
  walt_still: { suspect: 'walt', to: 'active', text: 'Copper coil on the steam line, under a sheet. He would rather I looked at anything else.' },
  walt_talk: { suspect: 'walt', to: 'cleared', text: 'Lost property, a still, and nowhere else to sleep. That is the whole crime.' },
  walt_log: { suspect: 'walt', to: 'lead', text: "9:00 PM, every night: 60 lb to 41, eleven minutes. His steam is warming engines at the Mayor's tow-yard." },
};
