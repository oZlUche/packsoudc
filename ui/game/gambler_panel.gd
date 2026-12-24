## ROLE-GAMBLER-01 赌徒的下注窗：地图上（开局、每手结算后）与搜索点「再搜」之前共用一块。
## 一页看完：玩法 → 方向（赌赶路是目的地）→ 押金币、体力还是道具（在背包棋盘上点选）→ 猜中赚多少、猜错赔多少。默认停在上一手的玩法、方向和金额，按一下就继续。
class_name GamblerPanel
extends VBoxContainer

## 押上了
signal placed()
## 先不押，去看看地图和背包
signal closed()
## 收起来，到地图上看目的地在哪
signal look(id: int)

const T := preload("res://core/run/roles/gambler_table.gd")
const WIDTH := 540.0
const KEY := Vector2(262, 54)
const GAME_KEY := Vector2(172, 54)
## 头一手默认押多少（不够就全押）
const FIRST_STAKE := 10
## 选道具的棋盘最多占多高
const BOARD_H := 300.0

var flow: GameFlow = null
var game := ""
var side := ""
var stake := 0
## 押金币、体力还是道具
var kind := T.COIN
## 押道具时选中的编号
var picks: Array[int] = []

var _cap := 0
var _hearts := 0
var _items: Array[int] = []
## 能不能到地图上看（搜索点里开的窗没有地图）
var _can_look := false
## 站在哪个搜索点上要接着搜；null = 在地图上选
var _here: MapNode = null
var _game_keys := {}
var _sides: HBoxContainer
var _side_keys := {}
var _kind_keys := {}
var _stake_line: HBoxContainer
var _board: InventoryView
var _board_box: VBoxContainer
var _pick_word: Label
var _pick_say := ""
var _stake_word: Label
var _what: Label
var _slider: StoneSlider
var _stepper: StoneStepper
var _rows: LedgerRows
var _note: Label
var _ok: Button


func _init(p_flow: GameFlow, p_can_look: bool = false) -> void:
	flow = p_flow
	_can_look = p_can_look
	custom_minimum_size.x = WIDTH
	var run := flow.run
	_here = T.searching(run)
	_cap = T.cap(run)
	var open := T.games(run)
	var last: Dictionary = T.state(run).get("last", {})
	_hearts = T.heart_cap(run)
	_items = T.Items.open_items(run, T.state(run))
	kind = String(last.get("kind", T.COIN))
	if most(kind) == 0:
		kind = T.COIN if _cap > 0 else (T.HEART if _hearts > 0 else (T.ITEM if not _items.is_empty() else T.COIN))
	stake = int(last.get("stake", 0)) if String(last.get("kind", T.COIN)) == kind else 0
	stake = clampi(stake if stake > 0 else _first_stake(), mini(1, most(kind)), most(kind))     # 头一手、上一手是空押、换了一种押法
	if kind == T.ITEM:
		for uid in T.Items.uids_of(last):     # 上一手押的还在、还能押的先替玩家选上
			if T.Items.check(run, T.state(run), picks + [uid]) == "":
				picks.append(uid)
		stake = picks.size()
	var games := _row()
	for g in [T.SEARCH, T.FIGHT, T.ROAD]:
		var b := _key(UiText.t("bet." + g), pick_game.bind(g), GAME_KEY)
		b.disabled = g not in open
		_game_keys[g] = b
		games.add_child(b)
	_what = _text("", 15)
	add_child(_what)
	_sides = _row()
	if _hearts > 0 or not _items.is_empty():
		var kinds := _row()
		for k in [T.COIN, T.HEART, T.ITEM]:
			var b := _key(UiText.t("bet.kind_" + k), pick_kind.bind(k), GAME_KEY)
			_kind_keys[k] = b
			kinds.add_child(b)
	if _cap + _hearts > 0:
		var line := UiTheme.hbox(12)
		_stake_line = line
		add_child(line)
		_stake_word = UiTheme.make_label("", 16)
		line.add_child(_stake_word)
		_slider = StoneSlider.new()
		_slider.min_value = 1
		_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_slider.value_changed.connect(func(v: float) -> void: set_stake(int(v)))
		line.add_child(_slider)
		_stepper = StoneStepper.new(func() -> void: set_stake(stake - 1), func() -> void: set_stake(stake + 1))
		line.add_child(_stepper)
	if not _items.is_empty():
		_make_board()
	_rows = LedgerRows.new()
	add_child(_rows)
	_note = _text("", 14)
	add_child(_note)
	var foot := UiTheme.hbox(12)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(foot)
	_ok = UiTheme.make_button(UiText.t("bet.ok" if most(kind) > 0 else "bet.ok_empty"), confirm, UiPalette.Tier.SECONDARY, 14)
	foot.add_child(_ok)
	foot.add_child(UiTheme.make_button(UiText.t("bet.later"), func() -> void: closed.emit(), UiPalette.Tier.MINOR, 14))
	var first := String(last.get("game", T.SEARCH))
	side = String(last.get("side", ""))
	_sync_stake()
	pick_game(first if first in open else String(open[0]))


