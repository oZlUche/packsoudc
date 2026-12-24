## GALLERY-01 走一遍：打一场、撤离结算、做成雕像、营地里摆上、连金线、看那一场；出征墙、信仰转折；跳过和存不上都没有损失
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const G01 := preload("res://tests/meta/test_gallery_01.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Gallery := preload("res://core/meta/gallery.gd")
const PREFIX := "gallery_01"
const SLOTS := "user://test_gallery_01_slots"


static func _key(from: Node, name_: String) -> Button:
	return from.find_child(name_, true, false) as Button


## 真打一场再撤离，停在结算页。没打起来返回 null
static func played(t: TestCase, root: Window) -> Node:
	UiText.lang = "zh"
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	flow.slots = SaveSlots.new(SLOTS)
	flow.slot = 1
	flow.begin(c.chapter, kit, int(found["seed"]), [] as Array[int], null)
	var map = game.base()
	map.pick_spawn(int(found["entry"]))
	map.step(int(found["next"]))
	var pre = game.overlay()
	if pre == null or not pre.has_method("start_battle") or not pre.start_battle():
		t.check(false, "没打起来")
		return null
	return game


static func finish(game: Node, boss: bool, out: bool = true) -> void:
	var flow: GameFlow = game.flow
	flow.run.boss_cleared = boss
	flow.run.phase = RunState.Phase.EXTRACTED if out else RunState.Phase.DEFEATED
	flow._settle_run()
	flow._go(GameFlow.Screen.RESULT, {"result": flow.result})


static func end(game: Node) -> void:
	RunReplays.keep_only("%s/1" % SLOTS, "")
	for s in game.flow.meta.gallery.statues:
		if s.has("replay"):
			RunReplays.wipe(game.flow.gallery_dir(s["replay"]))
	game.queue_free()
	Support.cleanup(PREFIX)


static func frame_walk(t: TestCase, root: Window) -> void:
	t.begin("GALLERY-01 · 打一场、做成雕像、摆上、连金线、看那一场")
	var game := played(t, root)
	if game == null:
		return
	var flow: GameFlow = game.flow
	var fight: Dictionary = flow.run.gallery["fights"][0]
	t.check(fight["sec"] > 0.0 and not (fight["used"] as Array).is_empty() and fight.has("last"), "记下了打多久、用了什么、最后一下：%s" % fight)
	t.check(not (flow.run.gallery["dmg"] as Dictionary).is_empty() and flow.run.gallery["depart"]["rows"].size() > 0, "伤害和出发背包也有")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(flow.run.to_dict()))
	t.eq(MapGraph.normalize(saved["gallery"]), MapGraph.normalize(flow.run.gallery), "跟着局内存档走")
	finish(game, true)
	var s = game.current_screen() if game.has_method("current_screen") else game.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() == load("res://ui/game/result_screen.gd"))[0]
	t.check(flow.gallery_listed() and _key(s, "Make") != null, "打赢核心：有「做成雕像」")
	var funds := flow.meta.funds
	_key(s, "Make").pressed.emit()
	_key(s, "enemies_0").pressed.emit()
	t.eq([flow.meta.gallery.statues.size(), flow.meta.funds], [1, funds], "两下做好，第一座免费")
	t.check(_key(s, "Make") == null and s.find_child("StatueDone", true, false) != null and s.find_child("GallerySheet", true, false) == null, "键换成一句结果")
	t.check(flow.make_statue(flow.statue_options["items"][0]) != "" and flow.meta.gallery.statues.size() == 1, "同一局不能再做")
	var st: Dictionary = flow.meta.gallery.statues[0]
	t.check(st.has("replay") and RunReplays.count(flow.gallery_dir(st["replay"])) == 1, "回放另存了一份")
	t.eq(st.get("nth", 0), 1, "第一次打赢它")
	RunReplays.keep_only("%s/1" % SLOTS, "")
	var disk := MetaSave.read(flow.items, flow.meta_path)
	t.eq(disk.gallery.to_dict() if disk != null else {}, flow.meta.gallery.to_dict(), "当场存了盘")
	# 再来一座打它用过的武器：自动挨着、连上金线
	var weapon: Array = flow.statue_options["items"].filter(func(x: Dictionary) -> bool: return x["ref"] in st["used"])
	t.check(not weapon.is_empty(), "用过的武器也能做")
	if not weapon.is_empty():
		var w: Dictionary = weapon[0].merged({"run": "next"}, true)
		flow.meta.gallery.make(w)
		t.check(int(w.get("dmg", 0)) > 0, "武器记着这一趟打出的伤害")
		t.eq(flow.meta.gallery.links().size(), 1, "连上一道金线")
	var camp: Control = W178._screen(flow, root)
	camp.show_tab("gallery")
	var p = camp.gallery_panel()
	var link: Dictionary = flow.meta.gallery.links()[0]
	p.floor_view.click(p.floor_view.knob(link))
	t.eq(p.selected, st["id"], "点金线：翻到那座敌人的铭牌")
	t.check(game.replays() != null and game.replays().entries().size() == 1 and game.replays().view != null, "清过回放簿以后，那一场照样能看")
	game.close_replays()
	var keys: Array = p.plate_rows(st).map(func(r: Array) -> String: return r[0])
	t.check(keys.has("gallery.sec") and keys.has("gallery.last") and keys.has("gallery.nth") and not keys.has("gallery.dmg"), "敌人铭牌：%s" % [keys])
	t.check(_key(p, "Hook_0") != null, "出征墙挂上了这一趟")
	_key(p, "Hook_0").pressed.emit()
	t.not_null(camp.find_child("GallerySheet", true, false), "点开看当时的摆法")
	camp.queue_free()
	end(game)


