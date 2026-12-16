## P07-L2-15 A2 the theft pool practice: three sample enemies on one map, each with an isolated copy of a loot batch
## (built from real item definitions by number, no instance is made), steals hand by hand with the real rates and
## draws, the mark's hint, Eye for Loot, Case the Mark and the target's insight, picking, dropping, slipping away
## and facing the same enemy again, a win that hands over what is left, save / load. Nothing is saved outside the
## object; the global random stream and the item uid counter are not touched.
## The shared chances here are a sample count (the real ones are L2-14's ledger): a steal that is judged pays 1,
## an empty pool or too few chances pays nothing, slipping away after a theft pays 1.
class_name P07TheftPoolPractice
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const RUN := "R1"
const MAP := "m1"
const SLOT := "s1"
const CAP := 9
const ENEMIES: Array[String] = ["E1", "E2", "E3"]
## Each enemy's isolated loot copy: [item id, instance number, extra]
const LOOT := {
	"E1": [["shortsword", 11, {}], ["shortsword", 12, {}], ["salve", 13, {}], ["bag_small", 14, {}]],
	"E2": [["shortsword", 21, {}], ["salve", 22, {}], ["arrows", 23, {}], ["copper_ingot", 24, {}], ["bandage", 25, {}]],
	"E3": [["bag_small", 31, {}], ["ticket_standard", 32, {}], ["salve", 33, {"src": "chest"}]],
}
## What each sample enemy's seed must give (hand → lands or not, at the base rate); the first seed from SEED_FROM
## that fits is used, so the route below is the same every time
const WANT := {"E1": {2: true, 3: false}, "E2": {2: true, 3: true, 4: true, 5: true}, "E3": {}}
const SEED_FROM := 20261222

var pools: Dictionary = {}
var seeds: Dictionary = {}
var left := 3
var enc_no := 0
## The current encounter: {no, enemy, stage (page / forced / done / won), stolen}
var enc: Dictionary = {}
var defeated: Array = []
var eye := false
var case_n := 0
var insight := false
var marks := 0
var hidden := false
var last_q: Dictionary = {}
var last_pick: Array = []
var won_loot: Array = []
var saved := ""
var log_lines: Array = []


static func open() -> P07TheftPoolPractice:
	var p := P07TheftPoolPractice.new()
	for which in ENEMIES:
		p.seeds[which] = find_seed(which)
	return p


static func item_def(id: String) -> ItemDef:
	var path := "res://data/items/%s.tres" % id
	return load(path) as ItemDef if ResourceLoader.exists(path) else null


static func enemy_key(which: String) -> String:
	return "%s:%s:%s:%s" % [SLOT, RUN, MAP, which]


static func batch_of(which: String) -> String:
	return enemy_key(which) + ":loot"


static func entries_of(which: String) -> Array:
	var out: Array = []
	for row in LOOT[which]:
		out.append(P.entry_of_def(item_def(String(row[0])), int(row[1]), batch_of(which), row[2]))
	return out


## The first seed from [constant SEED_FROM] whose base-rate rolls give [constant WANT]
static func find_seed(which: String) -> int:
	var entries := entries_of(which)
	var sd := SEED_FROM
	while not fits(which, P.lock(enemy_key(which), batch_of(which), entries, sd)):
		sd += 1
	return sd


static func fits(which: String, s: Dictionary) -> bool:
	var want: Dictionary = WANT[which]
	for h in want:
		if H.lands(H.base_pct(int(h)), H.roll_of(s, int(h))) != bool(want[h]):
			return false
	return true


func pool(which: String) -> Dictionary:
	if not pools.has(which):
		pools[which] = P.lock(enemy_key(which), batch_of(which), entries_of(which), int(seeds[which]))
	return pools[which]


func facing() -> String:
	return String(enc.get("enemy", ""))


func stage() -> String:
	return String(enc.get("stage", "none"))


func cur() -> Dictionary:
	return pool(facing()) if facing() != "" else {}


func _note(line: Array) -> void:
	log_lines.append(line)


