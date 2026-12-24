## 251：基地「铁匠铺」页（[Smithy]）。导航稿（docs/plans/2026-12-21-navigation/base.html，作者 12-21）：
## 左列大类木牌（[CatKey]：全部 / 刀剑 / 斧锤 / 弓 / 法杖 / 盾 / 护甲 / 冶炼 / 补箭，选中的按下），铁匠在最下面；
## 中间这一类的配方一格一格平铺（[RecipeCell]：图、名字、工钱，打不了的压灰），一屏五列三行，多了竖着滚；
## 点一格 → 底下展开 [ForgeDrawer]（属性效果、材料、工钱、主键），格子区让成两行；再点同一格 / 【收起】/ Esc 收回去，滚动位置复原；
## 点材料行或【仓库选料】→ 右上展开 [ForgePicker]，格子区让成三列。主键跟着走：仓库选料 → 补齐缺料 → 打造；
## 还有更便宜的合格料没用上时先【核对用料】再【确认打造】。确认前什么都不扣。换一张配方，挑的料清空
extends HBoxContainer

signal changed()

const GAP := 16.0
const KEY_GAP := 6
const NPC_SIDE := 112
## 格子区几列几行：平时、开着选料（列）/ 开着底栏（行）
const COLS := 5
const COLS_PICK := 3
const ROWS := 3
const ROWS_DRAWER := 2
## 「全部」和【补箭】不是配方大类；453（作者 12-05）：补箭格子区列仓库里没满的箭捆（[Fletching]）
const ALL := "all"
const FLETCH := "fletch"

var flow: GameFlow = null
var font: Font = null
## 282：铁匠
var npc: NpcBadge = null
var _keys: VBoxContainer = null
var _shelf: PanelContainer = null
var _pane: ScrollContainer = null
var _grid: GridContainer = null
var _empty: StonePanel = null
var _empty_label: Label = null
var _drawer: ForgeDrawer = null
var _picker: ForgePicker = null
## 453：补箭时底下这条：全部补满要几枚 + 【全部补满】
var _fletch_bar: StonePanel = null
var _fletch_cost: CoinLabel = null
var _fletch_all: Button = null
## 453：补箭格 → 箭捆 uid
var _arrow_uids: Dictionary = {}
## 大类 → 左列那颗键
var _group_keys: Dictionary = {}
## 配方 id → 那一格
var _cells: Dictionary = {}
var _group := ALL
## 底栏上的那张（空 = 收着）
var _open: StringName = &""
## 354：打开的这张哪几项用尘补：键（同 [method Smithy.have]）→ 件数
var _dust: Dictionary = {}
## 玩家挑的料：材料行的键 → uid 数组；正在挑哪一行（空 = 没开选料）
var _picks: Dictionary = {}
var _line := ""
var _cell_px := Vector2.ZERO
## 展开底栏前滚到哪
var _scroll_was := 0


