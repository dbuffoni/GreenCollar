class_name Catalog
## Unique codes for characters and animations: Z04.A32 = Junior Developer, jump. Single source: CATALOG.md is generated from here (tools/catalog.gd).
## A01-A29 and A40 upwards are shared: same number, same movement for everyone. A31 gait, A32 action and A33 second action belong to one character only.
## Numbers are never recycled: a new animation takes the first free one, a removed one leaves a gap.

const PEOPLE := {
	"z01_ceo": ["CEO", "Imposing man, grey hair combed back, torn black pinstripe suit, burgundy tie. The boss of floors 5 and 10: a quarter taller than the others, slow to bring down, points at a player and hurls the whole horde at them. Below half health he flies into a rage and speeds up."],
	"z02_director": ["Director", "Woman in a blue suit, light blue shirt, dark bob. Fragile but dangerous: raises her arms, screams and makes everyone nearby run."],
	"z03_manager": ["Manager", "Very fat, bald man, stained white shirt, dark tie. Slow: vomits a pool of acid in front of him and explodes when he dies."],
	"z04_junior": ["Junior Developer", "Thin young man, curly black hair, burgundy hoodie, jeans and trainers. Runs, is fragile, jumps over desks and low barricades."],
	"z05_developer": ["Developer", "Small woman, black bob, grey-green cardigan, ripped jeans. Looks for traps, crouches and disarms them."],
	"z06_accountant": ["Accountant", "Elderly woman, grey hair tied up, plum cardigan, black trousers. Grabs a player and holds on until somebody shoots her."],
	"z07_clerk": ["Clerk", "Elderly man, grey hair, brown jumper over a shirt, grey trousers. The common zombie, present on every floor, in several clothing colours. No special action."],
	"z08_janitor": ["Janitor", "Huge, muscular man, short hair, olive green uniform. Very tough: lifts chairs, plants, partitions and cabinets and throws them; smashes furniture quickly."],
	"z09_cleaner": ["Cleaner", "Sturdy woman, red hair tied up, light blue overall and blue trousers. Spills water: wet floor is slippery, but it carries electricity."],
	"z10_guard": ["Security Guard", "Athletic man, short dark hair, midnight blue uniform, pistol in the right hand. Shoots at random, without aiming, and hits other zombies too. After eight shots he throws the weapon away."],
}
## clip -> [number, name, description]
const COMMON := {
	"idle": [1, "Idle", "Standing still, hunched, swaying on the spot and breathing. The pose for when it cannot move forward."],
	"walk": [2, "Walk", "Basic shuffling step, torso bent forward and arms in front of the chest."],
	"sprint": [3, "Run", "Full run, torso forward."],
	"attack": [4, "Basic hit", "Stretches out both arms and hits whoever is in front. The damage lands halfway through."],
	"stun": [5, "Stunned", "Feels the hit: bends over, staggers on the spot and shakes its head."],
	"death": [6, "Death: slow collapse", "Staggers, gives way and slumps to the ground."],
	"walk_limp": [7, "Limping walk", "Limps heavily, dragging the right leg, arms dangling."],
	"walk_arms": [8, "Arms-out walk", "Staggers forward with arms outstretched, ready to grab."],
	"walk_lurch": [9, "Swerving walk", "Unsteady, torso swinging right and left."],
	"run_hunched": [10, "Hunched run", "Runs bent far forward, arms stretched out behind."],
	"crawl": [11, "Crawl", "Drags itself along the ground with its arms. This is the crawler: it can be anyone on duty on that floor."],
	"attack_swipe": [12, "Swipe", "Lashes out with both arms at whoever is in front."],
	"attack_bite": [13, "Bite", "Opens its mouth wide, grabs the shoulders, bites the neck and tears."],
	"bang_fists": [14, "Fists on the door", "Hammers the door or tall furniture with one punch after another."],
	"bang_claw": [15, "Scratches", "Bent over, claws with one hand after the other at the face of a counter, a sofa or toppled furniture."],
	"bang_shoulder": [16, "Shoulder to the door", "Throws its weight against the door, several times."],
	"slam_high": [17, "Fists on tall furniture", "Raises both fists above its head and brings them down together on tall furniture or on the door."],
	"ram": [18, "Shoulder charge", "Backs up for a run and rams with the shoulder; then again."],
	"shove": [19, "Shove", "Plants its hands with straight arms and pushes with the whole body leaning in."],
	"slam_low": [20, "Fists on low furniture", "Bent over, hits the desktop again and again with both fists."],
	"reach_over": [21, "Reach over the obstacle", "One hand planted on the top, the other reaching for whoever is on the other side."],
	"kick": [22, "Kick", "Kicks the furniture with the right leg."],
	"trip": [23, "Trip", "Trips, lurches forward with arms flailing and finds its balance again."],
	"trip_fall": [24, "Trip and fall", "Trips, falls forward on hands and knees and gets up again."],
	"shocked": [25, "Electrocuted", "Stiff, shaking all over: electricity is running through it (electric floor, electric weapon)."],
	"fallen": [26, "Knocked down", "Thrown on its back, then gets up (oil, tripwire)."],
	"death_back": [27, "Death: backwards", "Hit in the chest, falls on its back and stays down."],
	"death_crumple": [28, "Death: legs give way", "The legs give way and it crumples on the spot."],
	"death_spin": [29, "Death: spin", "Hit in the shoulder, spins around and falls on its side."],
	"walk_drag": [40, "Dragging walk", "Very slow: the feet barely leave the ground, head down, arms limp."],
	"walk_bent": [41, "Crumpled walk", "Slow, bent almost double, knees flexed and hands gathered in front of the face."],
	"walk_stiff": [42, "Stiff walk", "Wooden step, torso leaning forward and arms almost still."],
	"walk_slump": [43, "Hunchback walk", "Very bent back, arms dangling in front of the knees."],
	"walk_twitch": [44, "Jerky walk", "Nervous step, with twitching head and shoulders."],
	"walk_stumble": [45, "Stumbling walk", "Quick and unsteady: it seems to fall at every step."],
	"walk_prowl": [46, "Predator step", "Quick, knees bent, arms half raised and ready to grab."],
	"walk_brisk": [47, "Purposeful step", "Fast and determined, leaning forward."],
	"walk_four": [48, "On all fours", "Moves quickly on hands and knees, like an animal."],
	"run_jog": [50, "Clumsy jog", "Heavy, uneven trot, arms hanging dead along its sides."],
	"run_limp": [51, "Limping run", "Runs with a limp, one hand on the belly and the other held wide for balance."],
	"run_stagger": [52, "Swerving run", "Runs off balance, arms spread wide, rising and falling."],
	"run_reach": [53, "Hands-out run", "Gives chase with arms stretched forward and fingers like claws."],
	"run_flail": [54, "Frantic run", "Runs all over the place, waving its arms above its head."],
	"run_fast": [55, "Sprint", "Run at top speed, clenched fists pumping like a sprinter."],
}
## Reactions to hits, and deaths by weapon.
const HITS := {
	"hit_left": [60, "Hit in the left shoulder", "The left shoulder snaps back. Revolver, pistol and automatic weapons, when the shot passes on that side."],
	"hit_right": [61, "Hit in the right shoulder", "The right shoulder snaps back. Revolver, pistol and automatic weapons, when the shot passes on that side."],
	"hit_chest": [62, "Hit in the chest", "Takes it in the torso, folds forward and steps back. Revolver, pistol and automatic weapons."],
	"hit_gut": [63, "Hit in the stomach", "Doubles over and straightens up. Revolver, pistol and automatic weapons."],
	"hit_head": [64, "Hit in the face", "The head snaps back. Revolver, pistol and automatic weapons."],
	"hit_back": [65, "Hit in the back", "Caught from behind, it is pushed forward."],
	"hit_leg": [66, "Hit in the knee", "One leg gives way, then it straightens up. Revolver, pistol and automatic weapons."],
	"hit_blast": [67, "Full blast", "Staggers backwards. Pump shotgun, double-barrel, sniper rifle, crossbow and explosions."],
	"hit_bat_left": [68, "Bat from the left", "The whole body whips to the right. Bat and axe, if it survives."],
	"hit_bat_right": [69, "Bat from the right", "The whole body whips to the left. Bat and axe, if it survives."],
	"lose_arm_left": [70, "Loses the left arm", "The arm comes off and the body spins around."],
	"lose_arm_right": [71, "Loses the right arm", "The arm comes off and the body spins around."],
	"lose_leg_left": [72, "Loses the left leg", "Falls to the ground; from then on it crawls."],
	"lose_leg_right": [73, "Loses the right leg", "Falls to the ground; from then on it crawls."],
	"death_headless": [74, "Headless death", "The headless body stands for a moment, then collapses."],
	"death_blast": [75, "Death by blast", "Thrown backwards. Pump shotgun, double-barrel, sniper rifle, crossbow and explosions."],
	"death_bat": [76, "Death by bat", "Flies off and crashes to the ground."],
	"death_cut": [77, "Death by axe", "Stands motionless, then slumps."],
	"death_headless_b": [78, "Headless death, second", "The headless body takes a few more blind steps, then falls."],
	"death_blast_b": [79, "Death by blast, second", "Loses its footing and ends up on its back, legs in the air."],
	"death_bat_b": [80, "Death by bat, second", "Spins around with arms wide and collapses on its side."],
	"death_bat_c": [81, "Death by bat, third", "Bent forward by the blow, falls on its face."],
}
const OWN_N := {"walk_own": 31, "act": 32, "act2": 33}
## body -> clip -> [name, description]
const OWN := {
	"z01_ceo": {"walk_own": ["Boss walk", "Wide, slow, heavy steps, with rolling shoulders."],
		"act": ["You're fired", "Stops, raises the right arm and points at a player. It takes effect at 40%: for 7 seconds the horde hunts only them."],
		"act2": ["Rage", "Beats his chest and roars at the ceiling. Happens once, at half health: from then on he is faster."]},
	"z02_director": {"walk_own": ["Stiff march", "Jerky, stiff march, arms straight along the sides."],
		"act": ["Call", "Raises both arms above her head and screams. At 40%, everyone within 8 metres of her starts running."]},
	"z03_manager": {"walk_own": ["Swaying gait", "Rocks heavily from side to side, with the arms held away from the body."],
		"act": ["Acid vomit", "Arches back, then bends forward and vomits. The pool of acid appears halfway through."]},
	"z04_junior": {"walk_own": ["Ragged run", "Runs fast and untidily, leaning forward, arms loose."],
		"act": ["Jump over the obstacle", "Takes off, clears the desk and lands on the other side."]},
	"z05_developer": {"walk_own": ["Hunched step", "Walks hunched, neck forward, forearms raised and fingers moving as if on a keyboard."],
		"act": ["Sabotage", "Crouches and frantically tears at the trap's wires with both hands. By the end the trap is out of order."]},
	"z06_accountant": {"act": ["Grab", "Throws her arms forward and clutches whoever is in front. She grabs at 60% of the movement."],
		"act2": ["Hold", "Holds the victim in her arms, in front of the chest, and shakes them. Lasts up to 4 seconds, or until somebody shoots her."]},
	"z07_clerk": {},
	"z08_janitor": {"walk_own": ["Gorilla step", "Heavy, shoulders hunched and arms bent, like a gorilla."],
		"act": ["Furniture throw", "Picks up furniture from the floor, lifts it above his head and hurls it with both hands. It leaves at 62%."]},
	"z09_cleaner": {"walk_own": ["Shuffling step", "Drags her feet, right hand low as if carrying a bucket."],
		"act": ["Bucket splash", "Throws the water forward with a wide sweep of both arms. The puddle appears halfway through."]},
	"z10_guard": {"walk_own": ["Dazed step", "Staggers, right arm stiff along the side with the pistol in hand, head lolling."],
		"act": ["Random shots", "Sways and fires up to three shots in random directions, the arm jerking at every shot."],
		"act2": ["Empty weapon", "Shakes the empty pistol, looks at it, then angrily drops the arm and throws it away."]},
}


