## GARDENER-02 园丁的野炊窗：左边是背包棋盘，点食物就在右边的锅里摆上一件（原物不动，再点一下拿出来），
## 锅下面当场写出这一锅出什么、花几步、再放什么能成菜；按【烹调】才扣料。锅和食堂用同一块。
class_name CampPotPanel
extends HBoxContainer

## 按了【烹调】：几件食材的 uid
signal cooked(uids: Array[int])
signal closed()

const Cook := preload("res://core/run/roles/gardener_cook.gd")
const BOARD := Vector2(560, 430)
const POT_CELL := 48.0
const SIDE_W := 340.0
## 成品说明留的高：换菜时窗不跳
const BODY_H := 190.0
const TOKENS := {"@meat": "garden.any_meat", "@fruit": "garden.any_fruit", "raw_meat": "garden.any_raw"}

var flow: GameFlow = null
## 锅里的（包里那几件的 uid，按下锅的先后）
var picks: Array[int] = []
var _board: InventoryView
var _pot: InventoryView
var _name: Label
var _keep: Label
var _body: Label
var _ok: Button
var _say := ""


func _init(p_flow: GameFlow) -> void:
	flow = p_flow
	var run := flow.run
	UiTheme.spacing(self, 28)
	_board = InventoryView.make(run.board, null)
	var edge := BoardFrame.box("player", false).content_margin_left * 2.0
	_board.cell_px = floorf(minf((BOARD.x - edge) / run.board.size.x, (BOARD.y - edge) / run.board.size.y))
	_board.select_mode = true
	_board.auto_tooltip = true
	_board.dim_filter = func(inst: ItemInstance) -> bool: return Cook.usable(run, inst)
	_board.item_picked.connect(func(_v: InventoryView, uid: int) -> void: toggle(uid))
	var frame := BoardFrame.wrap(_board, "player")
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(frame)
	var side := UiTheme.vbox(10)
	side.custom_minimum_size.x = SIDE_W
	add_child(side)
	_pot = InventoryView.make(Cook.pot(flow.meta, []), null)
	_pot.cell_px = POT_CELL
	_pot.select_mode = true
	_pot.auto_tooltip = true
	_pot.item_picked.connect(func(_v: InventoryView, uid: int) -> void: _take_out(uid))
	var ring := BoardFrame.wrap(_pot, "plain")
	ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(ring)
	_name = _line(side, 20)
	_keep = _line(side, 14)
	_body = _line(side, 16)
	_body.custom_minimum_size.y = BODY_H
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var foot := UiTheme.hbox(12)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_child(foot)
	_ok = UiTheme.make_button(UiText.t("garden.cook_do_none"), confirm, UiPalette.Tier.SECONDARY, 16)
	_ok.name = "Cook"
	foot.add_child(_ok)
	foot.add_child(UiTheme.make_button(UiText.t("role.cancel"), func() -> void: closed.emit(), UiPalette.Tier.MINOR, 14))
	refresh()


func _line(box: Container, size_: int) -> Label:
	var l := UiTheme.make_wrapped("", size_, UiTheme.INK, SIDE_W)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


func _defs() -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for uid in picks:
		out.append(flow.run.board.get_item(uid).def)
	return out


## 点包里的一件：放进锅、拿出来；放不下的说一声
func toggle(uid: int) -> void:
	var inst := flow.run.board.get_item(uid)
	if inst == null or not Cook.usable(flow.run, inst):
		return
	_say = ""
	if uid in picks:
		picks.erase(uid)
	else:
		var more := _defs()
		more.append(inst.def)
		if more.size() > Cook.MAX_PIECES or Cook.pot(flow.meta, more) == null:
			_say = UiText.t("garden.cook_no_room")
		else:
			picks.append(uid)
	refresh()


## 点锅里的一件 = 拿出来
func _take_out(uid: int) -> void:
	var inst := _pot.inventory.get_item(uid)
	if inst != null:
		toggle(int(inst.get_meta(&"from", 0)))


func refresh() -> void:
	var run := flow.run
	var defs := _defs()
	var pot := Cook.pot(flow.meta, defs)
	var left := picks.duplicate()
	for it: ItemInstance in pot.items():
		for uid: int in left:
			if run.board.get_item(uid).def == it.def:
				it.set_meta(&"from", uid)
				left.erase(uid)
				break
	_pot.inventory = pot
	_board.selected.clear()
	for uid in picks:
		_board.selected[uid] = true
	_board.queue_redraw()
	var p := Cook.plan(run, defs)
	_ok.disabled = p.is_empty()
	_ok.text = UiText.t("garden.cook_do_none") if p.is_empty() else UiText.t("garden.cook_do") % int(p["steps_cost"])
	var body: Array[String] = []
	if _say != "":
		body.append(_say)
	if p.is_empty():
		_name.text = ""
		_keep.text = ""
		body.append(UiText.t("garden.cook_empty"))
		_body.text = "\n".join(body)
		return
	var formal: bool = p["item"] != &""
	_name.text = Names.of(run.items.get_def(p["item"])) if formal else Names.pick(p["name"], "")
	_keep.text = UiText.t("garden.cook_extract" if formal else "garden.cook_run_only")
	if formal:
		for row: Array in ItemTooltip.eat_rows(run.items.get_def(p["item"])):
			body.append("%s %s" % [row[0], String(row[1]).replace("[b]", "").replace("[/b]", "")])
	else:
		body.append_array(Cook.lines(p))
		body.append(UiText.t("garden.dish_steps") % int(p["steps"]))
	if int(p["seeds"]) > 0:
		body.append(UiText.t("garden.cook_seeds") % int(p["seeds"]))
	for h: Dictionary in Cook.hints(run, defs):
		body.append(hint_text(h))
	_body.text = "\n".join(body)


## 「再放黑豆，做成葱香豆饭」
func hint_text(h: Dictionary) -> String:
	var needs: Array[String] = []
	for n: String in h["needs"]:
		needs.append(UiText.t(TOKENS[n]) if TOKENS.has(n) else Names.of(flow.run.items.get_def(StringName(n))))
	var dish: String = Names.pick(h["name"], "") if h["name"] is Dictionary else Names.of(flow.run.items.get_def(h["name"]))
	return UiText.t("garden.cook_hint") % [UiText.t("tip.list_sep").join(needs), dish]


func confirm() -> void:
	if not _ok.disabled:
		cooked.emit(picks.duplicate())
