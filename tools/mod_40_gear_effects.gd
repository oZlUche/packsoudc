## MOD-40 预查装备的护盾与直伤前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_40_gear_effects.gd > table.md
## 一：T32 四态 × 四种开关（盾 / 增幅、入选集合）。二：五件抢四个位与补位。三：space 三态。
## 四：开战回执（授予、实吸收、直伤、同布局无牌对照、锁定重发）。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")
const S := Mod40Keys.SHIELD
const D := Mod40Keys.HIT
const OFFS := [[], [S], [D], [S, D]]


func _init() -> void:
	var out: Array[String] = ["# MOD-40 预查装备的护盾与直伤前后表（L2-12 预查演练与原战斗；持 08P1 numeric + 08P3）", "",
		"## 一、T32 四态", "", "| 状态 | 全开 盾 / 增幅 | 关盾 | 关直伤 | 双关 | 08P1 入选（演练 uid→实例） | 08P3 入选 | 溢出 |", "|---|---|---|---|---|---|---|---|"]
	var p := P07AppraiserCheckPractice.open(T.CARDS, {"cat": "numeric"})
	for key in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(key), [0])
	out.append(_row("加工前", p))
	p.process(p.uid_of(T.OLD))
	out.append(_row("甲已加工", p))
	p.next_chapter()
	p.unequip(p.uid_of(T.OLD))
	p.equip(p.uid_of(T.NEW))
	out.append(_row("换未查丙", p))
	p.check(p.uid_of(T.NEW), [0])
	out.append(_row("丙预查后", p))
	out.append_array(["", "## 二、五件抢四个位（fresh 样本再查 kite、plate）", "", "| 步 | 全开 盾 / 增幅 | 关盾 | 关直伤 | 双关 | 08P1 入选 | 08P3 入选 | 溢出 |", "|---|---|---|---|---|---|---|---|"])
	var q := T.start_practice(T.S_FRESH)
	q.check(q.uid_of("kite"), [1])
	q.check(q.uid_of("plate"), [1])
	out.append(_row("五件预查", q))
	var first := int(Mod40Gear.look(q, Mod40Config.from({}))["p1"]["rows"][0])
	Mod40Gear.wear(q, Mod40Config.from({}), first, false)
	out.append(_row("卸 %s（%d）后补位" % [_key(q, first), first], q))
	out.append_array(["", "## 三、space 三态（08P1 space，sw_b 槽 0、kite 槽 1 已查）", "", "| 布局 | 全开 盾 / 增幅 | 关盾 | 关直伤 | 双关 | 08P1 入选 | 08P3 入选 | 溢出 |", "|---|---|---|---|---|---|---|---|"])
	var sp := T.start_practice(T.S_SPACE)
	for lay in ["edge", "inner", "crowded"]:
		sp.set_layout(lay)
		out.append(_row(lay, sp))
	out.append_array(["", "## 四、开战回执（丙预查后；定点 ÷10000）", "", "| 开战号 | 开关 | 授予盾 | 实吸收 | 增幅 | 直伤 | 同布局无牌直伤 | 增幅命中次数 | 命中 | 重发 |", "|---|---|---|---|---|---|---|---|---|---|"])
	var rec := Mod40Gear.fresh_rec()
	var i := 0
	for off in OFFS:
		i += 1
		out.append(_fight(Mod40Gear.fight(p, Mod40Config.without(off), rec, "f%d" % i), off))
	out.append(_fight(Mod40Gear.fight(p, Mod40Config.without([S, D]), rec, "f1"), [S, D]))
	print("\n".join(out))
	quit(0)


static func _key(p: P07AppraiserCheckPractice, uid: int) -> String:
	return String(p.piece(uid).get("key", str(uid)))


static func _row(name: String, p: P07AppraiserCheckPractice) -> String:
	var cols: Array[String] = []
	for off in OFFS:
		var l := Mod40Gear.look(p, Mod40Config.without(off))
		cols.append("%d / %d%%" % [int(l["shield"]), int(l["pct"])])
	var l0 := Mod40Gear.look(p, Mod40Config.from({}))
	var inst: Dictionary = l0["inst"]
	var named := func(rows: Array) -> String:
		var a: Array[String] = []
		for u in rows:
			a.append("%s(%d→%d)" % [_key(p, int(u)), int(u), int(inst.get(int(u), 0))])
		return " ".join(a) if not a.is_empty() else "—"
	var over: Array = (l0["p1"]["over"] as Array).duplicate()
	for u in l0["p3"]["over"]:
		if not over.has(u):
			over.append(u)
	return "| %s | %s | %s | %s | %s | %s | %s | %s |" % [name, cols[0], cols[1], cols[2], cols[3], named.call(l0["p1"]["rows"]), named.call(l0["p3"]["rows"]),
		named.call(over) + ("（四个位已满）" if not over.is_empty() else "")]


static func _fx(v: int) -> String:
	return String.num(float(v) / 10000.0, 2)


static func _fight(r: Dictionary, off: Array) -> String:
	return "| %s | %s | %d | %s | %d%% | %s | %s | %s | %d | %s |" % [r["id"], "—" if off.is_empty() else " ".join(off), int(r["granted"]), _fx(int(r["absorbed"])),
		int(r["pct"]), _fx(int(r["dealt_with"])), _fx(int(r["dealt_plain"])), str(int(r["boosted"])), int(r["hits"]), "是（锁定结果）" if bool(r["replay"]) else "否"]
