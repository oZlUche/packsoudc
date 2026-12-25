## 基地的「科技」页（科技稿 docs/plans/2026-12-21-navigation/tech.html，作者 12-21）：左树右详情，仓库不露。
## [codeblock]
## 左：浅石框 —— 两枚页签（数值成长 / 机制成长），下面一张绷开的羊皮，科技树（TechTreeView）放在羊皮的双线框里；深度 0 在最下面、往上点亮
## 右：浅石框，从上往下 —— 名称、等级小签（停上去看每一级）、【追踪】
##                       一句总述、什么时候生效；深石板一条「当前 → 升级后」；另一种选法那几颗键
##                       升级条件：前置、要求、金币 / 见识，够了打 ✓
##                       材料表：图标和名称｜已交 / 需要｜库存｜缺口｜【交 k】，表头【一键交付 n 件】
##                       最下面：还缺什么｜【升级至 n 级】/【点亮】
## [/codeblock]
## 材料**上交即消耗**（交了不能退，史诗以上先问一声 [signal confirm_asked]）；钱在按按钮时一次扣，
## 前置点亮、材料交齐且钱够按钮才亮。逻辑全在 [TechService]。
extends MarginContainer

signal changed()
## 要交的里面有史诗以上的：[MetaScreen] 弹窗问一声，点了确认调 [param go]。[param batch]：`[{"def", "n", "own"}]`
signal confirm_asked(batch: Array[Dictionary], go: Callable)

const PANEL_WIDTH := 650.0
## 详情里正文的宽（框的左右内边距让掉）
const TEXT_WIDTH := PANEL_WIDTH - 60.0
## 作者 10-26：说明板的字大一号、标题加粗
const NAME_SIZE := 28
const BODY_SIZE := 18
const LINE_SIZE := 18
const SMALL_SIZE := 16
## 材料表四列的宽：已交 / 需要、库存、缺口、交
const COL_GIVEN := 116.0
const COL_HAVE := 60.0
const COL_SHORT := 60.0
const COL_KEY := 118.0
const ICON := 34.0
const ROW_H := 42.0
const ACTION := Vector2(230, 64)
## 这个稀有度起，交之前先问一声
const PRECIOUS := 3

var _flow: GameFlow = null
var _meta: MetaState = null
var _font: Font
var _tree: TechTreeView
var _area: TreeArea
var _plate: PanelContainer
var _name: Label
var _level: Label
var _chip: PanelContainer
## 还缺什么（主键左边那句）
var _why: Label
## 【一键交付】：表头那颗，没东西可交不摆
var _submit_all: Button = null
var _effect: VBoxContainer
var _cost: VBoxContainer
var _action: Button
## 319 D：【追踪】/【取消追踪】（选中的那项；满级不摆）
var _track: Button
## 226 批一：最近一句回话（回话本身走告示卷轴；测试读 [method line_text]）
var _last_said := ""
var _selected: StringName = &""
## 材料行的【交 k】按钮：道具 id（字符串）→ Button（138；只有选中节点、前置满足、拥有且还差的才有）
var _submit_buttons: Dictionary = {}
## TECH-PAY-01：能任选的那一行点了哪一种来交：要的道具 id → 用来交的道具 id
var _pay_with: Dictionary = {}
## TECH-TREE-02：选法那几颗键（[method alt_keys]）
var _alt_keys: Dictionary = {}
## 319：树区上面两枚页签（数值成长 / 机制成长）—— 树 id → Button；现在看哪一棵
var _tabs: Dictionary = {}
var _tree_id: StringName = TechDef.TREE_STAT


func setup(flow: GameFlow, font: Font) -> void:
	_flow = flow
	_meta = flow.meta
	_font = font
	_build()
	_meta.changed.connect(_refresh)
	var first := _default_selection()
	if first != &"":
		select(first)
	_refresh()


