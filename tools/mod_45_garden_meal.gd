## MOD-45 采集到熬汤对照表（只读，不存档；需 MOD-36 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_45_garden_meal.gd > table.md
## 一：章一 n4 移交行。二：亲采梨 + 红果串四种开战（单持熬汤 / 可留籽 / 关留籽 / 直接开战）。三：拒单与快照。
## 四：经验对照。五：战中喝汤（T36 用例 half / below / lethal）与同号重发。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_21/mod21_garden.gd")
const DRINK := "res://core/run/faith/p07_trial_soup_drink.gd"

const BERRY := 5
const PEAR := 6
const GIFT := 3


static func _n4(cards: Array, cfg: Mod45Config) -> P07GardenerSeedPractice:
	var p := P.open(cards)
	G.search(p, cfg.c21, "n4")
	return p


static func _snap(p: P07GardenerSeedPractice) -> String:
	var r := p.record
	return "金 %d · 在手 %d · 用牌 %d · 经验 %d · 战斗 %d" % [p.gold(), p.held_pieces().size(), (r["uses"] as Array).size(),
		int(r.get("xp", 0)), (r["fights"] as Array).size()]


## 定点（×10000）回复 → 文本；-1 = 没喝
static func _fx(v: int) -> String:
	return "—" if v < 0 else str(roundi(v / 10000.0))


