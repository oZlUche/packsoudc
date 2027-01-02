## 拖拽状态机。管理所有已注册的 [ContainerView]，负责跨容器拖拽、拖拽中旋转、
## 落点合法性预览，以及任何失败路径下把物品放回原处。
##
## 视图有两类，落点规则不同，其余一律共用：
##
## [codeblock]
## InventoryView  网格：落点是格坐标，可能压着别人（顶替）
## GroundLayer    地上（128）：落点是放手点（归一化屏幕坐标），永远不会压着谁
## [endcodeblock]
##
## 刻意不用 Godot 内置的 _get_drag_data / _can_drop_data：
## 那套 API 在拖拽过程中无法响应旋转键，也做不出多格落点高亮。
##
## 抓取时就把物品从源容器移除，因此拖拽期间物品不在任何容器里 ——
## 本层持有它的强引用（ItemInstance 是 RefCounted），任何退出路径都必须把它安置好。
##
## 拖「包」时内容物跟着一起走：抓取走 [method GridInventory.detach_bag]，
## 放手走 [method GridInventory.attach_bag]，载荷存在 [member _payload] 里。
## 087（作者定）：**包也能放到地上 / 容器**（列表与自由容器收不下「摆好的一袋」，包进去、内容物脱落到地上），
## **包可以替换包**（压到棋盘上另一个包上：旧包连内容物摘下，内容物到地上、旧包拿在手上，和顶替一件道具同一套感觉）。
class_name DragLayer
extends Control

## 场景里的都在这一组（KEYS-01 找手上拿着东西的那层）
const GROUP := &"drag_layers"

## TECH-FOLD-01：拖着一只普通矩形包时转了一下
signal plain_bag_turned
signal drag_started(uid: int)
signal drag_finished(uid: int, dropped: bool)
## P07-1U：单件从容器里拿起、还没拿走的那一刻（东西还在源容器里）。只是通知，不改拿起流程
signal grab_pending(uid: int)
## 放下时顶出来了东西。[param grabbed] 为真表示那一件已经拿在手上，
## 否则整批都进了 [member stash]。界面拿它写提示。
signal items_displaced(instances: Array, grabbed: bool)
## 包换了朝向放下，依附不上的内容物脱落进了 [member stash]。
signal items_shed(instances: Array)
## 207：按下去的这件扎了根（或它是被扎根钉住的包），没拿起来。宿主拿它给玩家一句（[constant ROOTED_NOTICE]）
signal grab_refused(uid: int)
## 249：在棋盘外（地上）松手，可这一屏不许往地上放（[member drop_filter] 拦了）—— 东西已经弹回原处。宿主拿它说一句为什么
signal drop_refused(uid: int)
## 317 U01：想合成却同时压到别的道具 —— 没挪任何东西，弹回原处；宿主把 [param text] 说出来
signal fuse_refused(text: String)

const ROOTED_NOTICE := "notice.rooted"
## 255：随身之物拿不下来时那一句
const PINNED_NOTICE := "notice.pinned"


## 256：可以挪的随身之物离不开棋盘时那一句（「军功牌不能离开棋盘」）
const PIN_STAYS_NOTICE := "notice.pin_stays"
## 256：包上压着随身之物，包拿不起来
const PIN_BAG_NOTICE := "notice.pin_bag"


## 这一件为什么拿不起来 / 放不出去（[method GridInventory.keeps] 真时）：随身之物一句、扎根一句
static func refused_notice(inv: ItemContainer, uid: int) -> String:
	var inst := inv.get_item(uid) if inv != null else null
	if inst != null and inst.is_staked():
		return UiText.t("notice.staked") % Names.of(inst.def)
	if FoldedGoods.held(inst):
		return UiText.t("pack.folded_stays")
	if inst != null and inv is GridInventory and (inv as GridInventory).vow_keeps(uid) and not (inv as GridInventory).holds(uid):
		return (inv as GridInventory).vow.refusal(inv, inst)     # RULE-RUN-01
	if inst != null and inv is GridInventory and (inv as GridInventory).acts_as_bag(inst.def) and (inv as GridInventory).holds_staked(uid):
		return UiText.t("notice.staked_bag")
	if inst != null and inst.is_pinned() and not inst.is_anchored():
		return UiText.t(PIN_STAYS_NOTICE) % Names.of(inst.def)
	if inst != null and inv is GridInventory and (inv as GridInventory).acts_as_bag(inst.def) and (inv as GridInventory).holds_pinned(uid):
		return UiText.t(PIN_BAG_NOTICE)
	return UiText.t(PINNED_NOTICE if inst != null and inst.is_pinned() else ROOTED_NOTICE)

@export var label_font: Font

## 顶出来一次多于一件时的去处。为空则这类落点直接拒绝 ——
## 宁可这一下不生效，也不能让物品没地方去。
var stash: ItemStash = null
## 「能不能放到那儿」的第二道门（第一道是视图发不发 grab_requested）：`func(inst: ItemInstance, target: ItemContainer) -> bool`，
## 无效 = 哪儿都能放。容器屏用它把没揭示的东西圈在容器里（058 第 5 条：未搜的只能在容器内挪位）
var drop_filter: Callable = Callable()
## 084（作者定）：**棋盘外的空间全都是地上** —— 放手时底下没有任何容器视图，就进 [member stash]（追加在末尾），
## 而不是退回原处。128：登记了铺满屏的 [GroundLayer] 时落点 = 放手点；从地上拿起又放回地上 = 改落点。
## 地上不限大小，所以这一下总能成（被 drop_filter 拦的除外）。
## 一局里的整理面板开它；开局屏（仓库 ↔ 棋盘）不开，那儿放到外面还是退回
var drop_outside_to_stash: bool = false
## 249：顶替顶出两件以上时许不许把它们挤到地上（[member stash]）。战前屏关掉（开战前不丢东西）：这样的落点当放不下
var displace_to_stash: bool = true
## 140 / 175：此刻残影下面那行提示（铸牌压在武器上时的附魔提示；没有 = 空串）。[method update_preview] 算，[method _draw] 画
var drop_hint: String = ""
const HINT_FONT := 13
const HINT_TAG_H := 22.0
## 提示的字色：深绿墨（纸签是浅的）
const HINT_INK := Color("2f6b2a")
var _hint_box: StyleBoxTexture = null
## 175 第三批：铸牌附魔 `func(token: ItemInstance, grid: GridInventory, weapon_uid: int) -> bool` —— 手上是铸牌、压在恰好一件武器上，
## 预览画绿的、残影下面写「附魔：嗜血的长剑」，放手就调它（成了算放下，铸牌被消耗）。不给 = 压上去照常顶替
var enchant_drop: Callable = Callable()

## 314：拖放合成。`func(held: ItemInstance, other: ItemInstance) -> bool` —— 这两件能合（持有方判：配方、锁定、商店未成交）。
## 拿起时所有登记的视图里它判出来的那几件标小锤（视图的 `fuse_marks`），放下 / 取消时收
var fuse_partner: Callable = Callable()
## 314：松手在能合的那件上（格子里正好压着它一件，或地上光标下就是它）：拖拽层先把手上那件放回拿起前的位置、结束这次拖拽，
## 再叫 `func(held: ItemInstance, home: ItemContainer, target: ItemInstance, target_home: ItemContainer, ghost: Rect2) -> void`
## （[param ghost] = 松手那一刻残影的全局矩形，确认窗在那儿画半透明的手上那件）。不给 = 压上去照常顶替
var fuse_drop: Callable = Callable()
## P07-1U：单件拖到格子的合法空位上时问一句要不要在拖动提示里写一行：
## `func(inst: ItemInstance, source: ItemContainer, target: GridInventory, origin: Vector2i, rot: int) -> String`（空串 = 不写）。
## 只读：只在空位放得下的那一支调，交换、合成、附魔、整组、带内容物的包都不调
var drop_note: Callable = Callable()
## QA-Shop-Stack：压在正好一件上、持有方说「这两件不许碰」—— `func(held: ItemInstance, other: ItemInstance) -> String`，
## 非空 = 那句原因：预览标红、松手弹回原处并 [signal fuse_refused] 说出来，不顶替也不合（商店里没成交的同种两摞）
var fuse_veto: Callable = Callable()
## AREA-04：`func(inst: ItemInstance, from: ItemContainer) -> bool`，返回假 = 现在拿不起来，发 [signal grab_refused]。不给 = 都能拿
var grab_filter: Callable = Callable()
var _views: Array[ContainerView] = []

var _inst: ItemInstance = null
var _source: ItemContainer = null
var _src_origin: Vector2i = Vector2i.ZERO
var _src_rot: int = 0
## 源容器是列表时的原行号，取消拖拽要按它插回去
var _src_index: int = -1
## 128：源容器是地上时的原落点
var _src_spot: Vector2 = ItemStash.NO_SPOT
## 198 补充一：从地上拿起时它斜着多少 —— 只在取消（原样放回）时用；放到别处一律从不斜起落
var _src_tilt: float = 0.0
## 162：从棋盘（格子视图）拿起时原来那一格的左上角（全局像素）；拖出去落地从这里飞到放手点。不是从格子拿的为 null
var _src_px: Variant = null
## 抓取点相对物品 origin 的格偏移，拖拽时用它反推落点
var _grab_cell: Vector2i = Vector2i.ZERO
## 249：拿着东西时鼠标最近的几个位置 `{t: 秒, p: 全局像素}`（最多 [constant GroundLayer.THROW_SAMPLES] 个），松手时算手上的速度
var _motion: Array = []
## 139：起拖那块视图的格子边长（基地屏的仓库会放大）。跟手的残影、整块判定按它；吸附到某块视图上时按那块的
var _cell: float = InventoryView.CELL
var _rot: int = 0
## 162 补充二：从地上拿起，放回离原处这么近（像素）以内算「放回原处」（就地，不掉）
const PUT_BACK_PX := 4.0
## 253：光标出了棋盘多少格以内还算吸回棋盘（再远就是地上）
const SNAP_BACK_CELLS := 0.5
## 非空表示正在拖一个带内容物的包，内容为 detach_bag 的载荷
var _payload: Dictionary = {}
## MOD-668：手上这件是被顶出来的 —— 顶它的那一下怎么退回去（[method _swap_point]）；空 = 不是
var _swap: Dictionary = {}
## 手上这件是换了样子才拿起来的（[method grab_reshaped]）：放回原处之前先变回去
var _reshaped: Callable = Callable()
## 402：整组拖（框选了两件以上、按在其中一件上）：`[{inst, origin, rot, off}]`，off = 这件落点 − 领头那件（[member _inst]）落点。
## 空 = 单件。整组只进格子（全都放得进空位才放，不顶替）或整组到地上；别处一律整组弹回
var _group: Array = []
## STACK-01：这一次拖动选了「叠放」（[constant InputKeys.STACK] 切换，放下就清）
var stacking := false


func _ready() -> void:
	add_to_group(GROUP)
	# 空闲时不能挡住下面的容器接收点击
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 50     # 128：残影画在地上（导演那一层盖在各屏上面）的东西之上
	set_process_input(false)


func register_view(view: ContainerView) -> void:
	if _views.has(view):
		return
	_views.append(view)
	view.grab_requested.connect(_on_grab_requested)
	if view is InventoryView:
		(view as InventoryView).box_select = true     # 402：有人接的棋盘才能框选


## 撤销登记（开局屏换角色重造棋盘）
func unregister_view(view: ContainerView) -> void:
	if view.grab_requested.is_connected(_on_grab_requested):
		view.grab_requested.disconnect(_on_grab_requested)
	_views.erase(view)
	if view is InventoryView and is_instance_valid(view):
		(view as InventoryView).box_select = false
		(view as InventoryView).clear_selection()


