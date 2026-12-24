## BENCH-01：后勤「试阵台」页（规则全在 [code]core/run/array_bench.gd[/code]）。左边 A、B 两套棋盘，右边是正在摆的那一套能用的东西。
## 点哪一套、从哪一套拿东西，右边就换成那一套的；摆的都是抄出来的，仓库那边一件不动
extends HBoxContainer

signal said(text: String, warn: bool)

const Bench := preload("res://core/run/array_bench.gd")
const SIDE_NAMES := ["A", "B"]
const BOARD_BOX := Vector2(312, 300)
const CELL_MAX := 52.0
const STOCK_W := 420.0
const STOCK_H := 620.0
const KEY := Vector2(150, 46)
const DIM := 0.62
const ROW_FONT := 18

var flow: GameFlow = null
var font: Font = null
var bench: Bench = null
## 正在摆哪一套
var side := 0
var drag: DragLayer = null
var views: Array[InventoryView] = [null, null]
var stocks: Array[WarehousePages] = [null, null]
var go_btn: Button = null
var _roster: Array[CharacterDef] = []
var _foes: Array[EnemyDef] = []
var _head: HBoxContainer
var _cards: Array[PanelContainer] = []
var _hosts: Array[Control] = []
var _lines: Array[VBoxContainer] = []
var _stock_box: VBoxContainer
var _syncing := false
var _undo_btn: Button = null
var hands: BoardHands = null
## JOINT-05 刻印试样那一行（没开 = 空着）；翻到这一页时这一趟已经用过了没有
var _lend: HFlowContainer
var _was_used := false


func setup(p_flow: GameFlow, p_font: Font) -> void:
	flow = p_flow
	font = p_font
	name = "ArrayBenchPanel"
	UiTheme.spacing(self, 20)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := UiTheme.vbox(12)
	add_child(left)
	_head = UiTheme.hbox(10)
	_head.name = "Head"
	left.add_child(_head)
	_lend = UiTheme.hflow(10)     # 英文写不下就换行，不把右边的仓库顶出去
	_lend.name = "Lend"
	left.add_child(_lend)
	visibility_changed.connect(_on_shown)
	var pair := UiTheme.hbox(16)
	left.add_child(pair)
	for i in Bench.SIDES:
		pair.add_child(_build_card(i))
	_stock_box = UiTheme.vbox(8)
	_stock_box.name = "Stock"
	add_child(_stock_box)
	drag = DragLayer.new()     # 自己一层：营地那一层接着合成、附魔，会动真的东西
	drag.label_font = font
	drag.top_level = true
	drag.drop_filter = _drop_ok
	drag.drag_started.connect(func(_uid: int) -> void: _follow(drag.source()))
	drag.drag_finished.connect(func(_uid: int, _dropped: bool) -> void: _sync())
	add_child(drag)
	drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wipe()
	resync()


func _exit_tree() -> void:
	_wipe()


## 回放只留到离开这一页所在的屏
func _wipe() -> void:
	for i in Bench.SIDES:
		if flow != null and flow.bench_dir(i) != "":
			RunReplays.wipe(flow.bench_dir(i))


func _build_card(i: int) -> Control:
	var card := StoneKit.slate(16)
	card.name = "Side" + SIDE_NAMES[i]
	card.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			choose_side(i))
	_cards.append(card)
	var col := UiTheme.vbox(8)
	card.add_child(col)
	col.add_child(StoneKit.head(SIDE_NAMES[i]))
	var host := CenterContainer.new()
	host.name = "BoardHost"
	host.custom_minimum_size = BOARD_BOX
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hosts.append(host)
	col.add_child(host)
	var keys := UiTheme.hflow(8)
	col.add_child(keys)
	for row in [["Copy", "bench.copy", copy_other], ["Clear", "bench.clear", clear_side], ["Save", "bench.save", save_side], ["Replay", "bench.replay", open_replay]]:
		var b := UiTheme.make_stone_button(UiText.t(row[1]), (row[2] as Callable).bind(i), false, KEY, 16)
		b.name = row[0]
		keys.add_child(b)
	var lines := UiTheme.vbox(3)
	lines.name = "Result"
	_lines.append(lines)
	col.add_child(lines)
	return card


