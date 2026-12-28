// Found footage: tapes with a picture. Plain data. src/ui/vhsPlayer.js plays them, src/ui/diningRoom.js paints this one.
// Text matches vault/04_Social_Scrapbook/Tape_V01_Evelyn_Douglas_Christmas_Dinner.md word for word (tested).
//   lines, sounds, glitches   `at` is seconds into the tape
//   shots                     where the camera looks, as [x, y, width] on a 960 x 720 room, eased from one to the next
//   chair                     when somebody pulled it out
//   empty                     when there is no one at the head of the table
export const FOOTAGE = {
  v01: {
    id: 'v01', number: 'V-01', label: 'DEC 25 \u2014 MULBERRY ST.', title: "Evelyn's Christmas Dinner", room: 'dining', speaker: 'evelyn', name: 'EVELYN',
    osd: 'DEC 25 1998  06:47 PM', // it never changes
    seconds: 74,
    volume: 0.5,
    lines: [
      { at: 3, text: 'There we are. Is the little red light on? Good.' },
      { at: 10.5, text: "Merry Christmas, everybody. Sit anywhere, I've set for four." },
      { at: 24, text: "Don't let it go cold on my account." },
      { at: 31, text: "Well, isn't this nice. Nobody's said a word, and I'm not a bit offended." },
      { at: 41.5, text: 'You can put that down and sit with us, dear. It films by itself.' },
      { at: 57, text: "It isn't cold in here. I don't know why people keep saying so." },
      { at: 66.5, text: "That'll be the door. No? Well, I'll leave the light on." },
    ],
    sounds: [
      { at: 7.4, name: 'cutlery', volume: 0.3 },
      { at: 8.3, name: 'cutlery', volume: 0.18, rate: 1.12 },
      { at: 18.6, name: 'cutlery', volume: 0.14, rate: 0.9 },
      { at: 28.2, name: 'glass_touch', volume: 0.26 },
      { at: 38.6, name: 'tape_tear', volume: 0.42 },
      { at: 48.8, name: 'chair_scrape', volume: 0.2 },
      { at: 53, name: 'cutlery', volume: 0.22, rate: 0.86 },
      { at: 62.5, name: 'tape_tear', volume: 0.5 },
      { at: 72.2, name: 'glass_touch', volume: 0.12, rate: 0.8 },
    ],
    glitches: [{ at: 0, for: 1.3, strength: 1 }, { at: 21.4, for: 0.4, strength: 0.4 }, { at: 38.6, for: 1.5, strength: 1 }, { at: 62.5, for: 1.6, strength: 1 }, { at: 73.2, for: 0.8, strength: 1 }],
    shots: [
      { at: 0, view: [70, 90, 420] }, // the window, and the frost on the wrong side of it
      { at: 9, view: [110, 110, 760] },
      { at: 20, view: [270, 150, 420] }, // her
      { at: 30, view: [250, 330, 470] }, // four plates, and nobody has touched one
      { at: 40, view: [120, 140, 740] },
      { at: 52, view: [320, 160, 340] },
      { at: 61, view: [90, 110, 780] },
      { at: 74, view: [40, 60, 860] },
    ],
    chair: 39.4,
    empty: [63.3, 64.1],
  },
};

export const footageById = (id) => FOOTAGE[id];