## 审查 A3：登记过的视图被别人释放了（没撤登记）就从名单里拿掉，不去碰已释放的对象
func _prune_views() -> void:
	for i in range(_views.size() - 1, -1, -1):
		if not is_instance_valid(_views[i]):
			_views.remove_at(i)


func is_dragging() -> bool:
	return _inst != null


## BOOK-01：手里这件是什么；没在拖 = 空
func held_id() -> StringName:
	return _inst.def.id if _inst != null else &""


## 402：正在整组拖
func is_group_drag() -> bool:
	return _inst != null and not _group.is_empty()


## 402：整组拖着的那几件（领头的在内）；没在整组拖 = 空
func group_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for e in _group:
		out.append(e["inst"])
	return out


## 正在拖的这件是从哪个容器拿起来的（没在拖 null）。商店屏靠它认出「这是货架上的商品」（087）
func source() -> ItemContainer:
	return _source if _inst != null else null


## 290：正在拖的是一个装着东西的包（内容物跟着走）。商店屏靠它不让装着东西的包上桌
func carrying_contents() -> bool:
	return _inst != null and not _payload.is_empty()


## 审查 A2：这个拖拽层现在能不能接抓取 —— 在树里、看得见、没停掉。收起（最小化）的叠层藏起来并停用，
## 它的拖拽层不能再从地上抓东西（否则东西挂在藏起来的手里，那一屏一释放就没了）。不在树里（测试）算能
static func is_live(drag: DragLayer) -> bool:
	if drag == null:
		return false
	if not drag.is_inside_tree():
		return true
	return drag.is_visible_in_tree() and drag.can_process()


func _on_grab_requested(view: ContainerView, uid: int, local_pos: Vector2) -> void:
	var from := view.container()
	if is_dragging() or from == null:
		return
	if not is_live(self):
		return     # 审查 A2：藏起来 / 停掉的那一屏不抓
	if view is GroundLayer and (view as GroundLayer).top_drag() != null and (view as GroundLayer).top_drag() != self:
		return     # 128：同一层地接着好几块面板，只有最上面那块抓
	var inst := from.get_item(uid)
	if inst == null:
		return
	if grab_filter.is_valid() and not bool(grab_filter.call(inst, from)):
		grab_refused.emit(uid)
		return
	if from is GridInventory and (from as GridInventory).is_locked(uid):
		grab_refused.emit(uid)     # 207：扎了根的拿不起来（包被钉住同理）
		return
	if view is InventoryView and from is GridInventory:
		var members := (view as InventoryView).group_for(uid)
		if members.size() >= 2:
			_grab_group(view as InventoryView, members, inst, local_pos)     # 402：按在框选的一件上 = 整组拿起
			return

	grab_pending.emit(uid)     # P07-1U
	_src_origin = inst.origin
	_src_rot = inst.rotation
	_rot = inst.kept_rotation() if inst.kept_rotation() >= 0 else inst.rotation     # CARGO-01：掉在地上会转，拿起来还是原来的朝向
	if from is ItemStash and inst.kept_rotation() < 0 and ItemSide.resets_on_ground(inst.def):
		_src_rot = 0
		_rot = 0
	_source = from
	_src_index = -1
	# 先记下「正在拖」再从源容器拿走：源容器发 changed 时 is_dragging() 已经是真 ——
	# 容器屏靠它判「空了是因为拿在手上，还是真的空了」（084：剩最后一件刚点一下屏就关了，就是这一步的顺序错了）
	_inst = inst

	if from is ItemStash:
		# 列表里没有坐标；画在地上的按抓的是哪一格（128），否则一律当作物品的左上角
		_grab_cell = (view as GroundLayer).grab_cell_at(uid, local_pos) if view is GroundLayer else Vector2i.ZERO
		_src_index = (from as ItemStash).index_of(uid)
		_src_spot = (from as ItemStash).spot_of(uid)
		_src_tilt = (from as ItemStash).tilt_of(uid)
		if from.remove(uid) == null:
			_source = null
			_inst = null
			return
	else:
		var grid := from as GridInventory
		_grab_cell = (view as InventoryView).cell_at_local(local_pos) - inst.origin
		_cell = (view as InventoryView).cell_px
		_src_px = (view as InventoryView).global_position + (view as InventoryView).cell_origin_px(inst.origin)
		if grid.is_bag_with_contents(uid):
			_payload = grid.detach_bag(uid)
			if _payload.is_empty():
				_source = null
				_inst = null
				return
		elif grid.remove(uid) == null:
			_source = null
			_inst = null
			return

	set_process_input(true)
	InventoryView.set_focused(_inst, get_tree() if is_inside_tree() else null)     # 作者 10-21：拿起的这件就是点中的那件（地上拿起的也算）
	_mark_partners()
	UiCursor.set_drag(true)     # 157
	_show_footprints(true)
	queue_redraw()
	AudioHub.play(SfxMaterial.pick_cue(_inst.def))     # 206：上手按材质响
	drag_started.emit(uid)


## 402：整组拿起 —— 各件从棋盘上拿走，记下原位（取消时原样放回），领头的是按住的那件
func _grab_group(view: InventoryView, members: Array[int], lead: ItemInstance, local_pos: Vector2) -> void:
	var grid := view.inventory
	_group = []
	for u in members:
		var it := grid.get_item(u)
		if it != null:
			_group.append({"inst": it, "origin": it.origin, "rot": it.rotation, "off": it.origin - lead.origin})
	_src_origin = lead.origin
	_src_rot = lead.rotation
	_rot = lead.rotation
	_source = grid
	_src_index = -1
	_payload = {}
	_grab_cell = view.cell_at_local(local_pos) - lead.origin
	_cell = view.cell_px
	_src_px = view.global_position + view.cell_origin_px(lead.origin)
	_inst = lead     # 同单件：先记「正在拖」再拿走
	grid.begin_batch()
	for e in _group:
		grid.remove((e["inst"] as ItemInstance).uid)
	grid.end_batch()
	set_process_input(true)
	InventoryView.set_focused(_inst, get_tree() if is_inside_tree() else null)
	_mark_partners()
	UiCursor.set_drag(true)
	_show_footprints(true)
	queue_redraw()
	AudioHub.play(SfxMaterial.pick_cue(_inst.def))
	drag_started.emit(_inst.uid)


## 让一件**已经游离**的物品直接上手。顶替时被挤出来的那一件走这条路 ——
## 它此刻不在任何容器里，没有 view 可以「按下」。
##
## [param home] / [param home_rot] 只用于取消时的回退落点，不保证还回得去。
func grab_free(inst: ItemInstance, home: ItemContainer, home_at: Vector2i, home_rot: int,
		grab_cell: Vector2i) -> void:
	if is_dragging() or inst == null or inst.def == null:
		return
	var box := inst.def.shape.size_rotated(inst.rotation)
	_grab_cell = Vector2i(
		clampi(grab_cell.x, 0, maxi(0, box.x - 1)),
		clampi(grab_cell.y, 0, maxi(0, box.y - 1))
	)
	_src_origin = home_at
	_src_rot = home_rot
	_src_index = -1
	_rot = inst.kept_rotation() if inst.kept_rotation() >= 0 else inst.rotation
	_source = home
	_payload = {}
	_inst = inst
	set_process_input(true)
	_mark_partners()
	UiCursor.set_drag(true)     # 157
	_show_footprints(true)
	if is_inside_tree():
		update_preview(pointer())
	queue_redraw()
	AudioHub.play(SfxMaterial.pick_cue(inst.def))     # 206
	drag_started.emit(inst.uid)


## 换个样子再上手：从 [param home] 拿下来，叫 [param reshape]，拿在手上；没放成就叫 [param undo]，照原样放回原处。
## 新样子在原地放不下时用（[method fold_action]）
func grab_reshaped(inst: ItemInstance, home: GridInventory, reshape: Callable, undo: Callable) -> bool:
	if is_dragging() or not is_live(self) or inst == null or home == null or home.get_item(inst.uid) != inst or home.is_locked(inst.uid):
		return false
	if grab_filter.is_valid() and not bool(grab_filter.call(inst, home)):
		grab_refused.emit(inst.uid)
		return false
	var at := inst.origin
	var rot := inst.rotation
	_inst = inst     # 同 [method _on_grab_requested]：先记「正在拖」再拿走
	_source = home
	var taken := home.remove(inst.uid)
	_inst = null
	_source = null
	if taken == null:
		return false
	reshape.call()
	grab_free(inst, home, at, rot, Vector2i.ZERO)
	_reshaped = undo
	return true


## 【折起来】/【展开】那颗按钮；不能折的 = null。原地换得了就原地换，放不下拿在手上让玩家摆。[param after] 原地换完叫（存档、刷新）
func fold_action(box: GridInventory, inst: ItemInstance, after: Callable = Callable()) -> ItemActions.Action:
	if box == null or not WeaponFold.can(inst):
		return null
	var on := not WeaponFold.is_folded(inst.def)
	var act := ItemActions.make(&"half", UiText.t("half.fold" if on else "half.unfold"), func():
		if WeaponFold.turn_in_place(box, inst, on):
			if after.is_valid():
				after.call()
		elif box.vow != null and box.vow.is_set(inst):
			fuse_refused.emit(box.vow.refusal(box, inst))     # 定了不动：拿起来也没处放，说一声就好
		else:
			grab_reshaped(inst, box, WeaponFold.turn.bind(inst, on), WeaponFold.turn.bind(inst, not on)))
	if on:
		act.reason = UiText.t("half.tip")
	return ItemActions.disable(act, refused_notice(box, inst.uid)) if box.is_locked(inst.uid) else act


func _input(event: InputEvent) -> void:
	if not is_dragging():
		return

	if event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative != Vector2.ZERO:
			_pointed = Vector2.INF     # 又用鼠标了
		record_motion(pointer())
		update_preview(pointer())
		queue_redraw()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			drop_at(pointer())
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			# 402 补：手上拿着却没按着左键（被顶出来的那件 [method grab_free]）—— 这一按是「点一下放下」的前半下，
			# 不能漏给下面的棋盘：漏下去会在空格起一个框，而后半下（松开）被上面吃掉，框就一直跟着鼠标
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			cancel()
			get_viewport().set_input_as_handled()     # 099：取消就是取消，别再被容器视图读成「右键奉为主信仰」
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not _over_scroller(pointer()):
			rotate_dragged(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1)     # 277 第 5 条：拖着时滚轮转向，上滚顺时针、下滚逆时针
			get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if InputKeys.is_key_of(event as InputEventKey, InputKeys.ROTATE_CCW):     # 作者 11-27：键走动作，默认 Q 逆时针
			rotate_dragged(-1)
			get_viewport().set_input_as_handled()
		elif InputKeys.is_key_of(event as InputEventKey, InputKeys.ROTATE_CW):     # 默认 E 顺时针
			rotate_dragged(1)
			get_viewport().set_input_as_handled()
		elif InputKeys.is_key_of(event as InputEventKey, InputKeys.STACK):
			toggle_stacking()
			get_viewport().set_input_as_handled()
		elif key == KEY_ESCAPE:
			cancel()
			get_viewport().set_input_as_handled()


## BOARD-SAME-01：键盘、手柄按格走时手停在哪儿（全局坐标；没在用 = [constant Vector2.INF]，照鼠标）
var _pointed := Vector2.INF