func _row() -> HBoxContainer:
	var row := UiTheme.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	return row


func most(k: String) -> int:
	match k:
		T.HEART:
			return _hearts
		T.ITEM:
			return _items.size()
	return _cap


func _first_stake() -> int:
	return 1 if kind == T.HEART else FIRST_STAKE


## 背包棋盘：点一下选上，再点一下取消；押不了的压暗
func _make_board() -> void:
	var run := flow.run
	_board_box = UiTheme.vbox(6)
	add_child(_board_box)
	_pick_word = _text("", 14)
	_board_box.add_child(_pick_word)
	_board = InventoryView.make(run.board, null)
	var edge := BoardFrame.box("player", false).content_margin_left * 2.0
	_board.cell_px = floorf(minf((WIDTH - edge) / run.board.size.x, (BOARD_H - edge) / run.board.size.y))
	_board.select_mode = true
	_board.auto_tooltip = true
	_board.dim_filter = func(inst: ItemInstance) -> bool: return inst.uid in _items
	_board.item_picked.connect(func(_v: InventoryView, uid: int) -> void: pick_item(uid))
	var frame := BoardFrame.wrap(_board, "player")
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_board_box.add_child(frame)


func _key(text: String, handler: Callable, size_: Vector2 = KEY) -> Button:
	var b := UiTheme.make_stone_button(text, handler, false, size_, 18)
	b.toggle_mode = true
	return b


func _text(text: String, size_: int) -> Label:
	var l := UiTheme.make_wrapped(text, size_, UiTheme.INK, WIDTH)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


#region 公开动作
func pick_game(g: String) -> void:
	game = g
	var run := flow.run
	for k in _game_keys:
		(_game_keys[k] as Button).set_pressed_no_signal(k == game)
	_what.text = UiText.t("bet.%s_what" % game)
	var eye := T.More.eye(run) if game == T.SEARCH else {}
	if not eye.is_empty():
		_what.text += "\n" + UiText.t("bet.eye") % T.More.card_name(int(eye["out"]))
	UiTheme.clear_children(_sides)
	_side_keys.clear()
	var base := T.line10(run)
	if game == T.ROAD:
		side = T.GO
		if _can_look:
			var see := UiTheme.make_button(UiText.t("bet.look"), func() -> void: look.emit(int(T.road(run)["id"])), UiPalette.Tier.MINOR, 14)
			_sides.add_child(see)
		_refresh()
		return
	var pair := T.sides(game)
	for s: String in pair:
		var text := UiText.t("bet." + s)
		if s == T.HIGH:
			text = text % T.high_from(base)
		elif s == T.LOW:
			text = text % T.low_to(base)
		var b := _key(text, pick_side.bind(s))
		if game == T.SEARCH and T.certain(run, s, _here):
			b.disabled = true
			b.tooltip_text = UiText.t("bet.certain")
		_side_keys[s] = b
		_sides.add_child(b)
	if side not in pair or (_side_keys[side] as Button).disabled:
		side = String(pair[0]) if not (_side_keys[pair[0]] as Button).disabled else String(pair[1])
	pick_side(side)


func pick_side(s: String) -> void:
	side = s
	for k in _side_keys:
		(_side_keys[k] as Button).set_pressed_no_signal(k == side)
	_refresh()


func pick_kind(k: String) -> void:
	if k != kind and most(k) > 0:
		kind = k
		stake = picks.size() if k == T.ITEM else mini(_first_stake(), most(kind))
	_sync_stake()
	_refresh()


