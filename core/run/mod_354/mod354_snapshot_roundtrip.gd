## MOD-354：探索快照与装备重建。对照 [method CalibrationRecorder.snapshot] / [method CalibrationRecorder.record] /
## [method CalibrationRecorder.read_all] / [method CalibrationRecorder.board_of] / [method CalibrationRecorder.baseline_of] /
## [method CalibrationRecorder.compile]：每一步把棋盘上实际的装备（编号、定义、落点、朝向、钉没钉）记下，
## 用原记录器写一行，再用一份新读的物品库从文件读回、摆回、编译，逐件比对；同一个对手、同一个种子再各打一场比结果。
## 写不成时如实报失败（行数不变、计数不涨）；旧行缺的字段列出来，并写明读回时用了什么默认值。
## 不改记录器、不改源棋盘（前后逐件核对）；文件只写调用方给的路径。正式宿主、界面与导出归一线。
class_name Mod354SnapshotRoundtrip
extends RefCounted

## 读回需要的字段与缺了时原读回用的默认值
const DEFAULTS := {"board_size": [8, 6], "requires_bag": true, "layout": [], "baseline": {}}


## 这一刻棋盘上实际的装备：[{uid, id, origin: [x, y], rot, pinned, bag}]，按原 [method CalibrationRecorder.layout_of] 的顺序
## （包、随身之物、其他）；同一格同一件只出现一次
static func live(run: RunState) -> Array:
	var out: Array = []
	if run == null or run.board == null:
		return out
	var by_key := {}
	for inst in run.board.items():
		var it := inst as ItemInstance
		var key := "%s@%d,%d/%d" % [it.def.id, it.origin.x, it.origin.y, it.rotation]
		(by_key.get_or_add(key, []) as Array).append(it)
	for row in CalibrationRecorder.layout_of(run.board):
		var r := row as Dictionary
		var at: Array = r.get("origin", [0, 0])
		var key := "%s@%d,%d/%d" % [r.get("id", ""), int(at[0]), int(at[1]), int(r.get("rot", 0))]
		var list: Array = by_key.get(key, [])
		var it: ItemInstance = list.pop_front() if not list.is_empty() else null
		out.append({"uid": it.uid if it != null else 0, "id": String(r.get("id", "")), "origin": [int(at[0]), int(at[1])],
			"rot": int(r.get("rot", 0)), "pinned": it != null and it.is_pinned(), "bag": it != null and it.def.is_bag})
	return out


## 源棋盘的指纹（编号 + 定义 + 落点 + 朝向 + 状态），用来核「源棋盘不变」
static func fingerprint(run: RunState) -> String:
	if run == null or run.board == null:
		return ""
	var rows: Array = []
	for inst in run.board.items():
		var it := inst as ItemInstance
		rows.append([it.uid, String(it.def.id), it.origin.x, it.origin.y, it.rotation, it.state])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return JSON.stringify([run.board.size.x, run.board.size.y, run.board.requires_bag, rows])


## 文件里有几行（空行不算）；没有文件 = 0
static func line_count(file: String) -> int:
	if not FileAccess.file_exists(file):
		return 0
	var n := 0
	for line in FileAccess.get_file_as_string(file).split("\n"):
		if line.strip_edges() != "":
			n += 1
	return n