func setup(p_flow: GameFlow, p_font: Font) -> void:
	flow = p_flow
	font = p_font
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", int(GAP))
	var left := UiTheme.vbox(12)
	add_child(left)
	_keys = UiTheme.vbox(KEY_GAP)
	left.add_child(_keys)
	for g in [ALL] + SmithRecipeDef.GROUPS + [FLETCH]:
		var key := CatKey.make(UiText.t("smithy.group_" + String(g)), show_group.bind(String(g)))
		_keys.add_child(key)
		_group_keys[g] = key
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(gap)
	npc = NpcBadge.make(NpcDef.BLACKSMITH, flow.meta, flow.items, null, NPC_SIDE)     # 282
	npc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	npc.on_given = _say_given
	left.add_child(npc)
	var main := UiTheme.vbox(int(GAP))
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(main)
	var upper := UiTheme.hbox(int(GAP))
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(upper)
	_shelf = RecipeCell.shelf()     # 格子区：铁框 + 浅内垫（227 规矩）
	_shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upper.add_child(_shelf)
	_pane = UiTheme.vscroll()
	_shelf.add_child(_pane)
	_grid = GridContainer.new()
	RecipeCell.space(_grid)
	_pane.add_child(_grid)
	_empty = StoneKit.tag("")     # 这一类还没有配方：一块签压在空格子区正中
	_empty.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_empty.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_empty_label = _empty.get_node("Text")
	_shelf.add_child(_empty)
	_picker = ForgePicker.new()
	upper.add_child(_picker)
	_picker.setup(flow, font)
	_picker.picks_changed.connect(_on_picks)
	_picker.said.connect(func(text: String): NoticeLayer.post(self, text))
	_picker.visible = false
	_drawer = ForgeDrawer.make()
	_drawer.line_picked.connect(pick_line)
	_drawer.dust_toggled.connect(toggle_dust)
	_drawer.main_pressed.connect(press_main)
	_drawer.fold_pressed.connect(fold)
	_drawer.back_pressed.connect(func(): pick_line(_first_line()))
	_drawer.visible = false
	main.add_child(_drawer)
	_fletch_bar = StoneKit.strip([18, 8, 12, 10])     # 453
	_fletch_bar.name = "FletchBar"
	_fletch_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	var fb := UiTheme.hbox(16)
	_fletch_cost = CoinLabel.make(0, UiTheme.sz(20), UiTheme.STONE_INK)
	_fletch_cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fb.add_child(_fletch_cost)
	_fletch_all = UiTheme.make_stone_button(UiText.t("fletch.all"), func(): refill_all(), true)
	fb.add_child(_fletch_all)
	_fletch_bar.add_child(fb)
	main.add_child(_fletch_bar)
	flow.meta.changed.connect(rebuild)
	flow.meta.warehouse.changed.connect(rebuild)
	resized.connect(_on_resized)
	rebuild()


## 282：铁匠给了东西（破晓的信物）
func _say_given(id: StringName) -> void:
	NoticeLayer.post(self, UiText.t("npc.given") % Names.of(flow.items.get_def(id)))


## 翻到这一类（左列的键）；底栏、选料收起
func show_group(g: String) -> void:
	if _group != g:
		_close_recipe()
		_pane.scroll_vertical = 0
	_group = g
	rebuild()


func selected_group() -> String:
	return _group


## 点一格：底下展开这张；同一格再点收起
func open_recipe(id: StringName) -> void:
	if _open == id:
		fold()
		return
	var r := SmithRecipeDef.find(flow.smith_recipes, id)
	if r == null:
		return
	if _group != ALL and r.group != _group:
		_group = r.group
	if _open == &"":
		_scroll_was = _pane.scroll_vertical
	var picking := _line != ""
	_open = id
	_dust.clear()
	_picks = {}
	_line = _first_line() if picking and Smithy.can_forge(flow.meta, r, flow.items) == "" else ""
	rebuild()
	_reveal.call_deferred()


## 收起底栏（连同选料），滚回原来的地方
func fold() -> void:
	if _open == &"":
		return
	_close_recipe()
	rebuild()
	_pane.set_deferred("scroll_vertical", _scroll_was)


func _close_recipe() -> void:
	_open = &""
	_line = ""
	_picks = {}
	_dust.clear()


## 选中那格滚进看得见的地方
func _reveal() -> void:
	if not is_inside_tree():
		return
	for i in 2:     # 等选料让出宽、格子按新的列数排好
		await get_tree().process_frame
	var c := _cells.get(_open, null) as RecipeCell
	if c != null:
		var top := int(c.position.y)     # 自己算：ensure_control_visible 同一帧叫两次会滚过头
		_pane.scroll_vertical = clampi(_pane.scroll_vertical, int(c.position.y + c.size.y - _pane.size.y), top)


## Esc：先收选料，再收底栏；都收着返回 false
func escape() -> bool:
	if _line != "":
		close_picker()
		return true
	if _open != &"":
		fold()
		return true
	return false


func opened() -> StringName:
	return _open


func _recipe() -> SmithRecipeDef:
	return SmithRecipeDef.find(flow.smith_recipes, _open) if _open != &"" else null


## 格子区现在几列几行
func _shape() -> Vector2i:
	return Vector2i(COLS_PICK if _line != "" else COLS, ROWS_DRAWER if _open != &"" or _fletch_bar.visible else ROWS)


