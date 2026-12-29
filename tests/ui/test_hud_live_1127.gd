## 作者 11-27：顶端栏的读数要即时 —— 选牌加了体力上限（【耐行】只加空容器）左上角的心当场多一颗；
## 进点拿到的经验当场灌进经验值条：叠层从顶端栏这一条的下沿开始压暗，栏里的读数照样亮；鼠标仍归叠层。
## 作者 12-24：打开的界面一律画在顶栏之上，日晷会被面板挡住（不再把栏抬到叠层上面）
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "hud_live_1127"


static func frame_readings_follow_model(t: TestCase, root: Window) -> void:
	t.begin("11-27 · 顶栏读数即时：只加空的体力容器心也立刻多；加经验等级格立刻变；金币立刻变")
	var c := CS._content()
	var run := CS._start(c, CS._character(c, &"marcus"))
	if run == null:
		t.check(false, "开不了局")
		return
	var host := HudHost.new()
	host.size = Vector2(1200, 700)
	root.add_child(host)
	host.setup(run, null, HudLayout.default_for("map"))
	var vit := host.widget(&"vitality")
	var cur := run.vitality.current
	run.vitality.set_max(run.vitality.maximum + 2, &"level_card", false)
	t.eq(run.vitality.current, cur, "空容器：当前体力没变")
	t.eq(vit.hearts(), Vector2i(run.vitality.maximum, run.vitality.current), "心数立刻跟上上限（没等别的事来刷）")
	t.eq(vit.text(), UiText.t("hud.vitality") % [run.vitality.current, run.vitality.maximum], "提示里的数也跟上")
	run.vitality.set_max(run.vitality.maximum - 1, &"level_card", false)
	t.eq(vit.hearts(), Vector2i(run.vitality.maximum, run.vitality.current), "上限降回去也立刻跟上")
	var lv := LevelModule.of(run)
	if lv != null:
		var lw := host.widget(&"level")
		var need := float(lv.progress().y)
		lv.gain(need / maxf(0.01, lv.mult()) + 1.0, LevelModule.SRC_DEPTH)
		t.eq(lw.text(), TextTemplate.roman_letters(lv.level()), "加经验升了级：等级格立刻是新等级")
		var original := TextTemplate.roman_on
		for roman in [true, false]:
			TextTemplate.roman_on = roman
			lw.refresh()
			var expected := TextTemplate.roman_letters(lv.level())
			t.eq(lw.text(), expected, "等级跟随数字写法")
			t.check(lw.tip_text().begins_with(UiText.t("hud.level") % expected), "等级悬浮窗与读数一致")
		TextTemplate.roman_on = original
		lw.refresh()
	var wallet := host.widget(&"wallet")
	run.wallet.earn(7)
	t.eq(wallet.text(), "%d" % run.wallet.balance, "金币立刻变")
	host.free()


static func frame_bar_below_overlay(t: TestCase, root: Window) -> void:
	t.begin("12-24 · 进点开着叠层：叠层画在顶端栏之上，压暗从栏这一条的下沿开始；鼠标仍归叠层")
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"search", kit.items)
	if found.is_empty():
		t.check(false, "找不到出生点旁边就是搜索点的种子")
		return
	var ch := c.chapter.duplicate() as ChapterDef
	ch.coaches = {}
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [ch] as Array[ChapterDef]
	flow.begin(ch, kit, int(found["seed"]), [] as Array[int], null)
	var map = game.base()
	if flow.run.travel.current_id < 0:
		map.pick_spawn(int(found["entry"]))
	Support.skip_opening_pick(map, flow.run)
	var host: HudHost = map._hud_host
	t.check(map.step(int(found["next"])), "走进搜索点")
	t.check(game.overlay() != null, "开着叠层")
	for id in [&"hud_bar", &"vitality", &"wallet", &"xp_bar"]:
		var w := host.widget(id)
		if w != null:
			t.check(w.z_index < game.overlay().z_index, "%s 画在叠层底下" % id)
	var strip := HudHost.strip_height_in(root.get_tree())
	var shade := game.overlay().get_child(0) as ColorRect
	t.check(strip >= host.bar_height() and strip > 0.0 and shade != null and is_equal_approx(shade.get_global_rect().position.y, strip), "压暗从栏这一条的下沿开始（%.0f）" % strip)
	var vit := host.widget(&"vitality")
	var pos: Vector2 = vit.get_global_rect().get_center()
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev)
	var hovered := root.gui_get_hovered_control()
	t.check(hovered != vit and not (hovered != null and vit.is_ancestor_of(hovered)), "鼠标停在心上接到的是叠层，不是顶栏（%s）" % hovered)
	var def: EventDef = flow.last_payload.get("def", null)
	var leave := -1
	if def != null:
		for i in def.options.size():
			if (def.options[i] as EventOption).label == "离开":
				leave = i
	t.check(leave >= 0 and flow.choose_event(leave), "选「离开」回地图")
	GF._settle_overlays(flow)
	t.check(game.overlay() == null, "回到地图（屏 %d，叠层 %s）" % [flow.screen, game.overlay()])
	game.flow.to_main_menu()
	game.queue_free()
	Support.cleanup(PREFIX)
