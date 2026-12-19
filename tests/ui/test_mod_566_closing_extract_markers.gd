## MOD-566：倒计时关闭的撤离点，单一标记、逐点判断、提示与实际能不能撤
extends RefCounted

const X := preload("res://core/run/mod_566/mod566_exits.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod566"


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod566Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod566Config.from({"map.closing_exit_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod566Config.from({"map.closing_exit_detail": 2})).get("why", "")), "invalid", "非布尔")
	var c := Mod566Config.from({"map.closing_exit_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod566Run.restore(JSON.parse_string(JSON.stringify(Mod566Run.save(c)))).why(), "off", "存读回")


static func _row(step: Dictionary, id: int) -> Dictionary:
	for r: Dictionary in step["ob"]["rows"]:
		if int(r["id"]) == id:
			return r
	return {}


static func run_scenes(t: TestCase) -> void:
	t.begin("情形：逐点判断与模块、钩子、浮窗、重开、真撤一致；单一标记的偏差只在多标记图上")
	var rows := {}
	for sc: Dictionary in X.scenes(7, 11):
		var r: Dictionary = X.run_scene(sc)
		rows[r["name"]] = r
		for s: Dictionary in r["steps"]:
			t.eq(s["bad"], [], "%s · %s：逐点一致" % [r["name"], s["label"]])
	t.eq(rows.size(), 8, "8 个情形")
	var o: Dictionary = rows["当前章节原图"]
	t.eq(int(o["first_gap"]), -1, "原图：标记与逐点一致")
	t.check(not bool(_row(o["steps"][0], 22)["cd"]) and bool(_row(o["steps"][1], 22)["cd"]), "原图：剩 31 开着，剩 30 关")
	t.eq(o["steps"][1]["ob"]["heard"], [UiText.t("hud.notice_extract_closed")], "恰到 closes_at 有提示")
	t.eq(o["steps"][2]["ob"]["heard"], [], "过线后不再提示")
	t.check(bool(_row(o["steps"][3], 35)["extract"]["ok"]), "付费点一直能撤")
	var p: Dictionary = rows["关模块再恢复"]
	t.check(bool(p["steps"][2]["ob"]["paused"]) and not bool(_row(p["steps"][2], 22)["cd"]), "暂停中不关")
	t.eq(int(p["steps"][3]["ob"]["left"]), 31, "恢复后剩余不变：暂停期间的行动点不算")
	t.check(bool(_row(p["steps"][4], 22)["cd"]), "恢复后再走一步就关")
	var w: Dictionary = rows["换图"]
	t.eq(int(w["steps"][1]["ob"]["marker"]["id"]), 35, "新局标记换到新图的点")
	t.check(not bool(_row(w["steps"][1], 35)["cd"]), "新局开局不继承旧局的关门")
	t.eq(rows["正式配置·章节不关门"]["steps"][1]["ob"]["marker"], {}, "slice_ruins 不关门：没有标记")
	var m: Dictionary = rows["缺标记"]
	t.eq(m["steps"][0]["ob"]["marker"], {}, "抹掉标记：没有标记，也不关")
	t.eq(int(m["steps"][1]["ob"]["marker"]["id"]), 22, "补标回到原来那个点")
	t.check(bool(_row(m["steps"][1], 22)["cd"]), "补标时已过线：当场就关")
	t.eq(m["steps"][1]["ob"]["heard"], [], "补标当场就关：没有提示")
	t.eq(rows["缺标记·章节不关门"]["steps"][1]["ob"]["marker"], {}, "章节不关门：补标入口不标")
	var two: Dictionary = rows["手绘多标记·两个撤离点"]
	t.eq(int(two["first_gap"]), 0, "两个撤离点都写标记：第 0 步起只标一个")
	t.check(bool(_row(two["steps"][1], 35)["cd"]) and not bool(_row(two["steps"][1], 35)["marked"]), "35 已关但没有标记")
	t.eq(two["steps"][1]["ob"]["heard"], [], "35 关的那一步没有提示")
	t.check(not bool(_row(two["steps"][1], 35)["extract"]["ok"]), "35 实际撤不了")
	var nx: Dictionary = rows["手绘多标记·非撤离点在前"]
	var mk: Dictionary = nx["steps"][0]["ob"]["marker"]
	t.check(not mk.is_empty() and int(mk["id"]) != 22, "id 更小的非撤离点抢走标记")
	t.check(bool(_row(nx["steps"][2], 22)["cd"]) and not bool(_row(nx["steps"][2], 22)["marked"]), "真正关掉的撤离点没有标记")


static func frame_map_screen(t: TestCase, root: Window) -> void:
	t.begin("地图屏：_refresh_countdown 写进视图的标记与同一算式一致（原图与手绘多标记）")
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	var ch: ChapterDef = (load(X.FREE) as ChapterDef).duplicate() as ChapterDef
	flow.begin_direct(ch, 7)
	Support.settle(flow)
	var run := flow.run
	run.pick_spawn(run.map.entry_ids[0])
	var map = game.base()
	t.check(map != null and map.has_method("_refresh_countdown"), "地图屏在")
	if map == null:
		game.queue_free()
		Support.cleanup(PREFIX)
		return
	for n in [31, 30, 29]:
		X.set_left(run, n)
		map.call("_refresh_countdown")
		t.eq(map.get("_view").get("closing"), X.marker(run), "剩 %d：视图标记 = 算式" % n)
	run.map.get_node(35).content["closes_at"] = 40
	X.set_left(run, 39)
	map.call("_refresh_countdown")
	var shown: Dictionary = map.get("_view").get("closing")
	t.eq(int(shown["id"]), 22, "两个点都写了标记：视图只挂 22")
	t.check(CountdownModule.of(run).extract_closed(run.map.get_node(35)), "35 已经关了")
	game.queue_free()
	Support.cleanup(PREFIX)
