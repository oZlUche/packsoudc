## SKILL-HUNDRED-01：战前屏的【百器】小窗 —— 最先出的六招（几秒、什么东西、哪一招、多重）、共需多少耐力，换快慢、指定起手。
## 数都从 [HundredArms.plan] 来，和开战后真打的是同一份排队
class_name HundredBox
extends PanelContainer

signal changed()

const SHOWN := 6
const WIDTH := 460.0
const FONT_SIZE := 15

var run: RunState = null
var _col: VBoxContainer = null
## 每一行 [Button, uid]
var rows: Array = []
var modes: Dictionary = {}


func setup(p_run: RunState) -> void:
	run = p_run
	name = "HundredBox"
	UiTheme.panel_margins(self, UiTheme.PANEL_SUMMARY_NOTE, 22, 24, 22, 18)
	UiTheme.apply_tone(self, UiTheme.PANEL_SUMMARY_NOTE)
	_col = UiTheme.vbox(6)
	_col.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(_col)
	refresh()


func refresh() -> void:
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	rows.clear()
	modes.clear()
	var lv := LevelModule.of(run)
	if not SkillHundredPerk.has(lv):
		return
	var head := UiTheme.hbox(8)
	_col.add_child(head)
	head.add_child(UiTheme.make_label(UiText.t("hundred.title"), 20, UiTheme.INK))
	var now := SkillHundredPerk.mode_of(lv)
	for m in SkillHundredPerk.modes(lv):
		var b := UiTheme.make_stone_button(UiText.t("hundred.mode_" + String(m)), set_mode.bind(m), false, Vector2(64, 34), FONT_SIZE)
		b.toggle_mode = true
		b.set_pressed_no_signal(m == now)
		head.add_child(b)
		modes[m] = b
	if now == SkillHundredPerk.REST:
		_line(UiText.t("hundred.rest"))
		return
	var e := SkillHundredPerk.arms_of(lv, run.compile_player(true))
	if e == null:
		_line(UiText.t("hundred.empty"))
		return
	for hit in e.plan(SHOWN):
		var uid := int(hit["uid"])
		var inst := run.board.get_item(uid)
		var text := UiText.t("hundred.row") % [String.num(float(hit["sec"]), 1), Names.of_item(inst) if inst != null else "?",
			SkillHundredPerk.kind_name(StringName(String(hit["kind"]))), int(hit["raw"])]
		if bool(hit["finish"]):
			text += UiText.t("hundred.row_finish")
		var row := UiTheme.make_stone_button(text, set_first.bind(uid), false, Vector2(WIDTH, 34), FONT_SIZE)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.tooltip_text = UiText.t("hundred.first")
		_col.add_child(row)
		rows.append([row, uid])
	_line(UiText.t("hundred.need") % [TextTemplate.num(e.cost * SHOWN), String.num(e.drain_per_sec(), 1)])
	_line(UiText.t("hundred.first"))
	if SkillHundredPerk.first_of(lv) != 0:
		_col.add_child(UiTheme.make_stone_button(UiText.t("hundred.auto"), set_first.bind(0), false, Vector2(160, 34), FONT_SIZE))


func _line(text: String) -> void:
	_col.add_child(UiTheme.make_wrapped(text, FONT_SIZE, UiTheme.INK, WIDTH))


func set_mode(mode: StringName) -> void:
	SkillHundredPerk.set_mode(LevelModule.of(run), mode)
	refresh()
	changed.emit()


func set_first(uid: int) -> void:
	SkillHundredPerk.set_first(LevelModule.of(run), uid)
	refresh()
	changed.emit()
