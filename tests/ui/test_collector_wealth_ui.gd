## COLLECTOR-05 战前显示自动累计的真实伤害，不要求选档。
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Acts := preload("res://tests/ui/test_role_actions_01.gd")
const W := preload("res://core/run/roles/collector_wealth.gd")
const PREFIX := "collector_wealth_ui"


static func frame_prebattle(t: TestCase, root: Window) -> void:
	t.begin("COLLECTOR-05 · 战前屏：消费自动累计、开战不再扣款")
	S.cleanup(PREFIX)
	var game: Variant = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	f.meta.codex["linen_bolt"] = 1
	f.meta.codex["bandage"] = 1
	var why := Acts.prepare(t, game, &"collector")
	t.eq(why, "", "收藏家正式开局")
	if why == "":
		_check(t, game)
	game.free()
	S.cleanup(PREFIX)


static func _screen(game: Variant) -> Variant:
	var f: GameFlow = game.flow
	var pre: Variant = load("res://ui/game/prebattle_screen.gd").new()
	pre.flow = f
	pre.font = UiPalette.cjk_font()
	game.add_child(pre)
	var p: Dictionary = f.run.events.pending_battle
	pre.open({"node": f.run.events.pending_battle_node(), "content": p["content"], "type": p["type"]})
	return pre


static func _check(t: TestCase, game: Variant) -> void:
	var f: GameFlow = game.flow
	var r := f.run
	for id in r.map.nodes:
		var nd: MapNode = r.map.nodes[id]
		if nd.type == &"battle":
			r.travel.current_id = id
			r.events.handle(nd)
			break
	t.check(not r.events.pending_battle.is_empty(), "停在战前")
	if r.events.pending_battle.is_empty():
		return
	r.wallet.balance = 1000
	r.exhibit.erase(W.LEDGER)
	var pre: Variant = _screen(game)
	t.check(pre.find_child("ThrowKey", true, false) == null, "没拿一掷千金：没有这个键")
	t.check(not (pre.find_child("CollectorWealth", true, false) as Control).visible, "也没有那一行")
	pre.free()
	var lv := LevelModule.of(r)
	for id: StringName in [W.WEALTH, W.GILDED]:
		lv.taken[String(id)] = 1
	lv.taken[String(W.THROW)] = 2
	r.wallet.spend(200, &"collector_invest")
	pre = _screen(game)
	t.check(pre.find_child("ThrowKey", true, false) == null, "拿牌后也无需选档")
	var line := pre.find_child("CollectorWealth", true, false) as Label
	t.check(line.visible and line.text.contains("余 800 金") and line.text.contains("开场物理伤害 40") and line.text.contains("开场护甲 24") and line.text.contains("真实伤害 50"), "预览：%s" % line.text)
	t.check(pre.start_battle(), "开战")
	t.eq(W.pending_damage(r), 0, "自动结算一次")
	var me := r.events.last_battle["player"] as CombatantSpec
	t.eq(CollectorBattle.lit(me)["wealth"], {"armor": 24, "physical": 40, "stake": 50}, "打的就是战前写的")
	pre.free()
