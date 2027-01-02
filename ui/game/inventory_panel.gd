## 背包整理面板（M6）：一局里的作战棋盘，同一套拖拽（M1 的 [DragLayer]）。
## 128：不再画地上框 —— 棋盘外的整块屏幕就是「地上」（导演持有的那一层 [GroundLayer]），拖出棋盘放哪就落在哪。
##
## 拖一下就重新编译一次读数（216：棋盘下的数值栏 [StatsStrip] —— 耐力 / DPS / 负重）—— 编译是纯函数（4.2），这条读数永远和真打出来的一致。
## 188（作者 2026-10-17）：操作提示、地上说明、参战 / 可用格读数、信仰行都删了；信仰的悬浮窗在顶端栏的徽记上。
## 面板自己的回话（顶出来了、放不下、合成了）交给宿主（[member hint_sink]）；没接就走告示层（226 批一）
## 地图屏把它叠在地图上；出发前、走到哪都能开。战斗中不会开：战斗在开打那一瞬就算完了，回放是叠层，挡着它。
##
## 是个 MarginContainer：容器按内容定大小，拖拽层作为它的第二个子节点自然铺满同一块矩形 —— 一个普通 Control
## 不会从子节点算最小尺寸，放进竖排布局里会被压成零高。
extends MarginContainer

var _run: RunState = null
var _font: Font
var _drag: DragLayer
## 188：最近一句回话（测试看；面板上不再写字）
var last_hint := ""
var board_view: InventoryView
## 棋盘一格多大（[method setup] 之前设；背包浮窗 72，别处默认 60）
var cell_px: float = InventoryView.CELL
## 128：导演那一层地（没有 = null：测试里单开面板）
var ground: GroundLayer = null
var tip: HoverTip
## 306：合成确认窗（第一次拖到能合的那件上时才造）
var fuse_note: FuseNote = null
## 216：棋盘下的数值栏（容器屏把它摘出去摆到「全部拾取」那一行，[method detach_strip]）
var strip: StatsStrip
## P07-L1-20：马库斯协防那一行（这一局有协防才建，[P07MarcusGuardRunNote]）
var guard_note: P07MarcusGuardRunNote = null
var _strip_box: MarginContainer
## 255 补充一：棋盘坐的九格宽位子（[method hold_nine] 之后才有）
var nine: BoardNine = null
## 数值栏上沿离棋盘格子下沿（让开棋盘外框，精修稿 22）
const STRIP_GAP := 22.0
## 084：棋盘上双击的东西优先去这里（容器屏设成战利品 / 收获箱）；null = 放到地上
var quick_target: ItemContainer = null
## P06-1：右键生效的信使背囊 →「远程托付」。持有屏接上（地图上的背包接 [method GameFlow.open_remote_entrust]）；没接 = 没有这一项
var remote_entrust: Callable = Callable()
## P06-1：现在开不了的原因（空 = 能开），按钮灰掉并写原因
var remote_entrust_why: Callable = Callable()
## 双击之后的提示回调（容器屏想自己写）：`func(text: String)`
var hint_sink: Callable = Callable()
## 审查 A1 / 310：这件许不许拿去合成 `func(inst: ItemInstance) -> bool`（商店给还没成交的货返回 false：合掉就结不了账）。
## 不许的那件拿起时不标、压上去照常顶替。不给 = 都许
var fuse_filter: Callable = Callable()
## 230：悬浮窗按钮里「双击做的那件事」叫什么（有 [member quick_target] 的屏给：`func(inst) -> ItemActions.Action`，出售区写「出售 N 币」……）；
## 不给 = 「放进去」；没有 quick_target = 「放到地上」
var quick_action: Callable = Callable()
## 300 §2.4：按件挑落点（`func(inst) -> ItemContainer`，铁炉屏进铸炉的空槽）；给了就盖过 [member quick_target]，挑不出 = 不收，说 [member quick_refused]
var quick_pick: Callable = Callable()
var quick_refused := ""
## 230：这一屏另加的按钮（`func(inst) -> Array`，排在锁定后面）
var extra_actions: Callable = Callable()
## 249（作者 2026-10-24）：这一屏棋盘上的东西出不去（战前屏：开战前不丢东西）—— 非空就是那句原因：拖出棋盘弹回、右键「放到地上」灰着、
## 双击不搬、顶替不往地上挤。地上的照样能拾进棋盘，地上拿起放回地上不拦；「不参战」照旧。[method setup] 前后设都行
var ground_exit_notice: String = "":
	set(v):
		ground_exit_notice = v
		_guard_ground_exit()
var _exit_guarded := false
## P07-1U：地图背包里拖盾时的大地守护预览（[method enable_earth_drag] 开；这一次拖动的现场，没在拖 / 不适用为 null）
var earth_drag: P07EarthDrag = null
var _earth_on := false
## P07-L1-21：拖军功牌时的换位预览（[method enable_honor_preview] 开；这一次拖动的现场，没在拖 / 不适用为 null）
var honor_drag: P07MarcusHonorRun = null
var _honor_on := false
## P07-L1-21 A2：同屏那几行与棋盘上的符号（[method enable_honor_preview] 建）
var honor_note: P07MarcusHonorRunNote = null
var honor_marks: P07MarcusHonorRunMarks = null


## [param drag] 给了就把两个视图登记到那一层（战利品屏要一层盖住三个容器）；不给就自己造一层盖在面板上
func setup(run: RunState, font: Font, drag: DragLayer = null) -> void:
	_run = run
	_font = font
	_drag = drag
	_build()
	_run.board.changed.connect(_refresh_readout)
	var lv := LevelModule.of(_run)
	if lv != null:
		lv.level_changed.connect(_refresh_earth)     # 支柱要拿了牌才标：拿牌那一下遮罩跟着出
	if _fuse_hint_due():
		_run.board.changed.connect(_queue_fuse_hint)
		if _run.storage != null:
			_run.storage.changed.connect(_queue_fuse_hint)
		visibility_changed.connect(_queue_fuse_hint)
		tree_entered.connect(_queue_fuse_hint)
	_refresh_readout()


## 这块面板用的拖拽层
func drag_layer() -> DragLayer:
	return _drag


func _fusable(inst: ItemInstance) -> bool:
	return inst != null and (not fuse_filter.is_valid() or bool(fuse_filter.call(inst)))


## 314：拖拽层问「手上这件和那件能合吗」—— 那件得在棋盘或地上、两件都许拿去合成、有配方
## 切片 v6.14 C：第一次能合成的那一说（存档里各记一次：说过、合成过）
const FLAG_FUSE_HINT := &"fuse_hint_shown"
const FLAG_FUSE_DONE := &"fuse_hint_done"
var _fuse_hint_queued := false


## 这一局该不该等第一次合成机会：章节开着、存档没说过、没合成过、也没认过任何配方
func _fuse_hint_due() -> bool:
	var meta := _run.meta
	if _run.chapter == null or not _run.chapter.fuse_hint or meta == null or CraftingModule.of(_run) == null:
		return false
	return meta.flag(FLAG_FUSE_HINT) == 0 and meta.flag(FLAG_FUSE_DONE) == 0 and meta.lore.recipes.is_empty()


func _queue_fuse_hint() -> void:
	if not _fuse_hint_queued and _fuse_hint_due():
		_fuse_hint_queued = true
		_try_fuse_hint.call_deferred()     # 等这一帧的摆放、揭示走完


## 棋盘和地上眼下能合的一对（两件都看得见、许拿去合、没锁、不是随身之物）：先找两件都在棋盘上的，再找一件在地上的；同档按 uid 小的。没有 = 空
func fuse_hint_pair() -> Array:
	var pool: Array = []
	for c in [_run.board, _run.storage if ground_exit_notice == "" else null]:     # 战前屏看不见地上
		if c == null:
			continue
		for raw in c.items():
			var it := raw as ItemInstance
			if it != null and not it.is_pinned() and _fusable(it):
				pool.append(it)
	var best: Array = []
	var best_key := -1
	for i in pool.size():
		for j in range(i + 1, pool.size()):
			var a := pool[i] as ItemInstance
			var b := pool[j] as ItemInstance
			if not _fuse_partner(a, b) and not _fuse_partner(b, a):
				continue
			var off := int(not _run.board.has_item(a.uid)) + int(not _run.board.has_item(b.uid))
			var key := off * 1000000000000 + mini(a.uid, b.uid) * 1000000 + maxi(a.uid, b.uid)
			if best.is_empty() or key < best_key:
				best = [a, b]
				best_key = key
	return best


