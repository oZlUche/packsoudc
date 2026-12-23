## LIVE-STAR-09：试借经尺接成正式功能 —— 从真实出征准备页借、还，摆地地线开战有护甲，续玩不变，撤离 / 失败都收回经尺，自己的东西照原规则
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "live_star09"


static func frame_loan_page(t: TestCase, root: Window) -> void:
	t.begin("LIVE-STAR-09 · 准备页借还：不开开关就有入口，借件不进仓库 / 包架，返回基地不留下")
	var game = _game(root)
	var flow: GameFlow = game.flow
	var setup = _kit_page(game)
	t.check(setup._star_button != null and setup._star_button.is_visible_in_tree(), "入口在配道具页（没有命令行开关）")
	t.eq(setup._star_button.text, "试借经尺", "按钮文字")
	var before := setup.carry_value() as int
	setup._star_button.pressed.emit()
	t.check(setup._star_loan() == null, "第一下只给落点，不借")
	t.check(setup._star_button.text.begins_with("确认试借：第 "), "确认文字：%s" % setup._star_button.text)
	setup._star_button.pressed.emit()
	var loan: ItemInstance = setup._star_loan()
	t.check(loan != null, "第二下借到")
	if loan == null:
		_close(game)
		return
	t.check(loan.is_pinned() and loan.state.get("star_loan") == true, "借件钉住、带借件标记")
	t.eq(setup.carry_value(), before + ItemValue.of(loan.def), "借件计入带入价值")
	t.eq(setup._star_button.text, "归还经尺", "借后可还")
	var wh_before: int = flow.meta.warehouse.item_count()
	t.check(not setup.carry_out(loan.uid), "不能放回仓库")
	t.check(not setup.rack_bag(loan.uid), "不能收进包架")
	t.check(not setup.carried().has(loan), "不算从仓库带上的东西")
	var acts: Array = setup.item_actions(loan.uid, setup._board_view)
	t.eq(acts.filter(func(a) -> bool: return a.id == &"sell").size(), 0, "悬浮窗没有出售")
	t.eq(flow.meta.warehouse.item_count(), wh_before, "仓库件数不变")
	setup._star_button.pressed.emit()
	t.check(setup._star_loan() == null and not setup.board.has_item(loan.uid), "空的经尺能还")
	setup._star_button.pressed.emit()
	setup._star_button.pressed.emit()
	loan = setup._star_loan()
	t.check(loan != null, "还了能再借")
	setup.cancel()
	t.eq(_ruler_count(flow), 0, "返回基地：仓库和包架里都没有经尺")
	_close(game)