## 一格多大：按整页算（格子区自己的宽被旧格子撑着，不能拿来算）；有竖滚动条时让出它的宽
func _cell_size(shape: Vector2i, shown: int) -> Vector2:
	var edge := RecipeCell.shelf_edge(_shelf) * 2.0
	var w := size.x - CatKey.SIZE.x - GAP - edge - (ForgePicker.WIDTH + GAP if _line != "" else 0.0)
	var h := size.y - edge - (ForgeDrawer.HEIGHT + GAP if _open != &"" else (_fletch_bar.get_combined_minimum_size().y + GAP if _fletch_bar.visible else 0.0))
	if shown > shape.x * shape.y:
		w -= _pane.get_v_scroll_bar().get_combined_minimum_size().x
	var rows := float(ROWS if _fletch_bar.visible else shape.y)
	return Vector2(maxf(96.0, floorf(w / shape.x)), maxf(96.0, floorf(h / rows)))


func _on_resized() -> void:
	if not _cell_size(_shape(), _cells.size()).is_equal_approx(_cell_px):
		rebuild()


func rebuild() -> void:
	if _grid == null:
		return
	var any := {}
	var ready_ := {}
	var mine: Array[SmithRecipeDef] = []
	var whys := {}
	for r in flow.sorted_smith_recipes():
		var rd := r as SmithRecipeDef
		if rd == null:
			continue
		var why := Smithy.can_forge(flow.meta, rd, flow.items)
		for g in [rd.group, ALL]:
			any[g] = true
			if why == "":
				ready_[g] = true
		if rd.group == _group or _group == ALL:
			mine.append(rd)
			whys[rd.id] = why
	var fletching := _group == FLETCH
	var arrows := Fletching.bundles(flow.meta)
	_fletch_bar.visible = fletching and not arrows.is_empty()
	if _fletch_bar.visible:
		_fletch_cost.amount = Fletching.total_cost(flow.meta, flow.market())
		_fletch_all.disabled = flow.meta.funds < Fletching.cost_of(flow.market(), arrows[0])
	if _open != &"" and not mine.any(func(r: SmithRecipeDef) -> bool: return r.id == _open):
		_close_recipe()
	_fill_grid(mine, whys, arrows)
	# 木牌：正在看的按下；一张配方都没有的类灰着点不了，有配方但一张都打不了的压灰（还能点开看要什么料）
	for g in _group_keys:
		var key := _group_keys[g] as Button
		key.set_pressed_no_signal(g == _group)
		key.disabled = not any.has(g) and g != _group and g != FLETCH     # 453：补箭键一直能点（没箭可补就压灰）
		if key is CatKey:
			(key as CatKey).dim = arrows.is_empty() if g == FLETCH else not ready_.has(g)
		key.queue_redraw()
	_empty.visible = arrows.is_empty() if fletching else mine.is_empty()
	_empty_label.text = UiText.t("fletch.empty" if fletching else "smithy.group_empty")
	_show_recipe()


func _fill_grid(mine: Array[SmithRecipeDef], whys: Dictionary, arrows: Array[ItemInstance]) -> void:
	var fletching := _group == FLETCH
	UiTheme.clear_children(_grid)
	_cells.clear()
	_arrow_uids.clear()
	var shape := _shape()
	var shown := arrows.size() if fletching else mine.size()
	var slots := maxi(shape.x * shape.y, ceili(shown / float(shape.x)) * shape.x)
	@warning_ignore("integer_division")
	var rows := slots / shape.x
	_cell_px = _cell_size(shape, shown)
	_grid.columns = shape.x
	for i in slots:
		var cell_: RecipeCell = null
		if i < shown and fletching:
			cell_ = _arrow_cell(arrows[i], i)
		elif i < shown:
			var rd := mine[i]
			var why: String = whys[rd.id]
			var name_ := name_of(rd)
			cell_ = RecipeCell.make(rd.id, flow.items.get_def(rd.output), name_, _cell_px)
			cell_.wage = rd.funds
			cell_.kind = UiText.t("smithy.group_" + rd.group) if _group == ALL else ""
			cell_.lit = why == ""
			var why_t := CoinShort.strip(why)     # 「金币不够」不写字（打开配方，工钱那枚金币是红的）
			cell_.tooltip_text = name_ + ("\n" + why_t if why_t != "" else "")
			cell_.selected = rd.id == _open
			cell_.clicked.connect(func(c: RecipeCell): open_recipe(c.recipe_id))
			_cells[rd.id] = cell_
		else:
			cell_ = RecipeCell.blank(_cell_px)
		cell_.line_right = i % shape.x != shape.x - 1
		@warning_ignore("integer_division")
		cell_.line_bottom = i / shape.x != rows - 1
		_grid.add_child(cell_)