## 第一次机会：标出两件（小锤），说一句。手上拿着东西、确认窗开着、面板没在屏上 = 等下一次变动再看。说了返回 true
func _try_fuse_hint() -> bool:
	_fuse_hint_queued = false
	if not is_inside_tree() or not is_visible_in_tree() or not _fuse_hint_due():
		return false
	if (_drag != null and _drag.is_dragging()) or (fuse_note != null and fuse_note.is_open()):
		return false
	var pair := fuse_hint_pair()
	if pair.is_empty():
		return false
	_run.meta.set_flag(FLAG_FUSE_HINT, 1)
	var marks := {}
	var ground_marks := {}
	for it in pair:
		if _run.board.has_item((it as ItemInstance).uid):
			marks[(it as ItemInstance).uid] = true
		else:
			ground_marks[(it as ItemInstance).uid] = true
	board_view.fuse_marks = marks
	if ground != null:
		ground.fuse_marks = ground_marks
	_hint_text(UiText.t("fuse.first_hint"))
	return true


const Bundle = preload("res://core/run/scavenger_bundle.gd")


## QA-Shop-Stack：同种能叠、但有一摞没成交（商店里他的货、你拿着没付的、你放上秤的）—— 不叠也不顶替，弹回去说一句
func _stack_veto(held: ItemInstance, other: ItemInstance) -> String:
	if ItemStack.can_merge(held, other) and not (_fusable(held) and _fusable(other)):
		return UiText.t("shop.no_stack")
	if Forge.is_token(held) and Forge.accepts(other) and not (_usable(held) and _usable(other)):
		return UiText.t("shop.no_use")     # QA-Shop-Enchant：没成交的铸牌、武器不能附魔
	return ""


## QA-Shop-Use：这件能不能拿来用（吃、附魔）：商店过滤许、店也说已成交
func _usable(inst: ItemInstance) -> bool:
	return _fusable(inst) and not ShopSession.blocks(_run, inst.uid)


func _fuse_partner(held: ItemInstance, other: ItemInstance) -> bool:
	if Bundle.can_join(_run, held, other):
		return true
	if ItemStack.can_merge(held, other):
		return _fusable(held) and _fusable(other)     # 大地结晶：同种的拖到一起叠成一摞（QA-Shop-Stack：没成交的也不许叠）
	var crafting := CraftingModule.of(_run)
	return crafting != null and crafting.home_of(other.uid) != null and _fusable(held) and _fusable(other) and crafting.partner_ok(held, other)


func _build() -> void:
	# 128：只剩棋盘与读数；地上是整块屏幕
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	# 160：腰带不在背包里了（屏幕右下角 [BeltSlots]）。188：棋盘上面那行玩法说明也删了
	board_view = InventoryView.make(_run.board, _font, true)
	board_view.cell_px = cell_px
	board_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(board_view)
	if _run.character_id == MarcusAward.CHARACTER:     # MARCUS-03：拿了旗手 / 论功行赏，拖东西时描出授勋位
		board_view.award_slot = func() -> Vector2i:
			return MarcusAward.slot_cell(_run) if MarcusAward.shows_slot(_run) else Vector2i(-1, -1)
		board_view.award_on = func() -> bool: return MarcusAward.shows_slot(_run)
	if _run.character_id == &"scavenger":
		_patch_bar = HFlowContainer.new()
		left.add_child(_patch_bar)
		visibility_changed.connect(_patch_reset)
		var lv := LevelModule.of(_run)
		if lv != null:
			lv.level_changed.connect(_patch_reset)
			lv.god_state_changed.connect(_patch_reset)
			lv.picked.connect(func(_id): _patch_reset())
	if _run.character_id == Exhibit.CHARACTER:
		exhibit_line = UiTheme.label(Label.new(), 12, UiPalette.DIM)
		exhibit_line.name = "ExhibitLine"
		exhibit_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		exhibit_line.custom_minimum_size.x = board_view.get_combined_minimum_size().x
		exhibit_box = VBoxContainer.new()
		exhibit_box.name = "ExhibitBox"
		left.add_child(exhibit_box)
		var under := Control.new()     # 棋盘的框比棋盘低出一截，读数让开它
		under.custom_minimum_size.y = STRIP_GAP - 16.0
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		exhibit_box.add_child(under)
		exhibit_box.add_child(exhibit_line)
		combo_list = UiTheme.label(Label.new(), 12, UiPalette.DIM)
		combo_list.name = "ComboList"
		combo_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		combo_list.custom_minimum_size.x = exhibit_line.custom_minimum_size.x
		combo_list.max_lines_visible = COMBO_LINES
		combo_list.mouse_filter = Control.MOUSE_FILTER_PASS
		exhibit_box.add_child(combo_list)
		case_bar = CaseSizeBar.new()
		exhibit_box.add_child(case_bar)
		case_bar.setup(_run, board_view, func() -> bool: return ground_exit_notice == "")
		var exhibit_lv := LevelModule.of(_run)
		if exhibit_lv != null:
			exhibit_lv.picked.connect(func(_id): _exhibit_refresh())
			exhibit_lv.god_state_changed.connect(_exhibit_refresh)
		_run.board.changed.connect(_exhibit_refresh)
		visibility_changed.connect(_exhibit_refresh)
		_exhibit_refresh()
	# 216：耐力 / DPS / 负重三张火漆签（原耐力行、负重行）；各自停上去看细节
	_strip_box = MarginContainer.new()
	_strip_box.add_theme_constant_override("margin_top", int(STRIP_GAP) - 8 if exhibit_line == null else 0)     # 竖排本身隔 8；有展柜读数时框已经让开了
	_strip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(_strip_box)
	strip = StatsStrip.new()
	strip.set_width(strip_width())
	_strip_box.add_child(strip)
	if P07MarcusGuardRun.active(_run):
		guard_note = P07MarcusGuardRunNote.new()     # P07-L1-20：挪动装备时跟着数值栏一起刷新
		left.add_child(guard_note)

	if _drag == null:
		_drag = DragLayer.new()
		_drag.label_font = _font
		add_child(_drag)     # 容器把它铺到和 row 一样大，盖在上面
	_drag.register_view(board_view)
	if _patch_bar != null:
		_patch_reset()
	_drag.stash = _run.storage
	_drag.drop_outside_to_stash = true     # 084 / 128：棋盘外的空间全都是地上
	_attach_ground()
	_drag.items_displaced.connect(_on_displaced)
	_drag.grab_refused.connect(func(uid: int): _hint_text(DragLayer.refused_notice(_run.board, uid)))     # 207 / 255
	# 314：合成只有一种 —— 拿起一件、拖到能合的那件上松手、确认（拿起时能合的那几件标小锤）
	_drag.fuse_refused.connect(_hint_text)     # 317 U01；QA-Shop-Stack / Enchant 的拦截也说在这
	_drag.fuse_veto = _stack_veto
	var crafting := CraftingModule.of(_run)     # 101：合成是一局的模块
	if crafting != null:
		crafting.done.connect(_on_crafted)
		_drag.fuse_partner = _fuse_partner
		_drag.fuse_drop = func(held: ItemInstance, home: ItemContainer, target: ItemInstance, target_home: ItemContainer, ghost: Rect2) -> void:
			if Bundle.join(_run, held, home, target, target_home):
				return
			if ItemStack.can_merge(held, target):
				if _fusable(held) and _fusable(target):     # QA-Shop-Stack：松手这一刻再核一遍归属
					ItemStack.merge(held, home, target, target_home)     # 叠上就完，不用确认
				else:
					_hint_text(UiText.t("shop.no_stack"))
				return
			ask_fuse_items(held, home, target, target_home, ghost)
	# 175 第三批：铸牌压到武器上放手 = 附魔（任何格子容器里都行；铸牌已经拿在手上）
	_drag.enchant_drop = func(token: ItemInstance, grid: GridInventory, weapon_uid: int) -> bool:
		if not _usable(token) or not _usable(grid.get_item(weapon_uid)):     # QA-Shop-Enchant：松手这一刻再核一遍
			_hint_text(UiText.t("shop.no_use"))
			return false
		return InventoryService.enchant(token, null, grid, weapon_uid)
	# 084：停在道具上的悬浮说明（名、稀有度、标签、效果、武器的冷却与 DPS、槽）
	tip = HoverTip.new()
	add_child(tip)
	tip.watch(board_view)
	tip.quiet_on(self, _quiet_check)
	tip.meta_hovered.connect(_on_tip_meta_hovered)
	strip.tip = tip
	if guard_note != null:
		guard_note.tip = tip
	board_view.item_double_clicked.connect(quick_move)
	var field := FieldBagModule.of(_run)
	var packs := PackBagModule.of(_run)
	if (field != null or packs != null or TradeKitModule.of(_run) != null or Night.chosen(_run)) and ground_exit_notice == "":     # BAG-FIELD-01：战前屏不办路上的事
		board_view.bag_marks = _bag_marks
		board_view.bag_mark_pressed.connect(tip.pin_actions)
	if _run != null and _run.character_id == GardenerForage.CHARACTER:     # GARDENER-04
		board_view.fungus_plans = func() -> Array[Dictionary]: return GardenerFungus.plans(_run)
	board_view.actions_for = board_actions     # 230：右键 = 钉住悬浮窗（信物奉为主信仰改成按钮）
	_guard_ground_exit()