#region 选
## 重看一遍能选的角色和敌人，按仓库现在有的东西重摆
func resync() -> void:
	if flow == null or flow.meta == null or drag.is_dragging():
		return
	_roster = flow.characters_for(flow.chapter_of(Bench.CHAPTER))
	_foes = Bench.foes(flow.meta, flow.enemies)
	if bench == null or not _roster.has(bench.character):
		var who := flow.character_of(flow.meta.last_character)
		bench = Bench.open(flow, who if _roster.has(who) else _roster[0])
	else:
		bench.resync()
	if not _foes.any(func(e: EnemyDef) -> bool: return e.id == bench.foe):
		bench.foe = _foes[-1].id if not _foes.is_empty() else &""
	_was_used = ImprintSample.used(flow.meta)
	_fill_head()
	_rebuild()


func choose_character(i: int) -> void:
	bench.choose_character(_roster[i])
	_rebuild()


func choose_foe(i: int) -> void:
	bench.foe = _foes[i].id
	(_head.get_node("Foe") as OptionButton).select(i)
	_sync()


func choose_side(i: int) -> void:
	side = i
	for k in Bench.SIDES:
		_hosts[k].modulate.a = 1.0 if k == side else DIM
		if stocks[k] != null:
			stocks[k].visible = k == side


func _follow(from: ItemContainer) -> void:
	for i in Bench.SIDES:
		if from == bench.boards[i]:
			choose_side(i)


func _fill_head() -> void:
	UiTheme.clear_children(_head)
	_head.add_child(_drop("Who", _roster.map(func(c: CharacterDef) -> String: return Names.of(c)), _roster.find(bench.character), choose_character))
	if _foes.is_empty():
		var none := StoneKit.tag(UiText.t("bench.no_foe"))
		none.name = "NoFoe"
		_head.add_child(none)
	else:
		var at := _foes.find_custom(func(e: EnemyDef) -> bool: return e.id == bench.foe)
		_head.add_child(_drop("Foe", _foes.map(func(e: EnemyDef) -> String: return Names.of(e)), at, choose_foe))
	go_btn = UiTheme.make_stone_button(UiText.t("bench.go"), go, true, Vector2(150, 48), 20)
	go_btn.name = "Go"
	go_btn.disabled = _foes.is_empty()
	_head.add_child(go_btn)
	_undo_btn = UiTheme.make_stone_button(UiText.t("board.undo"), func() -> void: hands.back(), false, Vector2(100, 48), 16)
	_head.add_child(_undo_btn)
	if hands != null:
		hands.bind_key(_undo_btn)
	if BenchPuzzles.all_done(flow.meta):
		_head.add_child(BenchDummy.make(true))     # PUZZLE-01：二十道小题都做完了


func _drop(p_name: String, names: Array, now: int, on_pick: Callable) -> OptionButton:
	var ob := OptionButton.new()
	ob.name = p_name
	for n: String in names:
		ob.add_item(n)
	ob.select(maxi(0, now))
	ob.focus_mode = Control.FOCUS_NONE
	ob.get_popup().max_size.y = 520
	UiTheme.dress_wood_option(ob)
	ob.item_selected.connect(on_pick)
	return ob
#endregion


#region 摆
## 两块棋盘和两份东西都换了：视图重造
func _rebuild() -> void:
	for i in Bench.SIDES:
		if views[i] != null:
			drag.unregister_view(views[i])
			drag.unregister_view(stocks[i].view)
			stocks[i].queue_free()
		UiTheme.clear_children(_hosts[i])
		var board := bench.boards[i]
		var v := InventoryView.make(board, font, true)
		v.name = "Board"
		v.cell_px = minf(CELL_MAX, floorf(minf(BOARD_BOX.x / board.size.x, BOARD_BOX.y / board.size.y)))
		_hosts[i].add_child(v)
		BoardFrame.wrap(v, "", true)
		drag.register_view(v)
		KeyWalk.home(v, 1)
		v.item_double_clicked.connect(quick_move)
		if not board.changed.is_connected(_on_changed):     # JOINT-05：借还试样时棋盘还是那一块
			board.changed.connect(_on_changed)
		views[i] = v
		var pages := WarehousePages.new()
		pages.name = "Pages" + SIDE_NAMES[i]
		pages.frame_variation = UiTheme.PANEL_SHELF
		_stock_box.add_child(pages)
		pages.setup(bench.stocks[i], font, drag)
		pages.fit(STOCK_W, STOCK_H)
		drag.register_view(pages.view)
		pages.view.item_double_clicked.connect(quick_move)
		stocks[i] = pages
	if hands == null:
		hands = BoardHands.on(self, drag, _hand_views(), _rooms)
		hands.bind_key(_undo_btn)
		hands.undone.connect(_sync)
	else:
		hands.rewire(_hand_views())
	choose_side(side)
	_fill_lend()
	_sync()


