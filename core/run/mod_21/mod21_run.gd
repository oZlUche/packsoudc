## MOD-21：演练与开关快照一起存读、同起点对照样本，以及交一线的接线点。演练记录仍归原演练（to_dict / from_dict）；
## 本层只多存 "mod21" 一键。旧档没有快照 = 原版（全开），source 记 missing，不补写。
class_name Mod21Run
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_21/mod21_garden.gd")

const KEY := "mod21"

const HOST_POINTS := [
	{"at": "practice search / buy / eat / cook / sell / fight / end_chapter (core/run/faith/p07_gardener_seed_practice.gd)", "use": "Mod21Garden.<same name>(p, cfg, ...)"},
	{"at": "pouch line, kinds shield, counted reason per piece", "use": "Mod21Garden.pouch / shield / reason_of(p, cfg, uid)"},
	{"at": "06P4 xp preview on a piece", "use": "Mod21Garden.taste_look(p, cfg, uid) / own_pick(p, cfg, uid)"},
	{"at": "06S3 on the open deal: preview and submit", "use": "Mod21Garden.soil_look / soil(p, cfg, uid)"},
	{"at": "06S4 on the open harvest: preview and submit", "use": "Mod21Garden.graft_look / graft(p, cfg, give, uid)"},
	{"at": "practice save / restore", "use": "Mod21Run.save(p, cfg) / Mod21Run.restore(d)"},
]

## 同起点对照样本持的牌
const CARDS := ["06P3", "06P4", "06S3", "06S4"]
## 构造（注明）：普通点亲搜的可生吃件。固定普通点没有可生吃样本（标准普通池有），同 test_qa_gardener_taste 的构造
const PLAIN_FRUIT := "red_berry_cluster"


static func save(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	var d := p.to_dict()
	d[KEY] = cfg.to_dict()
	return d


## [practice, config]
static func restore(d: Dictionary) -> Array:
	var p := P07GardenerSeedPractice.from_dict(d)
	var raw: Variant = d.get(KEY, null)
	var cfg: Mod21Config
	if raw is Dictionary and not (raw as Dictionary).is_empty():
		cfg = Mod21Config.from_dict(raw)
	else:
		cfg = Mod21Config.from({})
		for key in Mod21Keys.ORDER:
			cfg.sources[key] = "missing"
	return [p, cfg]


## 存成文本再读回：[practice, config]
static func round_trip(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Array:
	var parsed: Variant = JSON.parse_string(JSON.stringify(save(p, cfg)))
	return restore(parsed if parsed is Dictionary else {})


## 同一起点、同一串动作，只换开关：逐件来源、入囊原因、亲采依据、经验、用牌、金、两场下战盾，以及两次存读
static func sample(cfg: Mod21Config) -> Dictionary:
	var p := P.open(CARDS)
	var plain := P._add_piece(p.record, PLAIN_FRUIT, R.SRC_PLAIN, "o1")   # 构造
	R.note_plain(p.record, PLAIN_FRUIT)
	var own := int(p.pieces()[1]["uid"])     # 自带蜜柚
	var gift := int(p.pieces()[2]["uid"])    # 赠品山梨
	var steps: Array = []
	steps.append(["search n3", G.search(p, cfg, "n3")])
	var fresh: Array = p.event()["uids"]
	var natural := int(fresh[2])             # 自然点蜜瓜
	var rt := round_trip(p, cfg)
	p = rt[0]
	cfg = rt[1]
	steps.append(["graft", G.graft(p, cfg, int(fresh[0]), gift)])
	var at_graft := _rows(p, cfg)
	var ate := {}
	for u in [natural, plain]:
		ate[u] = G.eat(p, cfg, u)
	steps.append(["buy m1", G.buy(p, cfg, "m1", ["honey_pomelo"])])
	var bought := int(p.event()["uids"][0])
	steps.append(["soil", G.soil(p, cfg, bought)])
	var at_soil := _rows(p, cfg)
	var f1: Dictionary = G.fight(p, cfg)
	rt = round_trip(p, cfg)
	rt = round_trip(rt[0], rt[1])
	p = rt[0]
	cfg = rt[1]
	for u in [gift, bought, own]:
		ate[u] = G.eat(p, cfg, u)
	var f2: Dictionary = G.fight(p, cfg)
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
		"kinds": [int(f1["plan"]["kinds"]), int(f2["plan"]["kinds"])], "config": cfg.to_dict()}


## 在手各件：{uid: {id, src, why (入囊原因，"" = 不入囊), own (亲采), taste (现在生吃的经验)}}
static func _rows(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	var out := {}
	for q in p.held_pieces():
		var u := int(q["uid"])
		out[str(u)] = {"id": String(q["id"]), "src": String(q["src"]), "why": G.reason_of(p, cfg, u),
			"own": G.own_pick(p, cfg, u), "taste": G.taste_look(p, cfg, u)}
	return out
