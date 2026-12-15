## P07-1D 真实流程（docs/collaboration/推进/发布/P07-1D.md）：正式开局奉大地 → 普通搜索翻出钢圆盾、入包挂上大地守护
## → 盾挪进 1A 的 7×7 草稿支柱位、旁边摆第二面钢圆盾 → 打一场真实战斗 → 战斗屏看完，战后关键反馈多一行「谁自得多少、分给谁多少」，
## 同名按位置区分；试用开关关着不记也不说。中英两种文字。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_formal_loop.gd")
const PREFIX := "p07_1d_ui"
const SHIELD := &"steel_round_shield"


## 甲（真实搜到、入包挂上大地守护的那面）挪进 1A 的 7×7 无缺格草稿 (1,1)，乙（同名钢圆盾）放 (3,1)，换成这一局的棋盘。
## 正式开局的背包是 7×6，2×2 的盾在里面要么贴边要么碰到最深一圈，摆不出支柱，所以用 1A 草稿。返回乙
static func _pillar_pair(run: RunState, a: ItemInstance) -> ItemInstance:
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	run.board.remove(a.uid)
	if not board.place(a, Vector2i(1, 1)):
		return null
	var b := ItemInstance.create(run.items.get_def(SHIELD))
	if not board.place(b, Vector2i(3, 1)):
		return null
	run.board = board
	return b


## 走一套真实流程，打到战斗屏看完。返回 {game, flow, run, a, b, screen}；走不通 game 为 null
static func _play(t: TestCase, root: Window, trial_on: bool, lang: String = "zh") -> Dictionary:
	var g := Formal.game(root, PREFIX)
	UiText.lang = lang     # 开游戏时按设置定了语言，这里再定成要看的那一种
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = trial_on
	Formal.open_temple(flow, TempLayers.EARTH)
	var run := Formal.depart(g, int(Loop.EARTH_ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	if run == null:
		_free(g)
		return {"game": null}
	var a := Loop._search_shield(t, flow, run, Loop.EARTH_ROUTE)
	if a == null:
		_free(g)
		return {"game": null}
	Loop.leave_room(t, run, a.uid, true)
	if not TempLayers.held(a):
		_free(g)
		return {"game": null}
	var b := _pillar_pair(run, a)
	if b == null:
		_free(g)
		return {"game": null}
	# 当前点旁边没有普通战斗点：直接打地图上第一处有敌人的普通战斗（搜索遭遇、猎手也走这条真实战斗路，结果照样交给 GameFlow）
	var node: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if node == null and n.type == &"battle" and EnemyKit.has_enemy(n.content):
			node = n
	if node == null:
		_free(g)
		return {"game": null}
	run.events.fight_content(node, &"battle", node.content)
	flow._flush()
	var screen = g.overlay()
	if screen != null and screen.screen == GameFlow.Screen.BATTLE and screen.view() != null:
		screen.view().skip_to_end()
	return {"game": g, "flow": flow, "run": run, "a": a, "b": b, "screen": screen}


## 战前 / 战斗两块铜面板记着「见过的最大尺寸」（[GameScreen] 的静态 `_duel_min`，同一窗口大小一直撑着）。
## 这里的 7×7 草稿比正式 7×6 背包高，收游戏时清掉，免得后面套件的铜面板被撑高；输了没演完的心也清掉
static func _free(g: Node) -> void:
	g.free()
	GameScreen._duel_min = Vector2.ZERO
	HeartBreak.owed = 0


static func _earth_rows(screen) -> Array:
	if screen == null or screen.view() == null or screen.view().facts_box() == null:
		return []
	return screen.view().facts_box().find_children("EarthFact", "Label", true, false).map(func(l: Label) -> String: return l.text)


static func frame_real_battle(t: TestCase, root: Window) -> void:
	t.begin("P07-1D · 真实流程：奉大地、搜到盾入包挂上大地守护、支柱旁摆第二面同名盾、打一场 → 战后反馈点名谁自得多少、分给谁多少（同名带位置）；记一条事件")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var s := _play(t, root, true, lang)
		if s["game"] == null:
			t.check(false, "%s：走到战斗屏" % lang)
			Support.cleanup(PREFIX)
			continue
		var flow: GameFlow = s["flow"]
		var run: RunState = s["run"]
		var a: ItemInstance = s["a"]
		var b: ItemInstance = s["b"]
		t.eq(flow.screen, GameFlow.Screen.BATTLE, "%s：战斗屏" % lang)
		var name := Names.of_item(a)
		var expect := ("【大地守护】%s（%d,%d）自得【格挡】+1，分给%s（%d,%d）【格挡】+1" % [name, a.origin.x, a.origin.y, Names.of_item(b), b.origin.x, b.origin.y]) if lang == "zh" else \
			"[Earth's Guard] %s (%d,%d) kept +1 Block and gave %s (%d,%d) +1 Block" % [name, a.origin.x, a.origin.y, Names.of_item(b), b.origin.x, b.origin.y]
		t.eq(_earth_rows(s["screen"]), [expect], "%s：反馈一行「%s」" % [lang, expect])
		t.eq(run.earth_events.size(), 1, "%s：这次远征记一条" % lang)
		var ev: Dictionary = run.earth_events.values()[0] if not run.earth_events.is_empty() else {}
		t.eq([ev.get("from"), ev.get("to"), ev.get("from_gain"), ev.get("to_gain")], [a.uid, b.uid, 1, 1], "%s：来源甲、目标乙、各 +1" % lang)
		_free(s["game"])
		Support.cleanup(PREFIX)
	UiText.lang = keep


static func frame_switch_off(t: TestCase, root: Window) -> void:
	t.begin("P07-1D · 试用开关关着：同一条路打同一场，不记、不说；战果与之后的随机数和开着时一样")
	var on := _play(t, root, true)
	var got_on := {}
	if on["game"] != null:
		var r: RunState = on["run"]
		got_on = {"won": r.tally.duplicate(), "rng": r.rng.to_dict(), "seed": r.events.last_battle.get("rng_seed", -1)}
		_free(on["game"])
	Support.cleanup(PREFIX)
	var off := _play(t, root, false)
	if off["game"] == null or got_on.is_empty():
		t.check(false, "开关两种都走到战斗屏")
		Support.cleanup(PREFIX)
		return
	var run: RunState = off["run"]
	t.eq(_earth_rows(off["screen"]), [], "关着：反馈里没有这一行")
	t.eq(run.earth_events, {}, "关着：不记")
	t.eq({"won": run.tally.duplicate(), "rng": run.rng.to_dict(), "seed": run.events.last_battle.get("rng_seed", -1)}, got_on, "战果、战斗种子、随机数流一样")
	_free(off["game"])
	Support.cleanup(PREFIX)
