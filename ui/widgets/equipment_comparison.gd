## Q112：只在主动固定后保留数值副本。棋盘和战斗规则不写回。
extends RefCounted

const Snapshot := preload("res://core/run/equipment_snapshot.gd")
const Changes := preload("res://core/run/equipment_changes.gd")
const KEYS := ["dps", "cost", "regen", "hp", "weight", "free"]
const ZH := ["预估 DPS", "每秒耗耐", "每秒回耐", "生命上限", "负重", "余格"]
const EN := ["Est. DPS", "Stamina use/s", "Regen/s", "Max HP", "Weight", "Free cells"]

var baseline := {}


func toggle(spec: CombatantSpec, run: RunState) -> void:
	if baseline.is_empty():
		baseline = Snapshot.capture(spec, run)
	else:
		baseline.clear()


func describe(spec: CombatantSpec, run: RunState) -> String:
	var en := UiText.lang == "en"
	if baseline.is_empty():
		return "Click DPS to pin this loadout for comparison." if en else "点击 DPS 固定当前装备，换装后在此比较。"
	var current := Snapshot.capture(spec, run)
	if current.is_empty():
		return ""
	var rows := PackedStringArray()
	rows.append("Pinned → current · click DPS to clear" if en else "固定时 → 当前　·　点击 DPS 清除比较")
	for i in KEYS.size():
		var key: String = KEYS[i]
		var fmt := "%.1f" if i < 3 else "%.0f"
		var a := fmt % baseline.numbers[key]
		var b := fmt % current.numbers[key]
		var arrow := "=" if a == b else ("↑" if b.to_float() > a.to_float() else "↓")
		rows.append("%s  %s → %s  %s" % [EN[i] if en else ZH[i], a, b, arrow])
	var delta := Changes.changes(baseline, current)
	for side in ["removed", "added"]:
		var names: Dictionary = baseline.names if side == "removed" else current.names
		var mark := "−" if side == "removed" else "+"
		for uid in delta[side]:
			rows.append("%s %s" % [mark, _item(names, uid)])
		for edge: Vector2i in delta["lost" if side == "removed" else "gained"]:
			rows.append("%s %s ↔ %s" % [mark, _item(names, edge.x), _item(names, edge.y)])
	rows.append("Static estimates only. ↔ link. Triggers depend on combat." if en else "静态估算，↔ 表示联动。触发效果以实战为准。")
	return "\n".join(rows)


static func _item(names: Dictionary, uid: int) -> String:
	return "%s #%d" % [String(names[uid]).replace("[", "[lb]"), uid]