## 319：换到某一棵树（页签）—— 树区只画这一棵，右板落到这棵树里第一个能点的。没这棵树返回 false
func show_tree(tree_id: StringName) -> bool:
	if not TechDef.TREES.has(tree_id):
		return false
	if tree_id != _tree_id or _tree.defs.is_empty():
		_tree_id = tree_id
		_tree.setup(_meta, TechService.of_tree(_flow.tech_defs, tree_id), _font)
		_selected = &""
		var first := _default_selection()
		if first != &"":
			_tree.select(first)
	_refresh()
	return true


func current_tree() -> StringName:
	return _tree_id


## 319：页签按钮（测试看）
func tree_tab(tree_id: StringName) -> Button:
	return _tabs.get(tree_id, null)


func _build() -> void:
	var row := UiTheme.hbox(14)
	add_child(row)

	var box := StoneKit.frame(18)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var left := UiTheme.vbox(10)
	box.add_child(left)
	var tabs := UiTheme.hbox(10)     # 319：两棵树两枚页签
	left.add_child(tabs)
	for tree_id in TechDef.TREES:
		var tab := UiTheme.make_stone_button("", show_tree.bind(tree_id), false, Vector2(170, 48), 19)
		KeyWalk.aside(tab)
		tabs.add_child(tab)
		_tabs[tree_id] = tab
	_area = TreeArea.new()
	_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_area)
	_tree = TechTreeView.new()
	_area.holder.add_child(_tree)
	_tree.setup(_meta, TechService.of_tree(_flow.tech_defs, _tree_id), _font)
	_tree.selected.connect(_on_tree_selected)

	var board := StoneKit.frame(24)
	board.custom_minimum_size.x = PANEL_WIDTH
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(board)
	var col := UiTheme.vbox(12)
	board.add_child(col)
	var head := UiTheme.hbox(14)
	col.add_child(head)
	_plate = PanelContainer.new()
	UiTheme.box_panel(_plate, StyleBoxEmpty.new())
	_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_plate)
	var plate_row := UiTheme.hbox(14)
	_plate.add_child(plate_row)
	_name = UiTheme.make_label("", NAME_SIZE, UiTheme.STONE_INK)
	_name.theme_type_variation = UiTheme.LABEL_NOTE_TITLE     # 作者 10-26：标题加粗（只换粗体，字号颜色照旧）
	plate_row.add_child(_name)
	_chip = StoneKit.strip([14, 4, 14, 4])
	_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	plate_row.add_child(_chip)
	_level = UiTheme.make_label("", SMALL_SIZE, UiTheme.STONE_INK)
	_chip.add_child(_level)
	_track = UiTheme.make_stone_button("", func(): track(_selected), false, Vector2(0, 44), 17)     # 319 D：追踪
	_track.toggle_mode = true
	_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_track)
	var pane := UiTheme.vscroll()     # 大字号英文放不下时中间这段滚，标题和主键不动
	col.add_child(pane)
	var mid := UiTheme.vbox(12)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.add_child(mid)
	_effect = UiTheme.vbox(10)
	mid.add_child(_effect)
	_cost = UiTheme.vbox(8)
	mid.add_child(_cost)
	var foot := UiTheme.hbox(14)
	foot.custom_minimum_size.y = ACTION.y
	col.add_child(foot)
	_why = UiTheme.make_label("", BODY_SIZE, StoneKit.RED)
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_why)
	_action = UiTheme.make_stone_button("", func(): upgrade(_selected), true, ACTION, 22)
	KeyWalk.risky(_action)
	foot.add_child(_action)


#region 公开动作
## 选中一个节点（右板切到它；在另一棵树上先换页签）。没有这项返回 false
func select(id: StringName) -> bool:
	var def := _flow.tech_of(id)
	if def == null:
		return false
	if def.tree != _tree_id:
		show_tree(def.tree)
	if _tree.selected_id() != id:
		return _tree.select(id)     # 树会发 selected，回到 _on_tree_selected
	_selected = id
	_refresh()
	return true


func selected() -> StringName:
	return _selected


## 树上 [param id] 那一格
func node(id: StringName) -> Button:
	return _tree.node_button(id)


