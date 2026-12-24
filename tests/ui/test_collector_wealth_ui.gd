## COLLECTOR-05 收藏家持金流的战前屏：一掷千金键默认不投、点一下换一档；下面那行写花费、余款、开场伤害；
## 退回不扣钱；按「开战」只扣一次
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Acts := preload("res://tests/ui/test_role_actions_01.gd")
const W := preload("res://core/run/roles/collector_wealth.gd")
const PREFIX := "collector_wealth_ui"


static func frame_prebattle(t: TestCase, root: Window) -> void:
	t.begin("COLLECTOR-05 · 战前屏：选投几成、看花费和伤害、开战扣一次")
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
	pre = _screen(game)
	var key := pre.find_child("ThrowKey", true, false) as Button
	var line := pre.find_child("CollectorWealth", true, false) as Label
	t.check(key != null and line.visible, "拿了就有键和那一行")
	if key == null:
		return
	t.eq(key.text, "一掷千金 不投", "默认不投")
	t.check(line.text.contains("余 1000 金") and line.text.contains("开场物理伤害 50") and line.text.contains("开场护甲 12"), "写余款、物理、护甲：%s" % line.text)
	key.pressed.emit()
	t.eq(key.text, "一掷千金 10%（100 金）", "一下：10%")
	key.pressed.emit()
	t.check(line.text.contains("本场花费 250 金") and line.text.contains("余 750 金") and line.text.contains("真实伤害 250"), "两下 25%%：%s" % line.text)
	key.pressed.emit()
	t.eq(key.text, "一掷千金 不投", "三下转回不投（50% 还没开放）")
	t.eq(r.wallet.balance, 1000, "选来选去不扣钱")
	key.pressed.emit()
	var paid := [0]
	r.wallet.changed.connect(func(_b: int, d: int, why: StringName) -> void:
		if why == W.THROW_REASON:
			paid[0] -= d)
	t.check(pre.start_battle(), "开战")
	t.eq([paid[0], r.collector_throw], [100, 0], "扣一次 100，选档清掉")
	var me := r.events.last_battle["player"] as CombatantSpec
	t.eq(CollectorBattle.lit(me)["wealth"], {"armor": 12, "physical": 50, "stake": 100}, "打的就是战前写的")
	pre.free()