func name_of(r: SmithRecipeDef) -> String:
	if r.display_name != "":
		return Names.pick(r.display_names, r.display_name)
	var def := flow.items.get_def(r.output)
	return Names.of(def) if def != null else String(r.output)


#region 底栏与选料
## 底栏、选料按现在的选择重写
func _show_recipe() -> void:
	var r := _recipe()
	_drawer.visible = r != null
	if r == null:
		_picker.visible = false
		return
	var got := Smithy.have(flow.meta, r)
	var by_dust := dust_lines(r, got)
	_trim_picks(r)
	var why := Smithy.can_forge(flow.meta, r, flow.items, _dust)
	if _line != "" and _line != CHECK and Smithy.line_need(r, _line, _dust) <= 0:
		_line = ""
	if _line == CHECK and not (why == "" and Smithy.picks_ok(flow.meta, r, _picks, _dust)):
		_line = _first_line()     # 核对时料变了（卖了、锁了）：回去挑
	var lines: Array[Dictionary] = []
	for key in Smithy.line_keys(r):
		var d: Dictionary = by_dust.get(key, {})
		var choices := Smithy.line_choices(flow.meta, r, key)
		lines.append({"key": key, "def": _line_def(r, key), "name": line_name(r, key), "have": choices.size(),
			"picked": (_picks.get(key, []) as Array).size(), "need": Smithy.line_need(r, key), "dust": int(d["n"]) if not d.is_empty() else -1, "dust_cost": int(d.get("cost", 0))})
	var side := _main_state(r, why)
	side["why"] = CoinShort.strip(why)
	side["short"] = CoinShort.has(why)
	side["back"] = _line == CHECK and _first_line() != ""
	side["dust"] = Alchemy.dust_cost(r, flow.items, _dust)
	side["dust_have"] = flow.meta.dust
	_drawer.show_recipe(r, flow.items.get_def(r.output), name_of(r), lines, _line, side)
	_picker.visible = _line != ""
	if _line == CHECK:
		_picker.show_review(r, _picks)
	elif _line != "":
		_picker.show_line(r, _line, line_name(r, _line), Smithy.line_need(r, _line, _dust), _picks)


## [member _line] 写这个 = 正在核对用料
const CHECK := "check"


## 主键现在写什么、灰不灰
func _main_state(r: SmithRecipeDef, why: String) -> Dictionary:
	if _line == CHECK:
		return {"text": UiText.t("smithy.confirm"), "off": why != ""}
	if Smithy.picks_ok(flow.meta, r, _picks, _dust):
		return {"text": UiText.t("smithy.check" if _cheaper_left(r) else "smithy.forge"), "off": why != ""}
	if _line != "":
		return {"text": UiText.t("smithy.fill"), "off": not _fill_adds(r)}
	return {"text": UiText.t("smithy.pick_title"), "off": Smithy.line_keys(r).all(func(k: String) -> bool: return Smithy.line_choices(flow.meta, r, k).is_empty())}


## 主键：仓库选料 → 补齐缺料 → 核对用料 / 打造 → 确认打造
func press_main() -> void:
	var r := _recipe()
	if r == null:
		return
	if _line == CHECK:
		forge(_open, _picks)
	elif Smithy.picks_ok(flow.meta, r, _picks, _dust):
		if _cheaper_left(r):
			_line = CHECK
			rebuild()
		else:
			forge(_open, _picks)
	elif _line != "":
		fill()
	else:
		pick_line(_first_line())


## 去仓库挑这一项（正在挑的那行再点 = 收起选料）
func pick_line(key: String) -> void:
	var r := _recipe()
	if r == null or key == "" or Smithy.line_need(r, key, _dust) <= 0:
		return
	_line = "" if _line == key else key
	rebuild()
	_reveal.call_deferred()


func close_picker() -> void:
	_line = ""
	rebuild()
	_reveal.call_deferred()


