## 基地的「科技」页（110；118 作者定「树 + 说明板」；229 作者定：右半边仓库收起、整页一张树，左树右板）：
## [codeblock]
## 左：树区 —— 一整张绷开的羊皮（`tech/tech_tree_hide`，原大 936 × 700，放不下等比缩），科技树（TechTreeView）放在羊皮的双线框里；
##     深度 0 在最下面、往上点亮；每列顶上一枚段头签。点一个节点，右边的说明板切到它
## 右：说明板，一整条羊皮纸（226 §1.4）——  名牌：名称 + Lv n / m（单级写已点亮 / 未点亮）
##                                         效果：一句总述；「现在：……」「下一级：……」
##                                         账目行：钱 需要｜持有；材料每种一行 名称｜已交 / 需要｜拥有 n｜【交 k】；锁住的写「需要先点亮：……」；满级写「已满级」
##                                         【点亮】/【升级】
## [endcodeblock]
## 229：上交区删了 —— 材料行的【交 k】（138）是唯一的上交路，**上交即消耗**（交了不能退）；钱在按按钮时一次扣，
## 前置点亮、材料交齐且钱够按钮才亮。逻辑全在 [TechService]。
extends MarginContainer

signal changed()

const PANEL_WIDTH := 320.0
## 说明板里正文的宽（纸的左右内边距让掉）
const TEXT_WIDTH := PANEL_WIDTH - 48.0
## 账目行三栏的宽：数（右对齐）、拥有
const NUM_W := 64.0
## 作者 10-26：说明板的字整体大一号、标题加粗（名牌 24 粗体 / 正文 17 / 现在·下一级 16 / 小字 15 / 账目数 19）
const NAME_SIZE := 24
const BODY_SIZE := 17
const LINE_SIZE := 16
const SMALL_SIZE := 15
const NUM_SIZE := 19
const OWN_W := 72.0