static func bodies() -> Array:
	return PEOPLE.keys()


static func who(body: String) -> String:
	return body.left(3).to_upper()


## The animations of a body, in number order.
static func clips(body: String) -> Array:
	return COMMON.keys() + OWN[body].keys() + HITS.keys()


static func code(body: String, clip: String) -> String:
	return "%s.A%02d" % [who(body), OWN_N[clip] if OWN_N.has(clip) else (HITS.get(clip, COMMON.get(clip)))[0]]


static func title(body: String, clip: String) -> String:
	return OWN[body][clip][0] if OWN_N.has(clip) else HITS.get(clip, COMMON.get(clip))[1]


static func text(body: String, clip: String) -> String:
	return OWN[body][clip][1] if OWN_N.has(clip) else HITS.get(clip, COMMON.get(clip))[2]


## From code to character and animation: [body, clip], empty if there is none.
static func find(c: String) -> Array:
	for b: String in PEOPLE:
		for k: String in clips(b):
			if code(b, k) == c.to_upper():
				return [b, k]
	return []


static func type_of(body: String) -> int:
	return DB.ZOMBIES.find_custom(func(d: Dictionary) -> bool: return d.body == body)


static var _gaits := {}

## Does the game really use it for this character? For gaits we ask Gait over a large sample; the CEO does not crawl.
static func used(body: String, clip: String) -> bool:
	if Gait.SPEED.has(clip):
		if not _gaits.has(body):
			var got := {}
			for id in 1500:
				for c in Gait.clips(type_of(body), id, 1 + id % DB.LAST_FLOOR, 7, id % 5, OWN[body].has("walk_own")):
					got[c] = true
			_gaits[body] = got
		return _gaits[body].has(clip)
	if HITS.has(clip):
		return Gore.uses(DB.ZOMBIES[type_of(body)].id, clip)
	return clip != "crawl" or type_of(body) != DB.BOSS


