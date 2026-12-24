## JOINT-02：地图右下的小纸片，用这一趟的联合服务（[JointModule]）。两种情报：几颗写着方位和步数的键，数字和地图上那个点下面的数字对得上；
## 晶石献仪、灯下施食：神坛屏上也翻同一张。
## 晶货鉴样（店里也翻同一张）、腺体分离：挑自己的一件，再挑换成哪一种。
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
## 晶石献仪：献哪一枚、挑哪种元素、赐福哪一件。灯下施食：供哪一份（[member offering]），延长哪几份记在 [member chosen]
var offering := 0
var element: StringName = &""
var target := 0
## 晶货鉴样、腺体分离：换成哪一种
var want: StringName = &""
## 情报：{点号: "1"}，地图照着写在点下面
var numbers := {}
var _bearing: Callable


## [param bearing] = `func(点号) -> String`：在脚下的哪一边
func _init(p_mod: JointModule, bearing: Callable = Callable()) -> void:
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
	elif mod.service == JointServices.RITE:
		_fill_rite(col)
		foot.add_child(_do("Give", UiText.t("joint.give"), offering == 0 or target == 0, _give))
	elif mod.service == JointServices.LAMP:
		_fill_lamp(col)
		foot.add_child(_do("Give", UiText.t("joint.give"), offering == 0 or chosen.is_empty(), _give))
	elif mod.service == JointServices.ASSAY:
		_fill_assay(col)
		foot.add_child(_do("Swap", UiText.t("joint.swap"), want == &"", _swap))
	elif mod.service == JointServices.GLAND:
		_fill_gland(col)
		var run := mod.run_state()
		var gland := run.board.get_item(offering)
		foot.add_child(_do("Swap", UiText.t("joint.swap"), gland == null or not JointTrade.splits(run, gland, mod.tier).has(want), _swap))
		if mod.tier >= 3:
			var lost := want == &"" or JointTrade.lair(run, want) < 0
			var mark := _do("Track", UiText.t("joint.track"), lost, _track)
			mark.tooltip_text = UiText.t("joint.no_lair") if lost and want != &"" else UiText.t("joint.track_tip")
			foot.add_child(mark)
	else:
		_fill_pot(col)
		var full := chosen.size() == JointModule.NEED and dish != &""
		foot.add_child(_do("Eat", UiText.t("joint.eat"), not full, _cook.bind(false)))
		if mod.can_keep():
			foot.add_child(_do("Keep", UiText.t("joint.keep"), not full, _cook.bind(true)))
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


## 一种一颗：同一种交哪一件都一样。[param off] = `func(这件) -> bool`：灰着
func _fill_offerings(col: Control, title: String, list: Array[ItemInstance], off: Callable) -> void:
	col.add_child(UiTheme.make_label(UiText.t(title), 14, UiPalette.DIM))
	var grid := GridContainer.new()
	grid.columns = 3
	var seen := {}
	for inst in list:
		if seen.has(inst.def.id):
			continue
		seen[inst.def.id] = true
		var key := _chip("Offer_%s" % inst.def.id, Names.of(inst.def), offering == inst.uid, func(): pick_offering(inst.uid))
		key.disabled = off.call(inst)
		grid.add_child(key)
	col.add_child(grid)


func _options() -> Dictionary:
	return JointAltar.rite_options(mod.run_state(), mod.run_state().board.get_item(offering), mod.tier) if offering != 0 else {}


func _fill_rite(col: Control) -> void:
	var run := mod.run_state()
	_fill_offerings(col, "joint.pick_crystal", JointAltar.crystals(run), func(inst: ItemInstance) -> bool: return JointAltar.rite_options(run, inst, mod.tier).is_empty())
	var options := _options()
	if options.is_empty():
		return
	if options.size() > 1:
		col.add_child(UiTheme.make_label(UiText.t("joint.pick_element"), 14, UiPalette.DIM))
		var kinds := UiTheme.hbox(6)
		for e: StringName in options:
			kinds.add_child(_chip("Element_%s" % e, ReactionResolver.element_name(e), element == e, func(): pick_element(e)))
		col.add_child(kinds)
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_bless"), 14, UiPalette.DIM))
	var row := UiTheme.hbox(6)
	for inst: ItemInstance in options.get(element, []):
		var key := _chip("Bless_%d" % inst.uid, Names.of_item(inst), target == inst.uid, func(): pick_target(inst.uid))
		key.tooltip_text = Names.of(Blessings.variant_of(run.items, inst.def.id, run.active_faith_id()))
		row.add_child(key)
	col.add_child(row)