var _flow: GameFlow = null
var _meta: MetaState = null
var _font: Font
var _tree: TechTreeView
var _area: TreeArea
var _plate: PanelContainer
var _name: Label
var _level: Label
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
	var row := UiTheme.hbox(12)
	add_child(row)

	var left := UiTheme.vbox(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var tabs := UiTheme.hbox(8)     # 319：两棵树两枚页签，字写在木牌上
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(tabs)
	for tree_id in TechDef.TREES:
		var tab := UiTheme.make_stone_button("", show_tree.bind(tree_id), false, Vector2.ZERO, 18)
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

	var board := UiTheme.panel(PanelContainer.new(), 24, UiTheme.PANEL_PARCHMENT)
	board.custom_minimum_size.x = PANEL_WIDTH
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(board)
	var col := UiTheme.vbox(10)
	board.add_child(col)
	# 226 §2.7：名称 + 等级进名牌（铜名牌，深底浅字）
	_plate = UiTheme.panel(PanelContainer.new(), 14, UiTheme.PANEL_NAMEPLATE)
	if UiTheme.tone_of(UiTheme.PANEL_NAMEPLATE) == UiTheme.TONE_DARK:
		_plate.theme = UiTheme.bright_text_theme()     # 铜名牌深底：不继承纸上的墨字
	col.add_child(_plate)
	var plate_col := UiTheme.vbox(2)
	_plate.add_child(plate_col)
	_name = UiTheme.make_label("", NAME_SIZE, UiPalette.FG)
	_name.theme_type_variation = UiTheme.LABEL_NOTE_TITLE     # 作者 10-26：标题加粗（只换粗体，字号颜色照旧）
	plate_col.add_child(_name)
	_level = UiTheme.make_label("", SMALL_SIZE, UiPalette.DIM)
	plate_col.add_child(_level)
	_effect = UiTheme.vbox(4)
	col.add_child(_effect)
	_cost = UiTheme.vbox(2)
	col.add_child(_cost)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var keys := UiTheme.hbox(8)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	_action = UiTheme.make_stone_button("", func(): upgrade(_selected), true)     # 乙 石刻：升级 = 主档木牌
	KeyWalk.risky(_action)
	_action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keys.add_child(_action)
	_track = UiTheme.make_stone_button("", func(): track(_selected), false, Vector2.ZERO, 16)     # 319 D：追踪 = 次档木牌
	_track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keys.add_child(_track)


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


## 右板三区的文字（测试看）：{name（名牌：名称　等级）, effect, cost（账目行一行一行，栏间全角空格）}
func panel_texts() -> Dictionary:
	var name_ := UiText.t("tech.name_level") % [_name.text, _level.text] if _name.text != "" else ""
	return {"name": name_, "effect": _texts_of(_effect), "cost": _texts_of(_cost)}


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
	var lv := TechService.level(_meta, def.id)
	var tier := TechService.next_tier(_meta, def)
	_name.text = Names.of(def)
	_level.text = TechTreeView.level_text(_meta, def)

	# 效果：一句总述 + 现在 / 下一级
	var desc := Names.description_of(def)
	if desc.strip_edges() != "":
		_effect.add_child(UiTheme.make_wrapped(TextTemplate.plain(desc, {}), BODY_SIZE, UiPalette.FG, TEXT_WIDTH))
	_alt_row(def, lv)
	if def.effect != null:
		if lv >= 1:
			_effect.add_child(UiTheme.make_wrapped(UiText.t("tech.now") % _effect_text(def, lv), LINE_SIZE, UiPalette.GOOD, TEXT_WIDTH))
		if tier != null:
			_effect.add_child(UiTheme.make_wrapped(UiText.t("tech.next") % _effect_text(def, lv + 1), LINE_SIZE, UiPalette.FG, TEXT_WIDTH))
			if def.effect.applies_next_run():     # 319：开局才定的效果，买了下一局才看得到
				_effect.add_child(UiTheme.make_wrapped(UiText.t("tech.next_run"), SMALL_SIZE, UiPalette.DIM, TEXT_WIDTH))

	# 费用：账目行
	if tier == null:
		_cost.add_child(UiTheme.make_label(UiText.t("tech.maxed"), BODY_SIZE, UiPalette.GOOD))
		_action.visible = false
		return
	var missing := TechService.missing_prereqs(_meta, def, _flow.tech_defs)
	if not missing.is_empty():
		var names: Array[String] = []
		for m in missing:
			names.append(Names.of(m))
		_cost.add_child(UiTheme.make_wrapped(UiText.t("tech.needs_prereq") % UiText.t("hud.buff_sep").join(names), LINE_SIZE, UiPalette.DIM, TEXT_WIDTH))
	for gate in TechService.gates_left(_meta, def):     # TECH-FOLD-01
		var need_tech := TechService.find(_flow.tech_defs, gate.get("tech", &""))
		var need_names := (gate.get("any", [gate.get("tech", &"")]) as Array).map(func(id: StringName) -> String: return Names.of(TechService.find(_flow.tech_defs, id)))
		_cost.add_child(UiTheme.make_wrapped(UiText.t("tech.needs_level") % [UiText.t("tech.needs_or").join(need_names), gate["level"]] if need_tech != null else UiText.t("tech.deed_%s" % gate.get("deed", "")),
			LINE_SIZE, UiPalette.DIM, TEXT_WIDTH))
	_cost.add_child(_rule())
	if def.is_mechanism():     # 319：机制树只花见识
		_cost.add_child(_ledger_row(UiText.t("tech.insight"), str(tier.insight), UiText.t("tech.owned") % _meta.insight,
			_meta.insight >= tier.insight, UiText.t("tech.insight_tip") % [tier.insight, _meta.insight]))
		_cost.add_child(UiTheme.make_wrapped(UiText.t("tech.insight_how"), SMALL_SIZE, UiPalette.DIM, TEXT_WIDTH))
	else:
		var rich := _meta.funds >= tier.funds
		var funds_row := _ledger_row("", str(tier.funds), UiText.t("tech.owned") % _meta.funds, rich,
			UiText.t("tech.funds_tip") % [tier.funds, _meta.funds])
		_coin_head(funds_row)
		_cost.add_child(funds_row)
	var keys: Array = tier.items.keys()
	keys.sort()
	var open := missing.is_empty()
	for key in keys:
		var id := StringName(String(key))
		var need := int(tier.items[key])
		var have := TechService.deposited(_meta, def.id, id)
		var item_def := _flow.items.get_def(id) if _flow.items != null else null
		var name_ := Names.of(item_def) if item_def != null else String(key)
		var pays := TechService.payable(_meta, String(key), _pay_with.get(String(key), &""))
		var own := pays.size()
		var row := _ledger_row(name_ + (UiText.t("tech.material_done") if have >= need else ""), "%d / %d" % [have, need],
			UiText.t("tech.owned") % own, have >= need, UiText.t("tech.material_tip") % [name_, have, need])
		var k := mini(maxi(0, need - have), own)
		if open and k > 0:
			var btn := UiTheme.make_stone_button(UiText.t("tech.submit_k") % k, submit_many.bind(id, k), false, Vector2.ZERO, 16)     # 乙 石刻：木牌
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(btn)
			(row.get_child(1) as Control).custom_minimum_size.x = 48.0     # 有键的一行紧一点，名字才写得下
			(row.get_child(2) as Control).custom_minimum_size.x = 0.0
			_submit_buttons[String(key)] = btn
		_cost.add_child(row)
		if TechService.is_any_part(String(key)) and have < need:
			_any_row(row, String(key), pays, pays.slice(0, k))
	_action.visible = true
	_action.text = UiText.t("tech.light_up") if def.max_level() <= 1 else UiText.t("tech.upgrade")     # 单级「点亮」、多级「升级」
	_action.disabled = not TechService.ready(_meta, def)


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


## 226 §1.5 账目行：名称（左）｜数（右对齐，数字字体）｜拥有 n；行下一道淡墨线。[param done] = 这一项够了（数写成绿）
func _ledger_row(label: String, number: String, own: String, done: bool, tip: String) -> HBoxContainer:
	var row := UiTheme.hbox(8)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var l := UiTheme.make_label(label, BODY_SIZE, UiPalette.FG)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	row.add_child(l)
	var n := Label.new()
	n.text = number
	var ls := LabelSettings.new()     # 账单那套数字：Cinzel Bold（缺的字落到思源宋体 Bold）
	ls.font = UiPalette.numeral_font()
	ls.font_size = UiTheme.sz(NUM_SIZE)
	ls.font_color = UiPalette.GOOD.darkened(0.35) if done else UiTheme.INK
	n.label_settings = ls
	n.custom_minimum_size.x = NUM_W
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(n)
	var o := UiTheme.make_label(own, SMALL_SIZE, UiPalette.DIM)
	o.custom_minimum_size.x = OWN_W
	o.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(o)
	row.draw.connect(func(): row.draw_line(Vector2(0, row.size.y + 1), Vector2(row.size.x, row.size.y + 1), Color(UiTheme.INK, 0.25), 1.0))     # 行下一道淡墨线
	return row


## 钱那一行的名称格放一枚金币，不写「钱」字（作者 10-24：钱 = 金币图标 + 数字）
func _coin_head(row: HBoxContainer) -> void:
	var head := row.get_child(0) as Label
	var coin := TextureRect.new()
	coin.name = "Coin"
	coin.texture = CoinLabel.coin_icon(roundi(BODY_SIZE * CoinLabel.COIN_SCALE))
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(coin)
	coin.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)