func pointer() -> Vector2:
	return _pointed if _pointed.is_finite() else get_global_mouse_position()


## 手挪到 [param global_pos]，落点和残影跟着换，直到鼠标再动
func point_at(global_pos: Vector2) -> void:
	_pointed = global_pos
	update_preview(global_pos)
	queue_redraw()


## 拖拽中转一步：[param step] 为 1 顺时针、-1 逆时针。
##
## 包也能转。内容物不跟着转，仍按原偏移画在残影上 —— 落到新轮廓之外的那些
## 会在放手时脱落到地上，残影上先给它们打好标记，玩家放手前就看得见代价。
func rotate_dragged(step: int = 1) -> void:
	if _inst == null or _inst.def == null or is_group_drag() or _inst.kept_rotation() >= 0:
		return     # 402：整组先不转（待作者定）；CARGO-01：玻璃转不得
	_rot = posmod(_rot + step, 4)
	# 抓取点必须跟着落进新的包围盒，否则旋转后物品会离奇地跳开
	var box := _inst.def.shape.size_rotated(_rot)
	_grab_cell.x = clampi(_grab_cell.x, 0, maxi(0, box.x - 1))
	_grab_cell.y = clampi(_grab_cell.y, 0, maxi(0, box.y - 1))
	AudioHub.play(&"bag.rotate")     # 206
	if BagFold.bag_why(_inst) == "":
		plain_bag_turned.emit()     # TECH-FOLD-01
	# 测试里本控件不在场景树内，取不到鼠标；那时由调用方自行刷新预览
	if is_inside_tree():
		update_preview(pointer())
	queue_redraw()


## STACK-01：选 / 不选「叠放」。没研究、整组、拿着包时没有这一项
func toggle_stacking() -> void:
	if _inst == null or is_group_drag() or not _payload.is_empty() or not _views.any(func(v: ContainerView) -> bool: return v is InventoryView and (v as InventoryView).inventory != null and (v as InventoryView).inventory.stack_quota > 0):
		return
	stacking = not stacking
	if is_inside_tree():
		update_preview(pointer())
	queue_redraw()


## 选了叠放、这儿压着东西：照叠放的规矩看。返回空 = 照平常
func _stack_try(inv: GridInventory, origin: Vector2i) -> Dictionary:
	if inv == null or inv.stack_quota <= 0 or _inst == null or not _payload.is_empty() or inv.acts_as_bag(_inst.def) \
			or (inv.vow != null and not inv.vow.may_place(inv, _inst, origin, _rot)):
		return {}
	var low := []
	var why := BoardStack.why(inv, _inst, origin, _rot, low)
	return {} if low.is_empty() else {"why": why, "low": low[0]}


## 拿在手上的这件压着谁时，影子下面那一行
func _stack_hint(inv: GridInventory, origin: Vector2i, r: Dictionary) -> String:
	var low: ItemInstance = r["low"]
	if not stacking:
		return UiText.t("stack.offer") % [KeyNames.of(InputKeys.STACK), Names.of(low.def)] if r["why"] == "" else ""
	if r["why"] != "":
		var line := UiText.t("stack.why_" + String(r["why"]))
		return line % Names.of(low.def) if "%s" in line else line
	var after := BoardStack.after(inv, _inst, origin, _rot, low)
	return UiText.t("stack.over") % [Names.of(low.def), after[0], low.def.cell_count(), after[1], inv.stack_quota]


## 277 第 5 条：光标下的视图包在一个正露着竖滚动条的滚动区里（仓库长到要滚）—— 滚轮留给滚动，不转向
func _over_scroller(global_pos: Vector2) -> bool:
	var view := view_at(global_pos)
	var n: Node = view
	while n != null:
		if n is ScrollContainer and (n as ScrollContainer).get_v_scroll_bar().visible:
			return true
		n = n.get_parent()
	return false


## 指定全局坐标下的容器视图，没有则返回 null。
## 110：视图包在滚动容器里时，矩形按**当前**全局位置取（滚过之后会变），且被滚动区裁掉的部分不接落点
func view_at(global_pos: Vector2) -> ContainerView:
	_prune_views()
	for view in _views:
		if view is GroundLayer and (view as GroundLayer).fills_screen:
			continue     # 128：铺满屏的地上 = 「棋盘外」，不当落点视图
		if shown(view) and visible_rect(view).has_point(global_pos):
			return view
	return _view_under_footprint(global_pos)


## 作者 12-05「拖到没有包的格子 = 直接掉到地上」（尽量不把操作限死在某块区域）：
## 光标所在那一格在要包的作战棋盘里、却没被包盖着（棋盘内、不是钉住随身之物的格），而这一下又能落地 —— 当成棋盘外松手。
## 拖的是包（或整组里有包）不算：包本来就是往空格上放的
func bagless_cell_at(global_pos: Vector2) -> bool:
	var view := view_at(global_pos)
	if not (view is InventoryView) or _inst == null:
		return false
	var inv := (view as InventoryView).inventory
	if inv == null or not inv.requires_bag:
		return false
	var c := (view as InventoryView).cell_at_global(global_pos)
	if not inv.in_bounds(c) or inv.is_covered(c):
		return false
	if not _drops_outside_to_stash() or not _drop_allowed(stash):
		return false
	if is_group_drag():
		for it in group_items():
			if inv.acts_as_bag(it.def):
				return false
		return _group_ground(null) != null
	if not _payload.is_empty() or inv.acts_as_bag(_inst.def):
		return false
	return _stash_accepts(stash, _inst)


## 落点视图：同 [method view_at]，但没包的格子算棋盘外（地上）
func drop_view_at(global_pos: Vector2) -> ContainerView:
	if bagless_cell_at(global_pos):
		return null
	return view_at(global_pos)


## 视图真的露在外面：自己显示、而且（在场景树里时）祖先也都显示。
## 反馈（开局屏：包或道具放在棋盘左半边吸附不上）：地上那一栏的外框藏起来了，可地上视图自己的 visible 还是 true，
## 停在原处的矩形盖着棋盘左半边，落点全被它截走（地上又不收仓库来的）—— 只看自己的 visible 不够
static func shown(view: Control) -> bool:
	return view.visible and (not view.is_inside_tree() or view.is_visible_in_tree())


## 光标在格子视图外一点、但被拖的东西（按抓取点反推的整块）有一半以上压在视图里：算落在那个视图上（吸附范围）。
## 反馈（开局拖物品：整体对不准，背包在左上角时最明显）：抓着物品的某一格拖向左上角时，光标先出了棋盘边界，
## 物品其实大半还在棋盘上，却被当成「棋盘外」退回去了。
## 253（作者 2026-10-25「道具拿出棋盘外时有时候会吸附在背包界面的边缘，尤其是上缘」）：光标还得离棋盘露出来的那块不超过
## [constant SNAP_BACK_CELLS] 格 —— 抓着长条下端往上拖、光标早出了上沿，不再因为整块还压着一半就钉回第一行
func _view_under_footprint(global_pos: Vector2) -> ContainerView:
	if _inst == null or _inst.def == null:
		return null
	var cells := _inst.def.cells_rotated(_rot)
	if cells.is_empty():
		return null
	var size_ := _inst.def.shape.size_rotated(_rot)
	var rect := Rect2(global_pos - (Vector2(_grab_cell) + Vector2(0.5, 0.5)) * _cell, Vector2(size_) * _cell)
	var best: ContainerView = null
	var best_area := 0.0
	for view in _views:
		if not (view is InventoryView) or not shown(view) or (view as InventoryView).inventory == null:
			continue
		var vis := visible_rect(view)
		if _outside_by(vis, global_pos) > SNAP_BACK_CELLS * (view as InventoryView).cell_px:
			continue
		var hit := vis.intersection(rect)
		var area := hit.size.x * hit.size.y if hit.size.x > 0.0 and hit.size.y > 0.0 else 0.0
		if area * 2.0 > rect.size.x * rect.size.y and area > best_area:
			best = view
			best_area = area
	return best


## 点 [param p] 在矩形 [param r] 外多远（在里面 = 0；按横、竖两向里远的那个）
static func _outside_by(r: Rect2, p: Vector2) -> float:
	return maxf(maxf(r.position.x - p.x, p.x - r.end.x), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0))


## 视图现在露在外面的那块（全局坐标）：自身矩形与所有裁剪祖先（滚动容器）的交集
static func visible_rect(view: Control) -> Rect2:
	var r := view.get_global_rect()
	var p := view.get_parent() as Control
	while p != null:
		if p.clip_contents or p is ScrollContainer:
			r = r.intersection(p.get_global_rect())
		p = p.get_parent() as Control
	return r


## 当前拖拽物在该网格视图中的落点锚点。
## 落点会吸进棋盘边界：整块能放得下就不让它伸出去（光标贴着边或略出边时落在最靠边的那一格）
func target_origin(view: InventoryView, global_pos: Vector2) -> Vector2i:
	var origin := view.cell_at_global(global_pos) - _grab_cell
	if is_group_drag():
		return origin     # 402：整组按格老实算，不往边界里吸（吸了别的几件反而出界）
	var inv := view.inventory
	# 光标还在视图里：老老实实按格算（越界就是越界）；只有光标已出界、靠整块判定才落到这个视图时才吸进边界
	if inv != null and _inst != null and not visible_rect(view).has_point(global_pos) and _inst.def != null:
		var cells := _inst.def.cells_rotated(_rot)
		if not cells.is_empty():
			var span := _inst.def.shape.size_rotated(_rot)
			if span.x <= inv.size.x and span.y <= inv.size.y:
				origin = Vector2i(clampi(origin.x, 0, inv.size.x - span.x), clampi(origin.y, 0, inv.size.y - span.y))
	return origin


## 残影的左上角（本控件内的坐标）。
## 在格子视图上方：**吸附到真正会落下的那一格** —— 放手落在哪、残影就画在哪，和落点高亮重合。
## 反馈（开局拖物品「有时对不准格子」）：以前残影永远让被抓的那一格正压在光标正下方（逐像素跟手），而落点按光标所在的格取整，
## 光标靠近格子边缘时残影与落点相差近半格，看起来就是没对准。不在任何格子视图上方（地上 / 棋盘外）仍然跟手。
## 本控件不在场景树里（测试）时 global_position 就是 position，换算照样成立
func ghost_anchor(global_pos: Vector2) -> Vector2:
	var view := drop_view_at(global_pos)
	if view is InventoryView and (view as InventoryView).inventory != null:
		var grid_view := view as InventoryView
		return grid_view.global_position - global_position + Vector2(target_origin(grid_view, global_pos)) * grid_view.cell_px
	# 光标逐像素跟手：让被抓住的那一格正好压在光标下
	return global_pos - global_position - (Vector2(_grab_cell) + Vector2(0.5, 0.5)) * _cell


## 139：残影按多大的格子画 —— 吸附在某块格子视图上就按那块的，否则按起拖那块的
func ghost_cell(global_pos: Vector2) -> float:
	var view := drop_view_at(global_pos)
	if view is InventoryView and (view as InventoryView).inventory != null:
		return (view as InventoryView).cell_px
	return _cell


## 按指定鼠标位置刷新落点高亮。
##
## 鼠标位置作为入参而不是内部取，是为了让拖拽逻辑能在没有真实输入的
## 测试里被驱动 —— 否则这整块只能靠手工拖拽验证。
## 157：画完预览按「这里能不能放」切光标（可放 / 不可放）
func update_preview(global_pos: Vector2) -> void:
	_seen_at = _views_at()
	_update_preview(global_pos)
	if is_dragging():
		UiCursor.set_drag(true, drop_ok_at(global_pos))


