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
## 种苗集市换来的那件，要弹窗说
signal traded(inst: ItemInstance)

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
var _corner := Vector2.INF
var _bearing: Callable
## JOINT-04：回程配货挑的几种；生态分布图挑的野兽、种苗集市要换的也记在 want（空 = 最近的两片 / 还没挑）
var goods: Array[StringName] = []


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
	elif mod.service == JointServices.TRAIL:
		for id in JointTrail.ways(mod.run_state()).slice(0, MOST):
			numbers[id] = str(numbers.size() + 1)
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
	elif mod.service == JointServices.ECOLOGY:
		_fill_beasts(col)
		foot.add_child(_do("Mark", UiText.t("joint.mark"), false, _survey))
	elif mod.service == JointServices.TRAIL:
		_fill_trail(col)
		foot.add_child(_do("Give", UiText.t("joint.hand_in"), offering == 0 or chosen.is_empty(), _follow))
	elif mod.service == JointServices.SEEDS:
		_fill_seeds(col)
		foot.add_child(_do("Swap", UiText.t("joint.swap"), want == &"", _swap_seeds))
	elif mod.service == JointServices.ORDER:
		_fill_order(col, foot)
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
	_refit.call_deferred()


## 贴着屏幕右下角摆：右、下各留 [param right]、[param bottom]。内容变宽变窄都往左上长
func pin(right: float, bottom: float) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	_corner = Vector2(right, bottom)
	_refit()


func _refit() -> void:
	reset_size()
	if _corner != Vector2.INF and get_parent_control() != null:
		position = get_parent_control().size - _corner - size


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
		elif JointTrade.fit_why(run, mine, row["id"]) != "":
			key.disabled = true
			key.tooltip_text = JointTrade.fit_why(run, mine, row["id"])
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
	if mod.service in [JointServices.ASSAY, JointServices.GLAND, JointServices.TRAIL]:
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
		if mod.is_route() or mod.service == JointServices.TRAIL:
			looked.emit(what)
		var most := mod.room() if mod.is_route() or mod.service == JointServices.TRAIL else JointAltar.lamp_room(mod.tier) if mod.service == JointServices.LAMP else JointModule.NEED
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


#region JOINT-04 生态分布图、兽径护田、种苗集市、回程配货
func _fill_beasts(col: Control) -> void:
	var run := mod.run_state()
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_area" if mod.tier >= 2 else "joint.two_areas"), 14, UiPalette.DIM))
	if mod.tier < 2:
		return
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_child(_chip("Beast_any", UiText.t("joint.areas_near"), want == &"", func(): pick_want(&"")))
	for who in JointTrail.kinds(run).slice(0, MOST):
		grid.add_child(_chip("Beast_%s" % who, mod.beast_name(who), want == who, func(): pick_want(who)))
	col.add_child(grid)


func _survey() -> void:
	var said := mod.survey(want)
	if said != "":
		looked.emit(int(mod.areas[0]["nodes"][0]))
		done.emit(said)


func _fill_trail(col: Control) -> void:
	_fill_offerings(col, "joint.pick_crop", JointMarket.crops(mod.run_state()), func(_inst: ItemInstance) -> bool: return false)
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_way") % mod.room(), 14, UiPalette.DIM))
	var row := UiTheme.hbox(6)
	for id: int in numbers:
		row.add_child(_chip("Way_%d" % id, "%s · %s" % [numbers[id], _bearing.call(id)], chosen.has(id), func(): toggle(id)))
	col.add_child(row)


func _follow() -> void:
	var said := mod.follow(offering, chosen)
	if said != "":
		done.emit(said)