## 点一件道具：选上或取消；押不了的说为什么
func pick_item(uid: int) -> void:
	var run := flow.run
	var inst := run.board.get_item(uid)
	if inst == null or run.board.acts_as_bag(inst.def):
		return
	_pick_say = ""
	if uid in picks:
		picks.erase(uid)
	else:
		var why := T.Items.refuse(run, T.state(run), inst)
		if why == "":
			why = T.Items.check(run, T.state(run), picks + [uid])
		if why == "":
			picks.append(uid)
		else:
			_pick_say = UiText.t("bet.item_" + why)
	stake = picks.size()
	_refresh()


func set_stake(v: int) -> void:
	stake = clampi(v, mini(1, most(kind)), most(kind))
	_sync_stake()
	_refresh()


func _sync_stake() -> void:
	for k in _kind_keys:
		(_kind_keys[k] as Button).set_pressed_no_signal(k == kind)
	if _slider == null or kind == T.ITEM:
		return
	_stake_word.text = UiText.t("bet.stake_" + kind)
	_slider.set_block_signals(true)
	_slider.max_value = most(kind)
	_slider.value = stake
	_slider.set_block_signals(false)
	_slider.enabled = most(kind) > 1
	_slider.queue_redraw()


func confirm() -> void:
	var why := flow.place_bet(game, side, stake, kind, picks if kind == T.ITEM else [])
	if why == "":
		placed.emit()
		return
	_note.text = UiText.t("bet.failed" if why == "save_failed" else "bet.stale")
#endregion


func _refresh() -> void:
	var run := flow.run
	var taken := T.takes_items(run, game, side)
	if kind == T.ITEM and not taken and _cap + _hearts > 0:
		pick_kind(T.COIN if _cap > 0 else T.HEART)     # 这个方向不收道具：换回能押的
		return
	for k in _kind_keys:
		var key := _kind_keys[k] as Button
		key.disabled = most(k) == 0 or (k == T.ITEM and not taken)
		key.tooltip_text = _closed_why() if k == T.ITEM and not taken else ""
	if _board_box != null:
		_board_box.visible = kind == T.ITEM and taken
		_pick_word.text = _limit_line()
		_board.selected.clear()
		for uid in picks:
			_board.selected[uid] = true
		_board.queue_redraw()
	if _stake_line != null:
		_stake_line.visible = kind != T.ITEM
	if _stepper != null:
		_stepper.set_text(str(stake))
	if _ok != null:
		var empty := most(kind) == 0 and not T.items_open(run, game)
		_ok.text = UiText.t("bet.ok_empty" if empty else "bet.ok")
		_ok.disabled = not empty and (stake < 1 or (kind == T.ITEM and not taken))
	_rows.clear()
	_rows.visible = most(kind) > 0 or game == T.ROAD
	if game == T.ROAD:
		var to := T.road(run)
		_rows.add_row(UiText.t("bet.goal"), UiText.t("bet.goal_value") % [NodeText.label_of(run.map.get_node(int(to["id"])).type), int(to["steps"])])
		_rows.add_row(UiText.t("bet.limit"), UiText.t("bet.steps") % int(to["limit"]))
	var heart := T.heart_quote(run, stake) if kind == T.HEART else {}
	var raw := float(heart.get("raw", -1.0))
	if kind == T.ITEM:
		_rows.visible = taken or game == T.ROAD
		if taken:
			_rows.add_row(UiText.t("bet.net_item"), UiText.t("bet.item_win"))
			_rows.add_row(UiText.t("bet.loss"), UiText.t("bet.item_loss") % stake if stake > 0 else UiText.t("bet.item_none"))
	elif most(kind) > 0:
		if game != T.SEARCH:
			var net := int(heart.get("net", stake))
			_rows.add_row(UiText.t("bet.net"), UiText.t("bet.net_value") % T.Cards.next_net(run, T.road_net(run, net) if game == T.ROAD else net))
			if game == T.FIGHT and T.Cards.has(run, T.Cards.FLIP) and T.Cards.next_net(run, net, true) >= 1:
				_rows.add_row(UiText.t("bet.net_flip"), UiText.t("bet.net_value") % T.Cards.next_net(run, net, true))
		elif _here != null:
			_quote_row("bet.net_here", T.quote(run, _here, T.searched(_here), side, stake, raw))
		else:
			for q in T.quotes(run, side, stake, raw):
				_quote_row("bet.net_advanced" if q["advanced"] else "bet.net_plain", q)
		var refund := T.More.refund_of(run, stake) if kind == T.COIN else 0
		_rows.add_row(UiText.t("bet.loss"), UiText.t("bet.loss_back") % [stake, refund] if refund > 0 else UiText.t("bet.loss_hearts" if kind == T.HEART else "bet.net_value") % stake)
	var notes: Array[String] = []
	if kind == T.ITEM and _pick_say != "":
		notes.append(_pick_say)
	if kind == T.ITEM and taken:
		notes.append(UiText.t("bet.item_note"))
	elif not taken and not _items.is_empty():
		notes.append(_closed_why())
	if game == T.ROAD and kind != T.ITEM and most(kind) > 0:
		notes.append(UiText.t("bet.road_note") % [T.Road.NEAR, T.Road.NEAR + 1])
	if kind == T.HEART:
		var more: Array[String] = []
		if float(heart["lack"]) > 0.0:
			more.append(UiText.t("bet.heart_lack") % roundi(float(heart["lack"]) * 100.0))
		if int(heart["danger"]) > 0:
			more.append(UiText.t("bet.heart_danger") % [int(heart["danger"]), roundi(float(heart["danger_mult"]) * 100.0)])
		if not more.is_empty():
			notes.append(UiText.t("bet.heart_more") % UiText.t("tip.list_sep").join(more))
	if most(kind) <= 0:
		notes.append(UiText.t("bet.empty"))
	elif stake > 0 and (T.Cards.counting(run) or T.More.counting(run)) and not T.Cards.enough(run, kind, stake, picks.map(func(uid: int) -> Array: return [uid, run.board.get_item(uid).rarity()])):
		notes.append(UiText.t("bet.small" if T.Cards.counting(run) else "bet.small_common"))
	if game == T.FIGHT and side == T.LOSE:
		notes.append(UiText.t("bet.lose_note"))
	if game == T.SEARCH:
		var tie := T.tie_at(T.line10(run))
		if tie >= 0:
			notes.append(UiText.t("bet.tie") % tie)
		for s in _side_keys:
			if (_side_keys[s] as Button).disabled:
				notes.append(UiText.t("bet.certain"))
	_note.text = "\n".join(notes)
	_note.visible = not notes.is_empty()


