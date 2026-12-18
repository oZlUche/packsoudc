## MOD-70：演练 + MOD-21 开关快照 + 本层请求簿（"mod70" 一键）一起存读；同起点对照样本（与 Mod21Run.sample 同一串动作，
## 只把调用换成 Mod70Garden，用来核两层结果一致而真实槽位不动）。旧档没有 "mod70" = 空请求簿。
class_name Mod70Run
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_70/mod70_garden.gd")

const KEY := "mod70"

const HOST_POINTS := [
	{"at": "pouch line / kinds shield / taste preview (core/run/faith/p07_gardener_seed_practice.gd)", "use": "Mod70Garden.view / pouch / shield / reason_of / taste_look(p, cfg, ...)"},
	{"at": "practice search / buy / eat / cook / sell / fight / end_chapter", "use": "Mod70Garden.<same name>(p, cfg, ...) (isolated copy, real picks untouched)"},
	{"at": "06S3 on the open deal: preview and submit", "use": "Mod70Garden.soil_look(p, cfg, uid) -> ticket; Mod70Garden.soil(p, cfg, st, req, ticket)"},
	{"at": "06S4 on the open harvest: preview and submit", "use": "Mod70Garden.graft_look(p, cfg, give, uid) -> ticket; Mod70Garden.graft(p, cfg, st, req, ticket)"},
	{"at": "practice save / restore", "use": "Mod70Run.save(p, cfg, st) / Mod70Run.restore(d)"},
]


static func save(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary) -> Dictionary:
	var d := Mod21Run.save(p, cfg)
	d[KEY] = {"done": (st["done"] as Dictionary).duplicate(true)}
	return d


## [practice, config, state]
static func restore(d: Dictionary) -> Array:
	var two := Mod21Run.restore(d)
	var st := G.new_state()
	var raw: Variant = d.get(KEY, null)
	if raw is Dictionary and (raw as Dictionary).get("done") is Dictionary:
		st["done"] = P07GardenerSeedPractice.ints((raw as Dictionary)["done"])
	return [two[0], two[1], st]


static func round_trip(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, cfg, st)))
	return restore(parsed if parsed is Dictionary else {})


## 与 Mod21Run.sample 同一串动作（同一构造件），调用换成本层；另记每步后真实槽位是否原样
static func sample(cfg: Mod21Config) -> Dictionary:
	var p := P.open(Mod21Run.CARDS)
	var slots0 := p.picks.duplicate(true)
	var st := G.new_state()
	var plain := P._add_piece(p.record, Mod21Run.PLAIN_FRUIT, R.SRC_PLAIN, "o1")   # 构造（同 Mod21Run.sample）
	R.note_plain(p.record, Mod21Run.PLAIN_FRUIT)
	var own := int(p.pieces()[1]["uid"])
	var gift := int(p.pieces()[2]["uid"])
	var steps: Array = []
	var slots_ok := true
	steps.append(["search n3", G.search(p, cfg, "n3")])
	var fresh: Array = p.event()["uids"]
	var natural := int(fresh[2])
	var rt := round_trip(p, cfg, st)
	p = rt[0]
	cfg = rt[1]
	st = rt[2]
	var gl := G.graft_look(p, cfg, int(fresh[0]), gift)
	steps.append(["graft", String(G.graft(p, cfg, st, "g1", gl["ticket"])["why"]) if String(gl["why"]) == R.X_OK else String(gl["why"])])
	var at_graft := _rows(p, cfg)
	var ate := {}
	for u in [natural, plain]:
		ate[u] = G.eat(p, cfg, u)
	steps.append(["buy m1", G.buy(p, cfg, "m1", ["honey_pomelo"])])
	var bought := int(p.event()["uids"][0])
	var sl := G.soil_look(p, cfg, bought)
	steps.append(["soil", String(G.soil(p, cfg, st, "s1", sl["ticket"])["why"]) if String(sl["why"]) == R.X_OK else String(sl["why"])])
	var at_soil := _rows(p, cfg)
	slots_ok = slots_ok and p.picks == slots0
	var f1: Dictionary = G.fight(p, cfg)
	rt = round_trip(p, cfg, st)
	rt = round_trip(rt[0], rt[1], rt[2])
	p = rt[0]
	cfg = rt[1]
	st = rt[2]
	for u in [gift, bought, own]:
		ate[u] = G.eat(p, cfg, u)
	var f2: Dictionary = G.fight(p, cfg)
	slots_ok = slots_ok and p.picks == slots0
	var eats := {}
	for u in ate:
		var q := p.piece(int(u))
		eats[str(u)] = {"id": String(q["id"]), "src": String(q["src"]), "why": String(ate[u]["why"]),
			"counted": bool(ate[u]["counted"]), "xp": int(ate[u]["xp"])}
	var uses: Array = []
	for u in p.record["uses"]:
		uses.append(String(u["card"]))
	return {"steps": steps, "at_graft": at_graft, "at_soil": at_soil, "eats": eats, "xp": int(p.record["xp"]),
		"p3": P07GardenerSeed.plain_first(p.record, 1), "p4": P07GardenerSeed.tasted(p.record, 1), "uses": uses,
		"gold": p.gold(), "shield": [int(f1["plan"]["shield"]), int(f2["plan"]["shield"])],
		"kinds": [int(f1["plan"]["kinds"]), int(f2["plan"]["kinds"])], "config": cfg.to_dict(), "slots_ok": slots_ok}


static func _rows(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	var out := {}
	for q in p.held_pieces():
		var u := int(q["uid"])
		out[str(u)] = {"id": String(q["id"]), "src": String(q["src"]), "why": G.reason_of(p, cfg, u),
			"own": G.own_pick(p, cfg, u), "taste": G.taste_look(p, cfg, u)}
	return out