## How fast the game plays the clip (animation seconds per game second), as in HordeView.
static func rate(body: String, clip: String, secs: float, mps: float) -> float:
	var d: Dictionary = DB.ZOMBIES[type_of(body)]
	if clip in ["act", "act2"]:
		return 1.0 if body == "z06_accountant" and clip == "act2" else secs / (d.act[0] if clip == "act" else 1.75)
	if Gait.SPEED.has(clip):
		return 1.0                                    # at its natural speed
	if HITS.has(clip):
		return 1.3 if clip.begins_with("death") else secs / (1.3 if "leg_" in clip else 1.1 if clip.begins_with("lose") else 0.9 if "bat" in clip or "blast" in clip else 0.6)
	if mps > 0.0:
		return clampf((0.9 if clip == "crawl" else d.speed) / (mps * d.scale), 0.5, 2.4)
	if clip.begins_with("attack"):
		return 2.0
	if clip.begins_with("death"):
		return 1.9
	return {"idle": 1.0, "stun": 1.4, "shocked": 1.2, "fallen": 2.2, "trip": 2.2, "trip_fall": 1.4}.get(clip, 1.75)


## Metres covered in one second of animation; 0 = stays on the spot.
static func pace(body: String, clip: String, own: float) -> float:
	return Gait.SPEED.get(clip, own if clip in ["walk_own", "crawl"] else 0.0)


