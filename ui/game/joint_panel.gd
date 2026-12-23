## JOINT-02：地图右下的小纸片，用这一趟的联合服务（[JointModule]）。两种情报：几颗写着方位和步数的键，数字和地图上那个点下面的数字对得上；
## 一锅两吃：挑两种食材、挑换哪一份，再点「当场吃」或「留到下一处」
class_name JointPanel
extends PanelContainer

## 做完了，要说的一句
signal done(said: String)
## 挑上了图上这个点：地图转过去让人看见
signal looked(node: int)

const MOST := 8     # 情报最多列几个（近的在前）

var mod: JointModule = null
## 翻开时站在哪
var at := -1
var chosen: Array[int] = []
var dish: StringName = &""
## 情报：{点号: "1"}，地图照着写在点下面
var numbers := {}
var _bearing: Callable


## [param bearing] = `func(点号) -> String`：在脚下的哪一边
func _init(p_mod: JointModule, bearing: Callable) -> void:
	mod = p_mod
	_bearing = bearing
	at = mod.where()
	name = "JointPanel"
	UiTheme.panel_margins(self, UiTheme.PANEL_PARCHMENT, 32, 14, 24, 14)
	if mod.is_route():
		for p in mod.places().slice(0, MOST):
			numbers[int(p["node"])] = str(numbers.size() + 1)
	_fill()


func _fill() -> void:
	UiTheme.clear_children(self)
	var col := UiTheme.vbox(10)
	add_child(col)
	col.add_child(UiTheme.make_label(JointServices.name_of(mod.service), 18, UiPalette.FG))
	var foot := UiTheme.hbox(10)
	if mod.is_route():
		_fill_places(col)
		foot.add_child(_do("Mark", UiText.t("joint.mark"), chosen.is_empty(), _mark))
	else:
		_fill_pot(col)
		var ready := chosen.size() == JointModule.NEED and dish != &""
		foot.add_child(_do("Eat", UiText.t("joint.eat"), not ready, _cook.bind(false)))
		if mod.can_keep():
			foot.add_child(_do("Keep", UiText.t("joint.keep"), not ready, _cook.bind(true)))
	foot.add_child(_do("Close", UiText.t("role.cancel"), false, func(): done.emit("")))
	col.add_child(foot)
	reset_size.call_deferred()


func _fill_places(col: Control) -> void:
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_n") % mod.room(), 14, UiPalette.DIM))
	var grid := GridContainer.new()
	grid.columns = 2
	for p in mod.places():
		var to := int(p["node"])
		if not numbers.has(to):
			continue
		grid.add_child(_chip("Place_%d" % to, "%s · %s" % [numbers[to], UiText.t("spec.hint_side") % [_bearing.call(to), int(p["steps"])]], chosen.has(to), func(): toggle(to)))
	col.add_child(grid)


func _fill_pot(col: Control) -> void:
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_food"), 14, UiPalette.DIM))
	var grid := GridContainer.new()
	grid.columns = 3
	var seen := {}
	for inst in mod.ingredients():     # 一种一颗：同一种交哪一件都一样
		if seen.has(inst.def.id):
			continue
		seen[inst.def.id] = true
		grid.add_child(_chip("Food_%s" % inst.def.id, Names.of(inst.def), chosen.has(inst.uid), func(): toggle(inst.uid)))
	col.add_child(grid)
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_dish"), 14, UiPalette.DIM))
	var row := UiTheme.hbox(6)
	for d in mod.dishes():
		row.add_child(_chip("Dish_%s" % d, Names.of(mod.item(d)), dish == d, func(): pick_dish(d)))
	col.add_child(row)


## 点一下挑上，再点放下；挑满了换掉最早那个
func toggle(what: int) -> void:
	if chosen.has(what):
		chosen.erase(what)
	else:
		chosen.append(what)
		if mod.is_route():
			looked.emit(what)
		if chosen.size() > (mod.room() if mod.is_route() else JointModule.NEED):
			chosen.pop_front()
	_fill()


func pick_dish(d: StringName) -> void:
	dish = d
	_fill()


func _mark() -> void:
	if mod.mark(chosen):
		done.emit(UiText.t("joint.marked"))


func _cook(keep: bool) -> void:
	var said := mod.cook(chosen, dish, keep)
	if said != "":
		done.emit(said)


func _chip(p_name: String, text: String, on: bool, handler: Callable) -> Button:
	var b := StoneChip.make(text, handler)
	b.name = p_name
	b.set_pressed_no_signal(on)
	return b


func _do(p_name: String, text: String, off: bool, handler: Callable) -> Button:
	var b := ScrollKey.make(text, handler)
	b.name = p_name
	b.disabled = off
	return b