## MOD-665：上次算落点时各块视图停在哪
var _seen_at: Array[Vector2] = []


func _views_at() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for v in _views:
		out.append(v.global_position if is_instance_valid(v) and v.is_inside_tree() else Vector2.INF)
	return out


## MOD-665：拿着东西滚动，鼠标没动、底下的格子却挪了 —— 照新位置重算落点
func _process(_delta: float) -> void:
	if is_dragging() and _views_at() != _seen_at:
		update_preview(pointer())


## 157：在这里松手算不算放下了（不是弹回原处）：棋盘外看会不会到地上（249：也看 [member drop_filter] 许不许），格子看预览是不是绿 / 黄的
func drop_ok_at(global_pos: Vector2) -> bool:
	var target := drop_view_at(global_pos)
	if is_group_drag():
		if target is InventoryView:
			return (target as InventoryView).preview_ok()
		return _group_ground(target) != null
	if target == null:
		return _drops_outside_to_stash() and _drop_allowed(stash)
	if target.container() == null or not _drop_allowed(target.container()):
		return false
	if target is InventoryView:
		return (target as InventoryView).preview_ok()
	if target is GroundLayer and _fuse_target_ground(target as GroundLayer, global_pos) != null:
		return true
	if target is BagRackView:
		return _payload.is_empty() and (target as BagRackView).rack.accepts(_inst.def)     # 225：包架只收空包
	return target is GroundLayer


func _update_preview(global_pos: Vector2) -> void:
	_prune_views()
	if not is_dragging():
		return
	_set_drop_hint("")
	if drop_note.is_valid():
		drop_note.call(_inst, _source, null, Vector2i(-1, -1), _rot)     # P07-L1-21：先告诉宿主「落点换了」，不合法的落点不留上一个预测
	var target := drop_view_at(global_pos)
	for view in _views:
		if view != target:
			view.clear_preview()
	if target == null or target is GroundLayer:
		return     # 128：棋盘外 = 地上，残影跟手，放手在哪就落在哪（不再画插入线）
	if target.container() == null:
		return
	if not _drop_allowed(target.container()):
		target.clear_preview()
		return
	if not (target is InventoryView):
		return     # 157：事件的收获行（背后是地上）只拿不放
	if is_group_drag():
		_preview_group(target as InventoryView, global_pos)
		return

	var grid_view := target as InventoryView
	var inv := grid_view.inventory
	var cells := _inst.def.cells_rotated(_rot)
	var origin := target_origin(grid_view, global_pos)
	grid_view.set_held(_inst.def if _payload.is_empty() else null, _rot)     # 193 §4：落点上画手上这件的格位（摆好的一袋不画）

	if not _payload.is_empty():
		if not inv.requires_bag:
			# 087：自由容器收不下摆好的一袋：包进去、内容物脱落到地上
			var bag: ItemInstance = _payload["bag"]
			var fine := inv.can_place_def(bag.def, origin, _rot, bag.uid) and _can_shed(_payload_items())
			grid_view.set_preview(cells, origin, fine, [], true)
			return
		var report := inv.bag_fit_report(_payload, origin, _rot)
		var fallen: Array = report["fallen"]
		var ok: bool = report["ok"] and _can_shed(fallen)
		if not ok:
			var victim := _replaceable_bag(inv, origin)
			if victim != GridInventory.EMPTY_UID:
				var marked: Array[int] = [victim]
				marked.append_array(_replace_fallen(inv, victim, origin))     # 11-27：会掉出来的那几件一起标
				grid_view.set_preview(cells, origin, true, marked, true)     # 087：替换那个包
				return
		grid_view.set_preview(cells, origin, ok, [], not fallen.is_empty())
		return

	if inv.can_place_item(_inst, origin, _rot):     # QA-Honor-Placement：与松手的 place 同一判断（随身之物自带底板）
		grid_view.set_preview(cells, origin, true)
		if drop_note.is_valid():
			_set_drop_hint(String(drop_note.call(_inst, _source, inv, origin, _rot)))     # P07-1U
		return

	var stack := _stack_try(inv, origin)
	if stacking and not stack.is_empty():     # STACK-01：叠得上是绿的，叠不上红的并说为什么，不顶替
		grid_view.set_preview(cells, origin, stack["why"] == "")
		_set_drop_hint(_stack_hint(inv, origin, stack))
		return

	# 175：手上是铸牌、压在恰好一件武器上 → 附魔（绿的，不算顶替）
	var weapon := _enchant_target(inv, origin)
	if weapon != null:
		grid_view.set_preview(cells, origin, true)
		_set_drop_hint(enchant_hint(_inst, weapon))
		return

	if _fuse_target_grid(inv, origin) != null:
		grid_view.set_preview(cells, origin, true)     # 314：压在能合的那件上 = 合成（绿的，不算顶替；松手先弹确认窗）
		return

	var veto := _veto_grid(inv, origin)
	if veto != "":
		grid_view.set_preview(cells, origin, false)     # QA-Shop-Stack：红的，不顶替
		_set_drop_hint(veto)
		return

	var why := _fuse_blocked(grid_view, origin, global_pos)
	if why != "":
		grid_view.set_preview(cells, origin, false)     # 317 U01：光标在搭档上、却还压着别的 —— 红的，不顶替
		_set_drop_hint(why)
		return

	if inv.acts_as_bag(_inst.def):
		# 087：空包压到另一个包上 = 替换它
		var victim := _replaceable_bag(inv, origin)
		var bag_victims: Array[int] = []     # 11-04：三元式出来的是无类型数组，传进 Array[int] 参数就报错（调试模式下拖包压包会断住）
		if victim != GridInventory.EMPTY_UID:
			bag_victims.append(victim)
			bag_victims.append_array(_replace_fallen(inv, victim, origin))     # 11-27：会掉出来的那几件一起标
		grid_view.set_preview(cells, origin, victim != GridInventory.EMPTY_UID, bag_victims, true)
		return

	# 放不进空位，但地形允许 —— 那就是「压着别人」，可以顶替
	var victims := _displaceable(inv, origin)
	grid_view.set_preview(cells, origin, not victims.is_empty(), victims)
	if not stack.is_empty():
		_set_drop_hint(_stack_hint(inv, origin, stack))


## 402：整组在 [param view] 上的落点预览：几件的占格拼在一起，全放得进空位（且这一屏许放）才绿，否则红
func _preview_group(view: InventoryView, global_pos: Vector2) -> void:
	var inv := view.inventory
	if inv == null:
		return
	var origin := target_origin(view, global_pos)
	var cells: Array[Vector2i] = []
	for e in _group:
		var at: Vector2i = origin + (e["off"] as Vector2i)
		for c in (e["inst"] as ItemInstance).def.cells_rotated(int(e["rot"])):
			cells.append(at + c)
	view.set_held(null, 0)
	view.set_preview(cells, Vector2i.ZERO, _group_fits(inv, origin))


## 402：整组放到 [param inv] 的 [param origin]（领头那件的落点）上 —— 每件都许放，而且一件接一件全放得进空位。
## 在副本上真放一遍：单独问每件放不放得下不够，同组的几件会互相挡（叠着的、守「一样一件」时同名的）
func _group_fits(inv: GridInventory, origin: Vector2i) -> bool:
	for e in _group:
		var it: ItemInstance = e["inst"]
		if not _allowed_for(it, inv) or not inv.can_place_item(it, origin + (e["off"] as Vector2i), int(e["rot"])):     # QA-Honor-Placement：同 place
			return false
	var trial := inv.layout_copy()
	return _group.all(func(e: Dictionary) -> bool: return trial.place((e["inst"] as ItemInstance).layout_copy(), origin + (e["off"] as Vector2i), int(e["rot"])))


## 这一件许不许放到 [param target]：随身的、「拿了就是拿了」的出不去，再问 [member drop_filter]。整组拖时每件都问
func _allowed_for(inst: ItemInstance, target: ItemContainer) -> bool:
	if inst.is_pinned() and target != _source:
		return false     # 256：可以挪的随身之物只在自己的棋盘上挪
	if target != _source and not _home_board(target) and not target.transit and BoardVow.is_kept(inst):
		return false     # RULE-RUN-01：拿了就是拿了
	return not drop_filter.is_valid() or bool(drop_filter.call(inst, target))


## 402：整组松手在 [param target]（null = 棋盘外）会落到哪块地上；落不了 = null
func _group_ground(target: ContainerView) -> ItemStash:
	var dest: ItemStash = null
	if target == null and drop_outside_to_stash:
		dest = stash
	elif target is GroundLayer:
		dest = (target as GroundLayer).stash
	if dest == null or not dest.room_for(_group.size()):
		return null
	for e in _group:
		var it: ItemInstance = e["inst"]
		if not _allowed_for(it, dest) or not dest.accepts(it.def):
			return null
		if it.is_locked_by_player() and _source != dest:
			return null     # 230：锁住的不丢到地上
	return dest


## 402：整组松手。格子：全放得进空位才放（不顶替、不合成、不附魔）；棋盘外 / 地上：整组落地；别处或放不下：整组弹回
func _drop_group(global_pos: Vector2) -> bool:
	var lead := _inst
	var target := drop_view_at(global_pos)
	var dropped := false
	var landed: InventoryView = null
	if target is InventoryView and (target as InventoryView).inventory != null:
		var gv := target as InventoryView
		var inv := gv.inventory
		var origin := target_origin(gv, global_pos)
		if _group_fits(inv, origin):
			dropped = _place_group(inv, origin)
			if dropped:
				landed = gv
	else:
		var dest := _group_ground(target)
		if dest != null:
			var ground := target as GroundLayer if target is GroundLayer else _ground_view()
			var top_left := _release_px(global_pos)
			dest.begin_batch()
			for e in _group:
				var it: ItemInstance = e["inst"]
				it.rotation = int(e["rot"])
				var at := top_left + Vector2(e["off"] as Vector2i) * _cell
				var spot := ground.spot_for_drop(at, it, it.rotation) if ground != null else ItemStash.NO_SPOT
				if dest.insert(it, -1, spot):
					dest.landing_from[it.uid] = at     # 162 补充二：各从自己残影的位置掉下去
				elif not (_source as GridInventory).put_back(it, e["origin"] as Vector2i, int(e["rot"])) and not _source.admit(it):
					push_error("DragLayer: uid %d 落不了地也放不回原位，物品已丢失" % it.uid)
			dest.end_batch()
			dropped = true
	var moved := group_items()
	if not dropped:
		_restore()
		AudioHub.play(&"bag.invalid")
	elif landed != null:
		AudioHub.play(SfxMaterial.place_cue(lead.def))
	var home := _source
	_end_drag()
	# 选中跟着道具走：放进哪块棋盘就在哪块接着选中；弹回原处就还是原来那几件；落了地就不再选中
	if landed != null:
		landed.set_selection(_uids_of(moved))
	elif not dropped:
		for v in _views:
			if v is InventoryView and v.container() == home:
				(v as InventoryView).set_selection(_uids_of(moved))
	drag_finished.emit(lead.uid, dropped)
	return dropped


## 整组放进格子：有一件没放成就全部拿回手上（随后整组弹回），返回假
func _place_group(inv: GridInventory, origin: Vector2i) -> bool:
	var done: Array[ItemInstance] = []
	inv.begin_batch()
	for e in _group:
		var it: ItemInstance = e["inst"]
		if inv == _source:
			it.container_id = inv.id     # 099：同一块棋盘里挪位置不算重新置入
		if not inv.place(it, origin + (e["off"] as Vector2i), int(e["rot"])):
			for put in done:
				inv.remove(put.uid)
			break
		done.append(it)
	inv.end_batch()
	return done.size() == _group.size()


