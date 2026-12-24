## 251：基地「铁匠铺」页（[Smithy]）。补充一 §10.2（作者 14:49）：左列大类（刀剑 / 斧锤 / 弓 / 法杖 / 盾 / 护甲，[member SmithRecipeDef.group]，选中的按下），
## 右边这一类的配方一格一格平铺（[RecipeCell]：产物在带框的小格里，能打的亮、不能打的压灰，悬浮窗写原因），按格子区宽自动折行；
## 点一格 → 下方弹出打造界面（[RecipeScroll]：产物名、每样素材有几 / 要几、工钱金币 + 数字、烧红的「打造」键），点同一格收起、点别的换内容。
## 页面上不写等级（在科技页；级不够只是灰格 + 悬浮窗「铁匠铺要几级」）。打完那格闪一下、「有几」刷新，告示卷轴照说「打好了…进了仓库」。
## 补充二 §12（作者 10-25 14:20「铁匠铺里也不需要[仓库]，重来」；14:21「合成界面应该是铁砧配色的」）：整页（右列仓库收起），
## 砖墙底图 `smithy/bg` 按中列「包含」缩放居中（[MarketStage]），`smithy/layout.json` 的矩形摆各块：`keys` 大类木牌（[CatKey]）、`grid` 格子区（素框里铺格）、
## `scroll` 铁砧打造界面（砧顶小尖对准选中格）、`funds` 钱牌（金币 + 数字）、`sign` 招牌上的字。
## 补图（UI替换美术 10-25 15:14）：格子区是深铁框里固定 5 列 × 2 行铺满（[RecipeCell]，不到 10 张补空格），多于 10 张按整行竖着滚
extends VBoxContainer

const AlchemyPanelScript := preload("res://ui/game/alchemy_panel.gd")     # 354：尘图

signal changed()
## 作者 2026-11-27：点【打造】—— 营地页弹选料窗，玩家自己挑扣哪几件（[method forge] 带 picks）
signal pick_requested(id: StringName)
## TECH-TREE-03【并排】：两件成品放在一起看
signal compare_requested(a: StringName, b: StringName)

const LAYOUT := "smithy/layout"
const BG := "smithy/bg"
## 钱牌上金币 + 数字的字号 = 钱牌高的这么多倍
const FUNDS_FONT := 0.62
## 大类木牌之间的空（原尺寸）
const KEY_GAP := 6.0
## MAP04-D：底图照七个大类量的（最下面那个「冶炼」正好在铁砧上沿之上）。大类多了，木牌跟着缩，打开配方时铁砧照旧不盖大类
const KEY_FIT := 7
## 格子区固定几列几行（多出来的行竖着滚）
const COLS := 5
const ROWS := 2
## 453（作者 12-05）：左列最后一颗【补箭】—— 不是配方大类，格子区列仓库里没满的箭捆（[Fletching]）
const FLETCH := "fletch"
## P05-4：再下面一颗【词条刷新】—— 格子区列仓库里带词条的装备，砧的位置换成 [RefreshBox]
const REFRESH := "refresh"
## P05-5：再下面一颗【补一条】—— 格子区列仓库里能做普通加工的装备（零条的也列），砧的位置换成 [FillBox]
const FILL := "fill"
## P05-6：再下面一颗【词条转移】—— 格子区列仓库里带词条、能做普通加工的装备（选要保留的那件），砧的位置换成 [TransferBox]
const TRANSFER := "transfer"

var flow: GameFlow = null
var font: Font = null
## 282：铁匠（左上角空墙）
var npc: NpcBadge = null
var _stage: MarketStage = null
var _funds: CoinLabel = null
var _keys: VBoxContainer = null
var _shelf: PanelContainer = null
var _grid: GridContainer = null
var _pane: ScrollContainer = null
var _empty: PanelContainer = null
var _empty_label: Label = null
## 453：补箭时砧的位置换成这块：全部补满要几枚 + 【全部补满】
var _fletch_bar: PanelContainer = null
## AGAIN-01
const AgainCard := preload("res://ui/widgets/again_card.gd")
var again: AgainCard = null
var _fletch_cost: CoinLabel = null
var _fletch_all: Button = null
## 453：补箭格 → 箭捆 uid
var _arrow_uids: Dictionary = {}
## P05-4：刷新页签砧位上的那块纸
var _refresh: RefreshBox = null
## P05-5：补一条页签砧位上的那块纸
var _fill: FillBox = null
## P05-6：词条转移页签砧位上的那块纸
var _transfer: TransferBox = null
var _scroll: RecipeScroll = null
## 大类 → 左列那颗键
var _group_keys: Dictionary = {}
## 配方 id → 那一格
var _cells: Dictionary = {}
var _group := ""
## 打造界面上的那张（空 = 收着）
var _open: StringName = &""
## 354：打开的这张哪几项用尘补：键（同 [method Smithy.have]）→ 件数
var _dust: Dictionary = {}
## TECH-TREE-03：缺的秘银锭现炼不现炼；现在的报价（[method GameFlow.smelt_quote]）
var _smelt := false
var _smelt_quote: Dictionary = {}
## TECH-LAB-01：开着抵的那几样；现在的报价（[method GameFlow.swap_quote]）
var _swaps: Array[String] = []
var _swap_quote: Dictionary = {}
## TECH-TREE-03：点了【并排】、等着点第二件的那张
var _compare_from: StringName = &""
## P05-3：打开的配方在标准制作清单里时选的做法（空 = 补缺，原来的「仅补缺料」，默认）
var _mode := ""
## U2 / U3：卷轴上正显示的那份标准制作报价的指纹（[method StandardCraft.quote_key]）；提交时交给 [method GameFlow.standard_craft] 比对
var _quote := ""
## 354：钱牌下面的现有尘数（炼金开了才露）
var _dust_have: PanelContainer = null
var _dust_have_label: Label = null
## 格子按哪个缩放 / 多大搭的（变了才重搭）
var _cell_k := 1.0
var _cell_px := Vector2.ZERO


