class_name Gait
## Gaits of the horde, pseudo-random: everything comes from the floor seed, the zombie's number and its mood turn. So every game is different,
## but the server and connected computers get the same steps and the same animations without telling each other anything.

## Shared gaits: clip -> natural speed in m/s, the one at which the feet do not slide. Adding a line is enough to use it.
const SPEED := {
	"walk_drag": 0.45, "walk_bent": 0.6, "walk_stiff": 0.75, "walk_limp": 0.8, "walk_slump": 0.9, "walk_arms": 1.01, "walk_lurch": 1.01,
	"walk_twitch": 1.1, "walk": 0.64, "walk_stumble": 1.3, "walk_prowl": 1.45, "walk_four": 1.45, "walk_brisk": 1.7,
	"run_jog": 2.2, "run_limp": 2.4, "run_stagger": 2.7, "run_reach": 3.0, "run_flail": 3.4, "run_hunched": 3.47, "run_fast": 4.2, "sprint": 5.46,
}
const HEAVY := ["ceo", "janitor", "manager"]      # their gait makes them recognisable: only that one, and they never run
const RUSH := 1.6                                  # how much a sprinter speeds up (Horde._stagger)
const LOW := 0.8                                   # a clip can be slowed down or sped up within these limits
const TOP := 1.35


## Number between 0 and 1, always the same for the same question.
static func rnd(sd: int, id: int, what: int, turn := 0) -> float:
	return (hash(Vector4i(sd, id, what, turn)) & 0xFFFFF) / 1048576.0


## How many clerks run instead of walking: 5% on the first floor, 15% on the last.
static func runners(level: int) -> float:
	return 0.05 + 0.10 * _climb(level)


static func _climb(level: int) -> float:
	return clampf((level - 1) / 9.0, 0.0, 1.0)


static func _run(level: int, u: float) -> float:
	return lerpf(2.2, lerpf(2.8, 4.2, _climb(level)), u)


## Base pace in m/s. Clerks cover the whole range, from draggers to runners; the others vary around their own.
static func speed(type: int, id: int, level: int, sd: int) -> float:
	var d: Dictionary = DB.ZOMBIES[type]
	if d.id == "ceo":
		return d.speed
	if d.id != "clerk":
		return d.speed * lerpf(0.65, 1.4, rnd(sd, id, 1))
	if rnd(sd, id, 2) < runners(level):
		return _run(level, rnd(sd, id, 1))
	return lerpf(0.5, 2.0, rnd(sd, id, 1))


## How often the mood changes: every 5 to 14 seconds, each to its own schedule.
static func turn(id: int, sd: int, t: float) -> int:
	return int(t / lerpf(5.0, 14.0, rnd(sd, id, 3)) + rnd(sd, id, 4))


## Mood of the moment: how much it multiplies the base pace. Usually little; now and then a runner tires and a walker has a long sprint.
static func mood(type: int, id: int, level: int, sd: int, n: int) -> float:
	var d: Dictionary = DB.ZOMBIES[type]
	var u := rnd(sd, id, 5, n)
	if d.id == "ceo":
		return 1.0
	if d.id in HEAVY or d.id == "crawler":
		return lerpf(0.85, 1.15, u)
	var s := speed(type, id, level, sd)
	var odd := rnd(sd, id, 6, n)
	if s > 2.0 and odd < 0.25:
		return lerpf(0.8, 1.5, u) / s
	if s <= 2.0 and odd < runners(level) * 0.4:
		return _run(level, u) / s
	return lerpf(0.75, 1.25, u)


## A shared clip suited to that pace.
static func fit(s: float, u: float) -> String:
	var ok: Array[String] = []
	var best := "walk"
	for c: String in SPEED:
		var r: float = s / SPEED[c]
		if r >= LOW and r <= TOP:
			ok.append(c)
		if absf(log(r)) < absf(log(s / SPEED[best])):
			best = c
	return best if ok.is_empty() else ok[int(u * ok.size())]


## [clip at the current pace, clip when sprinting]. own: the body has its own gait. k: pace multiplied by the memo.
static func clips(type: int, id: int, level: int, sd: int, n: int, own: bool, k := 1.0) -> Array[String]:
	var d: Dictionary = DB.ZOMBIES[type]
	if d.id == "crawler":
		return ["crawl", "crawl"]
	if own and d.id in HEAVY:
		return ["walk_own", "walk_own"]
	var s: float = speed(type, id, level, sd) * mood(type, id, level, sd, n) * k / d.scale
	var mine := own and rnd(sd, id, 7, n) < 0.6 and s < maxf(2.0, d.speed * 1.5)      # its own three times out of five, otherwise whatever comes
	return ["walk_own" if mine else fit(s, rnd(sd, id, 8, n)), fit(maxf(s * RUSH, 2.0), rnd(sd, id, 9, n))]
