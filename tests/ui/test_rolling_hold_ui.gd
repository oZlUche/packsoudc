extends RefCounted
## HIDDEN-07 晃货舱：等船放平露出门 → 先看代价 → 进去 → 选一边先看停在哪、按键才扣行动钟 → 拿到弹提示 → 存退续玩 → 走了关上 → 成就、图鉴

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_rolling_hold.gd")
const PREFIX := "rolling_hold_ui"


static func key(m, name_: String) -> Button:
	return m.hold_box().find_child(name_, true, false) as Button


static func open(game) -> RunState:
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:stranded_hulk")
	var rs := f.begin(f.chapter_of(&"stranded_hulk"), null, 3)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.hunters = null
	return f.run


static func still(m) -> void:
	m.close_level_pick()
	m.close_rules()
	m._view._hop.clear()
	m._view.finish_land()
	m._sync_hold()


## 四只箱子一压就出去的一间
static func easy(r: RunState) -> void:
	r.rolling_hold.merge(R._room([[0, 0, 1, 1], [1, 1, 1, 1], [2, 0, 1, 2], [3, 0, 2, 1], [0, 2, 2, 2]], [27, 28, 29] as Array[int], 3, 0), true)


static func frame_hold(t: TestCase, root: Window) -> void:
	t.begin("HIDDEN-07 · 从等船放平走到出门")
	var game = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	var r := open(game)
	var m = game.base()
	still(m)
	t.check(not m._hold_button.visible, "没找到：没有键")
	R._stand(r, R._bottom(r, BoardSlide.LEFT), HullModule.of(r).rule.period - 1)
	r.travel.wait(1)
	m._after_move()
	still(m)
	var node: int = r.travel.current_id
	t.check(m._hold_button.visible and String(m._view.store_labels.get(node, "")).contains("晃货舱"), "亮出键，点上有记号")
	t.eq(RollingHold.news(r), &"", "门露出来时已经说过了")
	var clock: int = r.travel.clock.total
	m._hold_button.pressed.emit()
	t.check(key(m, "Enter") != null and not RollingHold.inside(r), "先写代价，还没进去")
	key(m, "Stay").pressed.emit()
	t.check(m.hold_box() == null and RollingHold.can_enter(r), "先不去：门还在")
	m._hold_button.pressed.emit()
	key(m, "Enter").pressed.emit()
	t.check(RollingHold.inside(r) and m.hold_box().board() != null and key(m, "Push").disabled, "进来了，没选边之前不能压")
	m.cancel_extract()
	easy(r)
	m._open_hold()
	key(m, "Right").pressed.emit()
	t.eq([m.hold_box().board().dir, r.travel.clock.total, int(r.rolling_hold.pushes), key(m, "Push").disabled], [3, clock, 0, false], "选了一边：看得见停在哪，还没扣")
	key(m, "Push").pressed.emit()
	t.eq([r.travel.clock.total, int(r.rolling_hold.pushes), RollingHold.got_count(r)], [clock + 1, 1, 4], "按键才扣，四只滑出去")
	m._show_gifts()
	t.check(m.gift_popup() != null and r.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"ship_nail"), "拿到：弹提示，东西在地上")
	t.check(f.save_and_quit() and f.continue_run(), "在里面存退、续玩")
	r = f.run
	m = game.base()
	still(m)
	t.check(m.hold_box() != null and int(r.rolling_hold.pushes) == 1 and RollingHold.got_count(r) == 4, "续玩时窗自己开着，舱室没变")
	key(m, "Leave").pressed.emit()
	m._show_gifts()
	m.close_gifts()
	still(m)
	t.check(not RollingHold.inside(r) and m.hold_box() == null and not m._hold_button.visible and not m._view.store_labels.has(node), "走了：键和记号都没了")
	r.fail(&"abandon")
	f.resume()
	f.finish_result()
	var saved := MetaSave.read(f.items, f.meta_path)
	t.check(saved.rolling_hold_learned, "记进存档")
	t.check(saved.has_achievement(&"hold_crates"), "货物齐全")
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	t.check(camp._journal_page.find_child("RollingHoldKnowledge", true, false) != null, "图鉴有一条")
	game.queue_free()
	S.cleanup(PREFIX)