func setup(p_flow: GameFlow, p_font: Font) -> void:
	flow = p_flow
	font = p_font
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage = MarketStage.new(LAYOUT, BG)
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(320, 240)
	_stage.resized.connect(_place)
	add_child(_stage)
	_funds = CoinLabel.make(flow.meta.funds, 18)     # 钱牌是浅色木牌：墨字
	_funds.centered = true
	_funds.mouse_filter = Control.MOUSE_FILTER_STOP
	_funds.tooltip_text = UiText.t("hud.wallet")
	_stage.add_child(_funds)
	_keys = UiTheme.vbox(int(KEY_GAP))
	_stage.add_child(_keys)
	for g in SmithRecipeDef.GROUPS:
		var key := CatKey.make(UiText.t("smithy.group_" + g), show_group.bind(g))
		_keys.add_child(key)
		_group_keys[g] = key
	var fk := CatKey.make(UiText.t("smithy.group_" + FLETCH), show_group.bind(FLETCH))     # 453
	_keys.add_child(fk)
	_group_keys[FLETCH] = fk
	var rk := CatKey.make(UiText.t("smithy.group_" + REFRESH), show_group.bind(REFRESH))     # P05-4
	_keys.add_child(rk)
	_group_keys[REFRESH] = rk
	var lk := CatKey.make(UiText.t("smithy.group_" + FILL), show_group.bind(FILL))     # P05-5
	_keys.add_child(lk)
	_group_keys[FILL] = lk
	var tk := CatKey.make(UiText.t("smithy.group_" + TRANSFER), show_group.bind(TRANSFER))     # P05-6
	_keys.add_child(tk)
	_group_keys[TRANSFER] = tk
	_shelf = RecipeCell.shelf()     # 格子区：素框 + 浅内垫（227 规矩）
	_stage.add_child(_shelf)
	_pane = ScrollContainer.new()
	_pane.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shelf.add_child(_pane)
	_grid = GridContainer.new()
	_grid.columns = COLS
	RecipeCell.space(_grid)
	_pane.add_child(_grid)
	_empty = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 12, 6, 12, 6)
	UiTheme.set_tone(_empty, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	_empty_label = Label.new()
	_empty_label.text = UiText.t("smithy.group_empty")
	_empty.add_child(_empty_label)
	_stage.add_child(_empty)     # 这一类还没有配方：一块签压在空格子区正中
	_scroll = RecipeScroll.make(font, func(): request_forge(_open))
	_scroll.on_dust_toggle = toggle_dust
	_scroll.mode_picked.connect(pick_mode)
	_scroll.smelt_toggled.connect(set_smelt)
	_scroll.compare_toggled.connect(func(on: bool) -> void: start_compare(on))
	_scroll.prep_toggled.connect(set_prep)
	_scroll.swap_toggled.connect(set_swap)
	_scroll.share_toggled.connect(func(on: bool) -> void: flow.set_share_order(on))
	_dust_have = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 10, 2, 10, 2)     # 354
	_dust_have.name = "DustHave"
	UiTheme.set_tone(_dust_have, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	var dh := UiTheme.hbox(6)
	dh.add_child(AlchemyPanelScript.dust_icon(26.0))
	_dust_have_label = UiTheme.make_label("", 18, UiTheme.INK)
	dh.add_child(_dust_have_label)
	_dust_have.add_child(dh)
	_dust_have.tooltip_text = UiText.t("alchemy.dust")
	_stage.add_child(_dust_have)
	_stage.add_child(_scroll)     # 后加 = 压在格子区上（砧顶小尖盖住格子区下沿）
	_fletch_bar = UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 14, 6, 14, 6)     # 453
	_fletch_bar.name = "FletchBar"
	UiTheme.set_tone(_fletch_bar, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	var fb := UiTheme.hbox(12)
	_fletch_cost = CoinLabel.make(0, 20)
	_fletch_cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fb.add_child(_fletch_cost)
	_fletch_all = UiTheme.make_stone_button(UiText.t("fletch.all"), func(): refill_all(), true)
	fb.add_child(_fletch_all)
	_fletch_bar.add_child(fb)
	_stage.add_child(_fletch_bar)
	again = AgainCard.new()
	again.setup(flow, SameAgain.FORGE)
	again.acted.connect(func() -> void: changed.emit())
	_stage.add_child(again)
	_refresh = RefreshBox.make(flow, font)     # P05-4
	_refresh.said.connect(func(text: String): NoticeLayer.post(self, text))
	_stage.add_child(_refresh)
	_fill = FillBox.make(flow, font)     # P05-5
	_fill.said.connect(func(text: String): NoticeLayer.post(self, text))
	_stage.add_child(_fill)
	_transfer = TransferBox.make(flow, font)     # P05-6
	_transfer.said.connect(func(text: String): NoticeLayer.post(self, text))
	_stage.add_child(_transfer)
	npc = NpcBadge.make(NpcDef.BLACKSMITH, flow.meta, flow.items)     # 282
	npc.on_given = _say_given
	npc.flow = flow     # NPC-01
	npc.on_done = func(_got: ItemInstance): changed.emit()
	_stage.add_child(npc)
	_group = REFRESH if not flow.meta.process_pending.is_empty() else SmithRecipeDef.GROUPS[0]     # P05-4：有待选直接回到刷新页签
	flow.meta.changed.connect(rebuild)
	flow.meta.warehouse.changed.connect(rebuild)
	rebuild()


## 282：铁匠给了东西（破晓的信物）
func _say_given(id: StringName) -> void:
	NoticeLayer.post(self, UiText.t("npc.given") % Names.of(flow.items.get_def(id)))


## 翻到这一类（左列的键）；打造界面收起
func show_group(g: String) -> void:
	if not group_open(g):     # P05-7 回退：关着的加工页签不开
		return
	if _group != g:
		_open = &""
	_group = g
	rebuild()


func selected_group() -> String:
	return _group


## P05-7 回退：加工三项按 affix_rules.process_open 收起入口；刷新页在还有待选时照开（好把待选结清）。其余页签不受影响
func group_open(g: String) -> bool:
	if g == REFRESH:
		return ItemAffixes.process_open(AffixRefresh.KIND) or not flow.meta.process_pending.is_empty()
	if g == FILL:
		return ItemAffixes.process_open(AffixFill.KIND)
	if g == TRANSFER:
		return ItemAffixes.process_open(AffixTransfer.KIND)
	return true


## USE-01：从别处翻到这一张：开着就留着，不当成「再点收起」，也不当成挑来对照的第二张
func jump_to(id: StringName) -> void:
	_compare_from = &""
	if _open != id:
		open_recipe(id)


## 点一格：弹出这张的打造界面；同一格再点收起
func open_recipe(id: StringName) -> void:
	var r := SmithRecipeDef.find(flow.smith_recipes, id)
	if _compare_from != &"" and id != _compare_from and SmithCompare.fits(flow.meta, r, flow.items):
		var from := _compare_from
		_compare_from = &""
		rebuild()
		compare_requested.emit(from, id)
		return
	_compare_from = &""
	_smelt = false
	_swaps.clear()
	flow.top_up_prep()     # TECH-LAB-01：新买的料补留
	if r != null and r.group != _group:
		_group = r.group
	_open = &"" if _open == id else id
	_dust.clear()
	_mode = ""
	rebuild()


func opened() -> StringName:
	return _open


func rebuild() -> void:
	if _grid == null:
		return
	_stage.sign_text = UiText.t("smithy.title")     # 262：铁匠铺默认就有，不再有「未开」招牌
	if not group_open(_group):     # P05-7 回退：正看的加工页签关了（如待选刚结清、刷新已关），回第一类
		_group = SmithRecipeDef.GROUPS[0]
		_open = &""
	_stage.tooltip_text = UiText.t("smithy.intro")
	_funds.amount = flow.meta.funds
	_cell_k = _stage.scale_factor()
	# MOD-07：锻造关、补箭开 = 只看补箭；补箭关 = 不出补箭键
	var forge_on := flow.camp_on(Mod05CampKeys.SMITHY)
	var fletch_on := flow.camp_on(Mod05CampKeys.FLETCHING)
	if not forge_on and fletch_on:
		_group = FLETCH
	elif not fletch_on and _group == FLETCH:
		_group = ""
	var any := {}
	var ready_ := {}
	var mine: Array[SmithRecipeDef] = []
	var whys := {}
	for r in flow.sorted_smith_recipes():
		var rd := r as SmithRecipeDef
		if rd == null or not Smithy.revealed(flow.meta, rd):     # GEAR-01：材料还没带回过的配方不出现
			continue
		var why := Smithy.can_forge(flow.meta, rd, flow.items)
		var lit_ := why == "" or StandardCraft.listed(rd, flow.items) and StandardCraft.MODES.any(
			func(m: String) -> bool: return String(StandardCraft.plan(flow.meta, rd, m, flow.items)["why"]) == "")     # P05-3：标准制作哪种做法能做也算亮
		any[rd.group] = true
		if lit_:
			ready_[rd.group] = true
			why = ""
		if rd.group == _group:
			mine.append(rd)
			whys[rd.id] = why
	var fletching := _group == FLETCH
	var refreshing := _group == REFRESH
	var filling := _group == FILL
	var transferring := _group == TRANSFER
	var arrows := Fletching.bundles(flow.meta)
	var affixed := refresh_items()
	var fillable := fill_items()
	var keepable := transfer_items()
	UiTheme.clear_children(_grid)
	_cells.clear()
	_arrow_uids.clear()
	var shown := keepable.size() if transferring else fillable.size() if filling else (affixed.size() if refreshing else (arrows.size() if fletching else mine.size()))
	var slots := maxi(COLS * ROWS, ceili(shown / float(COLS)) * COLS)
	@warning_ignore("integer_division")
	var rows := slots / COLS
	_cell_px = _cell_size(shown)
	var open_recipe_def: SmithRecipeDef = null
	for i in slots:
		var cell_: RecipeCell = null
		if i < shown and transferring:
			cell_ = _transfer_cell(keepable[i], i)
		elif i < shown and filling:
			cell_ = _fill_cell(fillable[i], i)
		elif i < shown and refreshing:
			cell_ = _refresh_cell(affixed[i], i)
		elif i < shown and fletching:
			cell_ = _arrow_cell(arrows[i], i)
		elif i < shown:
			var rd := mine[i]
			var why: String = whys[rd.id]
			var def := flow.items.get_def(rd.output)
			var name_ := rd.shown_name(def)
			cell_ = RecipeCell.make(rd.id, def, name_, _cell_px, _cell_k)
			cell_.lit = why == ""
			var why_t := CoinShort.strip(why)     # 「金币不够」不写字（打开配方卷，工钱那枚金币是红的）
			cell_.tooltip_text = name_ + ("\n" + why_t if why_t != "" else "")
			cell_.selected = rd.id == _open
			cell_.clicked.connect(func(c: RecipeCell): open_recipe(c.recipe_id))
			_cells[rd.id] = cell_
			if rd.id == _open:
				open_recipe_def = rd
		else:
			cell_ = RecipeCell.blank(_cell_px)
		cell_.line_right = i % COLS != COLS - 1
		@warning_ignore("integer_division")
		cell_.line_bottom = i / COLS != rows - 1
		_grid.add_child(cell_)
	# 木牌：正在看的按下；一张配方都没有的类灰着点不了，有配方但一张都打不了的压灰（还能点开看要什么料）
	for g in _group_keys:
		var key := _group_keys[g] as Button
		key.set_pressed_no_signal(g == _group)
		key.disabled = not any.has(g) and g != _group and g != FLETCH and g != REFRESH and g != FILL and g != TRANSFER     # 453：补箭键一直能点（没箭可补就压灰）；P05-4 刷新同
		if key is CatKey:
			(key as CatKey).dim = keepable.is_empty() if g == TRANSFER else fillable.is_empty() if g == FILL else affixed.is_empty() if g == REFRESH else (arrows.is_empty() if g == FLETCH else not ready_.has(g))
		key.visible = fletch_on if g == FLETCH else forge_on and group_open(g)     # MOD-07 的开关和 P05-7 回退（关着的加工入口收起）都要过
		key.queue_redraw()
	_empty.visible = shown == 0
	_empty_label.text = UiText.t("transfer.list_empty" if transferring else "fill.list_empty" if filling else "refresh.list_empty" if refreshing else ("fletch.empty" if fletching else "smithy.group_empty"))
	_fletch_bar.visible = fletching and not arrows.is_empty()
	if _fletch_bar.visible:
		var total := Fletching.total_cost(flow.meta, flow.market())
		_fletch_cost.amount = total
		_fletch_all.disabled = flow.meta.funds < Fletching.price_of(flow.meta, flow.market(), arrows[0])
		_fletch_bar.reset_size()
		_place_fletch_bar()
	if open_recipe_def == null:
		_open = &""
		_dust.clear()
	_dust_have.visible = flow.alchemy_open()
	_dust_have_label.text = str(flow.meta.dust)
	_scroll.visible = open_recipe_def != null and not refreshing and not filling and not transferring
	again.refresh()
	again.visible = again.visible and not _scroll.visible and not refreshing and not filling and not transferring and not fletching
	_place_again.call_deferred()
	_refresh.visible = refreshing
	if refreshing:
		_refresh.rebuild()
	_fill.visible = filling
	if filling:
		_fill.rebuild()
	_transfer.visible = transferring
	if transferring:
		_transfer.rebuild()
	if open_recipe_def != null:
		_scroll.show_share(LogisticsDeals.cut(flow.meta, open_recipe_def, flow.items), LogisticsDeals.share_on(flow.meta))     # FACTION-03
	if open_recipe_def != null:     # TECH-TREE-03
		_smelt_quote = flow.smelt_quote(open_recipe_def.id, _dust, _mode if StandardCraft.listed(open_recipe_def, flow.items) else "")
		_smelt = _smelt and int(_smelt_quote["n"]) > 0 and String(_smelt_quote["smelt_why"]) == ""
		_scroll.show_smelt(_smelt_quote, _smelt)
		_scroll.show_compare(SmithCompare.open(flow.meta) and SmithCompare.fits(flow.meta, open_recipe_def, flow.items), _compare_from == open_recipe_def.id)
	if open_recipe_def != null:
		_show_swaps(open_recipe_def)
	if open_recipe_def != null and _mode != "" and StandardCraft.listed(open_recipe_def, flow.items):
		_show_standard(open_recipe_def)
	elif open_recipe_def != null:
		_scroll.show_standard(StandardCraft.listed(open_recipe_def, flow.items))
		var mat_defs := {}     # 279：材料格画仓库里会被扣的那件（310：格序号 → ItemDef）
		var picks := Smithy.slot_picks(flow.meta, open_recipe_def)
		for i in picks.size():
			if not (picks[i] as Array).is_empty():
				mat_defs[i] = ((picks[i] as Array)[0] as ItemInstance).def
		var got := Smithy.have(flow.meta, open_recipe_def)
		for key in _swaps:
			got[key] = int(got.get(key, 0)) + 1     # TECH-LAB-01：抵上的那份
		var lines := dust_lines(open_recipe_def, got)
		if _smelt:
			got[SMELTED] = int(got.get(SMELTED, 0)) + int(_smelt_quote["n"])
			lines.erase(SMELTED)
		var cant := String(_smelt_quote["why"]) if _smelt else String(_swap_quote["why"]) if not _swaps.is_empty() else Smithy.can_forge(flow.meta, open_recipe_def, flow.items, _dust)
		_scroll.show_recipe(open_recipe_def, flow.items, got, cant, mat_defs,
			lines, Alchemy.dust_cost(open_recipe_def, flow.items, _dust))
	if open_recipe_def != null:
		_show_prep(open_recipe_def)
	_aim_pointer.call_deferred()


## 照底图的摆法放各块（整页大小变了也走这里）；缩放变了格子按新大小重搭
func _place() -> void:
	if _stage == null or _stage.size.x <= 0.0:
		return
	var lay := _stage.layout()
	var k := _stage.scale_factor()
	var fr := _stage.to_local_rect(lay.get("funds", {}))
	_funds.position = fr.position
	_funds.size = fr.size
	_funds.font_size = maxi(12, roundi(fr.size.y * FUNDS_FONT))
	_dust_have.reset_size()
	_dust_have.position = Vector2(fr.get_center().x - _dust_have.size.x * 0.5, fr.end.y + 4.0)     # 354：钱牌正下方
	if npc != null and lay.has("npc"):
		npc.fit(_stage.to_local_rect(lay["npc"]))
	var kr := _stage.to_local_rect(lay.get("keys", {}))
	_keys.position = kr.position
	_keys.size = Vector2(kr.size.x, 0)
	var key_k := k * minf(1.0, float(KEY_FIT) / SmithRecipeDef.GROUPS.size())
	CatKey.space(_keys, maxi(2, roundi(KEY_GAP * key_k)))
	for g in _group_keys:
		var key := _group_keys[g] as Button
		if key is CatKey:
			(key as CatKey).scale_k = key_k
	var gr := _stage.to_local_rect(lay.get("grid", {}))
	_shelf.position = gr.position
	_shelf.size = gr.size
	_empty.reset_size()
	_empty.position = (gr.get_center() - _empty.size * 0.5).floor()
	var sr := _stage.to_local_rect(lay.get("scroll", {}))
	_place_fletch_bar()
	_place_again()
	var rx := maxf(sr.position.x, kr.end.x + 8.0)     # P05-4：刷新纸不盖左列的木牌（刷新键在最下面）
	_refresh.position = Vector2(rx, sr.position.y)
	_refresh.size = Vector2(sr.end.x - rx, sr.size.y)
	_fill.position = _refresh.position     # P05-5：同一块砧位
	_fill.size = _refresh.size
	_transfer.position = _refresh.position     # P05-6：同一块砧位
	_transfer.size = _refresh.size
	_scroll.fit(k)
	_scroll.position = sr.position
	_scroll.size = sr.size
	if absf(k - _cell_k) > 0.01 or not _cell_size(_cells.size()).is_equal_approx(_cell_px):
		rebuild()
	else:
		_aim_pointer.call_deferred()


## AGAIN-01：【照上回】放在空着的砧上；点开一张配方就让开
func _place_again() -> void:
	if again == null or not again.visible or _stage.size.x <= 0.0:
		return
	var sr := _stage.to_local_rect(_stage.layout().get("scroll", {}))
	again.reset_size()
	again.position = (sr.get_center() - again.size * 0.5).floor()


## 453：补箭条放在砧的位置上沿居中
func _place_fletch_bar() -> void:
	if _fletch_bar == null or _stage == null or _stage.size.x <= 0.0:
		return
	var sr := _stage.to_local_rect(_stage.layout().get("scroll", {}))
	_fletch_bar.reset_size()
	_fletch_bar.position = Vector2(sr.get_center().x - _fletch_bar.size.x * 0.5, sr.position.y + 8.0).floor()


## P05-4：仓库里带词条的装备（按 uid），刷新页签的格子区列这些
func refresh_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for raw in flow.meta.warehouse.items():
		var it := raw as ItemInstance
		if it != null and it.def != null and not (ItemAffixes.of(it).get("rolls", []) as Array).is_empty():
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## P05-4：一件带词条的装备一格：能刷新的亮着，不能的压灰（悬浮窗写原因）；点它在砧位上看词条
func _refresh_cell(inst: ItemInstance, i: int) -> RecipeCell:
	var key := StringName("refresh_%d" % i)
	var name_ := Names.of_item(inst)
	var c := RecipeCell.make(key, inst.def, name_, _cell_px, _cell_k)
	var why := AffixRefresh.item_why(flow.meta, inst, flow.items)
	c.lit = why == ""
	c.tooltip_text = name_ + ("\n" + why if why != "" else "")
	c.selected = _refresh.uid == inst.uid
	var u := inst.uid
	c.clicked.connect(func(_c: RecipeCell):
		_refresh.pick_item(u)
		rebuild())
	_cells[key] = c
	return c


func refresh_box() -> RefreshBox:
	return _refresh


## P05-5：仓库里能做普通加工的装备（零条的也列；按 uid），补一条页签的格子区列这些
func fill_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for raw in flow.meta.warehouse.items():
		var it := raw as ItemInstance
		if AffixFill.listed(it):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## P05-5：一件一格：现在能补的亮着，不能的（满了、没候选、锁着…）压灰，悬浮窗写原因；点它在砧位上看
func _fill_cell(inst: ItemInstance, i: int) -> RecipeCell:
	var key := StringName("fill_%d" % i)
	var name_ := Names.of_item(inst)
	var c := RecipeCell.make(key, inst.def, name_, _cell_px, _cell_k)
	var p := AffixFill.plan(flow.meta, inst.uid, flow.items)
	var why := String(p["why"])
	var shortage := why == UiText.t("refresh.no_funds") or why == UiText.t("refresh.no_dust")     # 钱尘不够照样亮（点开看要多少）
	c.lit = why == "" or shortage
	c.tooltip_text = name_ + "\n" + UiText.t("fill.slots") % [(ItemAffixes.of(inst).get("rolls", []) as Array).size(), ItemAffixes.process_cap(inst.def)] + ("\n" + why if why != "" else "")
	c.selected = _fill.uid == inst.uid
	var u := inst.uid
	c.clicked.connect(func(_c: RecipeCell):
		_fill.pick_item(u)
		rebuild())
	_cells[key] = c
	return c


func fill_box() -> FillBox:
	return _fill


## P05-6：仓库里带词条、能做普通加工的装备（按 uid），词条转移页签的格子区列这些（选要保留的那件）
func transfer_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it in fill_items():
		if not (ItemAffixes.of(it).get("rolls", []) as Array).is_empty():
			out.append(it)
	return out


## P05-6：一件一格：能当保留件的亮着，不能的压灰、悬浮窗写原因；点它在砧位上选位
func _transfer_cell(inst: ItemInstance, i: int) -> RecipeCell:
	var key := StringName("transfer_%d" % i)
	var name_ := Names.of_item(inst)
	var c := RecipeCell.make(key, inst.def, name_, _cell_px, _cell_k)
	var why := AffixTransfer.item_why(flow.meta, inst)
	c.lit = why == ""
	c.tooltip_text = name_ + ("\n" + why if why != "" else "")
	c.selected = _transfer.uid == inst.uid
	var u := inst.uid
	c.clicked.connect(func(_c: RecipeCell):
		_transfer.pick_item(u)
		rebuild())
	_cells[key] = c
	return c


func transfer_box() -> TransferBox:
	return _transfer


## 453：一捆没满的箭一格：画箭的图，名字带前缀（半捆木箭），悬浮窗写剩几支、补满要几枚
func _arrow_cell(inst: ItemInstance, i: int) -> RecipeCell:
	var key := StringName("arrow_%d" % i)
	var name_ := Names.of_item(inst)
	var cost := Fletching.price_of(flow.meta, flow.market(), inst)
	var c := RecipeCell.make(key, inst.def, name_, _cell_px, _cell_k)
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


## 一格多大：格子区框里面按 5 × 2 平分（多于 10 张时让出竖滚动条的宽）
func _cell_size(shown: int) -> Vector2:
	var edge := RecipeCell.shelf_edge(_shelf)
	var inner := _shelf.size - Vector2.ONE * edge * 2.0
	if shown > COLS * ROWS:
		inner.x -= _pane.get_v_scroll_bar().get_combined_minimum_size().x
	return Vector2(maxf(48.0, floorf(inner.x / COLS)), maxf(48.0, floorf(inner.y / ROWS)))


## 砧顶小尖横向对准选中的那格
func _aim_pointer() -> void:
	var c := _cells.get(_open, null) as RecipeCell
	if c == null or not _scroll.visible or not c.is_inside_tree():
		_scroll.pointer_x = -1.0
		return
	_scroll.pointer_x = c.get_global_rect().get_center().x - _scroll.get_global_rect().position.x


## P05-3：清单里的配方按选的做法报价（[method StandardCraft.plan]，预览和提交共用）：材料格画会扣的真料件数和尘补件数，尘、说明、打造键跟着报价
func _show_standard(r: SmithRecipeDef) -> void:
	_dust.clear()
	var p: Dictionary = _smelt_quote["plan"] if _smelt else _swap_quote["plan"] if not _swaps.is_empty() else StandardCraft.plan(flow.meta, r, _mode, flow.items)
	var used := {}
	var mat_defs := {}
	var picks: Dictionary = p["picks"]
	for key in picks:
		var uids: Array = picks[key]
		used[key] = uids.size()
		if key.begins_with("slot:") and not uids.is_empty():
			var inst := flow.meta.warehouse.get_item(int(uids[0]))
			if inst != null:
				mat_defs[int(key.substr(5))] = inst.def
	var lines := {}
	var dust: Dictionary = p["dust"]
	for key in dust:
		lines[key] = {"cost": Alchemy.line_cost(r, key, flow.items), "n": int(dust[key])}
	var why := String(p["why"])
	_quote = StandardCraft.quote_key(p)
	if why != "" and _mode != StandardCraft.MODE_DUST:
		used = Smithy.have(flow.meta, r)     # 做不了：素材格照实写仓库里有几件（看得出缺哪样）
	_scroll.show_recipe(r, flow.items, used, why, mat_defs, lines, int(p["dust_cost"]))
	var note := String(p["notice"])
	var held := StandardCraft.held_text(p.get("held", {}))
	if held != "":
		note = held if note == "" else "%s · %s" % [note, held]
	_scroll.show_standard(true, _mode, why if why != "" else note)


## 测试看：卷轴上这份报价的指纹
func shown_quote() -> String:
	return _quote


## P05-3：选做法（标准制作那一行的键；空 = 补缺）
func pick_mode(mode: String) -> void:
	var r := SmithRecipeDef.find(flow.smith_recipes, _open) if _open != &"" else null
	_mode = mode if StandardCraft.MODES.has(mode) and r != null and StandardCraft.listed(r, flow.items) else ""     # 清单外的没有做法，留补缺
	_dust.clear()
	_swaps.clear()
	rebuild()
	if _mode != "" and flow.note_quote(r, _mode):     # NOTE-02：两种报价都看过了
		NoticeLayer.post(self, UiText.t("commission.compared"))


func craft_mode() -> String:
	return _mode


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


## 354：点一样素材：没补就把缺的全用尘补，补了就取消
func toggle_dust(key: String) -> void:
	if _open == &"":
		return
	var r := SmithRecipeDef.find(flow.smith_recipes, _open)
	if _mode != "":
		return     # P05-3：标准制作的尘由做法决定，不逐样点
	if _dust.has(key):
		_dust.erase(key)
	elif r != null:
		var need := int(r.slots()[int(key.substr(5))]["count"]) if key.begins_with("slot:") else int(r.inputs.get(key, r.inputs.get(StringName(key), 0)))
		_dust[key] = need - int(Smithy.have(flow.meta, r).get(key, 0))
	rebuild()


## 选料窗不用再挑的那几件：用尘补的，加上现炼的（TECH-TREE-03）
func dust_choice() -> Dictionary:
	if not _smelt and _swaps.is_empty():
		return _dust
	var out := _dust.duplicate()
	if _smelt:
		out[SMELTED] = int(out.get(SMELTED, 0)) + int(_smelt_quote["n"])
	for key in _swaps:
		out[key] = int(out.get(key, 0)) + 1     # TECH-LAB-01
	return out


## TECH-TREE-03：现炼的那一样
const SMELTED := "mithril_ingot"


func set_smelt(on: bool) -> void:
	_smelt = on
	_swaps.clear()
	_dust.erase(SMELTED)     # 现炼和用尘补二选一
	rebuild()


## TECH-LAB-01【备料】：给这一张留料 / 放开
func set_prep(on: bool) -> void:
	var why := flow.set_prep(_open, on)
	if why != "":
		NoticeLayer.post(self, why)
	rebuild()


## TECH-LAB-01【抵】：这一样抵不抵；超过一次能抵的样数就换掉先开的那样
func set_swap(key: String, on: bool) -> void:
	_swaps.erase(key)
	if on:
		_smelt = false
		_dust.erase(key)     # 同一份不用再拿尘补
		while _swaps.size() >= maxi(1, CraftSwap.limit(flow.meta)):
			_swaps.pop_front()
		_swaps.append(key)
	rebuild()


func swapped_lines() -> Array[String]:
	return _swaps


func _show_swaps(r: SmithRecipeDef) -> void:
	var std := _mode if StandardCraft.listed(r, flow.items) else ""
	var rows := CraftSwap.options(flow.meta, r, std)
	for row in rows:
		row["name"] = Names.of(flow.items.get_def(StringName(row["key"])))
		row["tip"] = UiText.t("swap.tip") % [CraftSwap.COST, Names.of(flow.items.get_def(row["alt"])), row["name"]]
	_swaps = _swaps.filter(func(k: String) -> bool: return rows.any(func(x: Dictionary) -> bool: return x["key"] == k and x["why"] == ""))
	_scroll.show_swaps(rows, _swaps)
	_swap_quote = flow.swap_quote(r.id, _swaps, _dust, std) if not _swaps.is_empty() else {}


func _show_prep(r: SmithRecipeDef) -> void:
	var meta := flow.meta
	var open := PrepList.open_in(meta) and Smithy.knows(meta, r) and r.level <= Smithy.level(meta)
	var on := PrepList.is_on(meta, r)
	var note := ""
	var tip := UiText.t("prep.tip")
	if on:
		var short := PrepList.short_text(PrepList.rows(meta, r, flow.items))
		note = UiText.t("prep.short") % short if short != "" else UiText.t("prep.full")
		tip = note
	elif meta.prep != &"":
		var other := SmithRecipeDef.find(flow.smith_recipes, meta.prep)
		if other != null:
			tip += "\n" + UiText.t("prep.other") % Names.of(flow.items.get_def(other.output))
	_scroll.show_prep(open, on, tip, note)


func start_compare(on: bool) -> void:
	_compare_from = _open if on else &""
	if on:
		NoticeLayer.post(self, UiText.t("compare.tip"))
	rebuild()


## 作者 2026-11-27：打造键 —— 还有要挑的真材料就弹选料窗（[signal pick_requested]），全用尘补齐的直接打
func request_forge(id: StringName) -> void:
	var r := SmithRecipeDef.find(flow.smith_recipes, id)
	if r == null:
		return
	if id == _open and _mode != "" and StandardCraft.listed(r, flow.items):
		forge(id)     # P05-3：标准制作按价值最低自动配料，不弹选料窗
		return
	var dust := dust_choice() if id == _open else {}
	if Smithy.line_keys(r).any(func(k: String) -> bool: return Smithy.line_need(r, k, dust) > 0):
		pick_requested.emit(id)
	else:
		forge(id)


## 打这一张；返回空串 = 打了，否则是原因（说一句）。[param picks]：选料窗挑的（键 → uid；空 = 默认挑法）
func forge(id: StringName, picks: Dictionary = {}) -> String:
	var r := SmithRecipeDef.find(flow.smith_recipes, id)
	var def := flow.items.get_def(r.output) if r != null else null
	var std := r != null and id == _open and _mode != "" and StandardCraft.listed(r, flow.items)
	var dust := _dust if id == _open else {}
	var why := flow.forge_smelting(id, dust, picks, _mode if std else "", _quote) if _smelt and id == _open else flow.forge_swapping(id, _swaps, dust, picks, _mode if std else "", _quote) if not _swaps.is_empty() and id == _open else flow.standard_craft(id, _mode, _quote) if std else flow.forge(id, dust, picks)
	if why == "":
		_dust.clear()
		_smelt = false
		_swaps.clear()
	if std and why != "":
		rebuild()     # U2 / U3：报价过期、存盘失败撤回后，卷轴照仓库现状重新报价
	var name_ := (Names.of(def) if def != null else String(id)) + (r.count_text() if r != null else "")     # MAP04-D：炼一次出两块
	NoticeLayer.post(self, UiText.t("smithy.forged_bag" if BagRack.holds(def) else "smithy.forged") % name_ if why == "" else UiText.t("smithy.cant") % [name_, why])
	if why == "":
		var cell_ := _cells.get(id, null) as RecipeCell
		if cell_ != null:
			cell_.flash()
	changed.emit()
	return why


## 测试看：配方 id → 那一格、打造界面、大类键、整页
func cell(id: StringName) -> RecipeCell:
	return _cells.get(id, null)


func recipe_scroll() -> RecipeScroll:
	return _scroll


func group_key(g: String) -> Button:
	return _group_keys.get(g, null)


func stage() -> MarketStage:
	return _stage


func funds_label() -> CoinLabel:
	return _funds


## 测试看：这张的「打造」键（打造界面弹到这张）
func forge_button(id: StringName) -> Button:
	if _open != id:
		open_recipe(id)
	return _scroll.forge_key if _open == id else null
