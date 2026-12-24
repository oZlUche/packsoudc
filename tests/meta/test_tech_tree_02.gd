## TECH-TREE-02：科技的另一种选法 —— 默认标准、级数够才能换、换了马上推算、出征后锁定、存档只在换过时多一键；
## 科技页那排键和实际效果说的是同一回事
extends RefCounted

const META := "user://test_tech_tree_02_meta.json"
const SETTINGS := "user://test_tech_tree_02_settings.json"
const TECH_PANEL := "res://ui/game/tech_panel.gd"


static func _flow(levels: Dictionary = {}) -> GameFlow:
	var db := ItemDatabase.new()
	db.load_dir()
	var f := GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	f.meta_path = META
	f.settings_path = SETTINGS
	f.tech_defs = GameFlow.load_techs()
	f.buff_defs = RunBuffs.load_all()
	for id in levels:
		f.meta.tech_levels[id] = levels[id]
	f.derive_techs()
	return f


static func run_choose(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 换选法：默认标准；级数不够换不了；换了马上推算，换回来和没换过一样；一局没了结时锁定")
	var f := _flow({"safe_box": 1, "endurance": 1, "thorough_search": 2, "scouting": 1})
	var m := f.meta
	var buffs0 := m.tech_buffs.duplicate()
	t.eq(m.tech_run_modes, {}, "默认都是标准的")
	t.check(not TechService.alt_on(m, &"thorough_search"), "问得到：没换")
	t.check(not f.choose_tech(&"safe_box", &"wide"), "接应队 1 级：长件托付还选不了")
	t.check(not f.choose_tech(&"endurance", &"ration"), "耐久 1 级：余粮还选不了")
	t.check(not f.choose_tech(&"thorough_search", &"nope"), "没有这一种")
	t.check(not f.choose_tech(&"warehouse", &"look"), "没有另一种的科技")
	t.check(f.choose_tech(&"thorough_search", &"look"), "细搜换成定搜")
	t.eq(int(m.tech_run_modes.get("look", 0)), 4, "2 级一局 4 次")
	t.check(not m.tech_buffs.has(&"tech_thorough_search_2"), "多搜的次数让出来了")
	t.check(TechService.alt_on(m, &"thorough_search") and TechService.alt_on(m, &"thorough_search", &"look"), "问得到：换了")
	t.check(f.choose_tech(&"scouting", &"listen"), "侦察换成听风")
	t.eq(int(m.tech_run_modes.get("listen", 0)), 5, "5 步")
	t.check(not m.tech_buffs.has(&"tech_scouting_1"), "不再精确看见")
	t.check(f.choose_tech(&"thorough_search", &"") and f.choose_tech(&"scouting", &""), "都换回标准")
	t.eq(m.tech_run_modes, {}, "规则撤掉")
	var a := m.tech_buffs.duplicate()
	a.sort()
	buffs0.sort()
	t.eq(a, buffs0, "局外 buff 和没换过一样")
	t.eq(m.tech_modes, {}, "存档里也不留")
	f.dev_set_tech_level(&"endurance", 2)
	t.check(f.choose_tech(&"endurance", &"ration"), "耐久 2 级：换成余粮")
	t.check(m.tech_buffs.has(&"tech_endurance_1") and not m.tech_buffs.has(&"tech_endurance_2"), "上限只加 1")
	f.dev_set_tech_level(&"endurance", 1)
	t.check(not m.tech_run_modes.has("ration") and m.tech_buffs.has(&"tech_endurance_1"), "退回 1 级：照标准的 1 级")


static func run_safe_sizes(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 长件托付：横 6×4、竖 4×6，面积不超过标准 2 级的 5×5")
	var f := _flow({"warehouse": 1, "safe_box": 2})
	t.eq(f.safe_size(), Vector2i(5, 5), "标准 2 级")
	t.check(f.choose_tech(&"safe_box", &"wide"), "换成横的")
	t.eq(f.safe_size(), Vector2i(6, 4), "横")
	t.check(f.choose_tech(&"safe_box", &"tall"), "直接换成竖的")
	t.eq(f.safe_size(), Vector2i(4, 6), "竖")
	t.check(f.choose_tech(&"safe_box", &""), "换回标准")
	t.eq(f.safe_size(), Vector2i(5, 5), "照旧")


static func run_save(t: TestCase) -> void:
	t.begin("TECH-TREE-02 · 存档：没换过不多一键；换过的读回来照样在用；老存档默认标准")
	var f := _flow({"safe_box": 2, "thorough_search": 1})
	var plain := f.meta.to_dict()
	t.check(not plain.has("tech_modes"), "没换过：存档里没有这一键")
	var old := MetaState.from_dict(plain, f.items, f.meta.rules, f.tech_defs)
	t.eq(old.safe_bonus, Vector2i(2, 2), "老存档：标准的")
	f.choose_tech(&"safe_box", &"wide")
	f.choose_tech(&"thorough_search", &"look")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
	t.eq(back.safe_bonus, Vector2i(3, 1), "读回来：长件·横")
	t.eq(int(back.tech_run_modes.get("look", 0)), 2, "读回来：定搜 1 级 2 次")
	t.check(TechService.alt_on(back, &"safe_box", &"wide"), "读回来问得到")


static func frame_panel(t: TestCase, root: Node) -> void:
	t.begin("TECH-TREE-02 · 科技页：有另一种的才摆键；级数不够灰着；按了就换，「现在」那行跟着变")
	UiText.lang = "zh"
	var f := _flow({"warehouse": 1, "safe_box": 1, "endurance": 2})
	var panel = load(TECH_PANEL).new()
	root.add_child(panel)
	panel.setup(f, UiPalette.cjk_font())
	panel.select(&"warehouse")
	t.eq(panel.alt_keys().size(), 0, "仓库扩建：没有另一种，不摆键")
	panel.select(&"safe_box")
	t.eq(panel.alt_keys().size(), 3, "接应队：标准、横、竖")
	t.check((panel.alt_keys()[&"wide"] as Button).disabled, "1 级：横的灰着")
	t.check((panel.alt_keys()[&"wide"] as Button).tooltip_text.contains("2"), "悬停说到几级")
	panel.select(&"endurance")
	var key: Button = panel.alt_keys()[&"ration"]
	t.check(not key.disabled, "2 级：余粮能按")
	key.pressed.emit()
	t.check(TechService.alt_on(f.meta, &"endurance", &"ration"), "按了就换")
	t.check(String(panel.panel_texts()["effect"]).contains("第一次休息"), "「现在」写的是余粮：%s" % panel.panel_texts()["effect"])
	t.check(String(panel.panel_texts()["effect"]).contains("+1"), "上限只加 1")
	t.eq((panel.alt_keys()[&"ration"] as Button).theme_type_variation, UiTheme.BUTTON_STONE_PRIMARY, "在用的那颗是主档")
	panel.queue_free()