static func _uids_of(items: Array[ItemInstance]) -> Array[int]:
	var out: Array[int] = []
	for it in items:
		out.append(it.uid)
	return out


## 立着规矩的那块作战棋盘
static func _home_board(c: ItemContainer) -> bool:
	return c is GridInventory and (c as GridInventory).vow != null


## 松手没放成，是不是规矩拦的；是就说一句。拿着「拿了就是拿了」的往外放、定了的往别处挪、同名的第二件往里放
func _vow_says(target: ContainerView, inst: ItemInstance) -> String:
	var to: ItemContainer = target.container() if target != null else stash
	if to is GridInventory and (to as GridInventory).vow != null:
		var why := (to as GridInventory).vow.refusal(to, inst)
		return why if not BoardVow.is_kept(inst) else ""
	return UiText.t("rule.stop_no_drop") % Names.of(inst.def) if to != null and to != _source and not to.transit and BoardVow.is_kept(inst) else ""


func _drop_allowed(target: ItemContainer) -> bool:
	return _inst == null or _allowed_for(_inst, target)


## 现在这一下放到外面会不会到地上（开着开关、有地上）。带东西的包也行（087）：包和内容物都进去
func _drops_outside_to_stash() -> bool:
	return drop_outside_to_stash and stash != null and _inst != null


## 载荷里除了包本身的全部实例：内容物 + 跨包的（087：包进列表 / 自由容器时它们脱落到地上）
func _payload_items() -> Array:
	var out: Array = []
	if _payload.is_empty():
		return out
	out.append_array(_payload.get("contents", []))
	for sd in _payload.get("straddlers", []):
		out.append((sd as Dictionary)["inst"])
	return out


## 087：手上这个包放到这儿会替换掉哪个包。条件：新包每一格在界内、不是禁用格；压到的包恰好一个（不是自己）；
## 压到的普通道具全是那个包的内容物 / 跨包物（别的包里的东西不能被压）；那个包的东西有地方去（地上）。不能替换返回 EMPTY_UID
func _replaceable_bag(inv: GridInventory, origin: Vector2i) -> int:
	if _inst == null or _inst.def == null or not inv.acts_as_bag(_inst.def):
		return GridInventory.EMPTY_UID
	var victim := GridInventory.EMPTY_UID
	var pressed: Array[int] = []
	for c in _inst.def.cells_rotated(_rot):
		var p := origin + c
		if not inv.in_bounds(p) or inv.is_blocked(p):
			return GridInventory.EMPTY_UID
		var owner_ := inv.bag_at(p)
		if owner_ != GridInventory.EMPTY_UID and owner_ != _inst.uid:
			if victim == GridInventory.EMPTY_UID:
				victim = owner_
			elif victim != owner_:
				return GridInventory.EMPTY_UID     # 压着两个包：不替换
		var item := inv.cell_uid(p)
		if item > GridInventory.EMPTY_UID and item != owner_ and item != _inst.uid and not pressed.has(item):
			pressed.append(item)
	if victim == GridInventory.EMPTY_UID:
		return GridInventory.EMPTY_UID
	# 11-30（作者）：包里有锁住的（【基石】、扎根、随身之物）也能换 —— 只要新包按原位容得下它们，
	# 它们留在原位转到新包上；容不下的 [method GridInventory.replace_bag_plan] 拒绝。包自己钉住的照旧不换
	var belongs := inv.packed_in(victim)
	belongs.append_array(inv.straddlers_of(victim))
	for item in pressed:
		if not belongs.has(item):
			return GridInventory.EMPTY_UID
	# 11-27（作者）：新包放得下的旧东西原位留下，只有掉出来的那些要有地方去（地上）
	var plan := inv.replace_bag_plan(victim, _inst, _payload, origin, _rot)
	if not plan["ok"]:
		return GridInventory.EMPTY_UID
	var falling := (plan["fallen"] as Array).size() + (plan["carried_fallen"] as Array).size()
	if falling > 0 and (stash == null or not stash.room_for(falling)):
		return GridInventory.EMPTY_UID
	return victim


## 11-27：手上的包替换 [param victim] 时，旧包里会掉出来的那几件（预览上标红给玩家看）
func _replace_fallen(inv: GridInventory, victim: int, origin: Vector2i) -> Array[int]:
	var out: Array[int] = []
	var plan := inv.replace_bag_plan(victim, _inst, _payload, origin, _rot)
	for it in plan["fallen"]:
		out.append((it as ItemInstance).uid)
	return out


## 087：用手上的包替换 [method _replaceable_bag] 找到的那个；旧包拿在手上（作为顶替的那一件）。
## 11-27（作者）：旧包里的东西新包按原位放得下的就留着不动（[method GridInventory.replace_bag]），
## 放不下的与新包自己掉的跨包物到地上。失败时容器原样不动
func _drop_replacing_bag(inv: GridInventory, at: Vector2i) -> Dictionary:
	var failed := {"ok": false, "victims": []}
	var victim_uid := _replaceable_bag(inv, at)
	if victim_uid == GridInventory.EMPTY_UID:
		return failed
	var res := inv.replace_bag(victim_uid, _inst, _payload, at, _rot)
	if not res["ok"]:
		return failed
	var shed: Array = res["shed"]
	if not shed.is_empty():
		if stash == null or not _admit_all(stash, shed):
			push_error("DragLayer: 被替换的包里的东西放不到地上")
		else:
			items_shed.emit(shed)
	return {"ok": true, "victims": [res["old"]]}


## 128：登记过的、铺满屏画 [member stash] 的那层地（没有就 null：放到外面就自动找空处）
func _ground_view() -> GroundLayer:
	for view in _views:
		if view is GroundLayer and (view as GroundLayer).fills_screen and (view as GroundLayer).stash == stash:
			return view
	return null


## 162 补充二：松手那一刻残影的左上角（全局像素）—— 掉落的起点
func _release_px(global_pos: Vector2) -> Vector2:
	return global_pos - (Vector2(_grab_cell) + Vector2(0.5, 0.5)) * _cell


## 249：记一个鼠标位置（拿着东西时每次移动；[param t_sec] 不给 = 现在）。只留最近的 [constant GroundLayer.THROW_SAMPLES] 个
func record_motion(global_pos: Vector2, t_sec: float = -1.0) -> void:
	var now := t_sec if t_sec >= 0.0 else Time.get_ticks_usec() / 1000000.0
	_motion.append({"t": now, "p": global_pos})
	while _motion.size() > GroundLayer.THROW_SAMPLES:
		_motion.pop_front()


## 249：松手那一刻手上的速度（全局像素 / 秒）：最近 [constant GroundLayer.THROW_WINDOW_SEC] 秒里最早那个样本到松手点的位移 ÷ 时间。
## 窗口里没有样本（停住了才放手）= 零
func release_velocity(global_pos: Vector2, t_sec: float = -1.0) -> Vector2:
	var now := t_sec if t_sec >= 0.0 else Time.get_ticks_usec() / 1000000.0
	for sample in _motion:
		var dt := now - float(sample["t"])
		if dt <= GroundLayer.THROW_WINDOW_SEC + 0.000001:
			return (global_pos - (sample["p"] as Vector2)) / dt if dt >= 0.01 else Vector2.ZERO
	return Vector2.ZERO


## 249：甩到地上的这件带着多快落地（手上的速度 × 密度因子）写进 [param target] 的 [member ItemStash.landing_vel]；就地放回（单击）不写
func _note_throw(target: ItemStash, inst: ItemInstance, global_pos: Vector2) -> void:
	var vel := release_velocity(global_pos) * GroundLayer.throw_factor(inst.def)
	if vel != Vector2.ZERO:
		target.landing_vel[inst.uid] = vel


## 从地上拿起又放回差不多原处、没转（单击一下）：就地落下，不往下掉 —— 否则紧跟的双击落空
func _put_back(spot: Vector2) -> bool:
	if not (_source is ItemStash) or _rot != _src_rot or not ItemStash.has_spot_value(_src_spot) or not ItemStash.has_spot_value(spot):
		return false
	var g := _ground_view()
	var scale_ := g.size if g != null else Vector2.ONE * 1000.0
	return ((spot - _src_spot) * scale_).length() < PUT_BACK_PX


## 128：放手在 [param global_pos]，这件在地 [param ground] 上落在哪（没有地 = [constant ItemStash.NO_SPOT]）
func _drop_spot(ground: GroundLayer, global_pos: Vector2, inst: ItemInstance) -> Vector2:
	if ground == null:
		return ItemStash.NO_SPOT
	var top_left := global_pos - (Vector2(_grab_cell) + Vector2(0.5, 0.5)) * _cell
	return ground.spot_for_drop(top_left, inst, _rot)


## 这件东西能不能进这个列表。列表没有坐标，装不下「包 + 各内容物的相对位置」——
## 087 作者定：包照样能进，内容物打散成各一行（脱落）；要整袋带着走就放回棋盘
func _stash_accepts(target: ItemStash, inst: ItemInstance) -> bool:
	if target == null or inst == null or inst.def == null:
		return false
	if not target.accepts(inst.def):
		return false
	if inst.is_locked_by_player() and _source != target:
		return false     # 230：锁住的不丢到地上（地上拿起来挪位置照旧）
	# 087：带东西的包也能进列表 —— 包一行、内容物各一行（打散），得都装得下
	return target.room_for(1 + _payload_items().size())