## 138：把仓库里这种材料交 k 件给**选中的节点**（材料行的【交 k】）。逐件走 submit_tech；返回交了几件
func submit_many(item_id: StringName, k: int) -> int:
	var def := _flow.tech_of(_selected)
	if def == null or not TechService.prereqs_met(_meta, def):
		return 0
	var done := 0
	var names := {}
	for inst: ItemInstance in TechService.payable(_meta, String(item_id), _pay_with.get(String(item_id), &"")).slice(0, k):
		var name_ := Names.of(inst.def)
		if _flow.submit_tech(def.id, inst.uid):
			done += 1
			names[name_] = true
	if done > 0:
		_say(UiText.t("tech.handed_in_many") % [done, UiText.t("hud.buff_sep").join(names.keys())])
		changed.emit()
		_refresh()
	return done


## 现在交得进的：材料 id → 几件
func givable() -> Dictionary:
	var out := {}
	var def := _flow.tech_of(_selected)
	var tier := TechService.next_tier(_meta, def) if def != null else null
	if tier == null or not TechService.prereqs_met(_meta, def):
		return out
	var keys: Array = tier.items.keys()
	keys.sort()
	for key in keys:
		var short := int(tier.items[key]) - TechService.deposited(_meta, def.id, StringName(String(key)))
		var n := mini(short, TechService.payable(_meta, String(key), _pay_with.get(String(key), &"")).size())
		if n > 0:
			out[String(key)] = n
	return out


## 点了【交 k】/【一键交付】：里面有史诗以上的先问一声，没有就直接交
func ask_submit(want: Dictionary) -> void:
	var batch: Array[Dictionary] = []
	var tally := {}
	for key: String in want:
		for inst: ItemInstance in TechService.payable(_meta, key, _pay_with.get(key, &"")).slice(0, int(want[key])):
			var def := WeaponFold.plain(inst.def)
			tally[def] = int(tally.get(def, 0)) + 1
	for def: ItemDef in tally:
		batch.append({"def": def, "n": tally[def], "own": _meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return WeaponFold.plain(i.def) == def).size()})
	var go := func() -> void:
		for key: String in want:
			submit_many(StringName(key), int(want[key]))
	if batch.any(func(b: Dictionary) -> bool: return (b["def"] as ItemDef).rarity >= PRECIOUS) and not confirm_asked.get_connections().is_empty():
		confirm_asked.emit(batch, go)
	else:
		go.call()


func submit_all_button() -> Button:
	return _submit_all


## 材料行的【交 k】按钮（测试看）；没有 null
func submit_button(item_id: StringName) -> Button:
	return _submit_buttons.get(String(item_id), null)


func upgrade(id: StringName) -> bool:
	var ok := _flow.upgrade_tech(id)
	if ok:
		var def := _flow.tech_of(id)
		_say(UiText.t("tech.lit_up") % Names.of(def) if def.max_level() <= 1 else UiText.t("tech.leveled_up") % [Names.of(def), TechService.level(_meta, id)])
		changed.emit()
	return ok


## 319 D：追踪 / 取消追踪这一项（结算小纸写还差什么）
func track(id: StringName) -> bool:
	return _flow.track_tech(id)


## 【追踪】按钮（测试看）；不摆 null
func track_button() -> Button:
	return _track if _track.visible else null


## 【点亮 / 升级】按钮 —— 只有选中的那个节点有（测试看）；不是选中的 null
func upgrade_button(id: StringName) -> Button:
	return _action if id == _selected and _action.visible else null


## 右板三区的文字（测试看）：{name（名牌：名称　等级）, effect, cost（账目行一行一行，栏间全角空格）, why}
func panel_texts() -> Dictionary:
	var name_ := UiText.t("tech.name_level") % [_name.text, _level.text] if _name.text != "" else ""
	return {"name": name_, "effect": _texts_of(_effect), "cost": _texts_of(_cost), "why": _why.text}


func tree() -> TechTreeView:
	return _tree


## 树区（测试看：羊皮底纸、树放在双线框里）
func tree_area() -> TreeArea:
	return _area


## 名牌（测试看）
func nameplate() -> PanelContainer:
	return _plate


func line_text() -> String:
	return _last_said


