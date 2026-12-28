// ENGINE DATA SYNC BLOCK, Batch 2 (Chapter 2, Levels 4 to 6). Paste into claude.ai/code when Chapter 2 is built. New entries only.
// Targets: src/data/. Checked against the v0.6 rules: two sentences and 125 characters a line, six tapes a level, unique ids.
// The levels aren't built, so nothing here should be switched on until they are. The Chapter 1 data doesn't change.
//
// Engine lane, when you get to it:
//  1. A lineId's prefix is its scene. Upper-case it for the export in dialogue.js, and add it to SCENES or ASIDES in dialogueRegistry.js.
//  2. CH2_PHONE_CALL, PHONE_NAPKIN and MAYA_VOICEMAIL are phone scenes. Only PHONE_CALL is tagged 'phone' today.
//  3. Tapes 19 to 36 are in vault/03_Cassettes_and_Episodes/Chapter_2_Tapes.md, in the Chapter 1 layout. scripts/lore.mjs reads
//     only Chapter 1 and its three levels, and the tests expect exactly 18 tapes.
//  4. Level 5 opens on black_ice_thaw and turns to ch2_dirty_slush_thaw at sunrise. Level 6 ends on the first flakes of ch3_ridge_blizzard.
//  5. G, 4 and T are free in the v0.6 control table. No main objective and no tape needs any of the three moves.

export const episodes = [
  {"id":"anthracite","chapter":"ch2","number":4,"name":"The Anthracite Room","card":"The Anthracite Room","sub":"Courthouse square. Monday, 4:45 PM.","boss":false,"lead":"ch2_paid","weather":"ch2_dirty_slush_thaw","next":"slagmill"},
  {"id":"slagmill","chapter":"ch2","number":5,"name":"Ridge Road Slag Mill","card":"Ridge Road Slag Mill","sub":"Top of the dirt road. Thursday, 6:55 AM.","boss":false,"lead":"ch2_ridge","weather":"black_ice_thaw","next":"sanatorium"},
  {"id":"sanatorium","chapter":"ch2","number":6,"name":"St. Barbara Sanatorium","card":"St. Barbara County Sanatorium","sub":"The ridge. Saturday, 8:05 PM.","boss":true,"lead":"ch2_barbara","weather":"ch2_dirty_slush_thaw","next":null},
];

export const leads = {
  ch2_paid: {"title":"Paid in full","body":"Somebody settled O'Connell's tab. Nobody does that for a friend, and she says she hasn't got one that rich.","target":null},
  ch2_ridge: {"title":"Winter maintenance","body":"The county pays to cinder a road that nobody lives on. The mill's at the bottom of it.","target":null},
  ch2_barbara: {"title":"The view","body":"One building at the top of the ridge road. They shut it in '83, and it's had visitors since November.","target":null},
};

export const voicePresets = {
  bookie_quick_male: {"gender":"male","pitch":1.1,"rate":1.2,"slot":3,"prefer":["Eric","Mark"]},
  assessor_level_male: {"gender":"male","pitch":0.94,"rate":0.9,"slot":2,"prefer":["George","Daniel"]},
};
export const castVoices = {"bell":"bookie_quick_male","tolliver":"assessor_level_male","declan":"local_old_male"};
export const voices = {
  bell: {"name":"AUGIE BELL","color":"#c9a86a","pitch":134,"gesture":"shrug"},
  tolliver: {"name":"THE ASSESSOR","color":"#a8a49a","pitch":100,"gesture":"small"},
  declan: {"name":"DECLAN","color":"#b7a98a","pitch":86,"gesture":"small"},
};