## 在指定位置放手。返回是否成功落入某个容器（否则已退回源容器）。
func drop_at(global_pos: Vector2) -> bool:
	if not is_dragging():
		return false
	if is_group_drag():
		return _drop_group(global_pos)
	var inst := _inst
	var dropped := false
	var target := drop_view_at(global_pos)
	# 256：可以挪的随身之物往棋盘外放 —— 弹回原处之后借 [signal grab_refused] 让宿主说一句「不能离开棋盘」
	var pin_out := inst.is_pinned() and (target == null or target.container() != _source)
	var vow_says := _vow_says(target, inst)

	# 顶替留到本次拖拽收尾之后再处理：被顶出来的那一件要接着上手，
	# 而上手的前提是当前这一次已经彻底结束
	var pending: Array = []
	var home: ItemContainer = null
	var swap_point := {}     # MOD-668：顶替之前的样子

	# 314：松手在能合的那件上（地上光标下 / 格子里正好压着它）：先放回原处，再交给持有方开确认窗
	var ground := target as GroundLayer if target is GroundLayer else (_ground_view() if target == null else null)
	var on_ground := _fuse_target_ground(ground, global_pos) if ground != null else null
	if on_ground != null:
		return _begin_fuse(on_ground, ground.stash, global_pos)
	if target is InventoryView and (target as InventoryView).inventory != null and _drop_allowed(target.container()):
		var gv := target as InventoryView
		var at0 := target_origin(gv, global_pos)
		var stack := _stack_try(gv.inventory, at0) if stacking else {}
		if not stack.is_empty() and not gv.inventory.can_place_item(inst, at0, _rot):     # STACK-01：选了叠放就只叠，不顶替、不合成
			if gv.inventory == _source:
				inst.container_id = gv.inventory.id     # 099：同一块棋盘里挪位置不算重新置入
			if stack["why"] != "" or not BoardStack.put(gv.inventory, inst, at0, _rot, true):
				_restore()
				AudioHub.play(&"bag.invalid")
				_end_drag()
				drag_finished.emit(inst.uid, false)
				return false
			AudioHub.play(SfxMaterial.place_cue(inst.def))
			_end_drag()
			drag_finished.emit(inst.uid, true)
			return true
		if not gv.inventory.can_place_item(inst, at0, _rot) and _enchant_target(gv.inventory, at0) == null:     # QA-Honor-Placement：同 place
			var under := _fuse_target_grid(gv.inventory, at0)
			if under != null:
				return _begin_fuse(under, gv.inventory, global_pos)
			var why := _veto_grid(gv.inventory, at0)
			if why == "":
				why = _fuse_blocked(gv, at0, global_pos)
			if why != "":
				_restore()
				AudioHub.play(&"bag.invalid")
				_end_drag()
				drag_finished.emit(inst.uid, false)
				fuse_refused.emit(why)
				return false

	# 249：棋盘外（地上）松手、这一屏却不许往地上放 —— 弹回原处之后告诉宿主
	var refused := target == null and _drops_outside_to_stash() and not _drop_allowed(stash)
	if target != null and not _drop_allowed(target.container()):
		target = null     # 那儿不许放：当没放，退回源容器
	elif target == null and _drops_outside_to_stash() and _drop_allowed(stash) and _stash_accepts(stash, inst):
		# 棋盘外的空间全都是地上（084 / 128）：落点 = 放手点；从地上拿起又放回地上 = 改落点（列表里的行不变）；
		# 没有铺满屏的地层（测试）时，地上来的放回原处，别处来的追加在末尾、自动找空处
		var spot := _drop_spot(_ground_view(), global_pos, inst)
		if _source == stash and ItemStash.has_spot_value(spot):
			dropped = stash.insert(inst, _src_index, spot)
			if not dropped:
				_restore()
		elif _source == stash:
			_restore()
		else:
			var loose := _payload_items()
			dropped = _admit_with_payload(stash, inst, -1, spot)
			home = stash
			if dropped:
				_land_from(stash, loose, global_pos)     # 134：脱落的内容物从放手点落下
		if dropped:
			# 162 补充二（作者定）：从松手那一刻残影的位置竖直往下掉（地层改落点与朝向）；地上拿起又原样放回（单击）= 就地，不掉
			inst.rotation = _rot
			if _put_back(spot):
				stash.landing_from[inst.uid] = true
			else:
				stash.landing_from[inst.uid] = _release_px(global_pos)
			if not _put_back(spot):
				_note_throw(stash, inst, global_pos)     # 249：手上带着速度就甩出去
		if _source == stash or dropped:
			if not dropped:
				AudioHub.play(&"bag.invalid")     # 206：落到地上那一声在落稳时（GroundLayer）
			_end_drag()
			drag_finished.emit(inst.uid, dropped)
			return dropped
	if target is GroundLayer:
		# 一块地（开局屏、沙盒）：落在放手点
		var gl := target as GroundLayer
		var at_spot := _drop_spot(gl, global_pos, inst)
		if _stash_accepts(gl.stash, inst):
			if _source == gl.stash:
				dropped = gl.stash.insert(inst, _src_index, at_spot)
			else:
				dropped = _admit_with_payload(gl.stash, inst, -1, at_spot)
		if dropped:
			home = gl.stash
			inst.rotation = _rot
			if _source == gl.stash and _put_back(at_spot):     # 162 补充二：同上
				gl.stash.landing_from[inst.uid] = true
			else:
				gl.stash.landing_from[inst.uid] = _release_px(global_pos)
			if gl.stash.landing_from[inst.uid] is Vector2:
				_note_throw(gl.stash, inst, global_pos)     # 249
	elif target is BagRackView and (target as BagRackView).rack != null:
		# 225：包架只收空包（带东西的包先把东西拿下来）；从包架拿起又放回 = 原样
		var rack := (target as BagRackView).rack
		if _payload.is_empty() and rack.accepts(inst.def):
			dropped = rack.insert(inst, _src_index if _source == rack else -1)
		if dropped:
			home = rack
	elif target is InventoryView and (target as InventoryView).inventory != null:     # 157：别的列表视图（事件的收获行）不是落点
		var grid_view := target as InventoryView
		var at := target_origin(grid_view, global_pos)
		# 099（作者定）：落回同一个容器不算「从别处置入」—— 置入顺序只由 reseat 改（见下），
		# 这样普通道具在棋盘内挪位置不再刷信力，取消拖拽也不会切信仰
		var back_home := grid_view.inventory == _source
		if back_home:
			inst.container_id = grid_view.inventory.id
		if not _payload.is_empty():
			dropped = _drop_bag(grid_view.inventory, at)
			if not dropped and grid_view.inventory.requires_bag:
				swap_point = _swap_point(grid_view.inventory)
				var swap := _drop_replacing_bag(grid_view.inventory, at)     # 087：包替换包
				dropped = swap["ok"]
				pending = swap["victims"]
		elif grid_view.inventory.place(inst, at, _rot):
			dropped = true
		elif _enchant_target(grid_view.inventory, at) != null:
			# 175：铸牌压到武器上 = 附魔（铸牌被消耗，不再落到任何容器里）
			dropped = bool(enchant_drop.call(inst, grid_view.inventory, _enchant_target(grid_view.inventory, at).uid))
			back_home = false
		elif grid_view.inventory.acts_as_bag(inst.def):
			swap_point = _swap_point(grid_view.inventory)
			var swap2 := _drop_replacing_bag(grid_view.inventory, at)     # 087：空包替换包
			dropped = swap2["ok"]
			pending = swap2["victims"]
		else:
			# 「顶成功但一件没顶到」不可能发生（放不进空位才会走到这儿），
			# 但成败不能靠数组空不空来推断 —— 那是把不变式当接口用。
			swap_point = _swap_point(grid_view.inventory)
			var outcome := _drop_displacing(grid_view.inventory, inst, at)
			dropped = outcome["ok"]
			pending = outcome["victims"]
			if dropped and pending.size() >= 2 and stash != null:
				# 134：顶到地上的那几件从它们原来那一格落过来
				for v in pending:
					var vi := v as ItemInstance
					if stash.has_item(vi.uid):
						stash.landing_from[vi.uid] = grid_view.global_position + grid_view.cell_origin_px(vi.origin)
		if dropped:
			home = grid_view.inventory

	if not dropped:
		_restore()
		AudioHub.play(&"bag.invalid")     # 206：放不下、退回原处（Esc / 右键取消走 [method cancel]，不响）
	elif target is InventoryView or target is BagRackView:
		AudioHub.play(SfxMaterial.place_cue(inst.def))     # 206：放进棋盘按材质响；放到地上的那一声在落稳时（225：挂上包架同一声）

	_end_drag()
	drag_finished.emit(inst.uid, dropped)
	if refused and not dropped:
		drop_refused.emit(inst.uid)
	if pin_out and not dropped:
		grab_refused.emit(inst.uid)
	elif vow_says != "" and not dropped:
		fuse_refused.emit(vow_says)     # RULE-RUN-01

	if not pending.is_empty():
		_settle_displaced(pending, home, global_pos)
		if is_dragging():
			_swap = swap_point
	return dropped


## 放下一个包（可能带着内容物、可能换了朝向）。脱落的内容物到地上；
## 没地方安置就整件事不成立，容器原样不动。
func _drop_bag(inv: GridInventory, at: Vector2i) -> bool:
	if not inv.requires_bag:
		# 087：自由容器（战利品箱、出售区……）收不下摆好的一袋：包当普通物品放进去，内容物脱落到地上
		var bag: ItemInstance = _payload["bag"]
		var loose := _payload_items()
		if not inv.can_place_def(bag.def, at, _rot, bag.uid) or not _can_shed(loose):
			return false
		if not inv.place(bag, at, _rot):
			return false
		if not loose.is_empty():
			if not _admit_all(stash, loose):
				inv.remove(bag.uid)
				return false
			items_shed.emit(loose)
		return true
	var report := inv.bag_fit_report(_payload, at, _rot)
	var fallen: Array = report["fallen"]
	if not report["ok"] or not _can_shed(fallen):
		return false
	var result := inv.attach_bag_shedding(_payload, at, _rot)
	if not result["ok"]:
		return false
	var shed: Array = result["fallen"]
	if shed.is_empty():
		return true
	if not _admit_all(stash, shed):
		# 预览刚说过塞得下，走到这里说明地上在别处被动过。绝不能让东西悬着：
		# 把包连同还在里面的东西摘回来，脱落的也一并塞回载荷，整件事作废。
		push_error("DragLayer: 脱落的内容物放不到地上，整件事作废")
		# 原载荷里每一件的引用都还在（脱落的从没被放下，其余的这一下摘回来），
		# 之后 _restore 用它整体放回原处即可
		inv.detach_bag((_payload["bag"] as ItemInstance).uid)
		return false
	items_shed.emit(shed)
	return true


## 脱落的这几件有没有地方去。为空就不需要地方。
func _can_shed(fallen: Array) -> bool:
	if fallen.is_empty():
		return true
	return stash != null and stash.room_for(fallen.size())


## 314：拖着的这件压到这个位置上正好压着一件、且两件能合吗。返回被压的那件；没有 null（带东西的包不合）
func _fuse_target_grid(inv: GridInventory, origin: Vector2i) -> ItemInstance:
	if _inst == null or not _payload.is_empty() or not fuse_partner.is_valid() or not fuse_drop.is_valid() or inv == null:
		return null
	var under := inv.displaced_by(_inst.def, origin, _rot, _inst.uid)
	if under.size() != 1:
		return null
	var b := inv.get_item(int(under[0]))
	return b if b != null and bool(fuse_partner.call(_inst, b)) else null


## QA-Shop-Stack：压在正好一件上、持有方不许这两件碰（[member fuse_veto]）。返回原因；没有空串
func _veto_grid(inv: GridInventory, origin: Vector2i) -> String:
	if _inst == null or not _payload.is_empty() or not fuse_veto.is_valid() or inv == null:
		return ""
	var under := inv.displaced_by(_inst.def, origin, _rot, _inst.uid)
	if under.size() != 1:
		return ""
	var b := inv.get_item(int(under[0]))
	return String(fuse_veto.call(_inst, b)) if b != null else ""


## 317 U01：光标停在能合的搭档上、拖着的这件却压了不止一件 —— 是想合成，不按顶替处理。
## 返回要说的那句（压到两件搭档 / 还压到别的）；不是这种情况返回空
func _fuse_blocked(gv: InventoryView, origin: Vector2i, global_pos: Vector2) -> String:
	if _inst == null or not _payload.is_empty() or not fuse_partner.is_valid() or not fuse_drop.is_valid() or gv == null or gv.inventory == null:
		return ""
	var inv := gv.inventory
	var under := inv.displaced_by(_inst.def, origin, _rot, _inst.uid)
	if under.size() < 2:
		return ""
	var aim := inv.cell_uid(gv.cell_at_global(global_pos))
	var partners := 0
	var aimed := false
	for raw in under:
		var b := inv.get_item(int(raw))
		if b != null and bool(fuse_partner.call(_inst, b)):
			partners += 1
			aimed = aimed or b.uid == aim
	if not aimed:
		return ""
	return UiText.t("fuse.two_partners" if partners >= 2 else "fuse.overlap")


## 314：地上光标下那一件和手上这件能合吗。返回它；没有 null
func _fuse_target_ground(ground: GroundLayer, global_pos: Vector2) -> ItemInstance:
	if ground == null or ground.stash == null or _inst == null or not _payload.is_empty() or not fuse_partner.is_valid() or not fuse_drop.is_valid():
		return null
	var uid := ground.uid_at_local(ground.get_global_transform().affine_inverse() * global_pos)
	var b := ground.stash.get_item(uid) if uid >= 0 else null
	return b if b != null and b != _inst and bool(fuse_partner.call(_inst, b)) else null