## 226 批一：回话 —— 告示卷轴（本地那行纸上的字删了）
func _say(text: String) -> void:
	_last_said = text
	NoticeLayer.post(self, text)
#endregion


## 一开始选谁：这棵树里第一个能点的（前置满足、没满级）；都不能就第一个
func _default_selection() -> StringName:
	var defs := TechService.of_tree(_flow.tech_defs, _tree_id)
	for def in defs:
		if TechService.prereqs_met(_meta, def) and TechService.next_tier(_meta, def) != null:
			return def.id
	return defs[0].id if not defs.is_empty() else &""


func _on_tree_selected(id: StringName) -> void:
	_selected = id
	_last_said = ""
	_refresh()


func _refresh() -> void:
	if _tree == null:
		return
	for tree_id in _tabs:     # 319：当前那棵是主档木牌；机制成长那枚带见识余额
		var tab: Button = _tabs[tree_id]
		tab.text = UiText.t("tech.tree_" + String(tree_id))
		if tree_id == TechDef.TREE_MECHANISM:
			tab.text += "　" + UiText.t("tech.insight_have") % _meta.insight
			tab.tooltip_text = UiText.t("tech.insight_how")
		tab.theme_type_variation = UiTheme.BUTTON_STONE_PRIMARY if tree_id == _tree_id else UiTheme.BUTTON_STONE
	_tree.rebuild()     # 等级变了节点样子跟着变；选中的那圈边 rebuild 时照旧画
	UiTheme.clear_children(_effect)
	UiTheme.clear_children(_cost)
	_submit_buttons.clear()
	_submit_all = null
	_why.text = ""
	var def := _flow.tech_of(_selected)
	_plate.visible = def != null     # 226：没选中时空态整块不画
	if def == null:
		_name.text = ""
		_level.text = ""
		_action.visible = false
		_track.visible = false
		return
	_track.visible = TechService.next_tier(_meta, def) != null
	_track.text = UiText.t("tech.untrack") if _meta.tracked_tech == def.id else UiText.t("tech.track")
	_track.set_pressed_no_signal(_meta.tracked_tech == def.id)
	var lv := TechService.level(_meta, def.id)
	var tier := TechService.next_tier(_meta, def)
	_name.text = Names.of(def)
	_level.text = TechTreeView.level_text(_meta, def)
	_chip.tooltip_text = _ladder(def, lv)
	var room := TEXT_WIDTH - 2.0 - _chip.get_combined_minimum_size().x - (14.0 + _track.get_combined_minimum_size().x if _track.visible else 0.0)
	TextFit.shrink_label(_name, room, UiTheme.sz(NAME_SIZE), BODY_SIZE)     # 英文名长：缩字号，不把板撑出屏
	_fill_effect(def, lv, tier)
	_action.visible = tier != null
	if tier == null:
		_cost.add_child(UiTheme.make_label(UiText.t("tech.maxed"), BODY_SIZE, UiPalette.GOOD.darkened(0.35)))
		return
	_fill_conditions(def, tier)
	_fill_materials(def, tier)
	_action.text = UiText.t("tech.light_up") if def.max_level() <= 1 else UiText.t("tech.upgrade_to") % (lv + 1)     # 单级「点亮」、多级「升级至 n 级」
	_action.disabled = not TechService.ready(_meta, def)


## 等级小签停上去：每一级给什么，现在的、下一级的标出来
func _ladder(def: TechDef, lv: int) -> String:
	if def.effect == null:
		return ""
	var lines: Array[String] = []
	for n in range(1, def.max_level() + 1):
		var mark := "●" if n == lv else ("→" if n == lv + 1 else "　")
		lines.append("%s %s　%s" % [mark, UiText.t("tech.lv_n") % n, _effect_text(def, n)])
	return "\n".join(lines)


