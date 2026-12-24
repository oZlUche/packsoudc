## 一线（P07-L1）候选的两个开关（敌人身家与战后实收已默认开放）（[constant GameSettings.P07_SWITCHES]）：都默认关、各存各的、和大地六项互不牵连；
## 真实出发时只开一项 = 只有那一项的本局记录建起来
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const PREFIX := "p07_l1_sw"


static func _on(s: GameSettings) -> Array:
	return GameSettings.P07_SWITCHES.filter(func(k: String) -> bool: return bool(s.get(k)))


static func run_settings(t: TestCase) -> void:
	t.begin("一线三个开关 · 设置：都默认关；各存各的；大地「六项一起」不带上它们；拆开之前的文件照旧读")
	var s := GameSettings.new()
	t.eq(_on(s), [], "都默认关")
	for k in GameSettings.P07_SWITCHES:
		var one := GameSettings.new()
		one.set(k, true)
		var back := GameSettings.from_dict(JSON.parse_string(JSON.stringify(one.to_dict())))
		t.eq([_on(back), back.earth_trial], [[k], true], "只开 %s：存了再读还是只开它，大地照默认" % k)
	s.earth_trial = true
	t.eq(_on(s), [], "大地六项一起开：一线三项不动")
	t.eq(_on(GameSettings.from_dict(s.to_dict())), [], "存了再读也不动")
	var old := GameSettings.new().to_dict()
	for k in GameSettings.EARTH_SWITCHES + GameSettings.P07_SWITCHES:
		old.erase(k)
	t.eq(_on(GameSettings.from_dict(old)), [], "旧文件没有这几个键：都关")
	old["earth_trial"] = true
	t.eq(_on(GameSettings.from_dict(old)), GameSettings.P07_SWITCHES, "拆开之前那一个开着：三项也开着")


static func run_depart(t: TestCase) -> void:
	t.begin("一线三个开关 · 出发：只开一项，只建那一项的本局记录；只开大地六项，一线一样都不建")
	var c := E._content()
	for only in [""] + GameSettings.P07_SWITCHES:
		var f := Support.flow(c, PREFIX, 0.0)
		f.settings.earth_trial = only == ""
		if only != "":
			f.settings.set(only, true)
		var run := f.begin(c.chapter, null, 7, [] as Array[int], CS._character(c, &"andreus"), [])
		t.not_null(run, "出发（%s）" % (only if only != "" else "只开大地"))
		if run != null:
			t.eq([not run.hunt_run.is_empty() and not run.sun_run.is_empty(), not run.battle_receipt.is_empty(),
				P07EncounterActions.on(run) and P07TheftSettlement.on(run) and P07AndreusTen.on(run)],
				[only == "p07_faith_runs", true, only == "p07_encounter"], "两类记录各跟各的开关；战后实收已转正，都有")
			t.eq(run.earth_trial.is_empty(), only != "", "分担防护只跟大地")
			run.dispose()
		Support.cleanup(PREFIX)


static func frame_settings_page(t: TestCase, root: Window) -> void:
	t.begin("一线三个开关 · 设置页开发区：三个签各拨各的")
	var w := preload("res://tests/ui/test_base_warehouse_178.gd")
	var f := w._flow()
	var page = load("res://ui/game/settings_screen.gd").new()
	page.flow = f
	page.font = UiPalette.cjk_font()
	root.add_child(page)
	page.open({})
	for k in GameSettings.P07_SWITCHES:
		var key: Button = page._p07_btns[StringName(k)]
		key.pressed.emit()
		t.eq([_on(f.settings), key.button_pressed, f.settings.earth_trial], [[k], true, true], "只拨 %s，大地六项不动" % k)
		key.pressed.emit()
	t.eq(_on(f.settings), [], "再拨一次都关回去")
	page.queue_free()
	w._cleanup()