func _init() -> void:
	var out: Array[String] = []
	if not Mod45Keys.present36():
		out.append("MOD-36 不在（%s）：本表在配套副本里出" % Mod45Keys.WHY_ABSENT)
		print("\n".join(out))
		quit(0)
		return
	var cfg := Mod45Config.from({})
	out.append_array(["# MOD-45 采集到熬汤（L2-11 花匠演练，章一 n4）", "", "## 一、移交行（持 06S1 06P2 06P4）", "",
		"| UID | 物品 | 来源 | 章 | 在手 | 消耗 | 入囊 | 亲采 |", "|---|---|---|---|---|---|---|---|"])
	var p := _n4(["06S1", "06P2", "06P4"], cfg)
	for r in Mod45Meal.rows(p, cfg):
		out.append("| %d | %s | %s | %d | %s | %s | %s | %s |" % [int(r["uid"]), r["id"], r["src"], int(r["ch"]),
			"是" if bool(r["held"]) else "否", r["gone"] if String(r["gone"]) != "" else "—", r["reason"] if String(r["reason"]) != "" else "—",
			"是" if bool(r["own"]) else "否"])
	out.append_array(["", "## 二、亲采梨 + 红果串", "", "| 情形 | 结果 | 开场种类 | 盾 | 汤备好 | 达标 | 用牌 | 经验变化 | 没记下的留籽 |",
		"|---|---|---|---|---|---|---|---|---|"])
	for c in [["单持熬汤", ["06S1"], [], true], ["可留籽", ["06S1", "06P2"], [], true], ["无历史、关留籽", ["06S1", "06P2"], [Mod45Keys.SEED], true],
			["直接开战（不熬）", ["06S1"], [], false]]:
		var k := Mod45Config.without(c[2])
		var q := _n4(c[1], k)
		var rec := Mod45Meal.fresh_rec()
		var opts := {"id": "c1", "row": {"kit": "bare", "foe": [{"dmg": 10.0, "cd": 1.0}], "seconds": 0.5}}
		if bool(c[3]):
			opts["soup"] = [BERRY, PEAR]
			opts["look"] = Mod45Meal.look(q, k, BERRY, PEAR)
		var f := Mod45Meal.fight(q, k, rec, opts)
		var b: Dictionary = f["brief"]
		out.append("| %s | %s | %d | %d | %s | %s | %d | %d | %s |" % [c[0], "成" if String(f["why"]) == "" else f["why"], int(b["kinds"]), int(b["shield"]),
			"是" if bool(b["ready"]) else "否", "是" if bool(Mod45Meal.verdict(b)["met"]) else "否", (q.record["uses"] as Array).size(),
			int(f["xp"]), ",".join(PackedStringArray(f["dropped"])) if not (f["dropped"] as Array).is_empty() else "—"])
	out.append_array(["", "## 三、拒单（持 06S1 06P2 06P4；每行前后快照）", "", "| 请求 | 原因 | 之前 | 之后 |", "|---|---|---|---|"])
	var z := _n4(["06S1", "06P2", "06P4"], cfg)
	var zr := Mod45Meal.fresh_rec()
	var lk := Mod45Meal.look(z, cfg, BERRY, PEAR)
	var asks := [["赠梨 + 红果", {"soup": [GIFT, BERRY], "id": "g"}], ["红果 ×2（同 UID）", {"soup": [BERRY, BERRY], "id": "d"}],
		["预览梨、提交赠梨（同名换件）", {"soup": [BERRY, GIFT], "id": "s", "look": lk}],
		["预览后关尝鲜再交旧单", {"soup": [BERRY, PEAR], "id": "k", "look": lk, "cfg": Mod45Config.without([Mod21Keys.TASTE])}]]
	for a in asks:
		var o: Dictionary = (a[1] as Dictionary).duplicate()
		var kc: Mod45Config = o.get("cfg", cfg)
		o.erase("cfg")
		var s0 := _snap(z)
		var f := Mod45Meal.fight(z, kc, zr, o)
		out.append("| %s | %s | %s | %s |" % [a[0], f["why"], s0, _snap(z)])
	Mod45Meal.eat(z, cfg, zr, PEAR)
	var s1 := _snap(z)
	out.append("| 生吃梨后交旧单 | %s | %s | %s |" % [Mod45Meal.fight(z, cfg, zr, {"soup": [BERRY, PEAR], "id": "u", "look": lk})["why"], s1, _snap(z)])
	var y := _n4(["06S1", "06P2"], cfg)
	var lk2 := Mod45Meal.look(y, cfg, BERRY, PEAR)
	G.end_chapter(y, cfg.c21, 0)
	var s2 := _snap(y)
	out.append("| 章一预览、换章后提交 | %s | %s | %s |" % [Mod45Meal.fight(y, cfg, zr, {"soup": [BERRY, PEAR], "id": "x", "look": lk2})["why"], s2, _snap(y)])
	out.append_array(["", "## 四、经验（生吃一件）", "", "| 情形 | 经验 |", "|---|---|"])
	var n := P.open(["06P3", "06P4", "06S4"])
	var plain := P._add_piece(n.record, "honeydew", R.SRC_PLAIN, "o1")   # 构造：普通点可生吃件
	R.note_plain(n.record, "honeydew")
	G.search(n, cfg.c21, "n4")
	out.append("| 自然亲采梨 | %d |" % int(Mod45Meal.eat(n, cfg, Mod45Meal.fresh_rec(), PEAR)["xp"]))
	out.append("| 移种普通点蜜瓜（构造件） | %d |" % int(Mod45Meal.eat(n, cfg, Mod45Meal.fresh_rec(), plain)["xp"]))
	var g := P.open(["06P3", "06P4", "06S4"])
	G.search(g, cfg.c21, "n2")
	G.graft(g, cfg.c21, int(g.event()["uids"][0]), GIFT)
	out.append("| 仅靠接枝入囊的赠梨 | %d |" % int(Mod45Meal.eat(g, cfg, Mod45Meal.fresh_rec(), GIFT)["xp"]))
	var m := _n4(["06P3", "06P4"], cfg)
	(m.record["p4"] as Dictionary)["1"] = ["a", "b", "c", "d"]
	out.append("| 尝鲜四种已满（构造）的梨 | %d |" % int(Mod45Meal.eat(m, cfg, Mod45Meal.fresh_rec(), PEAR)["xp"]))
	out.append_array(["", "## 五、战中喝汤（可留籽 9 盾带汤，kit bare）", "", "| 用例 | 喝汤回复（— = 没喝） | 结束生命 / 上限 | 同号重发 | 重发后快照不变 |", "|---|---|---|---|---|"])
	var cases: Dictionary = load(DRINK).CASES
	for key in ["half", "below", "lethal"]:
		var q := _n4(["06S1", "06P2"], cfg)
		var rec := Mod45Meal.fresh_rec()
		var row: Dictionary = (cases[key] as Dictionary).duplicate(true)
		row["kit"] = "bare"
		var f := Mod45Meal.fight(q, cfg, rec, {"soup": [BERRY, PEAR], "row": row, "id": "c1"})
		var mid := _snap(q)
		var again := Mod45Meal.fight(q, cfg, rec, {"soup": [BERRY, PEAR], "row": row, "id": "c1"})
		out.append("| %s | %s | %d / %d | %s | %s |" % [key, _fx(int(f["brief"]["soup"])), roundi(int(f["brief"]["end"]) / 10000.0), roundi(int(f["brief"]["max"]) / 10000.0),
			"只回第一次" if bool(again["replay"]) else "又打一场", "是" if _snap(q) == mid else "否"])
	print("\n".join(out))
	quit(0)