## 一句总述、什么时候生效；深石板一条：当前 → 升级后；另一种选法
func _fill_effect(def: TechDef, lv: int, tier: TechTier) -> void:
	var desc := Names.description_of(def)
	if desc.strip_edges() != "":
		_effect.add_child(UiTheme.make_wrapped(TextTemplate.plain(desc, {}), BODY_SIZE, UiTheme.STONE_INK, TEXT_WIDTH))
	_alt_row(def, lv)
	if def.effect == null:
		return
	var band := StoneKit.slate(16)
	band.name = "Band"
	_effect.add_child(band)
	var row := UiTheme.hbox(16)
	band.add_child(row)
	var one := def.max_level() <= 1
	if lv >= 1:
		row.add_child(_stage(UiText.t("tech.lit") if one else UiText.t("tech.now_lv") % lv, _effect_text(def, lv), StoneKit.TEXT))
	if lv >= 1 and tier != null:
		var arrow := UiTheme.make_label("→", 26, StoneKit.BRASS)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(arrow)
	if tier != null:
		row.add_child(_stage(UiText.t("tech.next_light") if one else UiText.t("tech.next_lv") % (lv + 1), _effect_text(def, lv + 1), StoneKit.GOLD))
		var when := UiTheme.make_label(UiText.t("tech.next_run" if def.effect.applies_next_run() else "tech.at_once"), SMALL_SIZE, UiPalette.DIM)     # 319：开局才定的效果，买了下一局才看得到
		when.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_effect.add_child(when)


func _stage(head: String, text: String, ink: Color) -> Control:
	var col := UiTheme.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiTheme.fixed_color(UiTheme.make_label(head, SMALL_SIZE, StoneKit.DIM), StoneKit.DIM))
	var l := UiTheme.fixed_color(UiTheme.make_label(text, BODY_SIZE + 2, ink), ink)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(l)
	return col


## 升级条件：还没满足的前置、要求，再是金币 / 见识
func _fill_conditions(def: TechDef, tier: TechTier) -> void:
	_cost.add_child(_section(UiText.t("tech.conditions")))
	var missing := TechService.missing_prereqs(_meta, def, _flow.tech_defs)
	if not missing.is_empty():
		var names: Array[String] = []
		for m in missing:
			names.append(Names.of(m))
		_cost.add_child(_unmet(UiText.t("tech.needs_prereq") % UiText.t("hud.buff_sep").join(names)))
	for gate in TechService.gates_left(_meta, def):     # TECH-FOLD-01
		var need_tech := TechService.find(_flow.tech_defs, gate.get("tech", &""))
		var need_names := (gate.get("any", [gate.get("tech", &"")]) as Array).map(func(id: StringName) -> String: return Names.of(TechService.find(_flow.tech_defs, id)))
		_cost.add_child(_unmet(UiText.t("tech.needs_level") % [UiText.t("tech.needs_or").join(need_names), gate["level"]] if need_tech != null else UiText.t("tech.deed_%s" % gate.get("deed", ""))))
	var insight := def.is_mechanism()     # 319：机制树只花见识
	var need := tier.insight if insight else tier.funds
	var own := _meta.insight if insight else _meta.funds
	var row := UiTheme.hbox(10)
	row.name = "Price"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = UiText.t("tech.insight_tip" if insight else "tech.funds_tip") % [need, own] + ("\n" + UiText.t("tech.insight_how") if insight else "")
	if insight:
		row.add_child(UiTheme.make_label(UiText.t("tech.insight"), BODY_SIZE, UiTheme.STONE_INK))
	else:
		var coin := UiTheme.picture(CoinLabel.coin_icon(roundi(BODY_SIZE * CoinLabel.COIN_SCALE)), TextureRect.STRETCH_KEEP_CENTERED)
		coin.name = "Coin"
		coin.custom_minimum_size = Vector2(28, 28)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(coin)
	row.add_child(_num("%d / %d" % [own, need], own >= need, 0.0))
	if own >= need:
		row.add_child(_tick())
	_cost.add_child(row)


