## P07-L1-20 A2：马库斯协防的一行（背包棋盘下、战前页玩家那列；[P07MarcusGuardRun]）。
## 「协防 · 格挡 7 · 原规则 5」，停上去看明细：主盾、各副盾折算、副盾合计、其他来源、生效（其他来源压过盾组时写明）。
## 只读编译结果（预览与真打同一条），不改装备、军功、编号或存档；不是马库斯 / 开关没开时整行隐藏
class_name P07MarcusGuardRunNote
extends VBoxContainer

const WIDTH := 520.0

var view: Dictionary = {}
var names: Dictionary = {}
## 停上去时用的悬浮窗（背包面板的那只，和数值栏同一只）
var tip: HoverTip = null
var _line: Label = null


func _init() -> void:
	name = "MarcusGuard"
	_line = UiTheme.make_label("", 14, UiTheme.INK)
	_line.name = "GuardLine"
	_line.mouse_filter = Control.MOUSE_FILTER_STOP
	_line.mouse_entered.connect(hover)
	_line.mouse_exited.connect(func():
		if tip != null:
			tip.release())
	add_child(_line)
	visible = false


## 按一份编译结果刷新（[param items] 给名字用）
func show_spec(spec: CombatantSpec, items: ItemDatabase) -> void:
	view = P07MarcusGuardRun.view_of(spec)
	names = CombatantSpec.item_names(spec, items)
	visible = bool(view.get("on", false))
	if not visible:
		return
	_line.text = "%s · %s" % [P07MarcusGuardRun.tx("title"), P07MarcusGuardRun.tx("note") % [int(view["value"]), int(view["off_value"])]]


## 停上去：明细窗贴在这一行下面
func hover() -> void:
	if tip != null and visible:
		tip.show_text(tip_text(), _line.global_position + Vector2(0, _line.size.y))


## 悬浮窗正文：明细行 + 规则一句
func tip_text() -> String:
	var rows := P07MarcusGuardRun.lines(view.get("pick", {}), names)
	rows.append(P07MarcusGuardRun.tx("rule"))
	return "\n".join(rows)


func line_text() -> String:
	return _line.text