## 314：手上这件放回原处、结束拖拽，交给持有方开确认窗。返回 false（这一下没有放下）
func _begin_fuse(target: ItemInstance, target_home: ItemContainer, global_pos: Vector2) -> bool:
	var inst := _inst
	var home := _source
	var cell := ghost_cell(global_pos)
	var ghost := Rect2(get_global_transform() * ghost_anchor(global_pos), Vector2(inst.def.shape.size_rotated(_rot)) * cell)
	_restore()
	_end_drag()
	drag_finished.emit(inst.uid, false)
	fuse_drop.call(inst, home, target, target_home, ghost)
	return false


## 314：拿起一件时，登记的视图里能和它合的那几件标小锤（[member fuse_partner]）；手上空了 = 全收
func _mark_partners() -> void:
	for view in _views:
		if not ("fuse_marks" in view):
			continue
		var marks := {}
		var c := view.container()
		if _inst != null and _payload.is_empty() and _group.is_empty() and fuse_partner.is_valid() and c != null:
			for raw in c.items():
				var b := raw as ItemInstance
				if b != null and b.uid != _inst.uid and bool(fuse_partner.call(_inst, b)):
					marks[b.uid] = true
		view.set("fuse_marks", marks)


## 175：拖着的铸牌压到这个位置上会正好压着一件武器吗。返回那件武器；没有 null
func _enchant_target(inv: GridInventory, origin: Vector2i) -> ItemInstance:
	if _inst == null or not _payload.is_empty() or not enchant_drop.is_valid() or not Forge.is_token(_inst) or inv == null:
		return null
	var under := inv.displaced_by(_inst.def, origin, _rot, _inst.uid)
	if under.size() != 1:
		return null
	var b := inv.get_item(int(under[0]))
	if b == null or not Forge.accepts(b) or not inv.shared_cells(b.uid).is_empty():     # STACK-01：垫在下面的不能附魔（附了就不能垫了）
		return null
	if fuse_veto.is_valid() and String(fuse_veto.call(_inst, b)) != "":
		return null     # QA-Shop-Enchant：持有方不许（没成交）—— 不附魔，交给 [method _veto_grid] 标红、弹回
	return b


## 175：「附魔：嗜血的长剑」（武器原有的附魔被覆盖时再写一句）
static func enchant_hint(token: ItemInstance, weapon: ItemInstance) -> String:
	var ench := Forge.enchant_of(token)
	var text := UiText.t("bag.enchant") % [Forge.prefix(ench), Names.of(weapon.def)]
	if not Forge.enchant_of(weapon).is_empty():
		text += UiText.t("bag.enchant_replace") % Forge.prefix(Forge.enchant_of(weapon)).trim_suffix("的").strip_edges()     # en prefixes end with a space
	return text


## 226 批三：附魔提示写在纸签上（地图墨路签那张 `map/tag_paper`），左上角在 [param at]，跟着残影走
func _draw_hint_tag(at: Vector2, font: Font) -> void:
	var tw := font.get_string_size(drop_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_FONT).x
	var box := Rect2(at, Vector2(tw + 16.0, HINT_TAG_H))
	if _hint_box == null:
		_hint_box = UiTheme.art_box(UiTheme.ART_MAP_TAG)
	if _hint_box != null:
		draw_style_box(_hint_box, box)
	draw_string(font, Vector2(box.position.x + 8.0, box.position.y + HINT_TAG_H * 0.5 + HINT_FONT * 0.36), drop_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_FONT, HINT_INK)


func _set_drop_hint(text: String) -> void:
	if drop_hint != text:
		drop_hint = text
		queue_redraw()


## 顶替式放下。返回 [code]{"ok": bool, "victims": Array}[/code]；
## 失败时容器保持原样。
func _drop_displacing(inv: GridInventory, inst: ItemInstance, at: Vector2i) -> Dictionary:
	var failed := {"ok": false, "victims": []}
	if _displaceable(inv, at).is_empty():
		return failed

	# 原位先记下来。remove 不清 origin，但依赖那个残值等于依赖实现细节 —— 显式抄一份。
	var homes := {}
	for uid in inv.displaced_by(inst.def, at, _rot, inst.uid):
		var v := inv.get_item(uid)
		if v != null:
			homes[uid] = [v.origin, v.rotation]

	inv.begin_batch()     # 成没成定下来才整理：中途整理会擦掉手上这件「压着谁」的记号，退不回原位
	var victims = inv.place_displacing(inst, at, _rot)
	if victims == null:
		inv.end_batch()
		return failed
	# 多于一件：全部到地上，进不去就整件事作废。
	# 只塞进去一半、另一半留在手上，玩家根本追不过来。
	if victims.size() < 2 or (stash != null and displace_to_stash and _admit_all(stash, victims)):
		inv.end_batch()
		return {"ok": true, "victims": victims}

	inv.remove(inst.uid)
	for v in victims:
		var h: Array = homes[(v as ItemInstance).uid]
		if not inv.place(v, h[0], h[1]) and not inv.put_back(v, h[0], h[1]):
			push_error("DragLayer: uid %d 放不回原位，物品已丢失" % (v as ItemInstance).uid)
	inv.end_batch()
	return failed


## 安置被顶出来的物品：一件就直接拿在手上，多于一件已经在地上了。
##
## 「一件就上手」是因为那几乎总是接下来要挪的东西 —— 顶掉它再去地上翻出来，
## 中间那两下纯属多余。
func _settle_displaced(victims: Array, home: ItemContainer, global_pos: Vector2) -> void:
	if victims.size() == 1:
		var v := victims[0] as ItemInstance
		var view := view_at(global_pos)
		var cell := v.origin
		if view is InventoryView:
			cell = (view as InventoryView).cell_at_global(global_pos)
		grab_free(v, home, v.origin, v.rotation, cell - v.origin)
		AudioHub.play(&"bag.bump")     # 206：顶出一批响一声
		items_displaced.emit(victims, true)
		return
	AudioHub.play(&"bag.bump")
	items_displaced.emit(victims, false)


## 顶出来之后界面写的那一句（[signal items_displaced] 的两种情况）：一件已经拿在手上，多件都到了地上
static func displaced_text(instances: Array, grabbed: bool) -> String:
	var names: Array[String] = []
	for inst in instances:
		var item := inst as ItemInstance
		names.append(Names.of(item.def) if item.def != null else "?")
	return UiText.t("bag.displaced_one") % names[0] if grabbed else UiText.t("bag.displaced_many") % [names.size(), UiText.t("tip.list_sep").join(names)]


## 这个落点能顶掉哪些：地形得允许，且确实压着别人。
## 多于一件时还要有地方安置，否则不算可顶 —— 预览就该是红的，不该给出做不到的承诺。
func _displaceable(inv: GridInventory, origin: Vector2i) -> Array[int]:
	var none: Array[int] = []
	if _inst == null or not _payload.is_empty():
		return none
	if not inv.terrain_allows(_inst.def, origin, _rot):
		return none
	var victims := inv.displaced_by(_inst.def, origin, _rot, _inst.uid)
	if victims.size() >= 2 and (stash == null or not displace_to_stash or not stash.room_for(victims.size())):
		return none
	if inv.any_locked(victims) or victims.any(inv.vow_keeps):
		return none     # 207：扎了根的顶不动
	if inv.vow != null and not inv.vow.may_place(inv, _inst, origin, _rot):
		return none
	for v in victims:
		var vi := inv.get_item(v)
		if vi != null and vi.is_pinned():
			return none     # 256：随身之物不被顶（顶出来就可能落到地上）
	return victims


## 087：把手上的东西放进列表：包在 [param at] 行（-1 = 末尾）、落点 [param spot]（128），带着的内容物打散追加在后面（自动找空处）。
## 有一件放不下就整件事作废
func _admit_with_payload(dest: ItemStash, inst: ItemInstance, at: int, spot: Vector2 = ItemStash.NO_SPOT) -> bool:
	var loose := _payload_items()
	if not dest.room_for(1 + loose.size()):
		return false
	if not dest.insert(inst, at, spot):
		return false
	if loose.is_empty():
		return true
	if not _admit_all(dest, loose):
		dest.remove(inst.uid)
		return false
	items_shed.emit(loose)
	return true


## 134：这几件（已经在地上）从放手点附近落下
static func _land_from(dest: ItemStash, items: Array, global_pos: Vector2) -> void:
	for it in items:
		var inst := it as ItemInstance
		if inst != null and dest.has_item(inst.uid):
			dest.landing_from[inst.uid] = global_pos - Vector2.ONE * InventoryView.CELL * 0.5


## 整批塞进目标容器：有一件放不下就整批退回。
static func _admit_all(dest: ItemContainer, items: Array) -> bool:
	dest.begin_batch()
	var done: Array[ItemInstance] = []
	for it in items:
		if dest.admit(it):
			done.append(it)
			continue
		for placed in done:
			dest.remove(placed.uid)
		dest.end_batch()
		return false
	dest.end_batch()
	return true


## 放弃本次拖拽，物品退回源容器。
## 审查 A2：拿着东西的时候这一层被藏起来（收起最小化）或离开场景树（那一屏被释放）—— 先把手上的放回原处，
## 不让它挂在没人看得见的手里丢掉
func _notification(what: int) -> void:
	if (what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED) and is_dragging():
		if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
			return
		cancel()


func cancel() -> void:
	if not is_dragging():
		return
	var inst := _inst
	var moved := group_items()
	var home := _source
	_restore()
	_end_drag()
	if not moved.is_empty():
		for v in _views:
			if v is InventoryView and v.container() == home:
				(v as InventoryView).set_selection(_uids_of(moved))     # 402：取消 = 整组原样放回，还是选中的
	drag_finished.emit(inst.uid, false)


## 放回源容器原位。源容器的那几格在抓取后一直空着，这里必然放得回去；
## 万一放不回（说明别处动过这个容器），退而求其次找个空位，绝不允许物品凭空消失。
func _restore() -> void:
	if _inst == null or _source == null:
		return
	if not _group.is_empty():
		_restore_group()
		return
	if _reshaped.is_valid():
		_reshaped.call()
		_reshaped = Callable()
	if _source is ItemStash:
		if (_source as ItemStash).insert(_inst, _src_index, _src_spot):
			(_source as ItemStash).landing_from[_inst.uid] = false     # 134：放回原处不算落地
			if _src_tilt != 0.0:
				(_source as ItemStash).tilts[_inst.uid] = _src_tilt     # 198 补充一：原样放回还斜着
			return
		push_error("DragLayer: uid %d 放不回地上，物品已丢失" % _inst.uid)
		return
	if not _payload.is_empty():
		if not (_source as GridInventory).put_bag_back(_payload, _src_origin, _src_rot):
			_scatter_payload()
		return
	_inst.container_id = (_source as GridInventory).id     # 099：原样放回不算重新置入（取消拖拽不切信仰、不记信力）
	if (_source as GridInventory).place(_inst, _src_origin, _src_rot) or (_source as GridInventory).put_back(_inst, _src_origin, _src_rot):     # AREA-03：压着湿格子的也回得去
		return
	# 原位没了（顶替之后取消，多半如此）。依次退而求其次，
	# 每一级都比上一级更不合玩家心意，但都好过物品凭空消失。
	push_warning("DragLayer: uid %d 无法放回原位，改为自动装填" % _inst.uid)
	if _source.admit(_inst):
		return
	if stash != null and stash.admit(_inst):
		return
	if _undo_swap():
		return
	push_error("DragLayer: uid %d 放不回源容器，物品已丢失" % _inst.uid)


