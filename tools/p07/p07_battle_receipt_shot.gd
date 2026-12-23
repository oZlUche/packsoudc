extends SceneTree
## P07-L1-15 截图（隔离存档 `user://p07_battle_receipt_shot*`，候选开关在本工具里打开，不改设置文件）：种子 38 出发，一步步走到最近的战斗点开战 →
## 1 战果看完进战利品页：玩家棋盘下、三张签上一行「金币图 + 余额　本战 +N　已入账」→ 2 再花 10：只改余额 →
## 3 构造：九列十行的遗物（尸体换成 9×10，测滚动与签的位置）→ 4 构造：七列 →
## 5 收起后从地图再开这具尸体：只见余额 → 6 新开一局打同一场，构造无物可搜（战利品页拿掉）：战果页看完，「继续」右边写余额与本战。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_battle_receipt_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_battle_receipt_shot"
const STEPS := ["loot", "spent", "nine", "seven", "reopen", "battle"]
## 填尸体用的几件（构造：只为把格子占满看排版）
const FILL := [&"longsword", &"shortsword", &"knife", &"bandage", &"leather_bag", &"small_bag"]
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _run: RunState
var _step := 0
var _id := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_receipt_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


## 新开一局走到最近的战斗点开战（排到战果页），返回成没成
func _fight(tag: String) -> bool:
	if _g != null and is_instance_valid(_g):
		_g.free()
	_g = Formal.game(root, PREFIX + tag)
	_flow = _g.flow
	UiText.lang = lang     # 游戏建好以后、出发之前再切
	_flow.settings.earth_trial = true
	_flow.settings.p07_faith_runs = true
	_flow.settings.p07_battle_coins = true
	_flow.settings.p07_encounter = true
	for c in ["free_mode_map", "level_pick"]:
		if not _flow.meta.coach_seen.has(c):
			_flow.meta.coach_seen.append(c)
	_run = Formal.depart(_g, 38)
	if _run == null or not _flow.pick_spawn(7):
		return false
	if _run.chapter != null and _run.chapter.coach_for(&"battle") != &"":
		_flow.meta.coach_seen.append(String(_run.chapter.coach_for(&"battle")))
	var tough := _run.player_baseline.duplicate() as CombatantBaseline     # 只保证打赢，不碰钱
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	_run.player_baseline = tough
	var dist := MapNavigator.distance_map(_run.map, _run.travel.current_id)
	var target := -1
	for id in _run.map.node_ids():
		var n := _run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id) and (target < 0 or int(dist[id]) < int(dist[target])):
			target = id
	var back := MapNavigator.distance_map(_run.map, target)
	var guard := 0
	while _run.travel.current_id != target and guard < 12:
		guard += 1
		var cur := _run.travel.current_id
		var next := -1
		for mv in MapNavigator.available_moves(_run.map, cur):
			if back.has(mv) and int(back[mv]) < int(back.get(cur, 999)) and (next < 0 or int(back[mv]) < int(back[next])):
				next = mv
		if next < 0 or not _flow.step_to(next):
			return false
		if next != target:
			Support.settle(_flow)
	_run.wallet.balance = 88
	_flow.start_battle()
	_id = String(P07BattleReceipt.current(_run).get("id", ""))
	print("FIGHT node=", target, " receipt=", P07BattleReceipt.current(_run))
	return true


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		if not _fight(""):
			print("FAIL fight")
			quit(1)
			return true
	if _f < 30 or _f % 15 != 0:
		return false
	if _step >= STEPS.size():
		print("DONE ", lang, " ", tier)
		quit(0)
		return true
	var s: String = STEPS[_step]
	_step += 1
	_do(s, _step)
	return false


## 构造：尸体换成 [param cols]×[param rows]，占满一部分格子，按这一笔还在展示（已入账）重开战利品页
func _corpse(cols: int, rows: int) -> void:
	if _flow.screen == GameFlow.Screen.LOOT:
		_flow._go(GameFlow.Screen.MAP)
	var box := GridInventory.new(Vector2i(cols, rows), 0, false)
	var at := 0
	for i in 40:
		var def := _run.items.get_def(FILL[i % FILL.size()])
		if def == null:
			continue
		var inst := ItemInstance.create(def)
		var placed := false
		while not placed and at < cols * rows:
			placed = box.place(inst, Vector2i(at % cols, floori(float(at) / cols)))
			at += 1
	_run.pending_loot = box
	var row := P07BattleReceipt._find(_run, _id)
	if not row.is_empty():
		row["state"] = P07BattleReceipt.PAID     # 构造：这一笔还在展示（只为看这一屏的排版）
	_flow._go(GameFlow.Screen.LOOT, {"container": box, "receipt": _id})


func _do(s: String, n: int) -> void:
	match s:
		"loot":
			var battle = _g.overlay()
			if battle != null and battle.has_method("receipt_row"):
				battle._view.skip_to_end()
				print("BATTLE row=", battle.receipt_row() != null, " queued_loot=", _flow.queued(GameFlow.Screen.LOOT))
				battle.proceed()
		"spent":
			_run.wallet.spend(10, &"shop")
		"nine":
			_corpse(9, 10)
		"seven":
			_corpse(7, 6)
		"reopen":
			_flow._go(GameFlow.Screen.MAP)
			_flow.reopen_node()
		"battle":
			_fight("_b")
			_flow._queue = _flow._queue.filter(func(e: Dictionary) -> bool: return int(e["screen"]) != GameFlow.Screen.LOOT)     # 构造：无物可搜
			_run.pending_loot = null
			var battle = _g.overlay()
			if battle != null and battle.has_method("receipt_row"):
				battle._view.skip_to_end()
	await process_frame
	await process_frame
	var page = _g.overlay()     # QA-Battle-Receipt：等两帧刷新后再读，日志与截图同一帧
	var row: P07BattleReceiptRow = page.receipt_row() if page != null and page.has_method("receipt_row") else null
	print("STEP ", s, " screen=", _flow.screen, " row=", row.text() if row != null else "-", " pos=", row.position if row != null else Vector2.ZERO,
		" state=", P07BattleReceipt.entry(_run, _id).get("state", ""), " balance=", _run.wallet.balance)
	shot("%d_%s" % [n, s])