## 材料表；不要材料的整块不摆
func _fill_materials(def: TechDef, tier: TechTier) -> void:
	var keys: Array = tier.items.keys()
	keys.sort()
	if keys.is_empty():
		return
	var open := TechService.prereqs_met(_meta, def)
	var card := StoneKit.slate(14)
	card.name = "Materials"
	_cost.add_child(card)
	var table := UiTheme.vbox(4)
	card.add_child(table)
	var head := UiTheme.hbox(8)
	table.add_child(head)
	head.add_child(_cell(UiText.t("tech.col_item"), StoneKit.HEAD_FONT + 1, StoneKit.BRASS, 0.0))
	for pair in [["tech.col_given", COL_GIVEN], ["tech.col_have", COL_HAVE], ["tech.col_lack", COL_SHORT]]:
		head.add_child(_cell(UiText.t(pair[0]), StoneKit.HEAD_FONT + 1, StoneKit.BRASS, pair[1]))
	var give := givable()
	var total := 0
	for key in give:
		total += int(give[key])
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(COL_KEY, 40)
	if give.size() > 1:     # 只有一样可交时，那一行的【交 k】就够了
		slot.free()
		_submit_all = UiTheme.make_stone_button(UiText.t("tech.submit_all") % total, func(): ask_submit(give), true, Vector2(COL_KEY, 40), 16)
		_submit_all.name = "SubmitAll"
		head.add_child(_submit_all)
	else:
		head.add_child(slot)
	var lacks: Array[String] = []
	for key in keys:
		var id := StringName(String(key))
		var need := int(tier.items[key])
		var have := TechService.deposited(_meta, def.id, id)
		var item_def := _flow.items.get_def(id) if _flow.items != null else null
		var name_ := Names.of(item_def) if item_def != null else String(key)
		var pays := TechService.payable(_meta, String(key), _pay_with.get(String(key), &""))
		var lack := maxi(0, need - have - pays.size())
		if lack > 0:
			lacks.append("%s ×%d" % [name_, lack])
		var row := UiTheme.hbox(8)
		row.name = "Mat_" + String(key)
		row.custom_minimum_size.y = ROW_H
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.tooltip_text = UiText.t("tech.material_tip") % [name_, have, need]
		row.draw.connect(func(): row.draw_line(Vector2(0, -2), Vector2(row.size.x, -2), StoneKit.RULE, 1.0))
		table.add_child(row)
		var icon := ForgeDrawer.MatIcon.new()
		icon.def = item_def if item_def != null else (pays[0].def if not pays.is_empty() else null)
		icon.custom_minimum_size = Vector2(ICON, ICON)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		row.add_child(_cell(name_, LINE_SIZE, StoneKit.TEXT, 0.0))
		row.add_child(_cell("%d / %d" % [have, need], LINE_SIZE, StoneKit.TEXT, COL_GIVEN))
		row.add_child(_cell(str(pays.size()), LINE_SIZE, StoneKit.TEXT, COL_HAVE))
		row.add_child(_cell(str(lack) if lack > 0 else "", LINE_SIZE, LACK_INK, COL_SHORT))
		if have >= need:
			var done := _tick()
			done.custom_minimum_size.x = COL_KEY
			row.add_child(done)
		elif open and give.has(String(key)):
			var k := int(give[String(key)])
			var btn := UiTheme.make_stone_button(UiText.t("tech.submit_k") % k, func(): ask_submit({String(key): k}), false, Vector2(COL_KEY, 36), 16)
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(btn)
			_submit_buttons[String(key)] = btn
		else:
			var blank := Control.new()
			blank.custom_minimum_size.x = COL_KEY
			row.add_child(blank)
		if TechService.is_any_part(String(key)) and have < need:
			_any_row(table, row, String(key), pays, pays.slice(0, int(give.get(String(key), 0))))
	if not lacks.is_empty():
		_why.text = UiText.t("tech.short") % UiText.t("hud.buff_sep").join(lacks)


const LACK_INK := Color("ff8a70")


## 详情里的段头：石上墨字，下面一道细线
func _section(text: String) -> Control:
	var col := UiTheme.vbox(3)
	col.add_child(UiTheme.make_label(text, SMALL_SIZE, UiPalette.DIM))
	var line := ColorRect.new()
	line.color = Color(UiTheme.INK, 0.35)
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	return col