func _hand_views() -> Array:
	return views + stocks.map(func(s: WarehousePages) -> InventoryView: return s.view)


## 两套各是各的：编号一样，东西不互通
func _rooms() -> Array:
	return range(Bench.SIDES).map(func(i: int) -> Array: return ([bench.boards[i]] as Array) + bench.stocks[i].pages)


func _on_changed() -> void:
	if not _syncing and not drag.is_dragging():
		_syncing = true
		_sync.call_deferred()


## 只能放进同一套的棋盘或旁边
func _drop_ok(inst: ItemInstance, target: ItemContainer) -> bool:
	return target != null and (target == bench.boards[side] or bench.stocks[side].owns(target)) and not (inst.is_pinned() and target != bench.boards[side])


## 双击：旁边的上棋盘，棋盘上的回旁边
func quick_move(view: ContainerView, uid: int) -> bool:
	var from := view.container()
	_follow(from)
	var inst := from.get_item(uid)
	if inst == null or inst.is_pinned():
		return false
	var home := from == bench.boards[side]
	var to: ItemContainer = bench.boards[side]
	if home:
		to = bench.stocks[side]
	var ok := InventoryService.transfer_auto(from, uid, to)
	if not ok and not home:
		said.emit(UiText.t("setup.no_room_bag") % Names.of(inst.def), true)
	return ok


func copy_other(i: int) -> void:
	bench.copy_from(1 - i)
	side = i
	_rebuild()


func clear_side(i: int) -> void:
	bench.reset(i)
	side = i
	_rebuild()


func save_side(i: int) -> void:
	var ok := bench.save_preset(i)
	said.emit(UiText.t("bench.saved") % SIDE_NAMES[i] if ok else UiText.t("bench.failed"), not ok)
#endregion


#region JOINT-05 刻印试样
## 离开这一页，借来的就收回
func _on_shown() -> void:
	if bench != null and not is_visible_in_tree() and bench.sample != &"":
		bench.take_back()
		_rebuild()


## 借哪一件，A、B 各带哪位神的赐福，退掉；三档多一颗带缺件清单
func _fill_lend() -> void:
	UiTheme.clear_children(_lend)
	var tier := ImprintSample.tier(flow.meta)
	_lend.visible = tier > 0
	if tier == 0:
		return
	var tag := StoneKit.tag(UiText.t("joint.imprint"))
	tag.tooltip_text = UiText.t("joint.imprint_text_%d" % tier) + ("\n" + UiText.t("joint.spent_bench") if ImprintSample.used(flow.meta) else "")
	tag.mouse_filter = Control.MOUSE_FILTER_STOP
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lend.add_child(tag)
	var pool := ImprintSample.pool(flow.meta, flow.items, flow.faith_defs)
	if pool.is_empty():
		var none := StoneKit.tag(UiText.t("joint.no_seen"))
		none.name = "NoSeen"
		_lend.add_child(none)
		return
	var names := [UiText.t("joint.no_lend")] + pool.map(func(id: StringName) -> String: return Names.of(flow.items.get_def(id)))
	_lend.add_child(_drop("Sample", names, pool.find(bench.sample) + 1, func(i: int): choose_sample(pool[i - 1] if i > 0 else &"")))
	if bench.sample == &"":
		return
	var seen := Blessings.faiths_with_variant(flow.items, bench.sample, ImprintSample.gods(flow.meta, flow.faith_defs))
	for i in Bench.SIDES:
		var rows := [UiText.t("joint.side_none") % SIDE_NAMES[i]] + seen.map(func(g: StringName) -> String: return "%s · %s" % [SIDE_NAMES[i], Names.of(flow.faith_defs[g])])
		_lend.add_child(_drop("God" + SIDE_NAMES[i], rows, seen.find(bench.gods[i]) + 1, func(k: int): choose_god(i, seen[k - 1] if k > 0 else &"")))
	var back := UiTheme.make_stone_button(UiText.t("joint.return"), return_sample, false, KEY, 16)
	back.name = "Return"
	_lend.add_child(back)
	if tier >= 3:
		var on := ImprintSample.want(flow.meta) == bench.sample
		var list := StoneChip.make(UiText.t("joint.take_list"), take_list)
		list.name = "TakeList"
		list.toggle_mode = true
		list.set_pressed_no_signal(on)
		var why := UiText.t("joint.owned") if ImprintSample.owned(flow.meta, bench.sample) else "" if ImprintSample.used(flow.meta) else UiText.t("joint.fight_first")
		list.disabled = why != ""
		list.tooltip_text = why if why != "" else UiText.t("joint.list_tip") % Names.of(flow.items.get_def(bench.sample))
		_lend.add_child(list)


