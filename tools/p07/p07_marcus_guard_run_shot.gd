extends SceneTree
## P07-L1-20 A2 截图（隔离存档 `user://p07_marcus_guard_run_shot_*`，候选开关「马库斯协防」在本工具里打开）：马库斯第 1 趟 →
## 1 背包：一面圆盾，棋盘下「协防 · 格挡 5 · 原规则 5」→ 2 再放一面：「协防 · 格挡 7 · 原规则 5」→ 3 停在那一行上的明细窗 →
## 4 真打一场（地图上会直接打中人的普通战斗点），回放停在第一次挡下的那一刻，「格挡」格的悬浮窗写主盾、副盾折算、生效。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_marcus_guard_run_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_marcus_guard_run_shot"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _flow: GameFlow
var _at := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p07_l120_guard_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


## 准备页出发时留下的提示条收掉（只为截图干净）
func _hush() -> void:
	var layer := NoticeLayer.current()
	if layer != null:
		for line in layer.lines():
			layer.dismiss(line)
		layer.step(60.0)


func _shield() -> void:
	var s := ItemInstance.create(_flow.items.get_def(&"round_shield"))
	print("SHIELD ", _flow.run.board.try_add(s, true))


func _note() -> P07MarcusGuardRunNote:
	return root.find_child("MarcusGuard", true, false) as P07MarcusGuardRunNote


func _process(_d: float) -> bool:
	_f += 1
	if _f > 10 and _f < 60:
		_hush()
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.marcus_guard = true
		_flow.meta.coach_seen.append("god_pick")
		_flow.meta.coach_seen.append("free_mode_map")
		UiText.lang = lang
		_flow.new_run()
		var setup = _g.base()
		for i in setup._chapters.size():
			if setup._chapters[i].id == &"free_mode":
				setup.choose_chapter(i)
		for i in setup._characters.size():
			if setup._characters[i].id == &"marcus":
				setup.choose_character(i)
		setup.close_guide()
		setup.show_page(2)
	if _f == 10:
		var setup = _g.base()
		for inst in _flow.meta.warehouse.items():
			if (inst as ItemInstance).def.id == &"shortsword":
				setup.carry_in(inst.uid)     # 带一把短剑（不然开局会提示包里没有能出手的）
				break
		if setup.needs_spawn():
			setup.pick_spawn(int(setup._preview.entries[0]["id"]))
		if not Support.depart(setup) or _flow.run == null:
			push_error("出发失败")
			quit(1)
			return true
		Support.skip_opening_pick(_g.base(), _flow.run)
		_shield()
	if _f == 18:
		_g.base().toggle_bag()
	if _f == 28:
		shot("1_one_shield")
		_shield()
	if _f == 38:
		print("NOTE ", _note().line_text() if _note() != null else "-")
		shot("2_two_shields")
		if _note() != null:
			_note().hover()
	if _f == 48:
		shot("3_note_tip")
		_g.base().toggle_bag()
		_fight()
	if _f == 60:
		var screen = _g.overlay()
		if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
			var view: BattleView = screen.view()
			view.seek(_at + 0.01)
			var p := view.panel(0)
			for c in p._chips:
				if String(c[1]) == CombatantPanel.BLOCK_CHIP:
					var chip: Rect2 = c[0]
					p.buff_hovered.emit(CombatantPanel.BLOCK_CHIP, p.global_position + chip.end)
	if _f == 70:
		shot("4_battle_block")
		if is_instance_valid(_g):
			_g.free()
		Support.cleanup(PREFIX)
		quit(0)
	return false


## 地图上第一个普通战斗点真打一场（血量调高只为回放停在挡下那一刻）；记下第一次挡下的时刻
func _fight() -> void:
	var run := _flow.run
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	var node: MapNode = null
	for id in run.map.node_ids():     # 挑一个会直接打中人的（先在旁边模拟一遍，不动这一局）
		var x := run.map.get_node(id)
		if node == null and x.type == &"battle" and not x.is_visited() and EnemyKit.has_enemy(x.content):
			var rng := RandomNumberGenerator.new()
			var sim := BattleSim.run(run.compile_player(), EnemyKit.spec_of(x.content, _flow.enemies, run.events.pool, _flow.items), rng)
			for e in sim.log:
				var ev := e as BattleEvent
				if node == null and ev.name == BattleEvent.DAMAGE and ev.side == 0 and int(ev.payload.get("block", 0)) > 0:
					node = x
	if node == null:
		push_error("没有战斗点")
		return
	var got: Array = [null]
	var grab := func(_n: MapNode, r: BattleResult, _w: bool) -> void: got[0] = r
	run.events.battle_finished.connect(grab)
	run.events.fight_content(node, &"battle", node.content)
	run.events.battle_finished.disconnect(grab)
	_flow._flush()
	var res: BattleResult = got[0]
	if res == null:
		return
	for e in res.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and ev.side == 0 and int(ev.payload.get("block", 0)) > 0:
			_at = StatMath.to_float(ev.time)
			print("BLOCK at ", _at, " ", StatMath.to_int(int(ev.payload["block"])))
			return
