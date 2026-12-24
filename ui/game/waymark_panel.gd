## TECH-LAB-01：地图右下的小纸片。站在岔路上挑一条走过的路标记（[WaymarkModule]），Ⅲ级时下面多一颗【比回程】
class_name WaymarkPanel
extends PanelContainer

signal closed()
## 挑上了、抹掉了图上这个点
signal picked(node: int)
signal compare_asked()

var mod: WaymarkModule = null
## 翻开时站在哪
var at := -1
var _bearing: Callable
## 挑路时每条的编号：{点号: "1"}，地图照着写在点下面
var numbers := {}


## [param bearing] = `func(从, 到) -> String`：在哪一边
func _init(p_mod: WaymarkModule, here: int, bearing: Callable) -> void:
	mod = p_mod
	at = here
	_bearing = bearing
	for to in mod.choices():
		numbers[to] = str(numbers.size() + 1)
	name = "WaymarkPanel"
	UiTheme.panel_margins(self, UiTheme.PANEL_PARCHMENT, 32, 14, 24, 14)
	_fill()


## 比过了：换成写结果
func show_result(lines: Array[String]) -> void:
	numbers = {}
	UiTheme.clear_children(self)
	var col := UiTheme.vbox(10)
	add_child(col)
	for i in lines.size():
		var last := i == lines.size() - 1
		col.add_child(UiTheme.make_label(lines[i], 18 if last else 16, UiPalette.FG))
	var x := ScrollKey.make(UiText.t("gift.close"), func(): closed.emit())
	x.name = "Close"
	col.add_child(x)
	reset_size.call_deferred()


func _fill() -> void:
	UiTheme.clear_children(self)
	var col := UiTheme.vbox(10)
	add_child(col)
	var list := mod.choices()
	if not list.is_empty():
		col.add_child(UiTheme.make_label(UiText.t("waymark.pick") % mod.room(), 18, UiPalette.FG))
		var grid := GridContainer.new()
		grid.columns = 2
		for to in list:
			var b := StoneChip.make("%s · " % numbers[to] + UiText.t("waymark.road") % [_bearing.call(at, to), mod.route_of(at, to).size()], func():
				mod.toggle(to)
				picked.emit(to)
				_fill())
			b.name = "Road_%d" % to
			b.set_pressed_no_signal(mod.has_mark(at, to))
			grid.add_child(b)
		col.add_child(grid)
	var foot := UiTheme.hbox(10)
	if mod.level >= 3 and not mod.compared:
		var c := ScrollKey.make(UiText.t("waymark.compare"), func(): compare_asked.emit())
		c.name = "Compare"
		var why := mod.why_not_compare()
		c.disabled = why != ""
		c.tooltip_text = why if why != "" else UiText.t("waymark.compare_tip")
		foot.add_child(c)
	var x := ScrollKey.make(UiText.t("role.cancel"), func(): closed.emit())
	x.name = "Close"
	foot.add_child(x)
	col.add_child(foot)
	reset_size.call_deferred()