## 用原记录器记一行并核实。返回 {ok（原 record 的返回）, lines_before, lines_after, written_before, written_after,
## landed（文件真的多了一行，且最后一行 = 这一刻的快照）, honest（ok 与 landed 一致）, board_same（源棋盘不变）, row}
static func write(run: RunState, rec: CalibrationRecorder) -> Dictionary:
	var print_before := fingerprint(run)
	var before := line_count(rec.path)
	var wb := rec.written
	var want := CalibrationRecorder.snapshot(run) if run != null and run.board != null else {}
	var ok := rec.record(run)
	var after := line_count(rec.path)
	var rows := CalibrationRecorder.read_all(rec.path) if after > before else ([] as Array[Dictionary])
	var last: Dictionary = rows[rows.size() - 1] if not rows.is_empty() else {}
	var landed: bool = after == before + 1 and not last.is_empty() and JSON.stringify(last, "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(want)), "", true)
	return {"ok": ok, "lines_before": before, "lines_after": after, "written_before": wb, "written_after": rec.written,
		"landed": landed, "honest": ok == landed and (rec.written == wb + 1) == ok, "board_same": fingerprint(run) == print_before, "row": last}


## 一行缺了哪些读回字段，读回时实际用的值
static func missing(row: Dictionary) -> Dictionary:
	var out := {}
	for k in DEFAULTS:
		if not row.has(k):
			out[k] = DEFAULTS[k]
	return out


## 读回一行：摆回、基线、编译。[param items] 用一份新读的库（等于新进程读回）。
## 返回 {placed: [{id, origin, rot}], moved（原位放不下、被自动挪了的条数）, dropped（没摆上的条数）, unknown（认不得的条数）, baseline: {stat → 值}, order: [def_id…], max_hp, spec, missing}
static func reread(row: Dictionary, items: ItemDatabase) -> Dictionary:
	var keep_uid := ItemInstance._next_uid
	var board := CalibrationRecorder.board_of(row, items)
	var pinned := CalibrationRecorder.layout_of(board)
	var base := CalibrationRecorder.baseline_of(row)
	var stats := {}
	for k in base.base_stats:
		stats[String(k)] = float(base.base_stats[k])
	var spec := CalibrationRecorder.compile(row, items)
	var order: Array = []
	for it in spec.items:
		order.append(String((it as CompiledItem).def_id))
	ItemInstance._next_uid = keep_uid
	var placed: Array = pinned.map(func(r): return {"id": String(r["id"]), "origin": [int(r["origin"][0]), int(r["origin"][1])], "rot": int(r["rot"])})
	# 原 place_layout 记的位置放不下会自动找位（try_add），找不到就丢：逐条核「还在原位」「挪了」「丢了」「认不得」
	var at_spot := {}
	for r in placed:
		at_spot[JSON.stringify(r)] = int(at_spot.get(JSON.stringify(r), 0)) + 1
	var moved := 0
	var unknown := 0
	var listed := 0
	for e in row.get("layout", []) if row.get("layout", []) is Array else []:
		if not (e is Dictionary):
			continue
		if items.get_def(StringName(String((e as Dictionary).get("id", "")))) == null:
			unknown += 1
			continue
		listed += 1
		var at: Array = (e as Dictionary).get("origin", [0, 0])
		var key := JSON.stringify({"id": String(e.get("id", "")), "origin": [int(at[0]), int(at[1])], "rot": int(e.get("rot", 0))})
		if int(at_spot.get(key, 0)) > 0:
			at_spot[key] = int(at_spot[key]) - 1
		else:
			moved += 1
	var dropped := listed - placed.size()
	return {"placed": placed, "moved": moved - dropped, "dropped": dropped, "unknown": unknown,
		"baseline": stats, "order": order, "max_hp": spec.max_hp, "spec": spec, "missing": missing(row)}


## 这一刻的实际参战输入（不经文件）：源棋盘 + 玩家基线，编译口径同原 compile（不带套装与 buff）
static func live_input(run: RunState) -> Dictionary:
	var keep_uid := ItemInstance._next_uid
	var base := run.player_baseline if run.player_baseline != null else CombatantBaseline.default_baseline()
	var input := CompileInput.of(base)
	input.faith = FaithState.assembled_tag(run.board)
	var spec := BattleCompiler.compile(run.board, input)
	var order: Array = []
	for it in spec.items:
		order.append(String((it as CompiledItem).def_id))
	var stats := {}
	for k in base.base_stats:
		stats[String(k)] = float(base.base_stats[k])
	ItemInstance._next_uid = keep_uid
	return {"order": order, "max_hp": spec.max_hp, "spec": spec, "baseline": stats}


## 同一个对手、同一个种子打一场：{winner, duration, events}
static func fight(me: CombatantSpec, foe: CombatantSpec, seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var r := BattleSim.run(me, foe, rng, BattleSim.DEFAULT_TIME_LIMIT)
	return {"winner": r.winner, "duration": r.duration, "events": r.log.size()}


## 实际装备与读回逐项比：{items（id + 落点 + 朝向，按顺序）, baseline, order（参战顺序）, max_hp, fights（各种子结果）, same, diff: [文字…]}
static func compare(run: RunState, row: Dictionary, items: ItemDatabase, foe: CombatantSpec = null, seeds: Array = []) -> Dictionary:
	var now := live(run).map(func(r): return {"id": r["id"], "origin": r["origin"], "rot": r["rot"]})
	var back := reread(row, items)
	var mine := live_input(run)
	var diff: Array = []
	var same_items: bool = JSON.stringify(now) == JSON.stringify(back["placed"])
	if not same_items:
		diff.append("items")
	var same_base: bool = JSON.stringify(_sorted(mine["baseline"])) == JSON.stringify(_sorted(back["baseline"]))
	if not same_base:
		diff.append("baseline")
	var same_order: bool = mine["order"] == back["order"]
	if not same_order:
		diff.append("order")
	if int(mine["max_hp"]) != int(back["max_hp"]):
		diff.append("max_hp")
	var fights: Array = []
	if foe != null:
		for s in seeds:
			var a := fight(mine["spec"], foe, int(s))
			var b := fight(back["spec"], foe, int(s))
			fights.append({"seed": int(s), "live": a, "back": b, "same": a == b})
			if a != b and not diff.has("fight"):
				diff.append("fight")
	return {"items": same_items, "baseline": same_base, "order": same_order, "fights": fights, "same": diff.is_empty(), "diff": diff,
		"live_order": mine["order"], "back_order": back["order"], "missing": back["missing"], "moved": back["moved"], "dropped": back["dropped"], "unknown": back["unknown"]}


static func _sorted(d: Dictionary) -> Array:
	var keys: Array = d.keys()
	keys.sort()
	return keys.map(func(k): return [k, snappedf(float(d[k]), 0.0001)])