## GARDENER-04：悬浮窗里停到 / 离开写着 `spore:<uid>` 的那一行 → 棋盘上亮出 / 灭掉给这个效果的那一件
func _on_tip_meta_hovered(meta: String) -> void:
	if board_view == null:
		return
	board_view.spore_hot = int(meta.trim_prefix("spore:")) if meta.begins_with("spore:") else -1


#region MAP06-B 根须
const RootNote := preload("res://ui/game/root_note.gd")
## 点根须弹的小牌（这一章没有根须是 null）
var root_note: RootNote = null


## 只有地图背包接：[param pull] = `func(at: Vector2i)`，(−1, −1) 是全部拔掉
func enable_roots(pull: Callable) -> void:
	if root_note == null and _run != null:
		root_note = RootNote.attach(_run, board_view)
		if root_note != null:
			root_note.chosen.connect(pull)
#endregion


#region MAP07-A 看歪过去的样子
## 三种船身的切换和滑过以后的那一层（这一章的地不会歪是 null）
var hull_view: HullView = null


## 地图背包和战前准备接：[param low] = 打开时先看哪一种（−1 左倾、0 放平、1 右倾）
func enable_hull(low: int) -> void:
	if hull_view == null and HullModule.of(_run) != null:
		hull_view = HullView.attach(self, _run, low)
#endregion


#region P07-1U 地图背包拖盾预览
## 只有地图背包入口开（[method MapScreen.toggle_bag]）；别的屏不开，拖拽照旧
func enable_earth_drag() -> void:
	if _earth_on or _drag == null or _run == null:
		return
	_earth_on = true
	_drag.grab_pending.connect(_earth_grab)
	_drag.drag_started.connect(_earth_started)
	_drag.drag_finished.connect(_earth_finished)
	_drag.drop_note = _drop_note


## 拖拽残影下那张纸签：大地守护预览在前，军功牌换位预览其次（两者不会同时适用：一个拖盾，一个拖军功牌）
func _drop_note(inst: ItemInstance, from: ItemContainer, target: GridInventory, origin: Vector2i, rot: int) -> String:
	var t := _earth_note(inst, from, target, origin, rot) if _earth_on else ""
	if t == "" and _honor_on:
		t = _honor_note(inst, from, target, origin, rot)
	return t


## 拿起前（还在棋盘上）：按当时的现场建一份；不是从棋盘拿、或这一局不适用 = 不建
func _earth_grab(uid: int) -> void:
	earth_drag = P07EarthDrag.begin(_run, uid) if _run.board.has_item(uid) else null


## 被顶出来直接上手的那件（没有「拿起前」）不预览
func _earth_started(uid: int) -> void:
	if earth_drag != null and earth_drag.uid != uid:
		earth_drag = null


func _earth_finished(_uid: int, _dropped: bool) -> void:
	earth_drag = null


func _earth_note(inst: ItemInstance, from: ItemContainer, target: GridInventory, origin: Vector2i, rot: int) -> String:
	if earth_drag == null or inst == null or inst.uid != earth_drag.uid or from != _run.board or target != _run.board:
		return ""     # 跨容器不写数
	return earth_drag.note(origin, rot)
#endregion


#region P07-L1-21 军功牌换位预览
## 地图背包入口开（[method MapScreen.toggle_bag] 每次开包都叫）。复用原拖放：拿起、落点判断、松手、取消都不改
func enable_honor_preview() -> void:
	if _honor_on or _drag == null or _run == null or not P07MarcusHonorRun.applies(_run, true):
		return     # 不是马库斯：背包照旧，什么也不接
	_honor_on = true
	_drag.grab_pending.connect(func(uid: int) -> void:
		honor_drag = P07MarcusHonorRun.begin(_run, uid, true) if _run.board.has_item(uid) else null)
	_drag.drag_started.connect(func(uid: int) -> void:
		if honor_drag != null and honor_drag.uid != uid:
			honor_drag = null)
	_drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void:
		honor_drag = null
		_honor_show())     # 松手、取消、移开：预测跟着收掉，读回按真实落点重算
	_drag.drop_note = _drop_note
	honor_note = P07MarcusHonorRunNote.new()
	var win := _bag_window()
	if win != null:
		win.hold_note(honor_note)     # 背包窗：人物卡下面
	else:
		board_view.get_parent().add_child(honor_note)
	honor_marks = P07MarcusHonorRunMarks.new()
	honor_marks.attach(board_view)


func _bag_window() -> BagWindow:
	var n := get_parent()
	while n != null and not (n is BagWindow):
		n = n.get_parent()
	return n as BagWindow


## 同屏那几行与棋盘符号跟着当前预测（没有 = 都收起）
func _honor_show() -> void:
	var has := honor_drag != null and not honor_drag.last.is_empty()
	if honor_note != null:
		var rows: Array[String] = []
		if has:
			rows = honor_drag.rows(_names())
		honor_note.show_rows(rows)
	if honor_marks != null:
		honor_marks.show_marks(honor_drag.marks() if has else {})


func _names() -> Dictionary:
	var out := {}
	for inst: ItemInstance in _run.board.items():
		out[inst.uid] = Names.of(inst.def)
	return out


func _honor_note(inst: ItemInstance, from: ItemContainer, target: GridInventory, origin: Vector2i, _rot: int) -> String:
	if honor_drag != null and target == null:
		honor_drag.last = {}     # 落点换了：先撤掉上一个预测，合法落点再算
		_honor_show()
		return ""
	if honor_drag == null or inst == null or inst.uid != honor_drag.uid or from != _run.board or target != _run.board:
		return ""
	honor_drag.predict(origin)
	_honor_show()
	return honor_drag.line()
#endregion


## 249：给拖拽层挂上「棋盘上的不许去地上」那一道门（包在这一屏原有的过滤器外面），松手被拦时说那一句
func _guard_ground_exit() -> void:
	if case_bar != null:
		case_bar.refresh()
	if _drag == null or _run == null or ground_exit_notice == "" or _exit_guarded:
		return
	_exit_guarded = true
	var prior := _drag.drop_filter
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		if ground_exit_notice != "" and target == _run.storage and _drag.source() == _run.board:
			return false
		return not prior.is_valid() or bool(prior.call(inst, target))
	_drag.displace_to_stash = false
	_drag.drop_refused.connect(func(_uid: int):
		if ground_exit_notice != "":
			_hint_text(ground_exit_notice))


## 216：容器屏把数值栏摘出去，自己摆到「全部拾取」那一行；面板里那格空位一起拿掉
func detach_strip() -> StatsStrip:
	if _strip_box != null:
		_strip_box.remove_child(strip)
		_strip_box.get_parent().remove_child(_strip_box)     # 当帧就不占高
		_strip_box.queue_free()
		_strip_box = null
	return strip