static func markdown() -> String:
	var s := "# Catalogue of characters and animations\n\nGenerated from `src/catalog.gd` by `tools/catalog.gd`: do not edit by hand.\n\n"
	s += "Every animation has a unique code, for example **Z04.A32** = Junior Developer, jump over the obstacle. Numbers A01 to A29 and A40 upwards are shared:\n"
	s += "same number, same movement for every character. A31 (gait), A32 (action) and A33 (second action) belong to that character only.\n"
	s += "To see them up close: menu, *Developer mode*, *Character review*.\n\n## Characters\n\n| code | name | from floor | description |\n|---|---|---|---|\n"
	for b: String in PEOPLE:
		var l: int = DB.ZOMBIES[type_of(b)].lvl
		s += "| **%s** | %s | %s | %s |\n" % [who(b), PEOPLE[b][0], "5 and 10" if l > DB.LAST_FLOOR else str(l), PEOPLE[b][1]]
	s += "\nThe **crawler** is not a character of its own: from floor 2, any zombie on duty can arrive crawling (A11).\n\n"
	s += "## Shared animations\n\nPut the character in front for the full code: Z01.A14, Z07.A14...\n\n| number | name | description | who uses it in the game |\n|---|---|---|---|\n"
	for c: String in COMMON:
		var on := bodies().filter(func(b: String) -> bool: return used(b, c)).map(who)
		var off := bodies().filter(func(b: String) -> bool: return not used(b, c)).map(who)
		s += "| **A%02d** | %s | %s | %s |\n" % [COMMON[c][0], COMMON[c][1], COMMON[c][2], "everyone" if off.is_empty() else ("nobody, it is a spare" if on.is_empty() else (", ".join(on) if on.size() < 6 else "everyone except " + ", ".join(off)))]
	s += "\n## Gaits, from slowest to fastest\n\nNatural speed; in the game each one adapts by about a quarter either way.\n\n| number | name | m/s |\n|---|---|---|\n"
	var by := Gait.SPEED.keys()
	by.sort_custom(func(a: String, b: String) -> bool: return Gait.SPEED[a] < Gait.SPEED[b])
	for c: String in by:
		s += "| **A%02d** | %s | %s |\n" % [COMMON[c][0], COMMON[c][1], "%.2f" % Gait.SPEED[c]]
	s += "\n## Impacts\n\n| number | name | description | who uses it in the game |\n|---|---|---|---|\n"
	for c: String in HITS:
		var no := bodies().filter(func(b: String) -> bool: return not used(b, c)).map(who)
		s += "| **A%02d** | %s | %s | %s |\n" % (HITS[c] + ["everyone" if no.is_empty() else "everyone except " + ", ".join(no)])
	s += "\n## Personal animations\n\n| code | character | name | description |\n|---|---|---|---|\n"
	for b: String in PEOPLE:
		for c: String in OWN[b]:
			s += "| **%s** | %s | %s | %s |\n" % [code(b, c), PEOPLE[b][0], OWN[b][c][0], OWN[b][c][1]]
	s += "\n## Full list of codes\n"
	for b: String in PEOPLE:
		s += "\n**%s %s**: %s\n" % [who(b), PEOPLE[b][0], ", ".join(clips(b).map(func(c: String) -> String: return "%s %s" % [code(b, c), title(b, c)]))]
	return s