func _unmet(text: String) -> Label:
	return UiTheme.make_wrapped(text, BODY_SIZE, StoneKit.RED, TEXT_WIDTH)


## 表里一格：[param w] = 0 是名称（占满、放不下收成省略号），别的右对齐
func _cell(text: String, font: int, ink: Color, w: float) -> Label:
	var l := UiTheme.fixed_color(UiTheme.make_label(text, font, ink), ink)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if w > 0.0:
		l.custom_minimum_size.x = w
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## 账单那套数字
func _num(text: String, enough: bool, w: float) -> Label:
	var n := UiTheme.make_label(text, BODY_SIZE + 2, UiTheme.STONE_INK if enough else StoneKit.RED)
	UiTheme.typeface(n, UiPalette.numeral_font())
	n.custom_minimum_size.x = w
	return n


func _tick() -> Label:
	var l := UiTheme.make_label("✓", LINE_SIZE + 2, UiPalette.GOOD)
	l.name = "Tick"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## 到 [param at] 级时，按现在的选法给什么
func _effect_text(def: TechDef, at: int) -> String:
	var alt := TechService.alt_of(_meta, def, at)
	return alt.describe_level(at, _flow.buff_defs) if alt != null else def.effect.describe_level(at, _flow.buff_defs)


## TECH-TREE-02：有另一种选法的科技多一排键，在用的那颗是主档。级数不够或人还在外面时灰着，悬停说为什么
func _alt_row(def: TechDef, lv: int) -> void:
	_alt_keys.clear()
	if def.alts.is_empty():
		return
	var row := UiTheme.hflow(6)     # 英文名字长，一行放不下就折行，不把右板撑宽
	row.name = "Alts"
	_effect.add_child(row)
	var on := TechService.alt_of(_meta, def)
	var locked := _flow.tech_choice_locked()
	var choices: Array[TechAlt] = [null]
	choices.append_array(def.alts)
	for alt in choices:
		var id: StringName = alt.id if alt != null else &""
		var key := UiTheme.make_stone_button(Names.of(alt) if alt != null else UiText.t("tech.standard"), choose_alt.bind(id), alt == on, Vector2.ZERO, 16)
		var from := alt.from_level if alt != null else 1
		var at := maxi(lv, from)
		key.disabled = locked or lv < from
		var tip := alt.describe_level(at, _flow.buff_defs) if alt != null else (def.effect.describe_level(at, _flow.buff_defs) if def.effect != null else "")
		if alt != null and alt.effect is TechRunMode and (alt.effect as TechRunMode).mode == TechRunMode.LISTEN:
			var first := _first_hunted()
			if first != null:
				tip += "\n" + UiText.t("tech.listen_when") % Names.of(first)
		if locked:
			tip += "\n" + UiText.t("tech.alt_locked")
		elif lv < from:
			tip += "\n" + UiText.t("tech.alt_from") % from
		key.tooltip_text = tip
		row.add_child(key)
		_alt_keys[id] = key


## 最低哪一档难度有猎手
func _first_hunted() -> DifficultyDef:
	var best: DifficultyDef = null
	for d in _flow.difficulties:
		if d.mechanics.any(func(m: RunMechanic) -> bool: return m is HunterMechanic) and (best == null or d.level < best.level):
			best = d
	return best


## 换成 [param alt] 那一种（空 = 标准的）
func choose_alt(alt: StringName) -> bool:
	var ok := _flow.choose_tech(_selected, alt)
	if ok:
		changed.emit()
	return ok


## 选法那几颗键（测试看）：选法 id → 键，标准的是空 id
func alt_keys() -> Dictionary:
	return _alt_keys


