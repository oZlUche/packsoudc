extends SceneTree
## P07-L1-14 截图（隔离存档 `user://p07_enemy_wealth_shot*`，候选开关与节点浮窗在本工具里打开，不改设置文件）：种子 38 出发 →
## 1 悬停最近的战斗点：敌人信息下一行「敌人身家」（没有修正，只写基础）→ 2 构造：军功 ×1.2、钱包对打赢的钱 +10%：预计到手与三个数 →
## 3 悬停一个非战斗点：没有这一行 → 4（A2）回到那个战斗点钉住：浮窗里展开只读敌盘 → 5 构造：那个敌人的棋盘改成 16×6（每格不到 24）：
## 敌盘挪到右侧侧栏 → 6 构造：敌情范围 2，悬停远处看不见敌情的战斗点：只写「敌情不明」，没有身家、没有空行。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_enemy_wealth_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_enemy_wealth_shot"
const STEPS := ["base", "expected", "plain", "pin", "top", "side", "hidden"]
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _g: Node
var _run: RunState
var _map
var _step := 0
var _foe := -1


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
	var p := "%s/p07_wealth_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		var flow: GameFlow = _g.flow
		UiText.lang = lang     # 游戏建好以后、出发之前再切
		flow.settings.earth_trial = true
		flow.settings.p07_faith_runs = true
		flow.settings.p07_battle_coins = true
		flow.settings.p07_encounter = true
		flow.settings.node_tooltips_preview = true
		if not flow.meta.coach_seen.has("free_mode_map"):
			flow.meta.coach_seen.append("free_mode_map")
		_run = Formal.depart(_g, 38)
		flow.pick_spawn(7)     # 1E 正式路线的出生点
		_map = _g.base()
	if _map != null:
		if _map.coach() != null:
			_map.coach().free()
			_map._coach = null
		_map.notice_layer().clear()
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


## 离脚下 [param far_from] 步以上（0 = 最近）、有敌人的战斗点；[param seen] = 要不要看得见敌情
func _battle(far_from: int, seen: bool) -> int:
	var dist := MapNavigator.distance_map(_run.map, _run.travel.current_id)
	var best := -1
	for id in _run.map.node_ids():
		var n := _run.map.get_node(id)
		if NodeTooltip.category_of(n) != "battle" or not EnemyKit.has_enemy(n.content) or not dist.has(id) or int(dist[id]) < far_from:
			continue
		if _run.intel_visible(id) != seen:
			continue
		if best < 0 or int(dist[id]) < int(dist[best]):
			best = id
	return best


func _hover(id: int) -> void:
	var view: Control = _map._view
	var pos: Dictionary = view.positions()
	if pos.has(id):
		root.warp_mouse(view.global_position + view.to_screen(pos[id]))
	_map._on_node_hovered(-1)
	_map._on_node_hovered(id)
	print("TIP ", id, " ", _map.tooltip_text().replace("\n", " | "))


func _do(s: String, n: int) -> void:
	match s:
		"base":
			_foe = _battle(0, true)
			_hover(_foe)
		"expected":
			_run.hooks.register(&"run_context", func() -> RunContext:
				var c := RunContext.new()
				c.battle_reward_mult = 1.2
				return c)
			_run.wallet.bonus_pct = func(reason: StringName) -> float: return 10.0 if reason == &"battle" else 0.0
			_hover(_foe)
			print("WEALTH ", _map.enemy_wealth(_foe))
		"plain":
			var other := -1
			for id in _run.map.neighbors(_run.travel.current_id):
				if NodeTooltip.category_of(_run.map.get_node(id)) != "battle":
					other = id
			_hover(other)
		"pin", "top", "side":
			var tip: HoverTip = _map.hover_tip()
			tip.hide_tip()
			for _i in 2:     # 先松开两帧（process_frame 在节点 _process 之前发）：侧栏收起，钉住的记号清掉
				await process_frame
			if s == "side":
				_run.map.get_node(_foe).content["board"] = [16, 6]     # 构造：超宽敌盘
			_hover(_foe)
			tip.pin(tip._panel)
			if s == "top":
				tip._panel.position.y = 80.0 - tip.global_position.y     # 构造：钉住的窗摆在上半屏（放得下、不挡那个点），看浮窗里的敌盘
			for i in 6:
				await process_frame
			var helper := _map.find_child("EnemyWealthPin", false, false) as P07EnemyWealthPin
			print("PIN ", s, " board=", tip.extra_node() != null, " side=", helper.in_side(), " rect=", tip.main_rect(), " vp=", _map.get_viewport_rect().size)
		"hidden":
			_map.hover_tip().hide_tip()
			if _run.difficulty == null or _run.difficulty.intel_range <= 0:
				var d := DifficultyDef.new() if _run.difficulty == null else _run.difficulty.duplicate() as DifficultyDef
				d.intel_range = 2     # 构造：敌情只看得见两步内
				_run.difficulty = d
				_run.intel_seen.clear()
				_run._intel_at = -1
			_hover(_battle(4, false))
	for i in 4:
		await process_frame
	shot("%d_%s" % [n, s])