## COLLECTOR-07：背包窗把展柜那几行摘走自己摆，[param width] 宽。不是收藏家返回 null
func detach_exhibit(width: float) -> VBoxContainer:
	if exhibit_box == null:
		return null
	exhibit_box.get_parent().remove_child(exhibit_box)
	for c in [exhibit_line, combo_list, case_bar]:
		(c as Control).custom_minimum_size.x = width
	combo_list.max_lines_visible = -1
	_exhibit_refresh()
	return exhibit_box


## 128：接上导演那一层地（画的是这一局的 storage 才接）：地上的东西能拿起来拖、双击进棋盘；面板占的地方登记上，地上的东西不压着面板
func _attach_ground() -> void:
	var g := GroundLayer.current()
	if g == null or g.stash != _run.storage:
		return
	ground = g
	_drag.register_view(g)
	g.attach(_drag)
	g.item_double_clicked.connect(_on_ground_double)
	if g.tip != null:
		g.tip.quiet_on(self, _quiet_check)     # 地上那块的窗跨面板常驻：离开时撤掉（v6.14 切片 B01）
	tree_exiting.connect(func():
		if is_instance_valid(g):
			if g.tip != null:
				g.tip.quiet_off(self)
			g.detach(_drag)
			if g.item_double_clicked.is_connected(_on_ground_double):
				g.item_double_clicked.disconnect(_on_ground_double))


## 地上双击：只有最上面那块面板接（地图上的背包浮窗被叠层盖着时不抢）
func _on_ground_double(view: ContainerView, uid: int) -> void:
	if ground != null and ground.top_drag() == _drag:
		quick_move(view, uid)


## 230：棋盘上一件的按钮 —— 双击做的那件事（放到地上 / 送去这一屏的容器）→ 锁定 → 奉为主信仰（信物）→ 这一屏另加的
func board_actions(uid: int) -> Array:
	var inst := _run.board.get_item(uid) if _run != null else null
	if inst == null:
		return []
	var out: Array = []
	var first: ItemActions.Action = null
	if quick_target != null and quick_action.is_valid():
		first = quick_action.call(inst)
	if first == null:
		first = ItemActions.make(&"quick", UiText.t("act.into_box" if quick_target != null else "act.drop"),
			func(): quick_move(board_view, uid), quick_target == null)
	if ground_exit_notice != "" and quick_target == null:
		ItemActions.disable(first, ground_exit_notice)     # 249：开战前不丢东西
	elif inst.is_locked_by_player() and (quick_target == null or not _quick_allows(inst)):
		ItemActions.disable(first, UiText.t("act.locked"))
	elif _run.board.holds(uid) or (_run.board.vow_keeps(uid) and (quick_target == null or not quick_target.transit)):
		ItemActions.disable(first, DragLayer.refused_notice(_run.board, uid))
	out.append(first)
	out.append(ItemActions.lock(inst, _run.board))
	var swap := ItemActions.swap_layers(_run.board, uid)
	if swap != null:
		out.append(swap)
	if _patch_enabled() and _run.board.acts_as_bag(inst.def):
		out.append(ItemActions.make(&"sew", UiText.t("patch.sew"), _patch_select.bind(inst)))
	if ground_exit_notice == "" and inst.state.has(Bundle.KEY) and Bundle.limit(_run, inst) > 0:
		out.append(ItemActions.make(&"split_bundle", UiText.t("patch.split"), func(): Bundle.split(_run, inst)))
	if remote_entrust.is_valid() and inst.def.bag_entrust_uses > 0 and _run.board.bags().has(inst):     # P06-1：右键生效的信使背囊
		var why := String(remote_entrust_why.call()) if remote_entrust_why.is_valid() else ""
		var send := ItemActions.make(&"remote_entrust", UiText.t("act.remote_entrust"), func(): remote_entrust.call())
		out.append(ItemActions.disable(send, MessengerScreen.why_text(why)) if why != "" else send)
	var flip_why := Relics.flip_why(_run, inst)     # RELIC-01【照不见人的镜子】
	if flip_why != "no" and ground_exit_notice == "":
		var flip_act := ItemActions.make(&"flip", UiText.t("relic.flip"), func(): Relics.flip(_run, inst))
		flip_act.reason = UiText.t("relic.flip_tip")
		out.append(flip_act if flip_why == "" else ItemActions.disable(flip_act, UiText.t("relic.flip_room")))
	if ground_exit_notice == "" and LaterEvents.can_open(_run, inst):     # LATER-01
		var open_act := ItemActions.make(&"open_box", UiText.t("later.open"), func(): LaterEvents.open_box(_run, inst))
		open_act.reason = UiText.t("later.open_tip")
		out.append(open_act)
	if BruteRagePerk.can_eat(_run, inst):
		var eat_act := ItemActions.make(&"eat", UiText.t("act.eat"), func(): eat(inst))     # 388 啖肉吮血：没拿这张牌就没有这一项
		eat_act.reason = BruteRagePerk.eat_tip(_run, inst.def)     # 395：悬浮提示写吃了给什么（器官好处在前）
		out.append(eat_act)
	if FoodModule.can_eat(_run, inst):
		var food_act := ItemActions.make(&"eat_food", UiText.t("act.eat_food"), func(): eat_food(inst))     # 458：食物吃了才算，持续几步
		food_act.reason = UiText.t("food.eat_tip") % FoodModule.steps_of(inst.def)
		out.append(food_act)
	if GardenModule.can_eat_dish(_run, inst):     # GARDENER-02：野炊料理、直接服用药材
		out.append(ItemActions.make(&"eat_dish", UiText.t("garden.eat"), func(): eat_dish(inst)))
	if GardenModule.can_take(_run, inst):
		var take_act := ItemActions.make(&"take", UiText.t("garden.take"), func(): take(inst))
		var ill := GardenModule.ailment(_run)
		take_act.reason = UiText.t("garden.herb_heal") if ill == &"" else UiText.t("garden.take_tip_cure") % Names.of(_run.buff_defs[ill])
		out.append(take_act)
	if Roast.can_roast(_run) and Roast.is_raw_meat(inst.def):     # 458 补充：篝火边烤生肉（MOD-07：本趟关了烤制就不出）
		out.append(ItemActions.make(&"roast", UiText.t("act.roast"), func(): roast(inst)))
		if Roast.raw_on_board(_run) > 1:
			out.append(ItemActions.make(&"roast_all", UiText.t("act.roast_all"), func(): roast_all()))
	var kits := KitModule.of(_run)     # KIT-01：店里给本局拾取的货封蜡记价
	if kits != null and kits.seal_offered(inst):
		var why := kits.seal_why(inst)
		var seal_act := ItemActions.make(&"seal", UiText.t("act.seal"), func():
			kits.seal(inst)
			board_view.queue_redraw())
		out.append(ItemActions.disable(seal_act, UiText.t(why)) if why != "" else seal_act)
	out.append_array(field_actions(inst))
	if kits != null and not kits.paused:
		out.append_array(_tool_actions(kits.tools, inst))
	var spec := SpecialtyModule.of(_run)     # FACTION-01：随队工匠压货捆……（各方专精自己给）
	if spec != null and ground_exit_notice == "":
		for row in spec.actions(inst):
			var spec_act := ItemActions.make(row["id"], row["label"], func():
				var said := String((row["run"] as Callable).call())
				if said != "":
					_hint_text(said)
				board_view.queue_redraw())
			out.append(ItemActions.disable(spec_act, row["why"]) if String(row.get("why", "")) != "" else spec_act)
	if ground_exit_notice == "":
		out.append_array(_guild_actions(inst))
	if inst.def.id == Night.LAMP and _run.board.has_item(inst.uid) and Night.can_snuff(_run):     # NIGHT-02
		var snuff_act := ItemActions.make(&"night_snuff", UiText.t("night.snuff"), func():
			Night.snuff(_run)
			board_view.queue_redraw())
		snuff_act.reason = Night.snuff_tip(_run)
		out.append(snuff_act)
	if inst.def.id == CountdownModule.SPARE_HOUR and _run.board.has_item(inst.uid) and ground_exit_notice == "":     # HOUR-BOSS-03
		var clock := CountdownModule.of(_run)
		var not_now := clock.spare_hour_why() if clock != null else "spare_hour.no_clock"
		if not_now == "" and inst.is_locked_by_player():
			not_now = "act.locked"
		var hour_act := ItemActions.make(CountdownModule.SPARE_HOUR, UiText.t("act.spare_hour") % CountdownModule.SPARE_CLOCK, func():
			if clock.use_spare_hour(inst):
				_said(UiText.t("spare_hour.done") % CountdownModule.SPARE_CLOCK))
		out.append(ItemActions.disable(hour_act, UiText.t(not_now)) if not_now != "" else hour_act)
	if can_bench(inst):
		out.append(ItemActions.bench(inst, _run.board))     # 2026-10-22：不参战（战前整备用）
	var late := Stagger.action(_run.board, inst, StaggerModule.level_of(_run))     # STAGGER-01
	if late != null:
		out.append(late)
	var half := _drag.fold_action(_run.board, inst) if _drag != null else null
	if half != null:
		out.append(half)
	var knacks := KnackModule.of(_run)     # TECH-NEW-01
	var aside := knacks.action(inst) if knacks != null and _run.board.has_item(inst.uid) else null
	if aside != null:
		out.append(aside)
	if extra_actions.is_valid():
		out.append_array(extra_actions.call(inst))
	return out


