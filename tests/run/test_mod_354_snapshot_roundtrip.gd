## MOD-354：探索快照与装备重建（通用开局走多步；本卡临时目录 user://test_mod354/）
extends RefCounted

const Q := preload("res://core/run/mod_354/mod354_snapshot_roundtrip.gd")
const C := preload("res://tests/battle/test_calibration.gd")
const DIR := "user://test_mod354"
const SEEDS := [1, 2, 3]


static func wipe() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for d in DirAccess.get_directories_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(d))
	for f in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(DIR)


static func fresh_items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 固定对手：皮包 + 棍子
static func foe(items: ItemDatabase) -> CombatantSpec:
	return CalibrationRecorder.compile({"board_size": [8, 6], "requires_bag": true,
		"layout": [{"id": "bag_leather", "origin": [0, 0], "rot": 0}, {"id": "club", "origin": [0, 0], "rot": 0}]}, items)


static func start() -> Array:
	var c := C._content()
	var kit: Array[StringName] = c.loadouts[0].items if not c.loadouts.is_empty() else [&"bag_leather", &"knife"] as Array[StringName]
	return [c, C._start(c, kit)]


## 把一件不是包、没钉的道具转个向（原位转，放不下就挪到第一个能放的地方）；返回是否变了
static func turn_one(run: RunState) -> bool:
	for inst in run.board.items():
		var it := inst as ItemInstance
		if it.def.is_bag or it.is_pinned() or it.def.cells_rotated(1) == it.def.cells_rotated(0):
			continue
		var at := it.origin
		var rot := it.rotation
		var got := run.board.remove(it.uid)
		if got == null:
			continue
		for r in [1, 2, 3]:
			var nr: int = (rot + int(r)) % 4
			if it.def.cells_rotated(nr) != it.def.cells_rotated(rot) and run.board.place(got, at, nr):
				return true
		var spot := run.board.find_first_fit(got.def, true)
		if not spot.is_empty() and int(spot.get("rot", 0)) != rot and run.board.place(got, spot["origin"], int(spot["rot"])):
			return true
		run.board.place(got, at, rot)
	return false


## 拿掉一件不是包、没钉的道具（换装：下一步再记就少它）；返回拿掉的定义 id
static func take_one(run: RunState) -> String:
	for inst in run.board.items():
		var it := inst as ItemInstance
		if not it.def.is_bag and not it.is_pinned():
			if run.board.remove(it.uid) != null:
				return String(it.def.id)
	return ""


static func run_walk(t: TestCase) -> void:
	t.begin("MOD-354 · 通用开局走多步：每步记一行，新读的库读回后物品、朝向、位置、基线、参战顺序、同种子结果都一致；换装、旋转、跨步再存")
	wipe()
	var got := start()
	var run: RunState = got[1]
	t.not_null(run, "开局")
	if run == null:
		return
	var rec := CalibrationRecorder.new(DIR.path_join("snapshots.jsonl"), DIR.path_join("runs.jsonl"))
	var items := fresh_items()
	var enemy := foe(items)
	var w := Q.write(run, rec)
	t.check(bool(w["ok"]) and bool(w["landed"]) and bool(w["honest"]), "第 0 步写成、真的落盘")
	t.check(bool(w["board_same"]), "写不动源棋盘")
	var cmp := Q.compare(run, w["row"], items, enemy, SEEDS)
	t.eq(cmp["diff"], [], "第 0 步读回一致")
	t.eq((cmp["fights"] as Array).size(), SEEDS.size(), "三个种子都打了")
	var turned := false
	var taken := ""
	var steps := 0
	for i in 5:
		if run.is_over():
			break
		var moves := run.travel.available_moves()
		if moves.is_empty() or not run.step_to(moves[0]):
			break
		run.close_sessions()
		steps += 1
		if i == 1:
			turned = turn_one(run)
		if i == 3:
			taken = take_one(run)
		var wi := Q.write(run, rec)
		t.check(bool(wi["landed"]) and bool(wi["honest"]) and bool(wi["board_same"]), "第 %d 步写成" % steps)
		var ci := Q.compare(run, wi["row"], items, enemy, SEEDS)
		t.eq(ci["diff"], [], "第 %d 步读回一致" % steps)
	t.check(steps >= 4, "走了 %d 步" % steps)
	t.check(turned, "中途转了一件")
	t.check(taken != "", "中途拿掉一件（%s）" % taken)
	var all := CalibrationRecorder.read_all(rec.path)
	t.eq(all.size(), steps + 1, "每步一行")
	t.eq(rec.written, steps + 1, "计数一致")
	var first: Dictionary = all[0]
	var last: Dictionary = all[all.size() - 1]
	t.check(JSON.stringify(first["layout"]) != JSON.stringify(last["layout"]), "跨步再存：首末两行装备不同")
	var again := Q.compare(run, last, fresh_items(), enemy, SEEDS)
	t.eq(again["diff"], [], "再读一份库：最后一行仍等于现在的装备")
	var stale := Q.compare(run, first, items, enemy, SEEDS)
	t.check((stale["diff"] as Array).has("items"), "旧行不等于现在的装备（比对不是空过）")
	wipe()


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-354 · 写不成：原记录器返回 false、行数与计数不涨，不伪报；源棋盘不变")
	wipe()
	var got := start()
	var run: RunState = got[1]
	if run == null:
		t.check(false, "开局")
		return
	var held := DIR.path_join("snapshots.jsonl")
	DirAccess.make_dir_recursive_absolute(held)     # 文件位置被目录占住
	var rec := CalibrationRecorder.new(held, DIR.path_join("runs.jsonl"))
	var w := Q.write(run, rec)
	t.eq([w["ok"], w["landed"], w["honest"]], [false, false, true], "没写成、也没说写成")
	t.eq([w["written_before"], w["written_after"]], [0, 0], "计数不涨")
	t.check(bool(w["board_same"]), "源棋盘不变")
	t.eq(Q.write(null, rec)["ok"], false, "没有对局：不写")
	wipe()