## 一种一颗，写着有几件、挑了几件。三档能两种各交一件
func _fill_seeds(col: Control) -> void:
	var run := mod.run_state()
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_crops" if mod.tier < 3 else "joint.pick_crops_any"), 14, UiPalette.DIM))
	var grid := GridContainer.new()
	grid.columns = 3
	var kinds := {}
	for inst in JointMarket.crops(run):
		(kinds.get_or_add(inst.def.id, []) as Array).append(inst)
	for id: StringName in kinds:
		var mine: Array = kinds[id]
		var n := mine.filter(func(i: ItemInstance) -> bool: return chosen.has(i.uid)).size()
		var text := "%s ×%d" % [Names.of((mine[0] as ItemInstance).def), mine.size()]
		var key := _chip("Crop_%s" % id, text + " · " + UiText.t("joint.handing") % n if n > 0 else text, n > 0, func(): toggle_crop(id))
		key.disabled = mod.tier < 3 and mine.size() < JointMarket.GIVE
		grid.add_child(key)
	col.add_child(grid)
	var given: Array[ItemInstance] = []
	given.assign(JointMarket.crops(run).filter(func(i: ItemInstance) -> bool: return chosen.has(i.uid)))
	var out := JointMarket.swaps(run, mod.tier, given)
	if not out.has(want):
		want = out[0] if out.size() == 1 else &""
	if given.size() < JointMarket.GIVE:
		return
	col.add_child(UiTheme.make_label(UiText.t("joint.pick_seed" if not out.is_empty() else "joint.no_seed"), 14, UiPalette.DIM))
	var row := UiTheme.hbox(6)
	for id in out:
		row.add_child(_chip("Seed_%s" % id, Names.of(mod.item(id)), want == id, func(): pick_want(id)))
	col.add_child(row)


## 前两档点一下就是同种两件；三档点一下加一件，这一种没得加了就全放下
func toggle_crop(id: StringName) -> void:
	var mine := JointMarket.crops(mod.run_state()).filter(func(i: ItemInstance) -> bool: return i.def.id == id)
	var left := mine.filter(func(i: ItemInstance) -> bool: return not chosen.has(i.uid))
	if mod.tier < 3:
		var had := left.size() < mine.size()
		chosen.clear()
		if not had:
			for i in mini(JointMarket.GIVE, mine.size()):
				chosen.append((mine[i] as ItemInstance).uid)
	elif left.is_empty() or chosen.size() >= JointMarket.GIVE:
		var others := chosen.filter(func(uid: int) -> bool: return not mine.any(func(i: ItemInstance) -> bool: return i.uid == uid))
		if others.size() == chosen.size():     # 挑满了别的：换掉最早那件
			others.pop_front()
			others.append((left[0] as ItemInstance).uid)
		chosen.assign(others)
	else:
		chosen.append((left[0] as ItemInstance).uid)
	_fill()


func _swap_seeds() -> void:
	var got := mod.swap_crops(chosen, want)
	if got != null:
		traded.emit(got)
		done.emit("")


## 没问：挑几种问。问过：写着各有没有；二档起能付定金锁一件
func _fill_order(col: Control, foot: Control) -> void:
	var run := mod.run_state()
	var grid := GridContainer.new()
	grid.columns = 2
	if mod.order.is_empty():
		col.add_child(UiTheme.make_label(UiText.t("joint.pick_goods") % mod.order_room(), 14, UiPalette.DIM))
		for id in JointMarket.listed(run, JointMarket.next_shop(run)):
			grid.add_child(_chip("Goods_%s" % id, mod.item_name(id), goods.has(id), func(): toggle_goods(id, mod.order_room())))
		col.add_child(grid)
		foot.add_child(_do("Ask", UiText.t("joint.ask"), goods.is_empty(), _ask))
		return
	for r: Dictionary in mod.order["asked"]:
		var id := StringName(String(r["id"]))
		var key := _chip("Goods_%s" % id, UiText.t("joint.in_stock" if bool(r["has"]) else "joint.not_in_stock") % mod.item_name(id), goods.has(id), func(): toggle_goods(id, 1))
		key.disabled = not bool(r["has"]) or not mod.can_lock()
		grid.add_child(key)
	col.add_child(grid)
	if not mod.can_lock():
		return
	var cost := 0
	for r: Dictionary in mod.order["asked"]:
		if goods.has(StringName(String(r["id"]))):
			cost = JointMarket.deposit(int(r["price"]))
			col.add_child(UiTheme.make_label(UiText.t("joint.lock_price") % [cost, int(r["price"]) - cost], 14, UiPalette.FG))
	col.add_child(UiTheme.make_label(UiText.t("joint.lock_warn"), 14, UiPalette.DIM))
	foot.add_child(_do("Lock", UiText.t("joint.lock"), cost == 0 or not run.wallet.can_afford(cost), _lock))


func toggle_goods(id: StringName, most: int) -> void:
	if goods.has(id):
		goods.erase(id)
	else:
		goods.append(id)
		if goods.size() > most:
			goods.pop_front()
	_fill()


func _ask() -> void:
	if mod.ask(goods):
		goods.clear()
		_fill()


func _lock() -> void:
	if not goods.is_empty() and mod.lock(goods[0]):
		done.emit(mod.order_line())
#endregion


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
