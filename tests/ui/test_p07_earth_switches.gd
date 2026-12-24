## 大地六项试验各有各的开关（[constant GameSettings.EARTH_SWITCHES]）：LIVE-EARTH-01 起都默认开；只开一项时只有那一项出现，另外五项都不出现；
## 出发时定的三项改了只管下一趟；拆开之前的设置文件和存档照旧读。真实路线用 1E / 1U 那条（安德烈乌斯奉大地、种子 38）
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
const Altar := preload("res://tests/run/test_p07_altar_preview.gd")
const TrialUi := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const PREFIX := "p07_earth_sw"


static func _only(s: GameSettings, key: String) -> void:
	s.earth_trial = false
	if key != "":
		s.set(key, true)


static func _on(s: GameSettings) -> Array:
	return GameSettings.EARTH_SWITCHES.filter(func(k: String) -> bool: return bool(s.get(k)))


static func run_settings(t: TestCase) -> void:
	t.begin("大地六项开关 · 设置：都默认开；各存各的；放行之前的文件读进来也是开；「六项一起」读写都对")
	var s := GameSettings.new()
	t.eq([_on(s), s.earth_trial], [GameSettings.EARTH_SWITCHES, true], "都默认开")
	for k in GameSettings.EARTH_SWITCHES:
		_only(s, k)
		var back := GameSettings.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		t.eq([_on(back), back.earth_trial], [[k], false], "只开 %s：存了再读还是只开它" % k)
	s.earth_trial = true
	t.eq([_on(s), s.earth_trial], [GameSettings.EARTH_SWITCHES, true], "六项一起开")
	t.check(not s.to_dict().has("earth_trial"), "「六项一起」不单独写进文件")
	s.earth_trial = false
	t.eq(_on(s), [], "六项一起关")
	var old := GameSettings.new().to_dict()
	old.erase(GameSettings.EARTH_LIVE)
	for k in GameSettings.EARTH_SWITCHES:
		old[k] = false
	t.eq(_on(GameSettings.from_dict(old)), GameSettings.EARTH_SWITCHES, "放行之前的文件，六项都写着关：读进来都开")
	for k in GameSettings.EARTH_SWITCHES:
		old.erase(k)
	t.eq(_on(GameSettings.from_dict(old)), GameSettings.EARTH_SWITCHES, "更早的文件没有这几个键：都开")
	old["earth_trial"] = false
	t.eq(_on(GameSettings.from_dict(old)), GameSettings.EARTH_SWITCHES, "更早的文件那一个关着：都开")
	var off := GameSettings.from_dict(old)
	off.earth_share = false
	t.eq(_on(GameSettings.from_dict(off.to_dict())).has("earth_share"), false, "放行以后自己关掉的：再读还是关着")


static func run_tools(t: TestCase) -> void:
	t.begin("大地六项开关 · 存档：拖盾预览和背包试摆记在这一局里；没开不多写键；拆开之前的局照旧看「分担防护」的状态")
	t.eq(P07EarthTrial.load_tools(null), {}, "没有：当没记过")
	t.eq(P07EarthTrial.load_tools({"drag": true}), {}, "缺一半：当没记过")
	t.eq(P07EarthTrial.load_tools({"drag": 1, "layout": false}), {}, "不是真假：当没记过")
	var f := Altar._flow(&"earth")
	var run := f.run
	run.earth_trial = {}
	P07EarthTrial.set_tools(run, false, false)
	t.check(not run.to_dict().has("earth_tools"), "都没开：不写键")
	t.eq(_tools(run), [false, false], "都没开")
	for want in [[true, false], [false, true], [true, true]]:
		P07EarthTrial.set_tools(run, want[0], want[1])
		run.earth_tools = P07EarthTrial.load_tools(JSON.parse_string(JSON.stringify(run.to_dict()))["earth_tools"])
		t.eq(_tools(run), want, "存了再读：%s" % str(want))
	P07EarthTrial.start(run, 1)
	P07EarthTrial.set_tools(run, false, false)
	t.eq(_tools(run), [false, false], "只开着分担防护：两样都不出现")
	run.earth_tools = {}
	t.eq(_tools(run), [true, true], "拆开之前的局（有状态、没记这两样）：照旧两样都有")
	run.dispose()
	Support.cleanup(Altar.PREFIX)


static func _tools(run: RunState) -> Array:
	return [P07EarthTrial.tool_open(run, P07EarthTrial.TOOL_DRAG), P07EarthTrial.tool_open(run, P07EarthTrial.TOOL_LAYOUT)]


static func frame_camp_and_altar(t: TestCase, root: Window) -> void:
	t.begin("大地六项开关 · 万神院免费试摆、神坛改信预览：只认自己那一个")
	var f := W178._flow()
	var p := TrialUi._panel(f, root)
	var a := Altar._flow(&"earth")
	for k in [""] + GameSettings.EARTH_SWITCHES:
		_only(f.settings, k)
		p.refresh()
		t.eq(p.find_child("EarthTrial", true, false) != null, k == "earth_free_trial", "开着「%s」：万神院入口" % k)
		_only(a.settings, k)
		t.eq(P07AltarPreview.applies(a, &"brute"), k == "earth_convert_preview", "开着「%s」：神坛先看取舍" % k)
	p.free()
	a.run.dispose()
	Support.cleanup(Altar.PREFIX)