## 换一件借（空 = 不借）：先给正在摆的那一套带上头一位见过的神
func choose_sample(id: StringName) -> void:
	if id == &"":
		bench.take_back()
	else:
		var god := bench.gods[side]
		var seen := Blessings.faiths_with_variant(flow.items, id, ImprintSample.gods(flow.meta, flow.faith_defs))
		bench.lend(side, id, god if seen.has(god) else seen[0])
	_rebuild()


func choose_god(i: int, god: StringName) -> void:
	bench.lend(i, bench.sample, god)
	side = i
	_rebuild()


## 退掉：这一趟的次数是这回翻开以后才用的，就还给你（缺件清单一起清掉）
func return_sample() -> void:
	bench.take_back()
	if not _was_used and ImprintSample.used(flow.meta):
		ImprintSample.release(flow.meta)
		flow.save_meta()
	_rebuild()


## 把缺的这一件记进下一局（再点拿掉）
func take_list() -> void:
	if not ImprintSample.set_want(flow.meta, &"" if ImprintSample.want(flow.meta) == bench.sample else bench.sample):
		return
	flow.save_meta()
	_fill_lend()
#endregion


#region 打
func go() -> void:
	for i in Bench.SIDES:
		if not bench.ready(i):
			choose_side(i)
			said.emit(UiText.t("bench.empty") % SIDE_NAMES[i], true)
			return
	for i in Bench.SIDES:
		if bench.fight(i).is_empty():
			said.emit(UiText.t("bench.no_fight"), true)
		if flow.bench_dir(i) != "":
			bench.write_replay(i, flow.bench_dir(i))
	_fill_lend()     # 打过才能带清单
	_sync()


func open_replay(i: int) -> void:
	if bench.fresh(i) and ReplayBookScreen.opener.is_valid():
		ReplayBookScreen.opener.call("", flow.bench_dir(i))


func _sync() -> void:
	_syncing = false
	for i in Bench.SIDES:
		var keys := _cards[i]
		var full := bench.ready(i)
		(keys.find_child("Copy", true, false) as Button).disabled = not bench.ready(1 - i)
		(keys.find_child("Save", true, false) as Button).disabled = not full
		(keys.find_child("Replay", true, false) as Button).disabled = not bench.fresh(i) or flow.bench_dir(i) == ""
		_fill_result(i)


func _fill_result(i: int) -> void:
	UiTheme.clear_children(_lines[i])
	if not bench.fresh(i):
		return
	var r := bench.results[i]
	var key := "bench.draw" if r["draw"] else ("bench.won" if r["won"] else "bench.lost")
	_lines[i].add_child(StoneKit.row(UiText.t(key), UiText.t("bench.seconds") % r["seconds"], StoneKit.GOLD, ROW_FONT + 3))
	_lines[i].add_child(StoneKit.row(UiText.t("bench.breaks") % r["breaks"], "", StoneKit.GOLD, ROW_FONT))
	for one: Dictionary in r["top"]:
		var line := StoneKit.row(one["name"], str(one["amount"]), StoneKit.GOLD, ROW_FONT)
		var who := line.get_child(0) as Label     # 英文的赐福名很长：截断，不把卡撑宽
		who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		who.tooltip_text = one["name"]
		who.mouse_filter = Control.MOUSE_FILTER_PASS
		_lines[i].add_child(line)
#endregion
