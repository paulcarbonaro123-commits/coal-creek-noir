// The campaign on paper: what each chapter and level is called, when it is, and what the sky is doing.
// Data bridge: safe to edit from a story drop. Geometry, guards and gear for the built levels are in data/levels.js.
//   weather   an id from data/weather.js
//   lead      the notepad page it opens on: a key of LEADS in notepad.js
//   next      the level after it, or null at the end of the chapter

/** The night Howard walks onto Coal Street. A Tuesday. Day 18 is the first day of spring. Calendar: vault/00_Index/Marrow Creek 2026.md */
export const CASE_BEGINS = '2026-03-03';
/** Eighteen days, late winter to the thaw. `days` counts from that night. */
export const CHAPTERS = [
  { id: 'ch1', number: 1, title: 'Coal Street', season: 'The last hard freeze', days: [1, 6], weather: 'ch1_hard_freeze', built: true },
  { id: 'ch2', number: 2, title: 'Bad Odds & Burn Barrels', season: 'The second week of March', days: [7, 12], weather: 'ch2_dirty_slush_thaw', built: false },
  { id: 'ch3', number: 3, title: 'The Valley Line', season: 'Mid-March', days: [13, 17], weather: 'ch3_ridge_blizzard', built: false },
  { id: 'epilogue', number: 4, title: 'First Morning of Spring', season: 'The first morning of spring', days: [18, 18], weather: 'epilogue_spring_thaw', built: false },
];

/** The levels that can be played, in order. */
export const EPISODES = [
  {
    id: 'street', chapter: 'ch1', number: 1, name: 'Coal Street', card: 'Coal Street', sub: 'Marrow Creek, Pennsylvania. Tuesday, March 3, 2026. 8:52 PM.',
    boss: false, lead: 'find_hatch', weather: 'ch1_hard_freeze', next: 'depot',
  },
  {
    id: 'depot', chapter: 'ch1', number: 2, name: 'Bus Depot & Railyard', card: 'Coal Creek Bus Depot', sub: 'Edge of downtown. Wednesday, 12:15 AM.',
    boss: false, lead: 'depot_jess', weather: 'sleet_needle', next: 'towyard',
  },
  {
    id: 'towyard', chapter: 'ch1', number: 3, name: 'Renewal Tow-Yard', card: "The Mayor's Renewal Tow-Yard", sub: 'End of the dirt road. Wednesday, 2:50 AM.',
    boss: true, lead: 'yard_miles', weather: 'ch3_ridge_blizzard', next: null,
  },
];

export const chapterById = (id) => CHAPTERS.find((c) => c.id === id);
