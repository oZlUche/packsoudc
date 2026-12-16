## P07-L1-04 正式流程（Godot 4.7.1，安德烈乌斯，正式游戏场景）：万神院到营地 → 出发页信仰横条里点「无信者」→ 出发 →
## 升到 6 级 → 地图上的选牌窗：2～6 级普通牌照原样 → 6 级质变位除了原通用回退，还摆谈判、讨个价两张专属牌，提示改写 →
## 点谈判：这一位用掉，窗关或接着出下一批 → 升到 12 级：只剩讨个价 → 选通用牌不补发。
## 对照：出发前没点「无信者」的同一路线，6 级位只有原通用回退和原提示。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_faithless_run"
const SEED := 38


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO
	HeartBreak.owed = 0


## 正式场景出发：[param faithless] = 出发页信仰横条里点「无信者」（[method SetupScreen.choose_god] 走的是同一处）
static func _depart(root: Window, faithless: bool) -> Node:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	var fac := Pantheon.faction()
	if fac != null:
		flow.meta.commissions.arrived[String(fac.id)] = 1
	if faithless:
		flow.new_run()
		var setup = g.base()
		if not setup.choose_god(&""):
			return g
	Formal.depart(g, SEED)
	return g


static func _to_level(lv: LevelModule, to: int) -> void:
	var need := float(lv.rules().total_for(to)) - lv.xp
	if need > 0.0:
		lv.gain(need / lv.mult() + 0.001, &"test")


## 在选牌窗里点第一张通用牌，直到这一批是质变位（或窗收了）
static func _past_normals(panel: LevelPickPanel) -> int:
	var n := 0
	for _i in 40:
		if panel == null or not is_instance_valid(panel) or panel.level.pending() <= 0:
			break
		if bool(panel.level.current_pick().get("qual", false)):
			break
		panel.choose(0)
		n += 1
	return n


static func _own(panel: LevelPickPanel) -> Array[String]:
	var out: Array[String] = []
	for c in panel.find_children("Own_*", "Button", true, false):
		out.append(String(c.name).trim_prefix("Own_"))
	return out


static func _note(panel: LevelPickPanel) -> String:
	var parts: Array[String] = []
	for l in panel.find_children("*", "Label", true, false):
		parts.append((l as Label).text)
	return " | ".join(parts)


static func frame_slot(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-04 · 正式场景：出发页点「无信者」→ 6 级质变位的选牌窗多摆谈判、讨个价 → 点谈判占这一位 → 12 级只剩讨个价，选通用牌不补发")
	var g := _depart(root, true)
	var flow: GameFlow = g.flow
	var run := flow.run
	t.not_null(run, "出发")
	if run == null:
		_free(g)
		return
	t.eq([flow.meta.flag(P07FaithlessRun.FLAG), run.character_id, run.selected_faith], [1, &"andreus", &""], "点了「无信者」：旗子立着，安德烈乌斯不奉神出发")
	t.eq(P07FaithlessRun.why(run), "", "出征身份：明确无信")
	var lv := LevelModule.of(run)
	_to_level(lv, 6)
	var map = g.base()
	t.check(map.show_level_pick(), "地图上开选牌窗")
	var panel: LevelPickPanel = map.level_pick_panel()
	var normals := _past_normals(panel)
	t.check(normals >= 1, "2～6 级普通牌照原样选了 %d 张" % normals)
	panel = map.level_pick_panel()
	t.not_null(panel, "窗还开着，到了 6 级质变位")
	if panel == null:
		_free(g)
		return
	t.eq(_own(panel), ["01P2", "01S2"] as Array[String], "摆出谈判、讨个价两张专属牌")
	t.eq(panel.offered().size(), lv.rules().choices, "原通用回退照摆")
	t.check(_note(panel).contains(P07FaithlessRun.tx("note_slot")), "提示改成：选一张专属牌，或照原样选一张通用牌")
	var own_card := panel.find_child("Own_01P2", true, false) as Button
	t.check(own_card != null and (own_card.find_child("Title", true, false) as Label).text == P07FaithlessRun.card_name("01P2"), "牌名：谈判")
	var left := lv.pending()
	own_card.pressed.emit()
	t.eq([P07FaithlessRun.chosen(run), lv.pending()], [["01P2"] as Array[String], left - 1], "点谈判：拿到，占掉这一位")
	t.check(map.level_pick_panel() == null or _own(map.level_pick_panel()).is_empty(), "这一位过了：不再摆专属牌")
	if map.level_pick_open():
		map.close_level_pick()
	_to_level(lv, 12)
	t.check(map.show_level_pick(), "12 级再开选牌窗")
	panel = map.level_pick_panel()
	_past_normals(panel)
	panel = map.level_pick_panel()
	t.eq(_own(panel), ["01S2"] as Array[String], "12 级只剩讨个价")
	panel.choose(0)
	t.eq(P07FaithlessRun.slots(run).map(func(r): return [int(r["level"]), String(r["took"]) == "01P2", bool(r["card"])]),
		[[6, true, true], [12, false, false]], "12 级选通用牌：记一笔，不补发")
	_free(g)


static func frame_control(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-04 · 对照：出发前没点「无信者」（字段默认空），6 级质变位只有原通用回退和原提示")
	var g := _depart(root, false)
	var flow: GameFlow = g.flow
	var run := flow.run
	t.not_null(run, "出发")
	if run == null:
		_free(g)
		return
	t.eq([run.selected_faith, P07FaithlessRun.why(run)], [&"", P07FaithlessChoice.F_UNDECLARED], "不奉神但没明确选：不算无信")
	_to_level(LevelModule.of(run), 6)
	var map = g.base()
	map.show_level_pick()
	_past_normals(map.level_pick_panel())
	var panel: LevelPickPanel = map.level_pick_panel()
	t.not_null(panel, "到了 6 级质变位")
	if panel != null:
		t.eq(_own(panel), [] as Array[String], "不摆专属牌")
		t.check(_note(panel).contains(UiText.t("level.qual_faithless")), "原提示：无信者多选一张通用牌")
	_free(g)