## 带着东西的包回不了原位（不该走到这里）：包和里面的东西一件件另找地方，不能丢
func _scatter_payload() -> void:
	push_error("DragLayer: 包 uid %d 连内容物放不回原位，改为逐件安置" % _inst.uid)
	for inst: ItemInstance in [_inst] + _payload_items():
		if not _source.admit(inst) and not (stash != null and stash.admit(inst)):
			push_error("DragLayer: uid %d 放不回源容器，物品已丢失" % inst.uid)


## MOD-668：手上这件放到 [param target] 要顶替时，先记下此刻的样子，退回时用。手上的（连同包里的）记在一个临时的容器里
func _swap_point(target: ItemContainer) -> Dictionary:
	var held := ItemStash.new()
	held.begin_batch()     # 一直不结束：这里只记样子，不能让 [method BoardStack.sync] 这类整理擦掉手上东西的记号
	var boxes: Array = [target, held]
	for c: ItemContainer in [_source, stash]:
		if c != null and not boxes.has(c):
			boxes.append(c)
	var kept := []
	for inst: ItemInstance in [_inst] + _payload_items():
		kept.append([inst, inst.origin, inst.container_id])
		held.insert(inst)
	var undo := BoardUndo.of_items(func() -> Array: return [boxes])
	for row: Array in kept:
		held.remove((row[0] as ItemInstance).uid)
		row[0].origin = row[1]
		row[0].container_id = row[2]
	return {"undo": undo, "held": held, "inst": _inst, "payload": _payload, "source": _source, "origin": _src_origin, "rot": _src_rot,
		"index": _src_index, "spot": _src_spot, "tilt": _src_tilt, "reshaped": _reshaped, "before": _swap}


## MOD-668：被顶出来的这件哪儿都放不下 —— 整个交换退回：它回原位，顶它的那件也回拿起前的地方。
## 顶它的那件自己也是被顶出来的，就接着往回退
func _undo_swap() -> bool:
	if _swap.is_empty():
		return false
	var held: ItemStash = _swap["held"]
	held.insert(_inst)
	if not (_swap["undo"] as BoardUndo).rewind():
		held.remove(_inst.uid)
		return false
	held.clear()
	_inst = _swap["inst"]
	_payload = _swap["payload"]
	_source = _swap["source"]
	_src_origin = _swap["origin"]
	_src_rot = _swap["rot"]
	_src_index = _swap["index"]
	_src_spot = _swap["spot"]
	_src_tilt = _swap["tilt"]
	_reshaped = _swap["reshaped"]
	_swap = _swap["before"]
	_restore()
	return true


## 402：整组放回各自原位（拿起后那几格一直空着，必然放得回；万一放不回，自动找空位，再不行进地上）
func _restore_group() -> void:
	var grid := _source as GridInventory
	grid.begin_batch()
	for e in _group:
		var it: ItemInstance = e["inst"]
		it.container_id = grid.id
		if grid.place(it, e["origin"] as Vector2i, int(e["rot"])) or grid.put_back(it, e["origin"] as Vector2i, int(e["rot"])):
			continue
		push_warning("DragLayer: uid %d 无法放回原位，改为自动装填" % it.uid)
		if not grid.admit(it) and not (stash != null and stash.admit(it)):
			push_error("DragLayer: uid %d 放不回源容器，物品已丢失" % it.uid)
	grid.end_batch()


func _end_drag() -> void:
	_prune_views()
	for view in _views:
		view.clear_preview()
	_inst = null
	_group = []
	stacking = false
	_mark_partners()     # 手上空了：小锤全收
	_motion.clear()
	_cell = InventoryView.CELL
	drop_hint = ""
	_pointed = Vector2.INF
	_source = null
	_src_index = -1
	_src_spot = ItemStash.NO_SPOT
	_src_tilt = 0.0
	_src_px = null
	_payload = {}
	_swap = {}
	_reshaped = Callable()
	set_process_input(false)
	UiCursor.set_drag(false)     # 157：光标还原
	_show_footprints(false)
	queue_redraw()


## 239：拿起时所有棋盘逐格描出占格（按组：战前的敌人棋盘、商店货架这些没登记的视图也算），放下 / 取消收起
func _show_footprints(on: bool) -> void:
	if is_inside_tree():
		get_tree().call_group(InventoryView.GROUP, "set_footprints", on)


func _draw() -> void:
	if not is_dragging():
		return
	var cells := _inst.def.cells_rotated(_rot)
	var mouse := pointer()
	var anchor := ghost_anchor(mouse)
	var cell := ghost_cell(mouse)
	if is_group_drag():
		_draw_group(anchor, cell)
		return

	var font := label_font if label_font != null else get_theme_default_font()
	var is_bag := not _payload.is_empty()

	var body := (
		InventoryView.COLOR_BAG_FILL if is_bag else ItemPainter.body_color(_inst.def, _inst.rarity())
	)
	body.a = 0.85
	var edge := (
		InventoryView.COLOR_BAG_EDGE if is_bag else ItemPainter.rarity_color(_inst.def, _inst.rarity())
	)
	if not ItemPainter.draw_art(self, _inst.def, _rot, anchor, cell, Color(1, 1, 1, 0.85) * ItemPainter.runs_tint(_inst), Transform2D.IDENTITY, ItemPainter.variant_of(_inst)):     # 201：有图画图
		ItemPainter.draw_item(self, cells, anchor, cell, body, edge)
		if GardenerSeeds.is_seed(_inst):     # GARDENER-02
			ItemPainter.draw_seed(self, _inst, anchor, cell, Color(1, 1, 1, 0.85))
		else:
			ItemPainter.draw_label(
				self, cells, anchor, cell,
				Names.of_item(_inst), font, 11 if is_bag else 13, Color("f2f4f8")
			)
	InventoryView.draw_footprint(self, _inst.def, cells, anchor, cell, is_bag or InventoryView.footprint_hollow(_inst.def), _inst.rarity())     # 239：手里那件也逐格描
	if not is_bag and not (view_at(mouse) is InventoryView):
		_draw_held_markers(anchor, cell)
	if _views.any(func(v: Node) -> bool: return v is InventoryView and (v as InventoryView).shows_side(_inst.def)):
		ItemPainter.draw_side(self, _inst.def, _rot, anchor, cell)
	if drop_hint != "":     # 175：铸牌压在武器上：残影下面一行小字
		var rows := _inst.def.shape.size_rotated(_rot).y
		_draw_hint_tag(anchor + Vector2(0.0, rows * cell + 4.0), font)

	# 包里的东西要跟着残影一起画，否则玩家看不出自己正拖着什么。
	# 按本地坐标算它们在当前朝向下的位置 —— 包转了，它们就跟着转
	if is_bag:
		var bag: ItemInstance = _payload["bag"]
		var contents: Array = _payload["contents"]
		var locals: Array = _payload["locals"]
		for i in contents.size():
			var item: ItemInstance = contents[i]
			var g := GridInventory.to_global(bag, locals[i], item, Vector2i.ZERO, _rot)
			var at: Vector2 = anchor + Vector2(g["origin"] as Vector2i) * cell
			var item_cells := item.def.cells_rotated(int(g["rot"]))
			if ItemPainter.draw_art(self, item.def, int(g["rot"]), at, cell, Color(1, 1, 1, 0.9) * ItemPainter.runs_tint(item), Transform2D.IDENTITY, ItemPainter.variant_of(item)):
				InventoryView.draw_footprint(self, item.def, item_cells, at, cell, false, item.rarity())     # 239：袋里各件描自己的稀有度框
				continue
			var c_body := ItemPainter.body_color(item.def, item.rarity())
			c_body.a = 0.9
			ItemPainter.draw_item(
				self, item_cells, at, cell, c_body, ItemPainter.rarity_color(item.def, item.rarity())
			)
			ItemPainter.draw_label(
				self, item_cells, at, cell,
				Names.of_item(item), font, 12, Color("f2f4f8")
			)
			InventoryView.draw_footprint(self, item.def, item_cells, at, cell, false, item.rarity())
		_draw_straddlers(font)


## 402：整组的残影 —— 每件按相对领头那件的位置画
func _draw_group(anchor: Vector2, cell: float) -> void:
	var font := label_font if label_font != null else get_theme_default_font()
	for e in _group:
		var it: ItemInstance = e["inst"]
		var rot := int(e["rot"])
		var at := anchor + Vector2(e["off"] as Vector2i) * cell
		var item_cells := it.def.cells_rotated(rot)
		if not ItemPainter.draw_art(self, it.def, rot, at, cell, Color(1, 1, 1, 0.85) * ItemPainter.runs_tint(it), Transform2D.IDENTITY, ItemPainter.variant_of(it)):
			var body := ItemPainter.body_color(it.def, it.rarity())
			body.a = 0.85
			ItemPainter.draw_item(self, item_cells, at, cell, body, ItemPainter.rarity_color(it.def, it.rarity()))
			ItemPainter.draw_label(self, item_cells, at, cell, Names.of_item(it), font, 13, Color("f2f4f8"))
		InventoryView.draw_footprint(self, it.def, item_cells, at, cell, InventoryView.footprint_hollow(it.def), it.rarity())


## 193 §4：棋盘外（地上 / 空处）在残影上画手上这件的格位，未点亮态 —— 转了方向在哪儿都看得出格位转到哪了
func _draw_held_markers(anchor: Vector2, cell: float) -> void:
	var marks := {}
	for m in InventoryView.marker_offsets(_inst.def, _rot):
		(marks.get_or_add(m[0], []) as Array).append(m[1])
	for offset: Vector2i in marks:
		var kinds: Array = marks[offset]
		for i in kinds.size():
			InventoryView.SlotMarker.paint(self, anchor + Vector2(offset) * cell, cell, kinds[i], 0.0, i, kinds.size())


## 跨包的物品被包一起摘了下来，但带不走 —— 画在它们原来的位置上，压暗描橙：
## 放回原处它们就回去，放到别处它们就脱落。
func _draw_straddlers(font: Font) -> void:
	var straddlers: Array = _payload.get("straddlers", [])
	if straddlers.is_empty():
		return
	var src_view: ContainerView = null
	for v in _views:
		if v.container() == _source:
			src_view = v
			break
	if src_view == null or not (src_view is InventoryView):
		return
	var base := (src_view as InventoryView).global_position - global_position
	var cell := (src_view as InventoryView).cell_px
	for s in straddlers:
		var item: ItemInstance = s["inst"]
		var at := base + Vector2(s["origin"] as Vector2i) * cell
		var item_cells := item.def.cells_rotated(int(s["rot"]))
		if ItemPainter.draw_art(self, item.def, int(s["rot"]), at, cell, Color(1, 1, 1, 0.45)):
			ItemPainter.draw_item(self, item_cells, at, cell, Color(0, 0, 0, 0), InventoryView.COLOR_VICTIM)     # 201：图压暗，照旧描橙
			continue
		var c_body := ItemPainter.body_color(item.def, item.rarity())
		c_body.a = 0.45
		ItemPainter.draw_item(
			self, item_cells, at, cell, c_body, InventoryView.COLOR_VICTIM
		)
		ItemPainter.draw_label(
			self, item_cells, at, cell,
			Names.of_item(item), font, 12, Color("f2f4f8", 0.6)
		)