## 有事可办的包（BAG-FIELD-01、BAG-PACK-02）：右上角亮记号
func _bag_marks() -> Array:
	var out: Array = []
	for m in [FieldBagModule.of(_run), PackBagModule.of(_run), TradeKitModule.of(_run)]:
		if m != null:
			out.append_array(m.ready_uids())
	if Night.can_snuff(_run):     # NIGHT-02：站在搜索点上，提灯能吹灭
		out.append(Night.lamp_on(_run.board).uid)
	return out


## BAG-FIELD-01、BAG-PACK-02：有用途的背包 —— 办得了就一个选择一颗按钮；办不了一颗灰的，写差什么。折着的材料一颗「展开」
func field_actions(inst: ItemInstance) -> Array:
	var out: Array = []
	if ground_exit_notice != "":
		return out
	var packs := PackBagModule.of(_run)
	var owner_: RunModule = FieldBagModule.of(_run)
	if TradeKits.kind_of(inst.def) != "":
		return trade_actions(inst)
	if FoldedGoods.held(inst) and packs != null and not packs.paused:
		var act := ItemActions.make(&"unfold", UiText.t("pack.unfold"), func():
			packs.unfold(inst)
			board_view.queue_redraw())
		var no := packs.unfold_why(inst)
		return [act if no == "" else ItemActions.disable(act, UiText.t(no))]
	if PackBags.kind_of(inst.def) != "":
		owner_ = packs
	elif FieldBags.kind_of(inst.def) == "":
		return out
	if owner_ == null or owner_.paused or PackBags.kind_of(inst.def) == PackBags.JOURNAL:     # 日志袋只给看，没有按钮
		return out
	for c: Dictionary in owner_.choices(inst):
		out.append(ItemActions.make(StringName("field_bag_%d" % out.size()), String(c["label"]), func():
			(c["run"] as Callable).call()
			board_view.queue_redraw()))
	if out.is_empty():
		out.append(ItemActions.disable(ItemActions.make(&"field_bag", UiText.t("field.act"), Callable()), TipTone.plain(owner_.tip_line(inst))))
	return out


## KIT-03：接穗剪、育苗匣 —— 先列换成什么，挑了再确认；办不了一颗灰的，写差什么。分猎包在战利品屏上用，这里只说摆没摆对
func trade_actions(inst: ItemInstance) -> Array:
	var out: Array = []
	var trade := TradeKitModule.of(_run)
	if trade == null or trade.paused or not _run.board.has_item(inst.uid) or TradeKits.kind_of(inst.def) == TradeKits.HUNT:
		return out
	for c: Dictionary in trade.choices(inst):
		var act := ItemActions.make(StringName("trade_%d" % out.size()), String(c["label"]), func():
			(c["run"] as Callable).call()
			board_view.queue_redraw())
		out.append(ItemActions.disable(act, String(c["why"])) if String(c.get("why", "")) != "" else act)
	if out.is_empty():
		out.append(ItemActions.disable(ItemActions.make(&"trade", UiText.t("field.act"), Callable()), TipTone.plain(trade.tip_line(inst))))
	return out


## KIT-02：测距轮按方向选一个相邻点、足印拓板拓脚下、挨着分光镜的晶石改属性
func _tool_actions(tools: KitTools, inst: ItemInstance) -> Array:
	var out := []
	if not _run.board.has_item(inst.uid):
		return out
	match KitTools.kind_of(inst.def):
		KitTools.WHEEL:
			var why := tools.wheel_why()
			if why != "":
				return [ItemActions.disable(ItemActions.make(&"wheel", UiText.t("act.wheel").get_slice("：", 0).get_slice(":", 0), func(): pass), UiText.t(why))]
			var dirs := _directions(tools.wheel_targets())
			for id: int in dirs:
				out.append(ItemActions.make(StringName("wheel_%d" % id), UiText.t("act.wheel") % dirs[id], func(): _tool_done(tools.sight(id) != &"")))
		KitTools.PLATE:
			var why := tools.plate_why()
			var act := ItemActions.make(&"plate", UiText.t("act.plate"), func(): _tool_done(tools.rub() >= 0))
			out.append(ItemActions.disable(act, UiText.t(why)) if why != "" else act)
	for to in tools.prism_options(inst):
		var act := ItemActions.make(StringName("prism_" + to), UiText.t("act.prism") % UiText.t("kit.star_" + to), func(): _tool_done(tools.set_prism(inst, to)))
		out.append(ItemActions.disable(act, UiText.t("kit.prism_lane")) if tools.prism_lane(inst) < 0 else act)
	return out


## GUILD-02：猎饵一个能丢的方向一颗按钮，写明引来哪种野兽、它现在在哪边；兽材「改剥成……」
func _guild_actions(inst: ItemInstance) -> Array:
	var out := []
	var guild := GuildModule.of(_run)
	if not _run.board.has_item(inst.uid):
		return out
	if inst.def.id == GuildModule.BAIT:
		var why := guild.bait_why() if guild != null else UiText.t("bait.closed")
		if why != "":
			return [ItemActions.disable(ItemActions.make(&"bait", UiText.t("bait.act"), func(): pass), why)]
		var options := guild.bait_options()
		var ids: Array[int] = []
		for o in options:
			for end: String in ["to", "from"]:
				if not ids.has(int(o[end])):
					ids.append(int(o[end]))
		var dirs := _directions(ids)
		for o in options:
			var to := int(o["to"])
			var act := ItemActions.make(StringName("bait_%d" % to), UiText.t("bait.to") % [dirs.get(to, "?"), GuildModule.name_of(String(o["enemy"])), dirs.get(int(o["from"]), "?")],
				func(): _said(guild.lay(inst, to)))
			out.append(ItemActions.disable(act, UiText.t("act.locked")) if inst.is_locked_by_player() else act)
	if guild != null:
		for row in guild.actions(inst):
			var act := ItemActions.make(row["id"], row["label"], func(): _said(String((row["run"] as Callable).call())))
			out.append(ItemActions.disable(act, row["why"]) if String(row["why"]) != "" else act)
	return out


func _said(text: String) -> void:
	if text != "":
		_hint_text(text)
	board_view.queue_redraw()


## 用成了：背包重画（地图上的标记听 [signal KitTools.marked]）
func _tool_done(ok: bool) -> void:
	if ok:
		board_view.queue_redraw()


## 这些点各在脚下的哪个方向（按地图上画的位置）；同一方向有几个就编号
func _directions(ids: Array[int]) -> Dictionary:
	var out := {}
	var layout := MapLayout.for_graph(_run.map)
	if layout == null:
		return out
	var pos := layout.positions(_run.map, Rect2(Vector2.ZERO, layout.canvas_size(_run.map)))
	var here: Vector2 = pos.get(_run.travel.current_id, Vector2.ZERO)
	var seen := {}
	for id in ids:
		var octant := posmod(roundi(((pos.get(id, here) as Vector2) - here).angle() / (TAU / 8.0)), 8)
		var word := UiText.t("kit.dir_" + ["e", "se", "s", "sw", "w", "nw", "n", "ne"][octant])
		seen[word] = int(seen.get(word, 0)) + 1
		out[id] = word if seen[word] == 1 else "%s %d" % [word, seen[word]]
	return out


