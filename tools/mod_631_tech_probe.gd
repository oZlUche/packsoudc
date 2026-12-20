## MOD-631 界面层这一半：基地科技页签在开放前后的样子、科技面板【点亮 / 升级】键、通知次数。测试与表格工具共用。
extends RefCounted

const G := preload("res://core/run/mod_631/mod631_tech_gate.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_631"
const OPENER := &"society_first_survey"
const ONE := &"bargain"     # 单级、只花 1 见识、没前置
const TWO := &"level_remove"     # 两级（2、3 见识）


## 新档（门控开着）、教程过了；[param grant] 真 = 【直接置位】科技设施开放
static func open(root: Window, grant: bool = false) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	var dir := DirAccess.open(CoachOverlay.DIR)
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".json") and not flow.meta.coach_seen.has(f.get_basename()):
				flow.meta.coach_seen.append(f.get_basename())
	GameDirector.fades_allowed = false
	if flow.settings != null:
		flow.settings.ui_fades = false
	flow.sync_commissions()
	if grant:
		flow.meta.commissions.grants[String(G.FACILITY)] = true     # 【直接置位】= 办成那份剧情写的那一格
	var counter := {"changed": 0}
	flow.meta.changed.connect(func() -> void: counter["changed"] = int(counter["changed"]) + 1)
	return [game, flow, counter]


static func close(game) -> void:
	if game != null and is_instance_valid(game):
		game.get_parent().remove_child(game)
		game.free()
	Support.cleanup(PREFIX)


## 进基地、切到科技页签
static func to_tech(game, flow: GameFlow):
	if flow.screen != GameFlow.Screen.META:
		flow.show_meta()
	var screen = game.base()
	screen.show_tab("tech")
	return screen


## 此刻界面：页签显示的是说明板还是科技面板；面板在的话选中 [param id] 的键
static func look(screen, id: StringName) -> Dictionary:
	var locked: Control = screen.locked_page()
	var tech = screen.get("_tech")
	var out := {"tab": screen.page(), "locked_shown": locked != null and locked.is_visible_in_tree(), "panel_built": tech != null,
		"panel_shown": tech != null and (tech as Control).is_visible_in_tree(), "key": "none", "key_disabled": true, "said": ""}
	if tech != null:
		tech.select(id)
		var b: Button = tech.upgrade_button(id)
		if b != null:
			out["key"] = b.text
			out["key_disabled"] = b.disabled
		out["said"] = tech.get("_last_said")
	return out


## 按【点亮 / 升级】键（键发 pressed，和鼠标点一样走面板的 upgrade）。键不在 / 灰着返回 false 不发
static func press(screen, id: StringName) -> bool:
	var tech = screen.get("_tech")
	if tech == null:
		return false
	tech.select(id)
	var b: Button = tech.upgrade_button(id)
	if b == null or b.disabled or not b.is_visible_in_tree():
		return false
	b.pressed.emit()
	return true


## 拿着一个旧键（开放前 / 上一次刷新时的）直接发 pressed：模拟界面没刷新时的重复确认
static func press_stale(b: Button) -> void:
	if b != null and is_instance_valid(b):
		b.pressed.emit()
