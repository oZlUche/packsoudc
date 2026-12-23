## 读取存档（089，作者定）：三个存档位各一行 —— 摘要（第几局、撤离 / 战败、有没有进行中的一局、是不是当前位）、
## 「载入」（切过去接着玩）、空位是「在这一位开新的游戏」、「删除」（点两次确认）。三位都满了从「新的游戏」进来时顶上一句提示。
extends GameScreen

var _armed_delete: int = -1
var _armed_ticket: Dictionary = {}     # MOD-221：第一次点「删除」时这一位的凭据，第二次点时复核


func open(payload: Dictionary) -> void:
	_backdrop()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slab_screen().add_child(center)     # 157 补充三：内容在一整块石板上
	var col := _vbox(12)
	col.custom_minimum_size.x = 860
	center.add_child(col)
	var plate := TitlePlate.new(UiText.t("slots.title"))     # 226 批二：标题刻在标题牌上（整屏石板，同结算屏）
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(plate)
	# 098：读不出来的存档已备份 —— 这一句比「三位都满了」更要紧，优先写它
	var notice := String(payload.get("notice", ""))     # MOD-207 / 221：读取、新建、删除没成的那一句（可重试）优先
	if notice == "":
		notice = flow.backup_notice()
	if notice != "":
		warn(notice)     # 226 批一：提示句走告示卷轴
	elif bool(payload.get("full", false)):
		say(UiText.t("slots.full"))
	var repaired := flow.repair_notice()     # 173：读档修复报告（和 098 的备份提示同一处）
	if repaired != "":
		var note := UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_SUMMARY_NOTE)     # 226 批四：修复报告写在一张便条上
		note.name = "RepairNote"
		note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(note)
		note.add_child(UiTheme.rich_line(repaired, 15, UiTheme.INK_WARN, 840))     # 10-31：退的钱画金币
	for n in range(1, SaveSlots.COUNT + 1):
		col.add_child(_row(n))
	col.add_child(HSeparator.new())
	var back := ScrollKey.make(UiText.t("slots.back"), flow.to_main_menu)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(back)


func _row(n: int) -> Control:
	var panel := _panel(12)
	var row := _hbox(12)
	panel.add_child(row)
	var summary := flow.slots.summary(n, flow.items, flow.meta_rules) if flow.slots != null else {"exists": false}
	var exists := bool(summary.get("exists", false))
	var text := UiText.t("slots.slot") % n + UiText.t("slots.sep")
	if exists:
		text += UiText.t("slots.summary") % [int(summary.get("runs", 0)) + 1, int(summary.get("extractions", 0)), int(summary.get("deaths", 0)),
			UiText.t("slots.in_run") if bool(summary.get("has_run", false)) else ""]
		if int(summary.get("newer", 0)) > 0:
			text += UiText.t("slots.newer_tag")
	else:
		text += UiText.t("slots.empty")
	if flow.slot == n:
		text += UiText.t("slots.current")
	var l := _label(text, 14, UiPalette.FG if exists else UiPalette.DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var slot := n
	if exists:
		row.add_child(ScrollKey.primary(UiText.t("slots.load"), func(): load_slot(slot)))     # 乙 石刻：读、开新档是主键，删是矮键
		var del := ScrollKey.short(UiText.t("slots.delete"), func(): delete_slot(slot))
		RightCancel.bind(del, disarm_delete)     # 409 第 2 条：点了第一下之后右键 = 不删了
		row.add_child(del)
	else:
		row.add_child(ScrollKey.primary(UiText.t("slots.new_here"), func(): new_game_here(slot)))
	return panel


## MOD-207：没成就留在读档页（重画一遍，当前位标记照实），写失败 / 打开失败的提示写在顶上
func load_slot(n: int) -> bool:
	if flow.load_slot(n):
		return true
	if flow.screen == GameFlow.Screen.SLOTS:
		_reopen({"notice": flow.slot_switch_notice()})
	return false


## MOD-221：没成就留在读档页重画，顶上写原因
func new_game_here(n: int) -> bool:
	if flow.new_game_in(n):
		return true
	if flow.screen == GameFlow.Screen.SLOTS:
		_reopen({"notice": flow.slot_op_notice()})
	return false


## 点两次才删：第一次只是武装起来、提示一句，并记下这一位此刻的凭据；第二次按凭据复核后才删。
## 没删成也解除武装、留在读档页（MOD-221）
func delete_slot(n: int) -> bool:
	if _armed_delete != n:
		_armed_delete = n
		_armed_ticket = flow.slot_ticket(n, "delete")
		warn(UiText.t("slots.confirm_delete_slot") % (UiText.t("slots.slot") % n))
		return false
	var tk := _armed_ticket
	_armed_delete = -1
	_armed_ticket = {}
	var ok := flow.delete_slot(n, tk)
	_reopen({"notice": flow.slot_op_notice()})
	return ok


func armed_delete() -> int:
	return _armed_delete


## 409 第 2 条：撤掉「再点一次就删」。返回原来是不是武装着
func disarm_delete() -> bool:
	if _armed_delete < 0:
		return false
	_armed_delete = -1
	_armed_ticket = {}
	return true


## 090：Esc = 回主菜单
func escape() -> bool:
	flow.to_main_menu()
	return true