func _ok(res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": "", "res": res}


func _no(why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "res": res}


#region encounter
func face(which: String) -> Dictionary:
	if stage() in ["page", "forced"]:
		return _no("busy_enc")
	if which in defeated:
		return _no("defeated")
	enc_no += 1
	enc = {"no": enc_no, "enemy": which, "stage": "page", "stolen": 0}
	pool(which)
	_note(["face", enc_no, which])
	return _ok({"enc": enc_no})


## Leave the enemy where it is: free before a theft this encounter, 1 chance after one (slip away)
func leave() -> Dictionary:
	if stage() != "page":
		return _no("not_page")
	if H.open_hand(cur()) > 0:
		return _no(H.X_BUSY)
	var pay := 1 if int(enc["stolen"]) > 0 else 0
	if left < pay:
		return _no(H.X_LEFT)
	left -= pay
	enc["stage"] = "done"
	_note(["leave", int(enc["no"]), pay, left])
	return _ok({"pay": pay})


## The fight is won: what is left in the pool is the win's loot (L1-17); the enemy is gone
func win() -> Dictionary:
	if not stage() in ["page", "forced"]:
		return _no("not_page")
	if H.open_hand(cur()) > 0:
		return _no(H.X_BUSY)
	won_loot = P.remaining(cur())
	defeated.append(facing())
	enc["stage"] = "won"
	_note(["won", int(enc["no"]), won_loot.size()])
	return _ok({"loot": won_loot.size()})
#endregion


#region steal
func steal() -> Dictionary:
	if facing() == "":
		return _no("no_enc")
	if stage() == "forced":
		return _no("forced")
	if stage() != "page":
		return _no("not_page")
	var s := cur()
	var q := {"req": "%s:%d:%d" % [facing(), int(enc["no"]), H.next_hand(s)], "enc": int(enc["no"]), "hand": H.next_hand(s),
		"left": left, "eye": eye, "case": case_n, "insight": insight}
	return _send(q)


func _send(q: Dictionary) -> Dictionary:
	var which := facing()
	var r := H.request(cur(), q)
	last_q = q.duplicate()
	if not bool(r["ok"]):
		if String(r["why"]) == H.X_EMPTY:
			pools[which] = r["state"]     # 第一次查空会记下已知无货
			_note(["empty", int(enc["no"])])
		return r
	var res: Dictionary = r["res"]
	if bool(res.get("replay", false)):
		return r
	pools[which] = r["state"]
	left -= 1
	if not bool(res["hit"]):
		enc["stage"] = "forced"
	_note(["steal", int(enc["no"]), int(res["hand"]), int(res["pct"]), int(res["roll"]), bool(res["hit"]), left])
	return r


func resend_same() -> Dictionary:
	if last_q.is_empty():
		return _no("no_q")
	return _send(last_q)


func pick(k: String) -> Dictionary:
	var s := cur()
	var h := H.open_hand(s)
	if h == 0:
		h = int(s["hand"])
	var r := H.pick(s, h, k)
	if bool(r["ok"]) and not bool((r["res"] as Dictionary).get("replay", false)):
		pools[facing()] = r["state"]
		enc["stolen"] = int(enc["stolen"]) + 1
		last_pick = [h, k]
		_note(["pick", int(enc["no"]), h, k])
	return r


## The same pick sent again; or another item of the same steal
func pick_again(other: bool = false) -> Dictionary:
	if last_pick.is_empty():
		return _no("no_pick")
	var h := int(last_pick[0])
	var k := String(last_pick[1])
	if other:
		for o in H.hand_rec(cur(), h)["offer"]:
			if String(o) != k:
				k = String(o)
				break
	return H.pick(cur(), h, k)


func drop_last() -> Dictionary:
	if last_pick.is_empty():
		return _no("no_pick")
	var r := P.drop(cur(), String(last_pick[1]))
	if bool(r["ok"]):
		pools[facing()] = r["state"]
		_note(["drop", int(enc["no"]), String(last_pick[1])])
	return r


func mark() -> Dictionary:
	if facing() == "":
		return _no("no_enc")
	var hint := P.mark_preview(cur(), marks, hidden)
	if String(hint["why"]) == P.X_OK:
		pools[facing()] = P.see_mark(cur())["state"]
	_note(["mark", int(enc["no"]), String(hint["tier"]), String(hint["why"])])
	return {"ok": String(hint["why"]) == P.X_OK, "why": String(hint["why"]), "res": hint}
#endregion


#region toggles and tools
func toggle_eye() -> void:
	eye = not eye


func next_case() -> void:
	case_n = (case_n + 1) % 4


func toggle_insight() -> void:
	insight = not insight


func toggle_mark() -> void:
	marks = 0 if marks > 0 else 1


func toggle_hidden() -> void:
	hidden = not hidden


func refill() -> void:
	left = CAP
	_note(["refill", left])


func zero() -> void:
	left = 0
	_note(["zero"])


func save() -> void:
	saved = JSON.stringify(to_dict())


func load_saved() -> Dictionary:
	if saved == "":
		return _no("no_save")
	from_dict(JSON.parse_string(saved))
	_note(["load"])
	return _ok()


func to_dict() -> Dictionary:
	var ps := {}
	for which in pools:
		ps[which] = P.to_text(pools[which])
	return {"pools": ps, "seeds": seeds.duplicate(), "left": left, "enc_no": enc_no, "enc": enc.duplicate(true), "defeated": defeated.duplicate(),
		"eye": eye, "case_n": case_n, "insight": insight, "marks": marks, "hidden": hidden, "last_q": last_q.duplicate(),
		"last_pick": last_pick.duplicate(), "won_loot": won_loot.duplicate(true), "log": log_lines.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	pools = {}
	for which in d["pools"]:
		pools[String(which)] = P.from_text(String(d["pools"][which]))
	seeds = {}
	for which in d["seeds"]:
		seeds[String(which)] = int(d["seeds"][which])
	left = int(d["left"])
	enc_no = int(d["enc_no"])
	enc = (d["enc"] as Dictionary).duplicate(true)
	for f in ["no", "stolen"]:
		if enc.has(f):
			enc[f] = int(enc[f])
	defeated = (d["defeated"] as Array).duplicate()
	eye = bool(d["eye"])
	case_n = int(d["case_n"])
	insight = bool(d["insight"])
	marks = int(d["marks"])
	hidden = bool(d["hidden"])
	last_q = (d["last_q"] as Dictionary).duplicate()
	for f in ["enc", "hand", "left", "case"]:
		if last_q.has(f):
			last_q[f] = int(last_q[f])
	last_pick = (d["last_pick"] as Array).duplicate()
	if not last_pick.is_empty():
		last_pick[0] = int(last_pick[0])
	won_loot = (d["won_loot"] as Array).duplicate(true)
	log_lines = P._ints_list(d["log"])
#endregion