func _fill_lamp(col: Control) -> void:
	var run := mod.run_state()
	_fill_offerings(col, "joint.pick_alms", JointAltar.foods(run), func(_inst: ItemInstance) -> bool: return false)
	var two := JointAltar.lamp_room(mod.tier) > 1
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_meal_two") if two else UiText.t("joint.pick_meal") % JointAltar.lamp_steps(mod.tier, 1), 14, UiPalette.DIM))
	var grid := GridContainer.new()
	grid.columns = 2
	var food := FoodModule.of(run)
	var pair := JointAltar.lamp_targets(run, JointAltar.lamp_steps(mod.tier, 2))
	for i in JointAltar.lamp_targets(run, JointAltar.lamp_steps(mod.tier, 1)):
		var e := food.entries[i]
		var key := _chip("Meal_%d" % i, UiText.t("joint.meal_left") % [Names.of(food.def_of(e)), int(e["left"])], chosen.has(i), func(): toggle(i))
		key.disabled = not chosen.is_empty() and not chosen.has(i) and two and not (pair.has(i) and pair.has(chosen[0]))     # 隔热餐套多给过的，再多 1 步等于没给
		grid.add_child(key)
	col.add_child(grid)


func _fill_assay(col: Control) -> void:
	var run := mod.run_state()
	_fill_offerings(col, "joint.pick_mine", JointAltar.crystals(run), func(inst: ItemInstance) -> bool: return JointTrade.offers(run, inst, mod.tier).is_empty())
	var mine := run.board.get_item(offering)
	if mine == null:
		return
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_want"), 14, UiPalette.DIM))
	for row in JointTrade.offers(run, mine, mod.tier):
		var def := run.items.get_def(row["id"])
		var text := UiText.t("joint.order_row") % [Names.of(def), int(row["pay"]), int(row["extra"])] if int(row["uid"]) == 0 else UiText.t("joint.swap_row") % [Names.of(def), int(row["pay"])]
		var key := _chip("Want_%s" % row["id"], text, want == row["id"], func(): pick_want(row["id"]))
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if not run.wallet.can_afford(int(row["pay"])):
			key.disabled = true
			key.tooltip_text = UiText.t("shop.refresh_poor")
		col.add_child(key)
	var other := mod.other_shop()
	if other.is_empty():
		return
	var steps := int(MapNavigator.distance_map(run.map, run.travel.current_id).get(int(other["node"]), -1))
	col.add_child(UiTheme.make_label(UiText.t("joint.other_shop") % steps if steps >= 0 else UiText.t("joint.other_far"), 14, UiPalette.DIM))
	var quotes := JointTrade.compare(run, mine, other["quotes"])
	for id: StringName in quotes:
		var line := UiTheme.make_label(UiText.t("joint.swap_row") % [Names.of(run.items.get_def(id)), int(quotes[id])], 16, UiPalette.FG)
		line.name = "Other_%s" % id
		col.add_child(line)
	if quotes.is_empty():
		col.add_child(UiTheme.make_label(UiText.t("joint.other_none"), 16, UiPalette.FG))


func _fill_gland(col: Control) -> void:
	var run := mod.run_state()
	_fill_offerings(col, "joint.pick_gland", JointTrade.glands(run), func(inst: ItemInstance) -> bool: return JointTrade.splits(run, inst, mod.tier).is_empty())
	var gland := run.board.get_item(offering)
	if gland == null:
		return
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_want"), 14, UiPalette.DIM))
	var row := UiTheme.hbox(6)
	for id in JointTrade.splits(run, gland, mod.tier):
		row.add_child(_chip("Want_%s" % id, Names.of(run.items.get_def(id)), want == id, func(): pick_want(id)))
	col.add_child(row)


func pick_want(id: StringName) -> void:
	want = id
	_fill()


func _swap() -> void:
	var said := mod.assay(offering, want) if mod.service == JointServices.ASSAY else mod.split(offering, want)
	if said != "":
		done.emit(said)


func _track() -> void:
	var said := mod.track(offering, want)
	if said != "":
		looked.emit(int(mod.marks[0]["node"]))
		done.emit(said)


func pick_offering(uid: int) -> void:
	if not mod.run_state().board.has_item(uid):
		return     # 翻开以后从背包里拿走了
	offering = uid
	want = &""
	if mod.service in [JointServices.ASSAY, JointServices.GLAND]:
		_fill()
		return
	var options := _options()
	if not options.has(element):
		var own: StringName = JointAltar.CRYSTALS.get(mod.run_state().board.get_item(uid).def.id, &"")
		element = own if options.has(own) else options.keys()[0] if not options.is_empty() else &""
		target = 0
	_fill()


func pick_element(e: StringName) -> void:
	element = e
	target = 0
	_fill()


func pick_target(uid: int) -> void:
	target = uid
	_fill()


func _give() -> void:
	var said := mod.rite(offering, target) if mod.service == JointServices.RITE else mod.lamp(offering, chosen)
	if said != "":
		done.emit(said)


## 点一下挑上，再点放下；挑满了换掉最早那个
func toggle(what: int) -> void:
	if chosen.has(what):
		chosen.erase(what)
	else:
		chosen.append(what)
		if mod.is_route():
			looked.emit(what)
		var most := mod.room() if mod.is_route() else JointAltar.lamp_room(mod.tier) if mod.service == JointServices.LAMP else JointModule.NEED
		if chosen.size() > most:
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