export const dialogueRegistry = [
  {"lineId":"jess_paid.01.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"Somebody paid my tab, Roarke. Sixty-two hundred, all of it, Friday night."},
  {"lineId":"jess_paid.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Congratulations."},
  {"lineId":"jess_paid.03.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"Nobody's ever paid my tab. I'd sooner they broke a window."},
  {"lineId":"jess_paid.04.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Who holds the receipt?"},
  {"lineId":"jess_paid.05.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"Augie Bell, at the Anthracite Room. He wouldn't look at me, and I'm lovely."},
  {"lineId":"jess_paid.06.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"What does sixty-two hundred buy?"},
  {"lineId":"jess_paid.07.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"Me. I'd like to know who's been shopping."},
  {"lineId":"vance_ribbon.01.vance","speaker":"vance","gender":"male","voicePreset":"vance_civic_male","text":"Detective Roarke. We're so grateful, the whole town is."},
  {"lineId":"vance_ribbon.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"We've met, Mr. Mayor. I never forget a voice."},
  {"lineId":"vance_ribbon.03.vance","speaker":"vance","gender":"male","voicePreset":"vance_civic_male","text":"I give so many speeches."},
  {"lineId":"vance_ribbon.04.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"These were shorter."},
  {"lineId":"vance_ribbon.05.vance","speaker":"vance","gender":"male","voicePreset":"vance_civic_male","text":"Mind the step. We've budgeted for salt."},
  {"lineId":"ch2_phone_call.01.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Roarke. If it's about the recital, I have a witness."},
  {"lineId":"ch2_phone_call.02.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"So do I. There was a wet coat in the lobby and nobody in it."},
  {"lineId":"ch2_phone_call.03.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"They'd shut the doors. It sounded very good through a door."},
  {"lineId":"ch2_phone_call.04.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"She played the whole second half to the exit sign, Howard. She knew."},
  {"lineId":"ch2_phone_call.05.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Did she hit the high one?"},
  {"lineId":"ch2_phone_call.06.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"She hit it like it owed her money. What are you standing in?"},
  {"lineId":"ch2_phone_call.07.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Slush, mostly. Some of it's the Mayor."},
  {"lineId":"ch2_phone_call.08.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"Stay upwind. Somebody here has a list."},
  {"lineId":"ch2_phone_call.09.maya","speaker":"maya","gender":"female","voicePreset":"maya_young_female","text":"Capital of Vermont. It's an easy one."},
  {"lineId":"ch2_phone_call.10.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Burlington. I'd stake my badge."},
  {"lineId":"ch2_phone_call.11.maya","speaker":"maya","gender":"female","voicePreset":"maya_young_female","text":"Montpelier. You always lose the easy ones."},
  {"lineId":"ch2_phone_call.12.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"I'll study. What do I owe you?"},
  {"lineId":"ch2_phone_call.13.maya","speaker":"maya","gender":"female","voicePreset":"maya_young_female","text":"Two real ones. Okay, okay."},
  {"lineId":"bell_counter.01.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Four dollars on Civic Pride. Race four, post four."},
  {"lineId":"bell_counter.02.bell","speaker":"bell","gender":"male","voicePreset":"bookie_quick_male","text":"That horse has never finished, pal."},
  {"lineId":"bell_counter.03.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Never been scratched, either."},
  {"lineId":"bell_counter.04.bell","speaker":"bell","gender":"male","voicePreset":"bookie_quick_male","text":"Seventeen to one. Take your slip, and don't read it in here."},
  {"lineId":"jess_matchbook.01.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"This was in Augie's drawer. It's your handwriting, and I'm down at nine to one."},
  {"lineId":"jess_matchbook.02.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"That's the price on you getting home. I make one every case."},
  {"lineId":"jess_matchbook.03.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Nine to one, for or against?"},
  {"lineId":"jess_matchbook.04.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"You were twelve. Then you called your kid in front of me."},
  {"lineId":"jess_matchbook.05.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Somebody told City Hall we were coming to the tow-yard, Jess."},
  {"lineId":"jess_matchbook.06.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"I know. I've been eating supper with him."},
  {"lineId":"jess_matchbook.07.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Does he know?"},
  {"lineId":"jess_matchbook.08.jess","speaker":"jess","gender":"female","voicePreset":"jess_raspy_female","text":"He thinks he's reporting a cave-in. Let him finish his soup."},
  {"lineId":"bell_cleared.01.bell","speaker":"bell","gender":"male","voicePreset":"bookie_quick_male","text":"Two hundred a week, to keep her losing. I took it, all right?"},
  {"lineId":"bell_cleared.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"You sold somebody a policewoman, Augie."},
  {"lineId":"bell_cleared.03.bell","speaker":"bell","gender":"male","voicePreset":"bookie_quick_male","text":"I sold him a tab. The vans at two, I gave her that for free."},
  {"lineId":"miles_tubes.01.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"It's pneumatic, sir. The whole square used to breathe through these."},
  {"lineId":"miles_tubes.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"And now?"},
  {"lineId":"miles_tubes.03.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"One's still breathing. I apologized to it, and it sent me a receipt."},
  {"lineId":"harlan_bridge.01.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"Engine trouble, old man. She feels the damp."},
  {"lineId":"harlan_bridge.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"It's running, Harlan."},
  {"lineId":"harlan_bridge.03.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"Is it? You always had the better ear, shame about the knee."},
  {"lineId":"harlan_bridge.04.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"There's mud on your sill."},
  {"lineId":"harlan_bridge.05.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"So there is. How observant, and only three days late."},
  {"lineId":"harlan_bridge.06.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"What's up that road?"},
  {"lineId":"harlan_bridge.07.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"Nothing you'd want to hurry toward. So naturally you will."},
  {"lineId":"halvorsen_ask.01.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"These are your tires, Ricky. Eleven nights of them."},
  {"lineId":"halvorsen_ask.02.halvorsen","speaker":"halvorsen","gender":"male","voicePreset":"halvorsen_drowsy_male","text":"I park here so they'll see a light bar. Being parked is the one thing I'm good at."},
  {"lineId":"halvorsen_ask.03.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"What did you write down?"},
  {"lineId":"halvorsen_ask.04.halvorsen","speaker":"halvorsen","gender":"male","voicePreset":"halvorsen_drowsy_male","text":"Every van. Time up, time down, and how low it rode."},
  {"lineId":"halvorsen_ask.05.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Would you read that out loud, in a room, if I stood next to you?"},
  {"lineId":"halvorsen_ask.06.halvorsen","speaker":"halvorsen","gender":"male","voicePreset":"halvorsen_drowsy_male","text":"Yes, sir. I've been awake since November."},
  {"lineId":"miles_scale.01.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"The truck scale prints a strip, sir. Nobody told it to stop."},
  {"lineId":"miles_scale.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Can you get to it?"},
  {"lineId":"miles_scale.03.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"It's across the open yard. I'd like it noted that I'm already walking."},
  {"lineId":"phone_napkin.01.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Alexandra, I need you to look at something. Professionally."},
  {"lineId":"phone_napkin.02.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"You've never asked me that in your life. Read it to me."},
  {"lineId":"phone_napkin.03.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"A company that owns a company that's a mailbox."},
  {"lineId":"phone_napkin.04.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"It's a waterfall. The money only runs one way, so who's at the bottom?"},
  {"lineId":"phone_napkin.05.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Mothers, mostly."},
  {"lineId":"phone_napkin.06.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"Then somebody's paying the help out of the grocery money. Find the retainer, Howard."},
  {"lineId":"phone_napkin.07.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"You're very good at this."},
  {"lineId":"phone_napkin.08.alexandra","speaker":"alexandra","gender":"female","voicePreset":"alexandra_sharp_female","text":"I'm good at this for clients. For you I took both earrings off."},
  {"lineId":"maya_voicemail.01.maya","speaker":"maya","gender":"female","voicePreset":"maya_young_female","text":"It's me. Capital of Mongolia, and I can wait till the big hand's on the six."},
  {"lineId":"maya_voicemail.02.maya","speaker":"maya","gender":"female","voicePreset":"maya_young_female","text":"It's Ulaanbaatar. I put you down as absent."},
  {"lineId":"gable_ribbon.01.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"A typewriter, a ledger and cotton gloves. I've been looking for you all winter."},
  {"lineId":"gable_ribbon.02.gable","speaker":"gable","gender":"male","voicePreset":"gable_soft_male","text":"Not for me, Detective. He borrows my machine, and he squares it to the wall after."},
  {"lineId":"gable_ribbon.03.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Then you've seen him."},
  {"lineId":"gable_ribbon.04.gable","speaker":"gable","gender":"male","voicePreset":"gable_soft_male","text":"I took my glasses off. It's the only brave thing I ever did backwards."},
  {"lineId":"gable_ribbon.05.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"What have you got, Emmett?"},
  {"lineId":"gable_ribbon.06.gable","speaker":"gable","gender":"male","voicePreset":"gable_soft_male","text":"The ribbon. It only runs through once, so everything he typed is still on it."},
  {"lineId":"miles_card.01.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"There's a card in here with my name on it. Age eleven."},
  {"lineId":"miles_card.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"You don't have to read it."},
  {"lineId":"miles_card.03.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"Sixty out of sixty. Then it says, 'Grandmother objects.'"},
  {"lineId":"miles_card.04.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Good for her."},
  {"lineId":"miles_card.05.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"They'd picked a date, sir. She told me the letter got lost."},
  {"lineId":"miles_card.06.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"You want some air?"},
  {"lineId":"miles_card.07.miles","speaker":"miles","gender":"male","voicePreset":"miles_nerdy_tenor","text":"No, sir. I'd like to finish the drawer."},
  {"lineId":"harlan_check.01.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"You picked a lock. I'm touched, I thought you only kicked."},
  {"lineId":"harlan_check.02.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"You locked one. That's new."},
  {"lineId":"harlan_check.03.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"There's a page in there with your name on it. I'd skip it."},
  {"lineId":"harlan_check.04.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Is that help, Harlan?"},
  {"lineId":"harlan_check.05.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"God, no. It's professional contempt."},
  {"lineId":"harlan_check.06.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Who signs your checks?"},
  {"lineId":"harlan_check.07.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"Elias signs them. Turn it over, and see whose account it comes out of."},
  {"lineId":"harlan_check.08.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"First Anthracite, escrow. That's the families' money."},
  {"lineId":"harlan_check.09.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"I don't care to be tipped by widows. Keep it, I never cashed it."},
  {"lineId":"harlan_check.10.howard","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"And your other client?"},
  {"lineId":"harlan_check.11.harlan","speaker":"harlan","gender":"male","voicePreset":"harlan_velvet_male","text":"Forty dollars. You'll excuse me, I'm late."},
  {"lineId":"declan_asides.01","speaker":"declan","gender":"male","voicePreset":"local_old_male","text":"I heard Number Nine breathing in June. I rang the Mayor's office, that's what you do."},
  {"lineId":"declan_asides.02","speaker":"declan","gender":"male","voicePreset":"local_old_male","text":"Nice fella on that phone. Always asks what my girls are up to."},
  {"lineId":"declan_asides.03","speaker":"declan","gender":"male","voicePreset":"local_old_male","text":"Jess tells me her day. I pass along the parts about the ground."},
  {"lineId":"tolliver_barks.01","speaker":"tolliver","gender":"male","voicePreset":"assessor_level_male","text":"Detective, one. Fair condition, some settling."},
  {"lineId":"tolliver_barks.02","speaker":"tolliver","gender":"male","voicePreset":"assessor_level_male","text":"I'll need access to all floors."},
  {"lineId":"tolliver_barks.03","speaker":"tolliver","gender":"male","voicePreset":"assessor_level_male","text":"That's a write-down."},
  {"lineId":"tolliver_barks.04","speaker":"tolliver","gender":"male","voicePreset":"assessor_level_male","text":"I put a dollar on this town, and nobody bid two."},
  {"lineId":"howard.whistle_anthracite","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Nine o'clock whistle, and it's ten past five. Somebody's moved bedtime."},
  {"lineId":"howard.whistle_slagmill","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"That whistle at this hour isn't a curfew. It's a shift."},
  {"lineId":"howard.whistle_sanatorium","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"On time tonight. From up here you can hear which way it's pointed."},
  {"lineId":"howard.anthracite_horse","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Never finished and never been scratched. I've worked with that horse."},
  {"lineId":"howard.slagmill_nails","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Three brass nails, and the mud's only just let go of them. Somebody measured this before the freeze."},
  {"lineId":"howard.sanatorium_beds","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Sixty beds, all facing the view. The view is the mine."},
  {"lineId":"howard.sanatorium_absent","speaker":"howard","gender":"male","voicePreset":"howard_suave_baritone","text":"Absent. She'll have used the pen."},
];

export const cassettes = [
  {"number":19,"id":"tape_tote","ledger":33,"title":"Civic Pride","ribbon":"crimson","level":"anthracite","hint":"Inside the tote board, behind the horse that never runs.","lines":[{"who":"PIKE","text":"I've lost eleven thousand dollars on one horse, Elias."},{"who":"VANCE","text":"And the town has never been so grateful."}]},
  {"number":20,"id":"tape_stool","ledger":34,"title":"Paid in Full","ribbon":"crimson","level":"anthracite","hint":"Under the counter at the Anthracite Room, held up with old gum.","lines":[{"who":"BELL","text":"She's into me for sixty-two hundred. She'll never cover it."},{"who":"CRANE","text":"She won't have to. Who does she eat supper with?"}]},
  {"number":21,"id":"tape_ribbonbox","ledger":36,"title":"Good Neighbor","ribbon":"amber","level":"anthracite","hint":"On the courthouse steps, in the box the ribbon came in.","lines":[{"who":"VANCE","text":"O'Connell rang again about Number Nine. Lovely man, he worries."},{"who":"PIKE","text":"What did he say?"},{"who":"VANCE","text":"What his daughter had for supper, and who with."}]},
  {"number":22,"id":"tape_canister","ledger":37,"title":"Still Clearing","ribbon":"verdigris","level":"anthracite","hint":"In a brass canister, stuck where the tube dips and the meltwater sits.","lines":[{"who":"HALE","text":"The bank failed two years ago. The checks still clear."},{"who":"VANCE","text":"Out of what?"},{"who":"HALE","text":"Escrow. The families pay in, and the families don't ask."}]},
  {"number":23,"id":"tape_eave","ledger":39,"title":"Retainer","ribbon":"crimson","level":"anthracite","hint":"On the parlor roof, under the eave that drips the loudest.","lines":[{"who":"CROSS","text":"Your check is good, Mr. Mayor. Your bank isn't."},{"who":"VANCE","text":"Does it matter?"},{"who":"CROSS","text":"Only to whoever it is I'm working for."}]},
  {"number":24,"id":"tape_hoist","ledger":40,"title":"Comparable Sales","ribbon":"verdigris","level":"anthracite","hint":"In the records hoist, stopped between floors.","lines":[{"who":"TOLLIVER","text":"I can't assess a building at one dollar twice."},{"who":"VANCE","text":"Why ever not?"},{"who":"TOLLIVER","text":"Because the second time, somebody looks at the first."}]},
  {"number":25,"id":"tape_hopper","ledger":42,"title":"Winter Maintenance","ribbon":"amber","level":"slagmill","hint":"On the hopper ladder, where the grit gets in your gloves.","lines":[{"who":"VANCE","text":"The mill grinds cinders for the roads. The county pays us for it."},{"who":"PIKE","text":"And the ridge road?"},{"who":"VANCE","text":"Best-kept road we have. Nobody lives on it."}]},
  {"number":26,"id":"tape_barrel","ledger":43,"title":"Twelve an Hour","ribbon":"crimson","level":"slagmill","hint":"By a burn barrel, in the pocket of a coat left to dry.","lines":[{"who":"PIKE","text":"The lookouts want thirteen an hour."},{"who":"VANCE","text":"What do they think they're looking out for?"},{"who":"PIKE","text":"They've stopped asking. That's why it's twelve."}]},
  {"number":27,"id":"tape_culvert","ledger":45,"title":"The One Eye","ribbon":"amber","level":"slagmill","hint":"Under the culvert, where the thaw let go of it.","lines":[{"who":"PIKE","text":"That school cop's parked at the mill again."},{"who":"VANCE","text":"Asleep?"},{"who":"PIKE","text":"With his eyes open, sir."}]},
  {"number":28,"id":"tape_survey","ledger":46,"title":"Corrected Copy","ribbon":"verdigris","level":"slagmill","hint":"In the mill office, behind a framed survey with eight shafts on it.","lines":[{"who":"TOLLIVER","text":"The survey says eight shafts. The young man with the tape measure counted nine."},{"who":"VANCE","text":"What young man?"},{"who":"TOLLIVER","text":"It's been corrected."}]},
  {"number":29,"id":"tape_scale","ledger":48,"title":"Net Weight","ribbon":"crimson","level":"slagmill","hint":"On the truck scale, under a tarp with nothing else to hide.","lines":[{"who":"PIKE","text":"The scale says the van comes down lighter than it goes up."},{"who":"VANCE","text":"Then turn off the scale."}]},
  {"number":30,"id":"tape_washroom","ledger":49,"title":"Thorough","ribbon":"verdigris","level":"slagmill","hint":"In the mill washroom, beside a cigarillo that's still warm.","lines":[{"who":"COLLECTOR","text":"Mr. Cross is thorough. Continue to pay him."},{"who":"VANCE","text":"He's working against us."},{"who":"COLLECTOR","text":"He is working, Mr. Mayor. It is refreshing."}]},
  {"number":31,"id":"tape_porch","ledger":51,"title":"The View","ribbon":"amber","level":"sanatorium","hint":"On the porch ward, under the last iron bed.","lines":[{"who":"CRANE","text":"Sixty beds, and a view of the whole valley."},{"who":"VANCE","text":"My grandfather's customers died looking at that view."},{"who":"CRANE","text":"Then you'll know that it's quiet."}]},
  {"number":32,"id":"tape_drawer","ledger":52,"title":"Objection","ribbon":"verdigris","level":"sanatorium","hint":"In the card drawer, filed under N.","lines":[{"who":"COLLECTOR","text":"An early candidate, eleven years old. Perfect on the tones."},{"who":"VANCE","text":"What happened to him?"},{"who":"COLLECTOR","text":"A grandmother."}]},
  {"number":33,"id":"tape_dispensary","ledger":54,"title":"House Call","ribbon":"amber","level":"sanatorium","hint":"In the old dispensary, in a bottle with no name on it.","lines":[{"who":"GABLE","text":"I'd like to go home, Elias."},{"who":"VANCE","text":"You've got your lamp and your labels, Emmett. What else was there?"}]},
  {"number":34,"id":"tape_liftroof","ledger":55,"title":"All Four Floors","ribbon":"crimson","level":"sanatorium","hint":"On top of the service lift, where an assessor would check the cable.","lines":[{"who":"TOLLIVER","text":"I've walked all four floors. It's worth a dollar."},{"who":"VANCE","text":"You haven't asked what it's for."},{"who":"TOLLIVER","text":"That would affect the price."}]},
  {"number":35,"id":"tape_lightbox","ledger":57,"title":"Second Client","ribbon":"crimson","level":"sanatorium","hint":"Behind the X-ray light boxes, in a cream envelope.","lines":[{"who":"CROSS","text":"Then who exactly am I working for?"},{"who":"COLLECTOR","text":"Whoever reads the book, Mr. Cross. I should like it to be soon."}]},
  {"number":36,"id":"tape_raingauge","ledger":58,"title":"Road Closed","ribbon":"verdigris","level":"sanatorium","hint":"On the roof, beside a rain gauge with ice in it.","lines":[{"who":"VANCE","text":"How long does the last tag stay on the hook?"},{"who":"COLLECTOR","text":"Until the weather closes the ridge road."},{"who":"VANCE","text":"And then?"}]},
];

export const suspects = {
  jess: {"name":"Jess O'Connell","who":"Task force. My partner"},
  halvorsen: {"name":"Ricky Halvorsen","who":"School resource officer, a long way from school"},
  gable: {"name":"Dr. Emmett Gable","who":"Pharmacist. Missing since the first night"},
};
export const clues = {
  jess_marker: {"suspect":"jess","to":"active","text":"Sixty-two hundred, paid in full on Friday. The notary's stamp is on it, and the e sits low."},
  jess_matchbook: {"suspect":"jess","to":"active","text":"Her matchbook, in the bookie's drawer. Odds on all of us, and I'm nine to one."},
  jess_talk: {"suspect":"jess","to":"cleared","text":"She didn't sell anybody. Somebody bought her tab so there'd be something to hold."},
  jess_calllog: {"suspect":"jess","to":"lead","text":"City Hall logs a call every evening at six. Declan, worried about the ground under Number Nine."},
  halvorsen_ruts: {"suspect":"halvorsen","to":"active","text":"Cruiser tires in the mill yard, eleven nights deep. The thaw kept every one."},
  halvorsen_wave: {"suspect":"halvorsen","to":"active","text":"The lookout waved at him. Nobody out here waves at a cop."},
  halvorsen_talk: {"suspect":"halvorsen","to":"cleared","text":"He parks there so they'll see a light bar. Bravest nap in the county."},
  halvorsen_log: {"suspect":"halvorsen","to":"lead","text":"Every van since November. Up the ridge road, only ever in bad weather. There's one building up there."},
  gable_machine: {"suspect":"gable","to":"active","text":"A Selectric, a ledger and cotton gloves behind a locked door. The e sits low."},
  gable_bottles: {"suspect":"gable","to":"active","text":"A shelf of bottles with no names on them. This man has never got a name wrong."},
  gable_talk: {"suspect":"gable","to":"cleared","text":"He isn't the Collector. He's who the Collector borrows a typewriter from."},
  gable_ribbon: {"suspect":"gable","to":"lead","text":"A mile of ribbon, in order. The last thing typed on it is a weather report for the ridge."},
  harlan_check: {"suspect":"harlan","to":"lead","text":"His retainer, never cashed. Drawn on First Anthracite escrow, a bank that's been dead two years."},
};

export const moves = {
  canister: {"level":"anthracite","key":"G","name":"Brass Canister Lob","does":"Throw it and somebody goes to look. One at a time, and he can pick it up again."},
  tipple: {"level":"slagmill","key":"4","name":"Tipple Bar","does":"Four feet of mill iron. Pries what is rusted shut, and swings slowly."},
  orderly: {"level":"sanatorium","key":"T","name":"Night Orderly's Hold","does":"From behind, crouched, both arms. He sits down and stays down."},
};

// None yet. One slot is open in each level: the bar television (4), a window camcorder (5), the day-room projector (6).
export const vhsTapes = {};