static func frame_skip(t: TestCase, root: Window) -> void:
	t.begin("GALLERY-01 · 没打赢过核心没有这一页；战败也能做；跳过、存不上都没有损失")
	var game := played(t, root)
	if game == null:
		return
	var flow: GameFlow = game.flow
	finish(game, false, false)
	t.check(not flow.gallery_listed() and not flow.statue_open(), "没打赢过核心：没有页、没有键")
	flow.meta.boss_kills = 1
	t.check(flow.statue_open(), "战败的一局也能做")
	var before: Dictionary = flow.meta.to_dict()
	var path := flow.meta_path
	flow.meta_path = "user://no_such_dir_gallery/x/meta.json"
	var why := flow.make_statue(flow.statue_options["enemies"][0])
	flow.meta_path = path
	if why != "":
		t.eq(flow.meta.to_dict(), before, "存不上：全退回去")
		t.check(flow.statue_open(), "还能再试")
	flow.meta.gallery.make(G01.item("old", "x", [[0, 0]]))
	flow.meta.funds = 99
	t.check(flow.make_statue(flow.statue_options["items"][0]) != "" and flow.meta.funds == 99, "钱不够：不做不扣")
	flow.meta.funds = 100
	t.eq([flow.make_statue(flow.statue_options["items"][0]), flow.meta.funds], ["", 0], "第二座 100 金")
	end(game)


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("GALLERY-01 · 陈列室页：拖、转、收进柜、筛选、信仰转折")
	var f: GameFlow = W178._flow()
	var bare: Control = W178._screen(f, root)
	t.check(not bare.sub_tab_buttons().has("gallery"), "没打赢过核心：不列")
	bare.queue_free()
	f.meta.boss_kills = 1
	for i in 14:
		f.meta.gallery.make(G01.foe("r%d" % i, "e%d" % i, 2, []).merged({"map": "m%d" % (i % 2)}, true))
	var s: Control = W178._screen(f, root)
	s.show_tab("gallery")
	var p = s.gallery_panel()
	var fl = p.floor_view
	t.eq(p.shelved().size(), 2, "柜里两座")
	p.map_filter = "m1"
	t.eq(p.shelved().size(), 1, "按地图筛")
	p.kind_filter = "item"
	t.eq(p.shelved().size(), 0, "按类型筛")
	p.map_filter = ""
	p.kind_filter = ""
	var g: Gallery = f.meta.gallery
	var first := g.statues[0]
	fl.click(Vector2(10, 10))
	t.eq(p.selected, first["id"], "点一下选中")
	_key(p, "Shelve").pressed.emit()
	t.check(not Gallery.placed(first), "收进柜")
	fl.grab(g.statues[1], Vector2(2.5, 0.5) * fl.cell, Vector2(0.5, 0.5) * fl.cell)
	fl.drag_to(Vector2(0.6, 0.5) * fl.cell)
	t.check(fl.is_dragging() and fl.drop(), "拖过去松手")
	t.eq(g.statues[1]["at"], [0, 0], "落在松手的那一格")
	fl.grab(g.statues[1], Vector2(0.5, 0.5) * fl.cell, Vector2(0.5, 0.5) * fl.cell)
	fl.drag_to(Vector2(4.5, 0.5) * fl.cell)
	fl.drop()
	t.eq(g.statues[1]["at"], [0, 0], "压着别的：弹回去")
	g.shelve(g.statues[2]["id"])
	var stick := g.make(G01.item("stick", "knife", [[0, 0], [0, 1]]))
	var rot: int = stick["rot"]
	t.check(fl.turn_placed(stick["id"]) and stick["rot"] != rot, "原地转向")
	p.put(first["id"])
	t.check(Gallery.placed(first), "点柜里的一座：自己找到空出来的地方")
	f.meta.history = [{"run_no": 1, "chapter": "x", "depart": {"size": [4, 4], "rows": [["knife", 0, 0, 0]]}, "turn": ["a", "b"]}] as Array[Dictionary]
	p.refresh()
	t.check(_key(p, "Turns") == null and _key(p, "Hook_0") != null, "万神院不到 150：只有背包")
	s.queue_free()
	W178._cleanup()