## 一道淡墨线（账目表头的上沿）
func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(UiTheme.INK, 0.35)
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## TECH-PAY-01：能任选的材料下面多一小行 —— 一枚记号 + 接下来交的是哪种；停上去列出能用的几种。手里不止一种时，点这两行换着交
func _any_row(row: HBoxContainer, key: String, pays: Array[ItemInstance], next: Array[ItemInstance]) -> void:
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
	line.add_child(CampGlyph.alone("any", 18.0, UiPalette.DIM))
	var using := {}
	for inst in next:
		using[Names.of(inst.def)] = true
	line.add_child(UiTheme.make_label(UiText.t("tech.pays_with") % UiText.t("hud.buff_sep").join(using.keys()) if not using.is_empty() else UiText.t("tech.any_epic"), SMALL_SIZE, UiPalette.DIM))
	_cost.add_child(line)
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


static func _texts_of(box: Container) -> String:
	var parts: Array[String] = []
	for c in box.get_children():
		if c is Label:
			parts.append((c as Label).text)
		elif c is HBoxContainer:     # 账目行：名称 / 数 / 拥有 n
			var row: Array[String] = []
			for l in c.get_children():
				if l is Label:
					row.append((l as Label).text)
			parts.append("　".join(row))
	return "\n".join(parts)


## 229 树区：羊皮底纸（固定背景，原大 936 × 700，放不下等比缩、居中）+ 一个滚动窗口，铺在羊皮的双线框里（离图边 `content_inset`）；
## 树在窗口里居中，比窗口高才滚
class TreeArea:
	extends Control

	const PAPER := "tech/tech_tree_hide"
	const PAPER_SIZE := Vector2(936, 700)
	const INSET := 72.0
	## 最小：原大的九成
	const MIN_SCALE := 0.9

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

	## 底纸在本控件里的框（等比、不放大）
	func paper_rect() -> Rect2:
		var k := minf(1.0, minf(size.x / PAPER_SIZE.x, size.y / PAPER_SIZE.y))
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
