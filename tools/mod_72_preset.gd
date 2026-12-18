## MOD-72 阵型背包预设前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_72_preset.gd > table.md
## 开关清单与调用点；a2_gear（持 02S1 / 02S3 / 02S4）× 背包改动（不动、卸斧、装回、同名换斧、换趟、旧档）× 开关，
## 列有效性、开场计划目标、实打的齐步 / 延后 / 接力行与结果；多格盾旋转；a2_edges 5 秒、6 秒边界。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
const GEAR := {"s1": ["sword", "axe"], "s3": "axe", "s3_sec": 0.5, "s4": ["axe", "sword"]}
const CONFIGS := {
	"全开": {},
	"关预设（= 原演练按件名取目标）": {"formation.preset": false},
	"关齐步（MOD-23）": {"layout.step": false},
}
const CASES: Array[String] = ["不动", "卸斧", "卸斧后装回", "同名换斧", "换趟", "旧档缺 rev"]


func _init() -> void:
	var out: Array[String] = ["# MOD-72 阵型背包预设与换件失效（L2-09 演练，马库斯 line 布局；a2_gear 持 02S1 / 02S3 / 02S4）", "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod72Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for p in Mod72Run.HOST_POINTS:
		out.append("- %s → `%s`" % [p["at"], p["use"]])
	for b in Mod72Flow.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append("")
	for cn in CONFIGS:
		var cfg := Mod72Config.from(CONFIGS[cn])
		out.append_array(["## %s（关：%s）" % [cn, ", ".join(cfg.off_keys()) if not cfg.off_keys().is_empty() else "无"], "",
			"| 背包 | 件数 | 整份 | 槽位 | 开场目标 s1 / s3 / s4 | 齐步 | 延后 | 接力 | 结束 / 敌剩血 |", "|---|---|---|---|---|---|---|---|---|"])
		for cs in CASES:
			var st := _case(cs)
			var chk := Mod72Preset.check(st["bag"], st["preset"])
			Mod72Flow.start(st, cfg)
			var plan: Dictionary = st["plan"]
			var r := Mod72Flow.fight(st)
			out.append("| %s | %d | %s | %s | %s | %d | %d | %d | %.1f 秒 / %d |" % [cs, Mod72Bag.count(st["bag"]), String(chk["whole"]) if String(chk["whole"]) != "" else "有效",
				_slots(chk), _targets(plan, r["keys"]), _n(r, "step"), _n(r, "stagger"), _n(r, "relay"), float(r["end"]) / 10000.0, int(round(float(r["foe_hp"]) / 10000.0))])
		out.append("")
	var orig := P.play("a2_gear")
	out.append_array(["## 对照：原演练 a2_gear（先选目标后卸斧）", "", "- 计划目标 %s；卸下 %s；齐步 %d、延后 %d、接力 %d" % [_targets(orig["plan"], orig["keys"]), str(orig["dropped"]),
		_n(orig, "step"), _n(orig, "stagger"), _n(orig, "relay")], ""])
	out.append_array(_turn())
	out.append_array(_edges())
	print("\n".join(out))
	quit(0)


static func _case(cs: String) -> Dictionary:
	var st := Mod72Flow.fresh("a2_gear", ["02S1", "02S3", "02S4"], Mod72Bag.fresh("line"))
	Mod72Flow.write(st, GEAR)
	match cs:
		"卸斧":
			Mod72Flow.bag_do(st, "unequip", "axe")
		"卸斧后装回":
			Mod72Flow.bag_do(st, "unequip", "axe")
			Mod72Flow.bag_do(st, "equip", "axe")
		"同名换斧":
			Mod72Flow.bag_do(st, "swap", "axe")
		"换趟":
			Mod72Bag.next_trip(st["bag"])
		"旧档缺 rev":
			(st["preset"] as Dictionary).erase("rev")
	return st


static func _slots(chk: Dictionary) -> String:
	var parts: Array[String] = []
	for s in chk["slots"]:
		parts.append("%s %s" % [s, String(chk["slots"][s]) if String(chk["slots"][s]) != "" else "✓"])
	return "、".join(parts) if not parts.is_empty() else "—"


static func _name(keys: Dictionary, uid: int) -> String:
	for k in keys:
		if int(keys[k]) == uid:
			return String(k)
	return "?" if uid != 0 else "—"


static func _targets(plan: Dictionary, keys: Dictionary) -> String:
	var s1: Array = plan.get("s1", [])
	var s4: Array = plan.get("s4", [])
	return "%s / %s / %s" % ["+".join(PackedStringArray(s1.map(func(u: Variant) -> String: return _name(keys, int(u))))) if not s1.is_empty() else "—",
		_name(keys, int(plan.get("s3", 0))), "→".join(PackedStringArray(s4.map(func(u: Variant) -> String: return _name(keys, int(u))))) if not s4.is_empty() else "—"]


static func _n(r: Dictionary, act: String) -> int:
	return (r["lines"] as Array).filter(func(l: Dictionary) -> bool: return String(l["act"]) == act).size()


## 多格盾：a1_hold（02S2 守线指鸢盾 2×3，加 02P2）
static func _turn() -> Array[String]:
	var out: Array[String] = ["## 多格盾旋转（a1_hold，02S2 → 鸢盾，另持 02P2）", "", "| 背包 | 修订 | 槽位 | 计划有守线 | 计划有盾阵 |", "|---|---|---|---|---|"]
	var st := Mod72Flow.fresh("a1_hold", ["02S2", "02P2"], Mod72Bag.fresh("line"))
	Mod72Flow.write(st, {"s2": "kite"})
	for step in [["原样", -1], ["转 1", 1], ["转回 0", 0]]:
		if int(step[1]) >= 0:
			Mod72Flow.bag_do(st, "turn", "kite", Vector2i.ZERO, int(step[1]))
		var lk := Mod72Flow.look(st, Mod72Config.from({}))
		out.append("| %s | %d | %s | %s | %s |" % [step[0], int(st["bag"]["rev"]), _slots(lk["check"]), "是" if lk["plan"].has("s2") else "否", "是" if lk["plan"].has("p2") else "否"])
	out.append("")
	return out


## a2_edges：主动目标失效（换剑）时被动的 5 秒、6 秒边界
static func _edges() -> Array[String]:
	var out: Array[String] = ["## 5 秒 / 6 秒边界（a2_edges，持 02P2、02P4、02S1、02S4）", "", "| 情形 | 齐步 / 接力 | 4.9 秒格挡 | 5.0 秒格挡 | 掩护时刻（秒） | 与只持被动的原演练逐事件相同 |", "|---|---|---|---|---|---|"]
	var base := P.play("a2_edges")
	for cs in ["预设有效", "换剑后（两槽 replaced）"]:
		var st := Mod72Flow.fresh("a2_edges", ["02P2", "02P4", "02S1", "02S4"], Mod72Bag.fresh("line"))
		Mod72Flow.write(st, {"s1": ["sword", "axe"], "s4": ["axe", "sword"]})
		if cs != "预设有效":
			Mod72Flow.bag_do(st, "swap", "sword")
		Mod72Flow.start(st, Mod72Config.from({}))
		var r := Mod72Flow.fight(st)
		var blocks := {}
		for h in r["taken"]:
			blocks[int(h["t"])] = int(h["block"])
		var covers: Array[String] = []
		for l in r["lines"]:
			if String(l["act"]) == "cover":
				covers.append("%.1f" % (float(l["t"]) / 10000.0))
		out.append("| %s | %d / %d | %s | %s | %s | %s |" % [cs, _n(r, "step"), _n(r, "relay"), str(int(round(float(blocks.get(49000, 0)) / 10000.0))), str(int(round(float(blocks.get(50000, 0)) / 10000.0))),
			"、".join(covers), "是" if String(r["sig"]) == String(base["sig"]) else "否"])
	out.append("")
	return out