func _closed_why() -> String:
	return UiText.t("bet.item_near" if game == T.ROAD else "bet.item_easy")


## 「点选要押的道具，最多几件」；能押蓝的、紫的再写各几件
func _limit_line() -> String:
	var top := T.Items.limits(flow.run)
	var more := ""
	if int(top["purple"]) > 0:
		more = UiText.t("bet.pick_high") % [int(top["blue"]), int(top["purple"])]
	elif int(top["blue"]) > 0:
		more = UiText.t("bet.pick_blue") % int(top["blue"])
	return UiText.t("bet.pick") % [int(top["item"]), more]


func _quote_row(key: String, q: Dictionary) -> void:
	if float(q.get("p", 0.0)) <= 0.0:
		_rows.add_row(UiText.t(key), UiText.t("bet.never"))
	else:
		_rows.add_row(UiText.t(key), UiText.t("bet.net_value") % T.Cards.next_net(flow.run, int(q["net"])))


#region 别处要写的几句
## 桌上这一手，一行；没有押着的 = 空
static func hand_line(run: RunState) -> String:
	var h := T.hand(run)
	if h.is_empty():
		return ""
	var s := String(h["side"])
	var text := UiText.t("bet.hand_" + s)
	if s == T.GO:
		text = text % T.steps_left(run)
	if s == T.HIGH:
		text = text % T.high_from(T.line10(run))
	elif s == T.LOW:
		text = text % T.low_to(T.line10(run))
	var n := int(h["stake"])
	return UiText.t("bet.hand_hearts" if T.is_heart(h) else ("bet.hand_items" if T.is_item(h) else "bet.hand_stake")) % [text, n] if n > 0 else UiText.t("bet.hand_empty") % text


## 押了多少：「30 金」「2 点体力」「1 件道具」
static func stake_text(h: Dictionary) -> String:
	return UiText.t("bet.much_hearts" if T.is_heart(h) else ("bet.much_items" if T.is_item(h) else "bet.much_coin")) % int(h["stake"])