## 【补齐缺料】：挑了的留着，每一项按价值最低补满
func fill() -> void:
	var r := _recipe()
	if r != null:
		_picks = Smithy.fill_picks(flow.meta, r, _picks, _dust)
		_show_recipe()


func _on_picks(key: String, uids: Array) -> void:
	_picks[key] = uids
	_show_recipe()


## 第一个还没挑够的材料行；都够了 = 第一个要真料的；一项都不用挑 = 空
func _first_line() -> String:
	var r := _recipe()
	var first := ""
	for key in Smithy.line_keys(r):
		var need := Smithy.line_need(r, key, _dust)
		if need > 0 and (_picks.get(key, []) as Array).size() < need:
			return key
		if need > 0 and first == "":
			first = key
	return first


## 挑着的里去掉已经不在仓库 / 锁上了的；尘补了的行多出来的也去掉
func _trim_picks(r: SmithRecipeDef) -> void:
	for key in _picks:
		_picks[key] = (_picks[key] as Array).filter(func(u) -> bool: return Smithy.line_fits(r, key, flow.meta.warehouse.get_item(int(u)))) \
			.slice(0, Smithy.line_need(r, key, _dust))


func _fill_adds(r: SmithRecipeDef) -> bool:
	var filled := Smithy.fill_picks(flow.meta, r, _picks, _dust)
	for key in filled:
		if (filled[key] as Array).size() > (_picks.get(key, []) as Array).size():
			return true
	return false


## 有没有哪一项还剩更便宜的合格料没用上（有就先核对一遍再打）
func _cheaper_left(r: SmithRecipeDef) -> bool:
	var used := {}
	for key in _picks:
		for u in _picks[key]:
			used[int(u)] = true
	for key in _picks:
		var top := 0
		for u in _picks[key]:
			top = maxi(top, ItemValue.of_instance(flow.meta.warehouse.get_item(int(u))))
		for it in Smithy.line_choices(flow.meta, r, key):
			if not used.has(it.uid) and ItemValue.of_instance(it) < top:
				return true
	return false


## 这一行写什么：点名的写道具名；材料格写「金属 · 稀有以上」
func line_name(r: SmithRecipeDef, key: String) -> String:
	if not key.begins_with("slot:"):
		var d := flow.items.get_def(StringName(key))
		return Names.of(d) if d != null else key
	var slot := r.slots()[int(key.substr(5))]
	var name_ := r.material_name(String(slot["material"]), flow.items)
	if SmithRecipeDef.is_crystal_key(String(slot["material"])):
		var sample := SmithRecipeDef.slot_sample(slot, flow.items)
		name_ = Names.of(sample) if sample != null else name_
	return UiText.t("smithy.at_least") % [name_, UiText.t("tip.rarity_%d" % int(slot["min"]))] if int(slot["min"]) > 0 else name_


## 这一行画哪件：挑了的第一件，否则最便宜能用的，仓库里没有就画道具库里最便宜的
func _line_def(r: SmithRecipeDef, key: String) -> ItemDef:
	var picked: Array = _picks.get(key, [])
	if not picked.is_empty():
		return flow.meta.warehouse.get_item(int(picked[0])).def
	var choices := Smithy.line_choices(flow.meta, r, key)
	if not choices.is_empty():
		return choices[0].def
	return SmithRecipeDef.slot_sample(r.slots()[int(key.substr(5))], flow.items) if key.begins_with("slot:") else flow.items.get_def(StringName(key))
#endregion


## 453：一捆没满的箭一格：画箭的图，名字带前缀（半捆木箭），悬浮窗写剩几支、补满要几枚
func _arrow_cell(inst: ItemInstance, i: int) -> RecipeCell:
	var key := StringName("arrow_%d" % i)
	var name_ := Names.of_item(inst)
	var cost := Fletching.cost_of(flow.market(), inst)
	var c := RecipeCell.make(key, inst.def, name_, _cell_px)
	c.wage = cost
	c.lit = flow.meta.funds >= cost
	c.tooltip_text = name_ + "\n" + UiText.t("fletch.tip") % [inst.charges(), inst.def.wear.max_charges, cost]
	c.clicked.connect(func(_c: RecipeCell): refill_arrow(inst.uid))
	_cells[key] = c
	_arrow_uids[key] = inst.uid
	return c


