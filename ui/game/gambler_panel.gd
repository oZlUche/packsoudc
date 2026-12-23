## ROLE-GAMBLER-01 赌徒的下注窗：地图上（开局、每手结算后）与搜索点「再搜」之前共用一块。
## 一页看完：玩法 → 方向 → 押金 → 猜中赚多少、猜错赔多少。默认停在上一手的玩法、方向和金额，按一下就继续。
class_name GamblerPanel
extends VBoxContainer

## 押上了
signal placed()
## 先不押，去看看地图和背包
signal closed()

const T := preload("res://core/run/roles/gambler_table.gd")
const WIDTH := 540.0
const KEY := Vector2(262, 54)
## 头一手默认押多少（不够就全押）
const FIRST_STAKE := 10

var flow: GameFlow = null
var game := ""
var side := ""
var stake := 0

var _cap := 0
## 站在哪个搜索点上要接着搜；null = 在地图上选
var _here: MapNode = null
var _game_keys := {}
var _sides: HBoxContainer
var _side_keys := {}
var _what: Label
var _slider: StoneSlider
var _stepper: StoneStepper
var _rows: LedgerRows
var _note: Label
var _ok: Button


func _init(p_flow: GameFlow) -> void:
	flow = p_flow
	add_theme_constant_override("separation", 12)
	custom_minimum_size.x = WIDTH
	var run := flow.run
	_here = T.searching(run)
	_cap = T.cap(run)
	var open := T.games(run)
	var last: Dictionary = T.state(run).get("last", {})
	stake = clampi(int(last.get("stake", FIRST_STAKE)), mini(1, _cap), _cap)
	if stake == 0 or (int(last.get("stake", 1)) == 0 and _cap > 0):
		stake = mini(FIRST_STAKE, _cap)     # 上一手是空押，这回有钱了
	if not T.result(run).is_empty():
		var was := _text(result_line(run), 18)
		was.name = "Result"
		add_child(was)
	var games := _row()
	for g in [T.SEARCH, T.FIGHT]:
		var b := _key(UiText.t("bet." + g), pick_game.bind(g))
		b.disabled = g not in open
		_game_keys[g] = b
		games.add_child(b)
	_what = _text("", 15)
	add_child(_what)
	_sides = _row()
	if _cap > 0:
		var line := UiTheme.hbox(12)
		add_child(line)
		var word := UiTheme.make_label(UiText.t("bet.stake"), 16)
		line.add_child(word)
		_slider = StoneSlider.new()
		_slider.min_value = 1
		_slider.max_value = _cap
		_slider.value = stake
		_slider.enabled = _cap > 1
		_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_slider.value_changed.connect(func(v: float) -> void: set_stake(int(v)))
		line.add_child(_slider)
		_stepper = StoneStepper.new(func() -> void: set_stake(stake - 1), func() -> void: set_stake(stake + 1))
		line.add_child(_stepper)
	_rows = LedgerRows.new()
	add_child(_rows)
	_note = _text("", 14)
	add_child(_note)
	var foot := UiTheme.hbox(12)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(foot)
	_ok = UiTheme.make_button(UiText.t("bet.ok" if _cap > 0 else "bet.ok_empty"), confirm, UiPalette.Tier.SECONDARY, 14)
	foot.add_child(_ok)
	foot.add_child(UiTheme.make_button(UiText.t("bet.later"), func() -> void: closed.emit(), UiPalette.Tier.MINOR, 14))
	var first := String(last.get("game", T.SEARCH))
	side = String(last.get("side", ""))
	pick_game(first if first in open else String(open[0]))


func _row() -> HBoxContainer:
	var row := UiTheme.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	return row


func _key(text: String, handler: Callable) -> Button:
	var b := UiTheme.make_stone_button(text, handler, false, KEY, 18)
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
	UiTheme.clear_children(_sides)
	_side_keys.clear()
	var base := T.line10(run)
	var pair: Array = [T.HIGH, T.LOW] if game == T.SEARCH else [T.WIN, T.LOSE]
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


func set_stake(v: int) -> void:
	stake = clampi(v, mini(1, _cap), _cap)
	if _slider != null:
		_slider.set_value_no_signal(stake)
		_slider.queue_redraw()
	_refresh()


func confirm() -> void:
	var why := flow.place_bet(game, side, stake)
	if why == "":
		placed.emit()
		return
	_note.text = UiText.t("bet.failed" if why == "save_failed" else "bet.stale")
#endregion


func _refresh() -> void:
	var run := flow.run
	if _stepper != null:
		_stepper.set_text(str(stake))
	_rows.clear()
	_rows.visible = _cap > 0
	if game == T.FIGHT:
		_rows.add_row(UiText.t("bet.net"), UiText.t("bet.net_value") % stake)
	elif _here != null:
		_quote_row("bet.net_here", T.quote(run, _here, T.searched(_here), side, stake))
	else:
		for q in T.quotes(run, side, stake):
			_quote_row("bet.net_advanced" if q["advanced"] else "bet.net_plain", q)
	_rows.add_row(UiText.t("bet.loss"), UiText.t("bet.net_value") % stake)
	var notes: Array[String] = []
	if _cap <= 0:
		notes.append(UiText.t("bet.empty"))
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


func _quote_row(key: String, q: Dictionary) -> void:
	if float(q.get("p", 0.0)) <= 0.0:
		_rows.add_row(UiText.t(key), UiText.t("bet.never"))
	else:
		_rows.add_row(UiText.t(key), UiText.t("bet.net_value") % int(q["net"]))


#region 别处要写的几句
## 桌上这一手，一行；没有押着的 = 空
static func hand_line(run: RunState) -> String:
	var h := T.hand(run)
	if h.is_empty():
		return ""
	var s := String(h["side"])
	var text := UiText.t("bet.hand_" + s)
	if s == T.HIGH:
		text = text % T.high_from(T.line10(run))
	elif s == T.LOW:
		text = text % T.low_to(T.line10(run))
	var n := int(h["stake"])
	return UiText.t("bet.hand_stake") % [text, n] if n > 0 else UiText.t("bet.hand_empty") % text


## 上一手的结果，一行：发生了什么，赚了还是赔了
static func result_line(run: RunState) -> String:
	var r := T.result(run)
	if r.is_empty():
		return ""
	var was := UiText.t("bet.was_count") % int(r.get("count", 0)) if String(r["game"]) == T.SEARCH else UiText.t("bet.was_" + String(r.get("fought", T.TIED)))
	var status := String(r["status"])
	var n := int(r["stake"])
	var got := UiText.t("bet.%s_empty" % status)
	if n > 0:
		got = UiText.t("bet." + status) % (int(r["back"]) - n if status == T.WON else n)
	return UiText.t("bet.result") % [was, got]


## 搜索选项后面写清这一搜猜中赚多少；没押猜大小、空押 = 原样
static func search_label(run: RunState, node: MapNode, text: String) -> String:
	var h := T.hand(run)
	if node == null or h.is_empty() or String(h["game"]) != T.SEARCH or h.has("status") or int(h["stake"]) == 0:
		return text
	var q := T.quote(run, node, T.searched(node), String(h["side"]), int(h["stake"]))
	if q.is_empty():
		return text
	return UiText.t("bet.option") % [text, int(q["net"])] if float(q["p"]) > 0.0 else UiText.t("bet.option_never") % text


## 现在撤离会输掉多少（判定过、只等兑付的不算）
static func at_risk(run: RunState) -> int:
	var h := T.hand(run)
	return 0 if h.is_empty() or T.ready(run) else int(h["stake"])
#endregion