static func run_empty_and_old(t: TestCase) -> void:
	t.begin("MOD-354 · 空棋盘与旧行缺项：缺的字段列出并用原默认值读回")
	wipe()
	var got := start()
	var run: RunState = got[1]
	if run == null:
		t.check(false, "开局")
		return
	var items := fresh_items()
	for pass_ in 2:
		for inst in run.board.items():
			var it := inst as ItemInstance
			if it.is_pinned() or (it.def.is_bag and pass_ == 0):
				continue
			run.board.remove(it.uid)
	var pinned := run.board.items().size()
	var rec := CalibrationRecorder.new(DIR.path_join("snapshots.jsonl"), DIR.path_join("runs.jsonl"))
	var w := Q.write(run, rec)
	t.check(bool(w["landed"]), "清空后照样写一行")
	t.eq((w["row"]["layout"] as Array).size(), pinned, "layout 只剩随身之物（%d 件）" % pinned)
	t.eq(Q.compare(run, w["row"], items, foe(items), SEEDS)["diff"], [], "空棋盘读回一致")
	var old := {"version": "old", "steps": 3}
	var back := Q.reread(old, items)
	t.eq((back["missing"] as Dictionary).keys(), ["board_size", "requires_bag", "layout", "baseline"], "缺四项")
	t.eq([back["placed"], back["order"]], [[], []], "没有棋盘：读回空")
	t.eq(back["baseline"], Q.reread({"baseline": {}}, items)["baseline"], "没有基线：用默认基线")
	var partial := (w["row"] as Dictionary).duplicate(true)
	partial.erase("requires_bag")
	t.eq((Q.reread(partial, items)["missing"] as Dictionary).keys(), ["requires_bag"], "只缺 requires_bag")
	wipe()


static func run_dropped_row(t: TestCase) -> void:
	t.begin("MOD-354 · 读回摆不回原位的行：如实报挪了 / 丢了 / 认不得几件，比对不通过")
	wipe()
	var got := start()
	var run: RunState = got[1]
	if run == null:
		t.check(false, "开局")
		return
	var items := fresh_items()
	var row := CalibrationRecorder.snapshot(run)
	var lay: Array = row["layout"]
	var extra := (lay[lay.size() - 1] as Dictionary).duplicate(true)
	lay.append(extra)
	var back := Q.reread(row, items)
	t.eq([back["moved"] + back["dropped"], back["unknown"]], [1, 0], "重叠的那件不在原位（原读回自动找位或丢掉，不报）")
	t.check((Q.compare(run, row, items)["diff"] as Array).has("items"), "比对报物品不一致")
	lay.append({"id": "no_such_item", "origin": [0, 0], "rot": 0})
	t.eq(Q.reread(row, items)["unknown"], 1, "认不得的件：原读回跳过，这里记一条")
	var clean := Q.reread(CalibrationRecorder.snapshot(run), items)
	t.eq([clean["moved"], clean["dropped"], clean["unknown"]], [0, 0, 0], "正常行：全在原位")
	wipe()