## 猜大小这一次算几件、怎么算（[method GamblerCards.swap_preview] 的样子）
static func count_line(h: Dictionary, to: Dictionary) -> String:
	var status := String(to["status"])
	var say := UiText.t("bet.%s_empty" % status)
	if status == T.WON and not T.is_item(h):
		say = UiText.t("bet.won") % int(to["net"])
	elif status == T.TIED:
		say = UiText.t("bet.swap_tied")
	return UiText.t("bet.swap_count") % [int(to["count"]), say]


## 上一手的结果，一行：发生了什么，赚了还是赔了
static func result_line(run: RunState) -> String:
	var r := T.result(run)
	if r.is_empty():
		return ""
	var status := String(r["status"])
	var was := UiText.t("bet.was_" + String(r.get("fought", T.TIED)))
	if String(r["game"]) == T.SEARCH:
		was = UiText.t("bet.was_swapped" if bool(r.get("used", false)) else "bet.was_count") % int(r.get("count", 0))
		if r.has("eye"):
			was = UiText.t("bet.eye_open") % [T.More.card_name(T.More.opened(r)), int(r.get("count", 0))]
	if status == T.VOID:
		was = UiText.t("bet.was_void")
	elif String(r["game"]) == T.ROAD:
		was = UiText.t("bet.was_road_" + status)
	var n := int(r["stake"])
	var got := UiText.t("bet.%s_empty" % status)
	if T.is_item(r):
		if status == T.WON:
			got = UiText.t("bet.won_items") % (r.get("prizes", []) as Array).size()
		elif status in [T.LOST, T.TIED]:
			got = UiText.t("bet.%s_items" % status) % n
	elif T.is_heart(r):
		if status == T.WON:
			got = UiText.t("bet.won") % int(r["back"])
		elif status == T.LOST:
			got = UiText.t("bet.lost_hearts") % int(r.get("hearts", 0))
	elif n > 0:
		got = UiText.t("bet." + status) % (int(r["back"]) - n if status == T.WON else n)
	if int(r.get("refund", 0)) > 0:
		got += UiText.t("bet.refund") % int(r["refund"])
	if int(r.get("bonus", 0)) > 0:
		got += UiText.t("bet.bonus") % int(r["bonus"])
	return UiText.t("bet.result") % [was, got]


## 搜索选项后面写清这一搜猜中赚多少；没押猜大小、空押 = 原样
static func search_label(run: RunState, node: MapNode, text: String) -> String:
	var h := T.hand(run)
	if node == null or h.is_empty() or String(h["game"]) != T.SEARCH or h.has("status") or int(h["stake"]) == 0:
		return text
	var q := T.quote(run, node, T.searched(node), String(h["side"]), int(h["stake"]), float(h.get("raw", -1.0)))
	if q.is_empty():
		return text
	if T.is_item(h):
		return UiText.t("bet.option_easy") % text if T.too_easy(q) else UiText.t("bet.option_item") % [text, int(h["stake"])]
	return UiText.t("bet.option") % [text, T.Cards.net_of(h, int(q["net"]))] if float(q["p"]) > 0.0 else UiText.t("bet.option_never") % text


## 现在撤离会输掉多少金币（判定过、只等兑付的不算）
static func at_risk(run: RunState) -> int:
	var h := T.hand(run)
	return 0 if h.is_empty() or T.ready(run) or T.is_heart(h) or T.is_item(h) else int(h["stake"])


## 现在撤离会输掉几件道具
static func items_at_risk(run: RunState) -> int:
	var h := T.hand(run)
	return int(h["stake"]) if T.is_item(h) and not T.ready(run) else 0


## 现在撤离会输掉几点体力
static func hearts_at_risk(run: RunState) -> int:
	var h := T.hand(run)
	return 0 if h.is_empty() or T.ready(run) else T.hearts_lost(run, h)


## 地图上目的地那张签：`{"id", "label"}`；没有 = 空。还没押时写限几步，押了写剩几步
static func goal_mark(run: RunState) -> Dictionary:
	if not T.active(run):
		return {}
	var h := T.hand(run)
	if String(h.get("game", "")) == T.ROAD and not h.has("status"):
		return {"id": int(h["target"]), "label": UiText.t("bet.mark_left") % T.steps_left(run)}
	if not T.due(run) or T.road(run).is_empty():
		return {}
	return {"id": int(T.road(run)["id"]), "label": UiText.t("bet.mark_limit") % int(T.road(run)["limit"])}
#endregion