## 2026-10-22（作者）：哪些能给「不参战」—— 会参与战斗的那几件（有战斗定义：武器、护甲、会出手的器官）。
static func can_bench(inst: ItemInstance) -> bool:
	if inst != null and inst.def != null and inst.def.eat_steps > 0:
		return false     # 458：食物吃了才算，带着不参战，没有「不参战」可标
	return inst != null and inst.def != null and inst.def.combat != null and not inst.is_pinned()     # 255：随身之物不能标


## 388 啖肉吮血：吃下一件【血肉】，提示加了多少
func eat(inst: ItemInstance) -> bool:
	var got := BruteRagePerk.eat(_run, inst)
	if got.is_empty():
		return false
	_run.board.changed.emit()     # CHK-1225-93：拿走时已经重算过一次，效果记上以后再报一次
	var hp := TextTemplate.num(float(got["hp"]))
	if got.has("trait"):
		_hint_text(UiText.t("bag.ate_organ") % [Names.of(inst.def), OrganTraits.line(got["trait"])])
	elif float(got["stamina"]) > 0.0:
		_hint_text(UiText.t("bag.ate_stamina") % [Names.of(inst.def), hp, TextTemplate.num(float(got["stamina"]))])
	else:
		_hint_text(UiText.t("bag.ate") % [Names.of(inst.def), hp])
	if board_view != null:
		board_view.queue_redraw()
	return true


## 458：吃下一件食物，提示加了什么、持续几步
func eat_food(inst: ItemInstance) -> bool:
	var fm := FoodModule.of(_run)
	var old := fm.dish() if fm != null and FoodModule.can_eat(_run, inst) else {}
	if old.is_empty():
		return _eat_now(inst)
	NoticeModal.open(self, UiText.t("dish.swap_title"), UiText.t("dish.swap_body") % [Names.of(fm.def_of(old)), int(old["left"])], [     # DISH-01：换掉之前问一声
		[UiText.t("dish.swap_no"), Callable()], [UiText.t("dish.swap_yes"), _eat_now.bind(inst), true]])
	return false


func _eat_now(inst: ItemInstance) -> bool:
	var fm := FoodModule.of(_run)
	var food_name := Names.of(inst.def)
	var got := fm.eat(inst) if fm != null else {}
	if got.is_empty():
		return false
	var gives := fm.gives_of(fm.entries[-1])
	_run.board.changed.emit()     # CHK-1225-93
	var ate := UiText.t("food.ate") % [food_name, int(got["steps"])]
	if not gives.is_empty():
		ate += UiText.t("food.ate_gives") % UiText.t("hud.buff_sep").join(gives)
	_hint_text(ate + (UiText.t("gardener.back") if int(got.get("back", 0)) > 0 else ""))
	if board_view != null:
		board_view.queue_redraw()
	return true


## GARDENER-02：吃下一份野炊料理
func eat_dish(inst: ItemInstance) -> bool:
	var got := GardenModule.of(_run).eat_dish(inst)
	if got.is_empty():
		return false
	_run.board.changed.emit()     # CHK-1225-93
	_hint_text(UiText.t("garden.ate") % [got["name"], int(got["steps"])])
	board_view.queue_redraw()
	return true


## GARDENER-02【药食同源】：服用一件药材作物
func take(inst: ItemInstance) -> bool:
	var got := GardenModule.of(_run).take(inst)
	if not got["ok"]:
		return false
	_run.board.changed.emit()     # CHK-1225-93
	var cured: StringName = got["cured"]
	var name_ := Names.of(inst.def)
	_hint_text(UiText.t("garden.took") % [name_, UiText.t("garden.herb_heal")] if cured == &"" else UiText.t("garden.took_cure") % [name_, Names.of(_run.buff_defs[cured])])
	board_view.queue_redraw()
	return true


## 458 补充：篝火边把一件生肉烤了
func roast(inst: ItemInstance) -> bool:
	var raw_name := Names.of(inst.def)
	var got := Roast.roast_on_board(_run, inst)
	if got == null:
		return false
	_hint_text(UiText.t("roast.done") % [raw_name, Names.of(got.def)])
	if board_view != null:
		board_view.queue_redraw()
	return true


## 458 补充：篝火边把棋盘上的生肉全烤了
func roast_all() -> int:
	var n := Roast.roast_all_on_board(_run)
	if n > 0:
		_hint_text(UiText.t("roast.done_all") % n)
		if board_view != null:
			board_view.queue_redraw()
	return n


## 信仰重构 A：奉 [param faith_id] 为主信仰（空 = 不再奉神），走 [method RunState.select_faith]。返回改没改
func select_faith(faith_id: StringName) -> bool:
	if _run == null:
		return false
	var refused := _run.select_faith(faith_id)
	if refused != "":
		_hint_text(refused)
		return false
	var def := _run.selected_faith_def()
	_hint_text(UiText.t("bag.reseat") % Names.of(def) if def != null else UiText.t("bag.renounce"))
	board_view.earth_roles = EarthHeavenPerk.board_roles(_run)     # 419：换神后描边跟着有 / 没有
	board_view.earth_stones = EarthHeavenPerk.stone_lines(_run)
	return true


## 084：双击快速置入。地上 → 棋盘（放不下就提示）；棋盘 → quick_target（容器屏的战利品 / 收获箱），没有就 → 地上。返回挪了没有
func quick_move(view: ContainerView, uid: int) -> bool:
	var from := view.container()
	var inst := from.get_item(uid) if from != null else null
	if inst == null:
		return false
	if from == _run.storage:
		if InventoryService.transfer_auto(_run.storage, uid, _run.board):
			return true
		say_no_room(inst)
		return false
	if from == _run.board:
		if _run.board.holds(uid) or (_run.board.vow_keeps(uid) and (quick_target == null or not quick_target.transit)):
			_hint_text(DragLayer.refused_notice(_run.board, uid))     # 207：扎了根的双击也搬不走（255 随身之物同理）
			return false
		if inst.is_locked_by_player() and not _quick_allows(inst):
			_hint_text(UiText.t("item.locked_no") % Names.of(inst.def))     # 230：锁住的不丢地上、不卖、不献
			return false
		var target := quick_target
		if quick_pick.is_valid() and quick_target != null:
			target = quick_pick.call(inst)
			if target == null:
				_hint_text(quick_refused)     # 300：这一屏哪个槽都不收这件，也不往地上丢
				return false
		if target != null and _drag != null and _drag.drop_filter.is_valid() and not bool(_drag.drop_filter.call(inst, target)):
			return false     # 290：这一屏不收这件（商店：独一的、券、装着东西的包）—— 原因由过滤器说，也不往地上丢
		if target != null and InventoryService.transfer_auto(_run.board, uid, target):
			return true
		if inst.is_locked_by_player():
			_hint_text(UiText.t("item.locked_no") % Names.of(inst.def))
			return false
		if ground_exit_notice != "":
			_hint_text(ground_exit_notice)     # 249：开战前不丢东西
			return false
		if InventoryService.transfer_auto(_run.board, uid, _run.storage):
			if quick_target != null:
				_hint_text(UiText.t("bag.no_room_container") % Names.of(inst.def))
			return true
	return false




## 230：锁住的这件能不能双击送去 [member quick_target]（那一屏的落点规矩说了算：出售区、祭品台不收锁住的）
func _quick_allows(inst: ItemInstance) -> bool:
	return quick_target != null and (not _drag.drop_filter.is_valid() or bool(_drag.drop_filter.call(inst, quick_target)))


## 地上那件进不了背包：提示一句（134：地图 / 事件屏双击地上、放不下只开背包时也用这句）
func say_no_room(inst: ItemInstance) -> void:
	if inst != null and inst.def != null:
		var why := _run.board.vow.refusal(_run.board, inst) if _run != null and _run.board.vow != null else ""     # RULE-RUN-01
		_hint_text(why if why != "" else UiText.t("bag.no_room") % Names.of(inst.def))


