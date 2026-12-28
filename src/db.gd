class_name DB
## Dati di gioco: aggiungere contenuti = aggiungere righe qui.

enum H { LOW, HIGH }

## size: celle da 0,5 m (larghezza, profondità). push: secondi per spostarlo di una cella. tall: altezza in metri.
const FURN := {
	"desk": {"size": Vector2i(3, 2), "h": H.LOW, "tall": 0.75, "push": 0.34, "hp": 160, "topple": false},
	"chair": {"size": Vector2i(1, 1), "h": H.LOW, "tall": 0.45, "push": 0.14, "hp": 35, "topple": false},
	"cabinet": {"size": Vector2i(2, 1), "h": H.HIGH, "tall": 1.8, "push": 0.42, "hp": 260, "topple": true},
	"bookshelf": {"size": Vector2i(3, 1), "h": H.HIGH, "tall": 1.9, "push": 0.50, "hp": 220, "topple": true},
	"copier": {"size": Vector2i(2, 2), "h": H.HIGH, "tall": 1.1, "push": 0.55, "hp": 340, "topple": false},
	"sofa": {"size": Vector2i(4, 2), "h": H.LOW, "tall": 0.5, "push": 0.50, "hp": 240, "topple": false},
	"plant": {"size": Vector2i(1, 1), "h": H.LOW, "tall": 0.4, "push": 0.18, "hp": 40, "topple": false},
	"partition": {"size": Vector2i(3, 1), "h": H.HIGH, "tall": 1.5, "push": 0.20, "hp": 90, "topple": false},
}
const TOPPLED_HEIGHT := 0.5
const TOPPLED_LEN := 4      # celle occupate da un mobile alto quando è a terra

const WEAPONS: Array[Dictionary] = [
	{"id": "pistol", "name": "Pistola", "dmg": 26.0, "rate": 0.22, "auto": false, "mag": 12, "reload": 1.1, "reserve": -1,
		"pellets": 1, "spread": 1.2, "range": 16.0, "pierce": 0, "kb": 1.2, "muzzle": 0.2},
	{"id": "shotgun", "name": "Fucile a pompa", "dmg": 15.0, "rate": 0.75, "auto": false, "mag": 6, "reload": 2.2, "reserve": 48,
		"pellets": 8, "spread": 11.0, "range": 8.0, "pierce": 1, "kb": 3.2, "muzzle": 0.75},
	{"id": "rifle", "name": "Fucile d'assalto", "dmg": 21.0, "rate": 0.11, "auto": true, "mag": 30, "reload": 1.8, "reserve": 240,
		"pellets": 1, "spread": 2.6, "range": 18.0, "pierce": 2, "kb": 0.8, "muzzle": 0.68},
]

const TRAPS: Array[Dictionary] = [
	{"id": "electric", "name": "Pavimento elettrico", "size": Vector2i(2, 2), "stock": 3, "charges": 14, "period": 0.9, "dmg": 24.0, "stun": 0.8},
	{"id": "mine", "name": "Mina-graffettatrice", "size": Vector2i(1, 1), "stock": 3, "charges": 1, "radius": 2.4, "dmg": 150.0, "kb": 7.0},
]

const ZOMBIES: Array[Dictionary] = [
	{"id": "walker", "hp": 70.0, "speed": 1.25, "dmg": 9.0, "clip": "walk", "clip_speed": 0.75, "scale": 1.0, "tint": Color(1, 1, 1)},
	{"id": "runner", "hp": 45.0, "speed": 3.5, "dmg": 7.0, "clip": "sprint", "clip_speed": 5.0, "scale": 0.96, "tint": Color(1.0, 0.72, 0.66)},
]

const TIERS: Array[Dictionary] = [
	{"name": "Bronzo", "time": 40.0, "color": Color(0.8, 0.5, 0.25)},
	{"name": "Argento", "time": 75.0, "color": Color(0.75, 0.8, 0.88)},
	{"name": "Oro", "time": 115.0, "color": Color(1.0, 0.8, 0.2)},
	{"name": "Platino", "time": 165.0, "color": Color(0.5, 0.95, 1.0)},
]
const PREP_TIME := 28.0


static func tier_for(t: float) -> int:
	var r := -1
	for i in TIERS.size():
		if t >= TIERS[i].time:
			r = i
	return r