static func frame_each_in_run(t: TestCase, root: Window) -> void:
	t.begin("大地六项开关 · 一趟里：逐项单开，分担防护的状态、拖盾预览、背包试摆、战后那几行只跟自己的开关")
	UiText.lang = "zh"
	for k in [""] + GameSettings.EARTH_SWITCHES:
		var o := U.route(root, PREFIX, "", [k] if k != "" else [])
		var run: RunState = o["run"]
		t.check(run != null, "开着「%s」：走通路线" % k)
		if run == null:
			R._free(o["g"])
			Support.cleanup(PREFIX)
			continue
		var flow: GameFlow = o["flow"]
		t.eq(not run.earth_trial.is_empty(), k == "earth_share", "开着「%s」：分担防护的状态" % k)
		t.eq(_tools(run), [k == "earth_drag_preview", k == "earth_pack_layout"], "开着「%s」：拖盾预览、背包试摆" % k)
		var panel := U.open_bag(o["g"])
		U.grab(panel, (o["a"] as ItemInstance).uid)
		t.eq(panel.earth_drag != null, k == "earth_drag_preview", "开着「%s」：背包里拿起护板" % k)
		panel.drag_layer().cancel()
		U.close_bag(o["g"])
		var fight := R._battle(o["g"], flow, run)
		t.check(not fight.is_empty(), "开着「%s」：打了一场" % k)
		t.eq((fight.get("earth", []) as Array).size(), 1 if k == "earth_battle_facts" else 0, "开着「%s」：战后写守护给了谁" % k)
		t.eq(run.earth_events.size(), 1 if k in ["earth_battle_facts", "earth_share"] else 0, "开着「%s」：记账" % k)
		t.check(not bool(fight.get("earth_found", false)), "没试用：没有首次发现")
		R._free(o["g"])
		Support.cleanup(PREFIX)


static func frame_share_alone(t: TestCase, root: Window) -> void:
	t.begin("大地六项开关 · 只开分担防护：选牌照样附试用，接受后实战照样认出首次发现、写那一行；战后不写给了谁。局中改开关只管下一趟")
	UiText.lang = "zh"
	var o := U.route(root, PREFIX, "", ["earth_share"])
	var run: RunState = o["run"]
	t.check(run != null, "走通路线")
	if run == null:
		R._free(o["g"])
		return
	var flow: GameFlow = o["flow"]
	R._battle(o["g"], flow, run)
	Support.settle(flow)
	t.check(bool(run.earth_trial["offerable"]), "打过普通传递：记可试用")
	t.check(U.tidy(run, (o["a"] as ItemInstance).uid), "护板摆回原处")
	flow.settings.earth_share = false
	flow.settings.earth_drag_preview = true
	t.eq([run.earth_trial.is_empty(), _tools(run)], [false, [false, false]], "局中改开关：这一趟不变")
	R._to_normal_pick(LevelModule.of(run))
	var w := flow.earth_trial_offer()
	t.check(w != "", "下一次普通选牌：附试用")
	flow.earth_trial_answer(w, true)
	t.check(P07EarthTrial.active(run), "接受：本趟生效")
	var fight := R._battle(o["g"], flow, run)
	t.eq([(fight.get("earth", []) as Array).size(), bool(fight.get("earth_found", false))], [0, true], "实战：不写给了谁，写首次发现")
	var screen = (o["g"] as Node).call("overlay")
	var rows: Array = []
	if screen != null and screen.view() != null and screen.view().earth_box() != null:
		rows = screen.view().earth_box().find_children("Earth*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	t.eq(rows, [UiText.t("fact.earth_found")], "战后只有首次发现那一行")
	R._free(o["g"])
	Support.cleanup(PREFIX)


static func frame_settings_page(t: TestCase, root: Window) -> void:
	t.begin("大地六项开关 · 设置页开发区：六个签各拨各的，「六项一起」一次拨完")
	var f := W178._flow()
	var page = load("res://ui/game/settings_screen.gd").new()
	page.flow = f
	page.font = UiPalette.cjk_font()
	root.add_child(page)
	page.open({})
	t.eq(page._earth_btns.keys().map(func(k: StringName) -> String: return String(k)), GameSettings.EARTH_SWITCHES, "六个签，和设置里的次序一样")
	for k in GameSettings.EARTH_SWITCHES:
		f.settings.earth_trial = false
		var key: Button = page._earth_btns[StringName(k)]
		key.pressed.emit()
		t.eq(_on(f.settings), [k], "按「%s」：只开它" % key.text)
		t.eq(page._earth_btns.values().filter(func(b: Button) -> bool: return b.button_pressed), [key], "只有它亮着")
		t.check(not page._earth_trial_btn.button_pressed, "「六项一起」不亮")
	f.settings.earth_trial = false
	page._earth_trial_btn.pressed.emit()
	t.eq([_on(f.settings), page._earth_trial_btn.button_pressed], [GameSettings.EARTH_SWITCHES, true], "按「六项一起」：都开、亮着")
	page._earth_trial_btn.pressed.emit()
	t.eq(_on(f.settings), [], "再按：都关")
	page.free()