## 305 / 314：开确认窗 —— 成品（不认识就是问号）、两件的图、会丢掉的附魔 / 品质 / 成长、赐福提示（312）；
## 按「合成」才合（合的那一下再查一遍两件还在、没锁、结果没变），「取消」/ Esc / 点窗外什么都不动（手上那件已经回到原处）。合不了 = false。
## 306 定稿：窗是 [FuseNote]（纸条），摆在被压那件旁边、尖角和它同高；开着时被压那件的小锤画亮的，手上那件半透明留在松手处（[param ghost]）
func ask_fuse_items(a: ItemInstance, a_home: ItemContainer, b: ItemInstance, b_home: ItemContainer, ghost: Rect2 = Rect2()) -> bool:
	var crafting := CraftingModule.of(_run)
	var pv := crafting.preview(a, b) if crafting != null and _fusable(a) and _fusable(b) and a_home != null and b_home != null else {}
	if pv.is_empty():
		return false
	var res: Dictionary = pv.get("resolution", {})
	var can_fuse := String(res.get("status", FusionResolve.READY)) == FusionResolve.READY
	var lines := _faith_lines(res)
	for inst in ([a, b] if can_fuse else []):
		var lost: Array[String] = []
		if not Forge.enchant_of(inst).is_empty():
			lost.append(UiText.t("fuse.enchant"))
		if (inst as ItemInstance).quality() > 0:
			lost.append(UiText.t("fuse.quality"))
		if (inst as ItemInstance).runs() > 0:
			lost.append(UiText.t("fuse.growth"))
		if not lost.is_empty():
			lines.append(UiText.t("fuse.loses") % [Names.of((inst as ItemInstance).def), UiText.t("tip.list_sep").join(PackedStringArray(lost))])
	var eroded := 0
	var cap := ItemErosion.DEFAULT_LIMIT
	for inst in ([a, b] if can_fuse and not ItemErosion.retired(_run) else []):     # 320 A9：成品继承最高的侵蚀层数，满了合完就损毁 —— 确认窗写明
		if ItemErosion.count(inst) > eroded:
			eroded = ItemErosion.count(inst)
			cap = ItemErosion.limit(inst)
	if eroded > 0:
		lines.append(UiText.t("erosion.fuse_destroy") if eroded >= cap else UiText.t("erosion.fuse_inherit") % [eroded, cap])
	if fuse_note == null:
		fuse_note = FuseNote.new()
		add_child(fuse_note)
	fuse_note.closed = func() -> void: _hold_fusion(-1, -1)
	_quiet_uid = b.uid
	for t in [tip, ground.tip if ground != null else null]:
		if t != null:
			(t as HoverTip).hide_tip()
	var target := _global_rect(b, b_home)
	var pair := target.merge(ghost) if ghost.has_area() else target
	var expect := StringName(res.get("output_id", &""))
	var on_go := Callable()     # 312 §8.1：禁忌待办没有合成键
	if can_fuse:
		on_go = func() -> void:
			if not (_fusable(a) and _fusable(b)):
				return
			var d := crafting.fuse_items(a, a_home, b, b_home, expect)
			if bool(d.get("changed", false)):
				ask_fuse_items(a, a_home, b, b_home)     # 312 §3：确认后结果变了（信仰换了等）：不合，按新结果重开
			elif String(d.get("reason", "")) == "no_room":
				_hint_text(UiText.t("bag.no_room") % Names.of(pv["output"] as ItemDef))
	fuse_note.open(a.def, b.def, pv["output"] as ItemDef, int(pv["known"]) > 0, "\n".join(PackedStringArray(lines)), pair, target.get_center().y, on_go)
	if ghost.has_area():
		fuse_note.show_ghost(a, ghost)
	_hold_fusion(a.uid if ghost.has_area() and a_home == _run.board else -1, b.uid)     # 有残影才把原处那件先藏起来
	return true


## 按 uid 开（两件都在棋盘或地上；测试与键盘路径用）
func ask_fuse(a_uid: int, b_uid: int) -> bool:
	var crafting := CraftingModule.of(_run)
	if crafting == null:
		return false
	var ha := crafting.home_of(a_uid)
	var hb := crafting.home_of(b_uid)
	return ha != null and hb != null and ask_fuse_items(ha.get_item(a_uid), ha, hb.get_item(b_uid), hb)


## 314 复测（游戏测试 v6.11）：确认窗开着时不弹道具窗（会和纸条叠在一起）；关了之后鼠标还停在被压那件上也不弹，挪到别的道具上才恢复
## 登记在自己的窗和地上那块的窗上（[method HoverTip.quiet_on]），离开时撤
var _quiet_uid := -1


func _quiet_check(_view: ContainerView, uid: int) -> bool:
	if fuse_note != null and fuse_note.is_open():
		return true
	if _quiet_uid >= 0:
		if uid == _quiet_uid:
			return true
		_quiet_uid = -1
	return false


## 确认窗开着时：手上那件在棋盘原处先不画（[param veil_uid]，-1 = 没有），被压那件的小锤画亮的；都 -1 = 收
func _hold_fusion(veil_uid: int, hot_uid: int) -> void:
	board_view.veiled = {veil_uid: true} if veil_uid >= 0 else {}
	board_view.queue_redraw()
	board_view.fuse_marks = {hot_uid: true} if hot_uid >= 0 and _run.board.has_item(hot_uid) else {}
	board_view.fuse_hot = hot_uid
	if ground != null:
		ground.fuse_marks = {hot_uid: true} if hot_uid >= 0 and _run.storage.has_item(hot_uid) else {}
		ground.fuse_hot = hot_uid


## 这件此刻在屏上的外框（全局）：棋盘上按格、地上按地层
func _global_rect(inst: ItemInstance, home: ItemContainer) -> Rect2:
	if home == _run.board:
		return board_view.get_global_transform() * board_view.item_rect(inst.uid)
	if ground != null and home == ground.stash:
		return ground.get_global_transform() * ground.item_rect(inst.uid)
	return Rect2(get_global_mouse_position(), Vector2.ONE)


