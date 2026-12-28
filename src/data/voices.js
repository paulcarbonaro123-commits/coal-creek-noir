// Who sounds like what. Data bridge, plain data: src/audio/voiceSystem.js turns a preset into a browser voice,
// and one day somebody with a microphone turns it into a recording.
//   pitch, rate   for speechSynthesis (1 is the voice as it ships)
//   slot          which of the installed voices of that gender, so two men in one scene are two men
//   prefer        voices to take first if this machine has them
export const VOICE_PRESETS = {
  howard_suave_baritone: { gender: 'male', pitch: 0.72, rate: 0.94, slot: 0, prefer: ['Christopher', 'Guy', 'David', 'Daniel'] },
  alexandra_sharp_female: { gender: 'female', pitch: 0.98, rate: 1.06, slot: 0, prefer: ['Aria', 'Jenny', 'Zira', 'Samantha'] },
  maya_young_female: { gender: 'female', pitch: 1.55, rate: 1.05, slot: 1, prefer: ['Ana', 'Libby', 'Hazel', 'Karen', 'Zira'] },
  jess_raspy_female: { gender: 'female', pitch: 0.78, rate: 1.12, slot: 2, prefer: ['Michelle', 'Susan', 'Victoria', 'Hazel'] },
  miles_nerdy_tenor: { gender: 'male', pitch: 1.32, rate: 1.16, slot: 1, prefer: ['Eric', 'Mark', 'Alex'] },
  harlan_velvet_male: { gender: 'male', pitch: 0.88, rate: 0.86, slot: 2, prefer: ['Ryan', 'George', 'UK English Male', 'Daniel'] },
  luther_gravel_male: { gender: 'male', pitch: 0.56, rate: 0.88, slot: 1, prefer: ['Roger', 'Mark'] },
  mercer_easy_male: { gender: 'male', pitch: 1.06, rate: 1.04, slot: 3, prefer: ['Steffan', 'Mark'] },
  halvorsen_drowsy_male: { gender: 'male', pitch: 0.92, rate: 0.76, slot: 1, prefer: ['Mark'] },
  maeve_warm_female: { gender: 'female', pitch: 0.86, rate: 0.95, slot: 3, prefer: ['Moira', 'Emily', 'Sonia', 'Hazel'] },
  sal_gravel_male: { gender: 'male', pitch: 0.42, rate: 0.9, slot: 0, prefer: ['Roger', 'David'] },
  vance_civic_male: { gender: 'male', pitch: 0.84, rate: 0.92, slot: 3, prefer: ['Thomas', 'George', 'David'] },
  crane_cut_female: { gender: 'female', pitch: 0.9, rate: 1.0, slot: 1, prefer: ['Sonia', 'Zira'] },
  collector_paper_male: { gender: 'male', pitch: 0.5, rate: 0.72, slot: 2, prefer: ['Mark', 'Daniel'] },
  hale_dry_male: { gender: 'male', pitch: 1.0, rate: 0.84, slot: 2, prefer: ['George', 'Mark'] },
  gable_soft_male: { gender: 'male', pitch: 1.14, rate: 0.88, slot: 0, prefer: ['Thomas', 'David'] },
  pike_flat_male: { gender: 'male', pitch: 0.66, rate: 1.0, slot: 1, prefer: ['Mark'] },
  devin_bright_male: { gender: 'male', pitch: 1.18, rate: 1.06, slot: 3, prefer: ['Andrew', 'Eric', 'Steffan', 'Mark'] },
  hutch_cracked_male: { gender: 'male', pitch: 1.04, rate: 1.22, slot: 1, prefer: ['Eric', 'Brian', 'Mark'] },
  walt_steam_male: { gender: 'male', pitch: 0.6, rate: 0.9, slot: 2, prefer: ['Roger', 'George', 'David'] },
  evelyn_cheer_female: { gender: 'female', pitch: 1.24, rate: 0.78, slot: 1, prefer: ['Hazel', 'Libby', 'Susan', 'Zira'] },
  local_old_male: { gender: 'male', pitch: 0.7, rate: 0.96, slot: 1, prefer: [] },
  local_dry_male: { gender: 'male', pitch: 1.2, rate: 1.02, slot: 0, prefer: [] },
  guard_blunt_male: { gender: 'male', pitch: 0.8, rate: 1.14, slot: 2, prefer: [] },
};

/** Speaker key, as the scripts and tapes spell it, to preset. */
export const CAST_VOICES = {
  howard: 'howard_suave_baritone', alexandra: 'alexandra_sharp_female', maya: 'maya_young_female',
  jess: 'jess_raspy_female', miles: 'miles_nerdy_tenor', harlan: 'harlan_velvet_male', cross: 'harlan_velvet_male',
  luther: 'luther_gravel_male', maeve: 'maeve_warm_female', mercer: 'mercer_easy_male', halvorsen: 'halvorsen_drowsy_male',
  sal: 'sal_gravel_male', vance: 'vance_civic_male', crane: 'crane_cut_female', collector: 'collector_paper_male',
  hale: 'hale_dry_male', gable: 'gable_soft_male', pike: 'pike_flat_male',
  devin: 'devin_bright_male', hutch: 'hutch_cracked_male', kowalczyk: 'walt_steam_male', evelyn: 'evelyn_cheer_female',
  walt: 'local_old_male', denny: 'local_dry_male', earl: 'local_old_male', gus: 'local_dry_male', dale: 'local_old_male', ronnie: 'local_dry_male',
  lookout: 'guard_blunt_male', transit: 'guard_blunt_male', yardguard: 'guard_blunt_male',
};
