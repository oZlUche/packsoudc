## MOD-36 熬汤与留籽前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_36_soup_seed.gd > table.md
## 一：n4（另 n4 + n2）各牌组 × 开关，逐件去向、本章留籽、没记下的、开场种类 / 盾、汤备好、判定。
## 二：汤按本场快照在原战斗里的结算（半血、低于一半、两次、未挨打、致死；有无 06P1），未触发的单列。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const D := preload("res://core/run/faith/p07_trial_soup_drink.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-36 熬汤与留籽前后表（L2-11 花匠演练与原战斗）", "",
		"起手 1 黑豆（自带）、2 蜜柚（自带）、3 山梨（赠）；n4 亲采 4 大南瓜、5 红果串、6 山梨；n2 亲采 7、8、9 黑豆。", "",
		"## 一、开场盾", "",
		"| 情形 | 牌 | 关 | 动作 | 结果 | 去向（4 / 5 / 6 / 3） | 本章留籽 | 没记下 | 开场种类 / 盾 | 汤 | 判定 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	var cases := [
		["单持熬汤", ["06S1"], [], ["n4"], [], [6, 5]],
		["加留籽", ["06S1", "06P2"], [], ["n4"], [], [6, 5]],
		["关新留籽、无历史", ["06S1", "06P2"], [Mod36Keys.SEED], ["n4"], [], [6, 5]],
		["不熬汤直接开战", ["06S1", "06P2"], [], ["n4"], [], []],
		["关熬汤（旧备料请求）", ["06S1", "06P2"], [Mod36Keys.SOUP], ["n4"], [], [6, 5]],
		["关熬汤后普通开战", ["06S1", "06P2"], [Mod36Keys.SOUP], ["n4"], [], []],
		["赠梨下锅", ["06S1", "06P2"], [], ["n4"], [], [3, 5]],
		["同种（赠梨 + 亲采梨）", ["06S1", "06P2"], [], ["n4"], [], [3, 6]],
		["先吃梨、开着熬汤", ["06S1", "06P2"], [], ["n4"], [6], [5, 4]],
		["先吃梨、关新留籽熬汤", ["06S1", "06P2"], [Mod36Keys.SEED], ["n4"], [6], [5, 4]],
		["名额已满（开）", ["06S1", "06P2"], [], ["n4", "n2"], [6, 5], [4, 7]],
		["名额已满（关新留籽）", ["06S1", "06P2"], [Mod36Keys.SEED], ["n4", "n2"], [6, 5], [4, 7]],
	]
	for c in cases:
		var p := P.open(c[1])
		for k in c[3]:
			p.search(String(k))
		var rec := Mod36Soup.fresh_rec()
		for u in c[4]:
			Mod36Soup.eat(p, Mod36Config.from({}), rec, int(u))
		var cfg := Mod36Config.without(c[2])
		var r := Mod36Soup.fight(p, cfg, rec, {"soup": c[5]})
		var b: Dictionary = r["brief"]
		var v := Mod36Soup.verdict(b)
		var act := "吃 %s；" % JSON.stringify(c[4]) if not (c[4] as Array).is_empty() else ""
		act += "熬 %s" % JSON.stringify(c[5]) if not (c[5] as Array).is_empty() else "不熬"
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [c[0], " ".join(c[1]), _off(cfg), act,
			"成" if String(r["why"]) == "" else "拒 " + String(r["why"]), _fates(p), JSON.stringify((p.record["p2"] as Dictionary).get("1", [])),
			JSON.stringify(rec["dropped"].map(func(x: Dictionary) -> String: return String(x["id"]))),
			"%d / %d" % [int(b["kinds"]), int(b["shield"])] if not b.is_empty() else "—（未开战）",
			("备好" if bool(b["ready"]) else "无") if not b.is_empty() else "—", "达成" if bool(v["met"]) else "未达成 " + String(v["why"])])
	out.append_array(["", "## 二、汤按本场快照结算（加留籽，梨 + 红果串下锅，原战斗 kit bare；定点 ÷10000）", "",
		"| 情形 | 06P1 | 开场盾 | 上限 | 首击前 / 后 | 汤 | 汤时已死 | 额外档 | 结束生命 |", "|---|---|---|---|---|---|---|---|---|"])
	var untriggered: Array[String] = []
	for key in D.ORDER:
		for with_p1 in [false, true]:
			var cards: Array = ["06S1", "06P2", "06P1"] if with_p1 else ["06S1", "06P2"]
			var p := P.open(cards)
			p.search("n4")
			var row: Dictionary = (D.CASES[key] as Dictionary).duplicate(true)
			row["kit"] = "bare"
			var b: Dictionary = Mod36Soup.fight(p, Mod36Config.from({}), Mod36Soup.fresh_rec(), {"soup": [6, 5], "row": row})["brief"]
			var o := D.play(key, with_p1)
			out.append("| %s | %s | %d | %s | %s / %s | %s | %s | %s | %s |" % [key, "有" if with_p1 else "无", int(b["shield"]), _fx(int(b["max"])),
				_fx(int(o["pre"])), _fx(int(o["after"])), _fx(int(b["soup"])) if int(b["soup"]) >= 0 else "未触发", "是" if bool(b["soup_dead"]) else "否",
				_fx(int(b["mix"])) if int(b["mix"]) >= 0 else "未触发", _fx(int(b["end"]))])
			if int(b["soup"]) < 0:
				untriggered.append("%s（%s 06P1）：%s" % [key, "有" if with_p1 else "无", "汤时已死" if bool(b["soup_dead"]) else "生命没低于一半"])
	out.append_array(["", "未触发：", ""])
	for u in untriggered:
		out.append("- " + u)
	print("\n".join(out))
	quit(0)


static func _off(cfg: Mod36Config) -> String:
	var k := cfg.off_keys()
	return "—" if k.is_empty() else " ".join(k)


static func _fates(p: P07GardenerSeedPractice) -> String:
	var parts: Array[String] = []
	for u in [4, 5, 6, 3]:
		var pc := p.piece(u)
		parts.append("手" if bool(pc["held"]) else String(pc["gone"]))
	return " / ".join(parts)


static func _fx(v: int) -> String:
	return String.num(float(v) / 10000.0, 2)
