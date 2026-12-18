## MOD-79 章末移交前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_79_carry.gd > table.md
## 开关清单与调用点；第 1 章各候选件（亲采 / 同种购买 / 自带 / 放下又拾回 / 只靠留籽 / 预览后出售）× 开关的预览与提交；
## 交成后第 2、3 章的计入与到期；关后不带件换章。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const CONFIGS := {"开": {}, "关": {"crop.hand_on": false}, "坏值": {"crop.hand_on": "x"}}
const CASES: Array[String] = ["亲采黑豆", "同种购买黑豆", "自带黑豆", "放下又拾回", "只靠留籽的蜜瓜", "预览后出售", "不带件"]


func _init() -> void:
	var out: Array[String] = ["# MOD-79 跨章作物的移交许可与到期（L2-11 演练；持 06S2 + 06P2，第 1 章搜 n2、n3、买 m1 黑豆）", "",
		"## 开关", "", "| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|---|"]
	for e in Mod79Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["card"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for p in Mod79Run.HOST_POINTS:
		out.append("- %s → `%s`" % [p["at"], p["use"]])
	for b in Mod79Carry.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append_array(["", "## 第 1 章末", "", "| 候选 | 开关 | 原服务 hand_on_look | 预览 | 提交 | 之后章 | 记下的移交 |", "|---|---|---|---|---|---|---|"])
	for cs in CASES:
		for cn in CONFIGS:
			var p := _setup()
			var cfg := Mod79Config.from(CONFIGS[cn])
			var u := _pick(p, cs)
			var orig := String(p.hand_on_look(u)["why"]) if u > 0 else "—"
			var lk := Mod79Carry.look(p, cfg, u)
			if cs == "预览后出售":
				p.sell(u)
			var r := Mod79Carry.end(p, cfg, Mod79Carry.fresh_rec(), {"req": "a", "stamp": Mod79Carry.stamp(p), "uid": u})
			out.append("| %s | %s | %s | %s | %s | %d | %s |" % [cs, cn, orig if orig != "" else "能", _w(lk["why"]), "换章" if bool(r["ok"]) else "拒：" + String(r["why"]), p.chapter(),
				str(p.record.get("s2", {})) if not (p.record.get("s2", {}) as Dictionary).is_empty() else "—"])
	out.append_array(["", "## 交成之后（第 1 章末交亲采黑豆）", "", "| 时点 | 开关 | 计入 | 到期 | 百草囊种类 | 同件再交 |", "|---|---|---|---|---|---|"])
	var q := _setup()
	var rec := Mod79Carry.fresh_rec()
	var v := _pick(q, "亲采黑豆")
	Mod79Carry.end(q, Mod79Config.from({}), rec, {"req": "a", "stamp": Mod79Carry.stamp(q), "uid": v})
	for cn in ["开", "关"]:
		var c := Mod79Carry.carried(q)
		out.append("| 第 2 章 | %s | %s | %s | %d | %s |" % [cn, "是" if bool(c["counts"]) else "否", "是" if bool(c["expired"]) else "否", int(q.pouch()["kinds"]), _w(Mod79Carry.look(q, Mod79Config.from(CONFIGS[cn]), v)["why"])])
	Mod79Carry.end(q, Mod79Config.from({"crop.hand_on": false}), rec, {"req": "b", "stamp": Mod79Carry.stamp(q), "uid": 0})
	var c3 := Mod79Carry.carried(q)
	out.append("| 第 3 章（关着不带件换章） | 关 | %s | %s | %d | %s |" % ["是" if bool(c3["counts"]) else "否", "是" if bool(c3["expired"]) else "否", int(q.pouch()["kinds"]), _w(Mod79Carry.look(q, Mod79Config.from({}), v)["why"])])
	out.append("")
	print("\n".join(out))
	quit(0)


static func _setup() -> P07GardenerSeedPractice:
	var p := P.open(["06S2", "06P2"])
	p.search("n2")
	p.search("n3")
	p.buy("m1", ["black_bean"])
	return p


static func _uid(p: P07GardenerSeedPractice, id: String, src: String) -> int:
	for pc in p.pieces():
		if String(pc["id"]) == id and (src == "" or String(pc["src"]) == src):
			return int(pc["uid"])
	return 0


static func _pick(p: P07GardenerSeedPractice, cs: String) -> int:
	match cs:
		"亲采黑豆", "预览后出售":
			return _uid(p, "black_bean", R.SRC_NATURAL)
		"同种购买黑豆":
			return _uid(p, "black_bean", R.SRC_SHOP)
		"自带黑豆":
			return _uid(p, "black_bean", "own")
		"放下又拾回":
			var u := _uid(p, "black_bean", R.SRC_NATURAL)
			p.go("n2")
			p.drop(u)
			p.pick(u)
			return u
		"只靠留籽的蜜瓜":
			var d := _uid(p, "honeydew", "")
			p.eat(d)
			return d
	return 0


static func _w(why: Variant) -> String:
	return "能" if String(why) == "" else String(why)