## TECH-PAY-01：能任选的材料下面多一小行 —— 一枚记号 + 接下来交的是哪种；停上去列出能用的几种。手里不止一种时，点这两行换着交
func _any_row(table: Container, row: HBoxContainer, key: String, pays: Array[ItemInstance], next: Array[ItemInstance]) -> void:
	var names: Array[String] = []
	for id in _flow.items.ids():
		var d := _flow.items.get_def(id)
		if TechService.accepts(key, d):
			names.append(Names.of(d))
	var tip := UiText.t("tech.any_part") % UiText.t("hud.buff_sep").join(names)
	var kinds := {}
	for inst in pays:
		kinds[inst.def.id] = true
	if kinds.size() > 1:
		tip += "\n" + UiText.t("tech.any_switch")
	var line := UiTheme.hbox(6)
	line.name = "Any"
	line.add_child(CampGlyph.alone("any", 18.0, StoneKit.DIM))
	var using := {}
	for inst in next:
		using[Names.of(inst.def)] = true
	line.add_child(UiTheme.make_label(UiText.t("tech.pays_with") % UiText.t("hud.buff_sep").join(using.keys()) if not using.is_empty() else UiText.t("tech.any_epic"), SMALL_SIZE, StoneKit.DIM))
	table.add_child(line)
	for one: Control in [row, line]:
		one.tooltip_text = tip if one == line else one.tooltip_text + "\n" + tip
		one.mouse_filter = Control.MOUSE_FILTER_STOP if kinds.size() > 1 else Control.MOUSE_FILTER_PASS
		if kinds.size() > 1:
			one.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			one.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					switch_pay(StringName(key)))


## 换一种来交（点能任选的那一行）：在手里有的几种之间轮着换。返回换成了哪一种
func switch_pay(key: StringName) -> StringName:
	var kinds: Array[StringName] = []
	for inst in TechService.payable(_meta, String(key)):
		if not kinds.has(inst.def.id):
			kinds.append(inst.def.id)
	if kinds.is_empty():
		return &""
	_pay_with[String(key)] = kinds[(maxi(0, kinds.find(_pay_with.get(String(key), &""))) + 1) % kinds.size()]
	_refresh()
	return _pay_with[String(key)]


## 一块里写的字：横排的一行用全角空格隔开，竖排的一行一行
static func _texts_of(box: Control) -> String:
	var parts: Array[String] = []
	for c in box.get_children():
		var text := (c as Label).text if c is Label else (_texts_of(c) if c is Container else "")
		if text != "":
			parts.append(text)
	return ("　" if box is HBoxContainer else "\n").join(parts)


## 229 树区：羊皮底纸（固定背景，原大 936 × 700，等比铺满、居中）+ 一个滚动窗口，铺在羊皮的双线框里（离图边 `content_inset`）；
## 树在窗口里居中，比窗口高才滚
class TreeArea:
	extends Control

	const PAPER := "tech/tech_tree_hide"
	const MAX_SCALE := 1.18
	const PAPER_SIZE := Vector2(936, 700)
	const INSET := 72.0
	## 最小：原大的近九成，16:10 的窗口也放得下右边那块板
	const MIN_SCALE := 0.89

	var paper: TextureRect
	var scroll: ScrollContainer
	## 树放进它（居中）
	var holder: CenterContainer
	var _inset := INSET

	func _init() -> void:
		custom_minimum_size = PAPER_SIZE * MIN_SCALE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_inset = float(UiTheme.art_meta(PAPER).get("content_inset", INSET))
		paper = UiTheme.picture(UiTheme.art(PAPER), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		add_child(paper)
		scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		add_child(scroll)
		holder = CenterContainer.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(holder)
		UiTheme.set_tone(self, UiTheme.TONE_LIGHT)
		resized.connect(_arrange)

	## 底纸在本控件里的框（等比，最多放大 [constant MAX_SCALE]）
	func paper_rect() -> Rect2:
		var k := minf(MAX_SCALE, minf(size.x / PAPER_SIZE.x, size.y / PAPER_SIZE.y))
		var s := PAPER_SIZE * k
		return Rect2(((size - s) * 0.5).floor(), s.floor())

	## 双线框（树能占的地方）
	func inner_rect() -> Rect2:
		var r := paper_rect()
		var k := r.size.x / PAPER_SIZE.x
		return r.grow(-_inset * k)

	func _arrange() -> void:
		var r := paper_rect()
		paper.position = r.position
		paper.size = r.size
		var inner := inner_rect()
		scroll.position = inner.position
		scroll.size = inner.size