static func frame_loan_run(t: TestCase, root: Window) -> void:
	for extracted in [true, false]:
		var branch := "撤离" if extracted else "失败"
		t.begin("LIVE-STAR-09 · 借经尺出征（%s）：地地线开战有护甲、续玩不变、结算收回经尺" % branch)
		var game = _game(root)
		var flow: GameFlow = game.flow
		var setup = _kit_page(game)
		setup._star_button.pressed.emit()
		setup._star_button.pressed.emit()
		var loan: ItemInstance = setup._star_loan()
		if loan == null:
			t.check(false, "借到经尺")
			_close(game)
			continue
		var stones: Array[int] = []
		for x in [0, 2]:
			var stone := ItemInstance.create(flow.items.get_def(&"whetstone"))
			flow.meta.warehouse.admit(stone)
			t.check(setup.carry_in(stone.uid), "磨刀石带上")
			setup.board.remove(stone.uid)
			t.check(setup.board.place(stone, loan.origin + Vector2i(x, 0)), "磨刀石竖放首行第 %d 列" % (x + 1))
			stones.append(stone.uid)
		setup._star_button.pressed.emit()
		t.check(setup._star_loan() == loan, "装着东西的经尺不能还")
		var stone_before := _count(flow, &"whetstone")
		flow.next_run_seed = 5
		setup.show_page(2)
		if setup.needs_spawn():
			setup.pick_spawn(setup._preview.entry_ids()[0])
		t.eq(setup.can_depart(), "", "能出发")
		t.check(Support.depart(setup), "出发")
		var run: RunState = flow.run
		if run == null:
			_close(game)
			continue
		Support.skip_opening_pick(game.base(), run)
		var core := run.star_core
		var bag := run.board.get_item(core.active_uid)
		t.check(bag != null and bag.def.id == &"bag_star_ruler" and bag.is_pinned(), "经尺是本趟核心")
		t.check(core.borrowed_uid == core.active_uid, "借件身份带进局内")
		# 预估：同一套行装，停用石座前后差 8 甲（不写锁）
		var with_rule := _armor(run, true)
		core.set_enabled("AA", false)
		var without := _armor(run, true)
		core.set_enabled("AA", true)
		t.eq(with_rule - without, 8, "预估比停用石座多 8 甲（%d / %d）" % [with_rule, without])
		t.eq(core.distance._last_ids[0], "", "预估不写锁")
		var real := run.hooks.battle_player_spec()
		var enemy := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
		var fight := BattleSim.run(real, enemy, RandomNumberGenerator.new(), 1.0)
		t.eq(int((fight.initial.sides[0].resources as Dictionary).get("armor", [0])[0]) - without, 8, "开战真的多 8 甲")
		t.eq(core.distance._last_ids[0], "AA", "开战记下石座")
		flow.save()
		var again := RunSave.from_text(RunSave.to_text(run), flow.items, flow.enemies, flow.sets)
		t.check(again != null and again.star_core.to_dict() == core.to_dict(), "续玩后经尺状态一样")
		if again != null:
			t.check(again.board.get_item(core.active_uid) != null and again.board.get_item(core.active_uid).is_pinned(), "续玩后经尺仍是借件")
			again.dispose()
		if extracted:
			run.force_extract()
		else:
			run.fail(&"time_out")
		flow.resume()
		t.eq(flow.screen, GameFlow.Screen.RESULT, "→ 结算")
		if flow.result != null:
			t.eq(flow.result.is_extracted(), extracted, "结算类型")
			t.eq(flow.result.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == &"bag_star_ruler").size(), 0, "经尺不带出")
			t.eq(flow.result.carried.filter(func(i: ItemInstance) -> bool: return i.def.id == &"whetstone").size(), 2 if extracted else 0, "磨刀石按原结算规则")
		flow.finish_result()
		flow.store_all()
		t.eq(_ruler_count(flow), 0, "仓库和包架里都没有经尺")
		t.eq(_count(flow, &"whetstone"), stone_before + (2 if extracted else 0), "自己的磨刀石一件不少（撤离回仓库，失败按规则丢）")
		_close(game)


static func _game(root: Window):
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for ch in flow.chapters:
		if ch.grants_unlock != &"":
			flow.meta.grant_unlock(ch.grants_unlock)
	return game


static func _kit_page(game):
	var flow: GameFlow = game.flow
	flow.new_run()
	var setup = game.base()
	setup.choose_character(0)
	for i in setup._chapters.size():
		if setup._chapters[i].allow_carry_in and flow.tutorial_number(setup._chapters[i]) == 0:
			setup.choose_chapter(i)
			break
	setup.show_page(1)
	return setup


static func _armor(run: RunState, preview: bool) -> int:
	var me := run.compile_player(preview)
	var enemy := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
	var fight := BattleSim.run(me, enemy, RandomNumberGenerator.new(), 1.0)
	return int((fight.initial.sides[0].resources as Dictionary).get("armor", [0])[0])     # 0 甲时快照不写这一项


static func _count(flow: GameFlow, id: StringName) -> int:
	var n := 0
	for raw in flow.meta.warehouse.items():
		if (raw as ItemInstance).def.id == id:
			n += 1
	return n


static func _ruler_count(flow: GameFlow) -> int:
	return _count(flow, &"bag_star_ruler") + flow.meta.rack.count_of(&"bag_star_ruler")


static func _close(game) -> void:
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(PREFIX)