## 453：点一格补满那一捆；返回空串 = 补了，否则是原因（都说一句）
func refill_arrow(uid: int) -> String:
	var inst := flow.meta.warehouse.get_item(uid)
	var name_ := Names.of(inst.def) if inst != null and inst.def != null else ""
	var why := flow.refill_arrows(uid)
	NoticeLayer.post(self, UiText.t("fletch.done") % name_ if why == "" else UiText.t("fletch.cant") % [name_, why])
	changed.emit()
	return why


## 453：【全部补满】—— 钱不够那捆起停，说补了几捆
func refill_all() -> Dictionary:
	var out := flow.refill_all_arrows()
	var n := int(out["count"])
	if n > 0:
		NoticeLayer.post(self, UiText.t("fletch.done_all") % n if int(out["left"]) == 0 else UiText.t("fletch.done_some") % [n, int(out["left"])])
	else:
		NoticeLayer.post(self, UiText.t("fletch.cant_all"))
	changed.emit()
	return out


## 测试看：补箭格的第 i 格（没有 null）
func arrow_cell(i: int) -> RecipeCell:
	return _cells.get(StringName("arrow_%d" % i), null)


func fletch_all_button() -> Button:
	return _fletch_all


## 354：能用尘补的几项（会打且打造过、这项缺、能补）：键 → {"cost", "n"}；顺手把 [member _dust] 里不再缺的去掉、多的压到缺几件
func dust_lines(r: SmithRecipeDef, got: Dictionary) -> Dictionary:
	var out := {}
	if not flow.alchemy_open() or not Alchemy.dust_open(flow.meta, r):
		_dust.clear()
		return out
	var need := {}
	for key in r.inputs:
		need[String(key)] = int(r.inputs[key])
	var slots := r.slots()
	for i in slots.size():
		need[Smithy.SLOT_KEY % i] = int(slots[i]["count"])
	for key in need:
		var short := int(need[key]) - int(got.get(key, 0))
		var cost := Alchemy.line_cost(r, key, flow.items)
		if short <= 0 or cost <= 0:
			_dust.erase(key)
			continue
		if _dust.has(key):
			_dust[key] = mini(int(_dust[key]), short)
		out[key] = {"cost": cost, "n": int(_dust.get(key, 0))}
	return out


## 354：点一样素材的尘堆：没补就把缺的全用尘补，补了就取消
func toggle_dust(key: String) -> void:
	var r := _recipe()
	if r == null:
		return
	if _dust.has(key):
		_dust.erase(key)
	else:
		_dust[key] = Smithy.line_need(r, key) - int(Smithy.have(flow.meta, r).get(key, 0))
	rebuild()


func dust_choice() -> Dictionary:
	return _dust


## 打这一张；返回空串 = 打了，否则是原因（说一句）。[param chosen]：挑的料（键 → uid；空 = 默认挑法）
func forge(id: StringName, chosen: Dictionary = {}) -> String:
	var r := SmithRecipeDef.find(flow.smith_recipes, id)
	var def := flow.items.get_def(r.output) if r != null else null
	var why := flow.forge(id, _dust if id == _open else {}, chosen.duplicate(true))
	if why == "":
		_dust.clear()
		_picks = {}
		_line = ""
		rebuild()
	var name_ := Names.of(def) if def != null else String(id)
	NoticeLayer.post(self, UiText.t("smithy.forged") % name_ if why == "" else UiText.t("smithy.cant") % [name_, why])
	if why == "":
		var cell_ := _cells.get(id, null) as RecipeCell
		if cell_ != null:
			cell_.flash()
	changed.emit()
	return why


## 测试看：配方 id → 那一格、底栏、选料、大类键
func cell(id: StringName) -> RecipeCell:
	return _cells.get(id, null)


func drawer() -> ForgeDrawer:
	return _drawer


func picker() -> ForgePicker:
	return _picker


func picks() -> Dictionary:
	return _picks


func group_key(g: String) -> Button:
	return _group_keys.get(g, null)


## 测试看：这张的主键（底栏展开到这张）
func forge_button(id: StringName) -> Button:
	if _open != id:
		open_recipe(id)
	return _drawer.forge_key if _open == id else null
