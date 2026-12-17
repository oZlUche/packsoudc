## MOD-18 万神院马库斯两项演练的开关表与路由表（真实目录行 + 可计数的窗口替身；不存档）：
##     godot --headless --path . --script res://tools/mod_18_practice.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_18/mod18_practice_keys.gd")
const R := preload("res://core/run/mod_18/mod18_practice_rules.gd")
const H := preload("res://core/run/mod_18/mod18_practice_host.gd")
const M := preload("res://core/run/p07/p07_pantheon_marcus.gd")
const G := preload("res://core/run/p07/p07_pantheon_groups.gd")
const PT := preload("res://tools/p07/p07_hunt_split.gd")

const SEED := 20261718


class Opener:
	var calls: Array = []
	var made: Array = []

	func open(_host: Node, id: StringName) -> Window:
		calls.append(id)
		var w := Window.new()
		made.append(w)
		return w


func run() -> void:
	var files := PT.user_files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var f := GameFlow.new()
	f.faith_defs = FaithDef.load_all()
	f.characters = GameFlow.load_characters()
	f.items = ItemDatabase.new()
	f.items.load_dir()
	f.meta = MetaState.new()
	f.settings = GameSettings.new()
	f.settings.earth_trial = true
	var uid0 := ItemInstance._next_uid
	print(table(f))
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := PT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _roles(f: GameFlow, res: Dictionary) -> String:
	var ids: Array[String] = []
	for r in R.rows(f, res, G.ROLES):
		ids.append(String(r["id"]))
	return ", ".join(ids) if not ids.is_empty() else "（无）"


static func table(f: GameFlow) -> String:
	var gk := K.GUARD_KEY
	var hk := K.HONOR_KEY
	var lines: Array[String] = ["## 角色组可见行（神明组各情形都同原版）", "", "| 情形 | 角色组可见 ID | 组 | 与原版一致 |", "|---|---|---|---|"]
	var cases := [
		["未配置", {}, {}], ["两项开", {gk: true, hk: true}, {}], ["只开协防", {gk: true, hk: false}, {}],
		["只开军功牌", {gk: false, hk: true}, {}], ["两项关", {gk: false, hk: false}, {}],
		["协防坏值", {gk: "on"}, {}], ["开发覆盖关军功牌", {}, {hk: false}], ["开发覆盖开（原配置关）", {gk: false}, {gk: true}]]
	for c in cases:
		var res := K.resolve(c[1], c[2])
		lines.append("| %s | %s | %s | %s |" % [c[0], _roles(f, res), ", ".join(R.groups(f, res).map(func(g: StringName) -> String: return String(g))),
			"是" if R.all_rows(f, res) == G.all_rows(f) else "否"])
	var on := K.resolve({gk: true, hk: true})
	var keep_chars := f.characters
	f.characters = keep_chars.filter(func(ch: CharacterDef) -> bool: return ch.id != M.CHAR) as Array[CharacterDef]
	lines.append("| 两项开 · 马库斯移除 | %s | %s | — |" % [_roles(f, on), ", ".join(R.groups(f, on).map(func(g: StringName) -> String: return String(g)))])
	f.characters = keep_chars
	var keep_faith := f.faith_defs
	f.faith_defs = {}
	lines.append("| 两项开 · 神的定义全没（改信对照） | %s | %s | — |" % [_roles(f, on), ", ".join(R.groups(f, on).map(func(g: StringName) -> String: return String(g)))])
	f.faith_defs = keep_faith
	lines.append_array(["", "## 进入与返回（窗口替身计数）", "", "| 步骤 | 结果 | 打开服务调用 | 样本 | 回焦 |", "|---|---|---|---|---|"])
	var op := Opener.new()
	var h := H.new(f, {}, {}, op.open)
	var steps := [
		["开协防", func() -> Array: return _o(h, M.GUARD)], ["再按军功牌（开着）", func() -> Array: return _o(h, M.HONOR)],
		["关窗", func() -> Array: return ["", "", "", String(h.close())]],
		["开军功牌", func() -> Array: return _o(h, M.HONOR)], ["窗里关掉军功牌后关窗", func() -> Array:
			h.cfg = {hk: false}
			return ["", "", "", String(h.close())]],
		["恢复开关", func() -> Array:
			h.cfg = {}
			return ["不重开", "", "", ""]],
		["关协防后按旧按钮", func() -> Array:
			h.cfg = {gk: false}
			var r := _o(h, M.GUARD)
			h.cfg = {}
			return r],
		["缺打开服务", func() -> Array: return [String(H.new(f, {}, {}, Callable()).open(null, M.GUARD)["why"]), "", "", ""]],
		["开协防 → 目录整个关 → 关窗", func() -> Array:
			_o(h, M.GUARD)
			f.settings.earth_trial = false
			var to := String(h.close())
			f.settings.earth_trial = true
			return ["ok", "", M.AT[M.GUARD], to if to != "" else "（回上级）"]]]
	for s in steps:
		var before := op.calls.size()
		var r: Array = (s[1] as Callable).call()
		lines.append("| %s | %s | %s | %s | %s |" % [s[0], r[0], str(op.calls.size() - before), r[2], r[3]])
	for i in 2:
		for id in [M.GUARD, M.HONOR]:
			var before := op.calls.size()
			var r := _o(h, id)
			lines.append("| 第 %d 轮 %s | %s | %d | %s | %s |" % [i + 1, id, r[0], op.calls.size() - before, r[2], String(h.close())])
	lines.append("\n打开次数：%s" % str(h.opens))
	for w in op.made:
		if is_instance_valid(w):
			(w as Window).free()
	return "\n".join(lines)


static func _o(h: Mod18PracticeHost, id: StringName) -> Array:
	var r := h.open(null, id, R.visible_ids(h.flow, h.res()))
	return ["ok" if bool(r["ok"]) else String(r["why"]), "", M.AT.get(id, "") if bool(r["ok"]) else "", ""]