## 312（方案 §3、§8.1）：信仰后果那几句 —— 禁忌待办只说一句（不说成品会丢什么）；择神说保留谁；没那位神的赐福版说不保留
func _faith_lines(res: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if String(res.get("status", "")) == FusionResolve.UNAVAILABLE:
		out.append(UiText.t("fuse.forbidden"))
		return out
	var warnings: Array = res.get("warnings", [])
	if warnings.has(FusionResolve.FAITH_DROPPED):
		out.append(UiText.t("fuse.faith_dropped") % [_faith_name(StringName(res["selected_faith"])), _faith_name(StringName(res["dropped_faith"]))])
	if warnings.has(FusionResolve.BLESSING_LOST):
		out.append(UiText.t("fuse.blessing_lost"))
	return out


func _faith_name(id: StringName) -> String:
	var def: Object = _run.faith_defs.get(id, null)
	return Names.of(def) if def != null else String(id)


## 114：合成了：提示一句产物
func _on_crafted(detail: Dictionary) -> void:
	if _run.meta != null and _run.chapter != null and _run.chapter.fuse_hint:
		_run.meta.set_flag(FLAG_FUSE_DONE, 1)     # 只有真合成了才记「合过」
	if not is_inside_tree():
		return
	_hint_text(" ".join(PackedStringArray(detail.get("log", []))))


func _hint_text(text: String) -> void:
	last_hint = text
	if hint_sink.is_valid():
		hint_sink.call(text)
	else:
		NoticeLayer.post(self, text)     # 226 批一：默认走宿主屏的告示


## 255 补充一（作者 10:51）：棋盘连框坐进九格宽的位子（[BoardFrame] 套好之后叫；自己摆框的屏也叫，没框 = 缩进 0），面板不随棋盘宽窄变
func hold_nine() -> BoardNine:
	var outer: Control = board_view.get_parent() if board_view.get_parent() is BoardFrame else board_view
	nine = BoardNine.hold(outer, board_view, (outer as BoardFrame).inset() if outer is BoardFrame else 0.0)
	return nine


## 数值栏多宽：九格（棋盘比九格还宽按它自己的）
func strip_width() -> float:
	return maxi(CharacterDef.BOARD_MAX_W, _run.board.size.x) * board_view.cell_px


func _refresh_readout() -> void:
	_refresh_earth()
	if strip != null:
		strip.set_width(strip_width())
		var spec := _run.compile_player()
		board_view.first_marks = Stagger.marks(spec)     # STAGGER-01
		board_view.aside_uid = KnackModule.of(_run).aside_uid() if KnackModule.of(_run) != null else GridInventory.EMPTY_UID     # TECH-NEW-01
		strip.refresh(spec, _run)     # 129：超重那张的档名变色由数值栏管
		if guard_note != null:
			guard_note.show_spec(spec, _run.items)     # P07-L1-20


## 419：奉大地之神时描出大地 / 穹顶 / 支柱（支柱拿了【支柱】牌才有）、基石的加成行
func _refresh_earth() -> void:
	board_view.earth_roles = EarthHeavenPerk.board_roles(_run)
	board_view.earth_stones = EarthHeavenPerk.stone_lines(_run)


func _on_displaced(instances: Array, grabbed: bool) -> void:
	_hint_text(DragLayer.displaced_text(instances, grabbed))     # 188：原来写在面板的提示行上，现在交给宿主


const Exhibit := preload("res://core/run/roles/collector_exhibit.gd")
## ROLE-COLLECTOR-01 箱盖读数：展柜估值、下一步实发、亮了哪几条组合
var exhibit_line: Label
## 估值、组合、展柜大小这几行。背包窗把它摘到右栏（[method detach_exhibit]），八行的棋盘下面放不下
var exhibit_box: VBoxContainer
const CaseSizeBar := preload("res://ui/game/case_size_bar.gd")
## COLLECTOR-07 调展示柜大小的那一条
var case_bar: CaseSizeBar
const Curation := preload("res://core/run/roles/collector_curation.gd")
## VAULT-01：营地宝库现在累计的零头（宿主给；null = 不预览）
var vault: MetaState.CollectorVault = null:
	set(v):
		vault = v
		_exhibit_refresh()


func _exhibit_refresh() -> void:
	if exhibit_line == null or _run == null:
		return
	var p := Exhibit.preview(_run)
	var names: Array[String] = []
	for id in p.get("combos", []):
		names.append(Exhibit.recipe_name(String(id)))
	var text := UiText.pick({"zh": "展柜估值 %d · 新去处 +%d 金、+%d 经验", "en": "Case value %d · new stop +%d coins, +%d XP"}) % [int(p.get("value", 0)), int(p.get("gold", 0)), int(p.get("xp", 0))]
	if not names.is_empty():
		text += " · " + UiText.pick({"zh": "、", "en": ", "}).join(names)
	var w := Curation.case_weight(_run, _run.buff_context().weight_pct)
	if w.x != w.y:     # COLLECTOR-07【轻装布展】
		text += " · " + UiText.pick({"zh": "展品负重 %d → %d", "en": "Exhibit weight %d → %d"}) % [w.x, w.y]
	if vault != null:
		var total := int(Exhibit.close_out(_run.board, 0)["total"])
		var kept := vault.preview(total)
		text += "\n" + UiText.t("vault.stock") % [total, int(kept["chances"]), int(kept["left"])]
	exhibit_line.text = text
	if case_bar != null:
		case_bar.refresh()
	if combo_list != null:
		combo_list.text = combo_text(_run)
		combo_list.visible = combo_list.text != ""
		combo_list.tooltip_text = combo_list.text if combo_list.max_lines_visible > 0 else ""


const Catalog := preload("res://core/run/roles/collector_catalog.gd")
## COLLECTOR-02 展柜旁的组合列表：只列已亮的和差一件就亮的（其余收起来），拖动、放下时跟着变
var combo_list: Label
## COLLECTOR-08：图录开满能亮二十几条。棋盘下面最多写几行，其余停上去看；背包窗里挪到右边空处，全写（[method detach_exhibit]）
const COMBO_LINES := 3


static func combo_text(run: RunState) -> String:
	var lit: Array[String] = []
	var near: Array[String] = []
	var sep := UiText.pick({"zh": "、", "en": ", "})
	for row in Catalog.board_rows(run):
		var shown := Catalog.combo_name(String(row["key"]))
		if bool(row["lit"]):
			var ups: Array[String] = []
			var b: Dictionary = row["boosts"]
			for m in b:
				if int(b[m]) > 0:
					ups.append("%s+%d" % [ItemMaterials.name_of(StringName(String(m))), int(b[m])])
			if not ups.is_empty():
				shown += UiText.pick({"zh": "（%s）", "en": " (%s)"}) % sep.join(ups)
			if bool(row["needs_weapon"]):
				shown += UiText.pick({"zh": "（缺少柜外武器）", "en": " (needs a weapon outside the case)"})
			lit.append(shown)
		else:
			near.append(shown)
	var lines: Array[String] = []
	if not lit.is_empty():
		lines.append(UiText.pick({"zh": "已亮：", "en": "Active: "}) + sep.join(lit))
	if not near.is_empty():
		lines.append(UiText.pick({"zh": "差一件：", "en": "One short: "}) + sep.join(near))
	return "\n".join(lines)


const Patch := preload("res://core/run/scavenger_patch.gd")
var _patch_bar: HFlowContainer
var _patch_mask: ColorRect
var _patch_material: ItemInstance


func _patch_enabled() -> bool:
	return _patch_bar != null and ground_exit_notice == "" and not _drag.is_dragging() and ScavengerRun.Rules.rank(_run, "patch") > 0


func _patch_button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(action)
	_patch_bar.add_child(button)
	return button


func _patch_reset() -> void:
	_patch_material = null
	if _patch_mask != null:
		board_view.remove_child(_patch_mask)
		_patch_mask.queue_free()
		_patch_mask = null
	for child in _patch_bar.get_children():
		_patch_bar.remove_child(child)
		child.queue_free()
	var lv := LevelModule.of(_run)
	if lv != null and lv.count_of(&"card_scavenger_patch") > 0:
		var open := _patch_button(UiText.t("patch.key"), _patch_select.bind(null))
		open.disabled = not _patch_enabled()
		open.tooltip_text = UiText.t("patch.off") if open.disabled else UiText.t("patch.tip")


func _patch_select(bag: ItemInstance) -> void:
	_patch_reset()
	if not _patch_enabled():
		return
	_patch_bar.get_child(0).hide()
	_patch_button(UiText.t("role.cancel"), _patch_reset)
	_patch_mask = ColorRect.new()
	_patch_mask.color = Color(0, 0, 0, 0.55)
	board_view.add_child(_patch_mask)
	_patch_mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if bag == null:
		for box: ItemInstance in _run.board.bags():
			if RackRental.is_rack(box):
				continue     # RACK-01：租来的背架不打补丁
			for offset in box.cells():
				_patch_cell(box.origin + offset, "◇", _patch_select.bind(box))
		return
	var materials := Patch.materials(_run.board)
	var edges := Patch.edges(_run.board, bag)
	if materials.is_empty() or edges.is_empty():
		_hint_text(UiText.t("patch.no_material") if materials.is_empty() else UiText.t("patch.no_edge"))
		_patch_reset()
		return
	var group := ButtonGroup.new()
	for it in materials:
		var button := _patch_button("%s ×%d #%d" % [Names.of(it.def), it.stack_count(), it.uid], _choose_material.bind(it))
		button.toggle_mode = true
		button.button_group = group
		if materials.size() == 1:
			button.button_pressed = true
			_choose_material(it)
	for cell in edges:
		_patch_cell(cell, "+", _patch_confirm.bind(bag, cell))


func _choose_material(it: ItemInstance) -> void:
	_patch_material = it


func _patch_cell(cell: Vector2i, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.size = Vector2.ONE * board_view.cell_px
	button.position = board_view.cell_origin_px(cell)
	button.pressed.connect(action)
	_patch_mask.add_child(button)


func _patch_confirm(bag: ItemInstance, cell: Vector2i) -> void:
	if _patch_material == null:
		_hint_text(UiText.t("patch.pick"))
		return
	if not _patch_enabled() or not Patch.commit(_run.board, bag, cell, _patch_material):
		_hint_text(UiText.t("patch.gone"))
	_patch_reset()
