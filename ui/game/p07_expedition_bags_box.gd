## P07-L1-19：开局第二页棋盘下面的「每趟借包」一块（[P07ExpeditionBags]）。
## 题行「每趟借包 · 可用 N 格」；每个推荐槽一行：借 / 自有 / 卸下了 + 「换自有」「卸下」或「放回」；最后「恢复推荐」。
## 「卸下」先给看哪些东西要挪（放不下的列出来，确认键灰着），按「确认卸下」才动；拒绝时棋盘不动、写一句为什么
class_name P07ExpeditionBagsBox
extends VBoxContainer

signal stepped

const KEY_SIZE := Vector2(104, 32)
const WIDTH := 520.0

var flow: GameFlow = null
var board: GridInventory = null
var ch: CharacterDef = null
## 这一页卸下的借包（与开局屏共用同一个数组）
var off: Array = []
## 正在预览卸下的槽（"" = 没有）
var pending := ""
var _note := ""
## MOD-27：这一页的借包有效值（缺 = 按开着走，旧调用）
var eff_of: Callable = Callable()


func _init(p_flow: GameFlow, p_board: GridInventory, p_ch: CharacterDef, p_off: Array, p_eff: Callable = Callable()) -> void:
	flow = p_flow
	eff_of = p_eff
	board = p_board
	ch = p_ch
	off = p_off
	name = "ExpeditionBags"
	rebuild()


func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if flow == null or board == null or ch == null:
		return
	var r := P07ExpeditionBags.room(board, ch, flow.meta, flow.items, off)
	var title := UiTheme.make_label(P07ExpeditionBags.tx("title") + " · " + P07ExpeditionBags.tx("room") % int(r["free"]), 15, UiPalette.FG)
	title.name = "BagsRoom"
	title.tooltip_text = P07ExpeditionBags.tx("room_tip")
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(title)
	for row in P07ExpeditionBags.plan_rows(ch)["rows"]:
		add_child(_slot_row(String(row["slot"]), row))
	if pending != "":
		add_child(_preview_rows())
	var foot := UiTheme.hbox(10)
	add_child(foot)
	var back := _key(P07ExpeditionBags.tx("restore"), "BagsRestore", restore)
	back.tooltip_text = P07ExpeditionBags.tx("restore_tip")
	foot.add_child(back)
	if _note != "":
		var n := UiTheme.make_wrapped(_note, 13, UiPalette.DIM, WIDTH)
		n.name = "BagsNote"
		add_child(n)


func _slot_row(slot: String, row: Dictionary) -> HBoxContainer:
	var line := UiTheme.hbox(8)
	line.name = "Slot_" + slot
	var now := P07ExpeditionBags.slot_now(board, ch, off, slot)
	var kind := String(now["kind"])
	var who := Names.of(flow.items.get_def(row["id"]))
	var tag := P07ExpeditionBags.tx("own") if kind == P07ExpeditionBags.L.OWN else P07ExpeditionBags.tx("loan")
	var label := UiTheme.make_label("%s · %s（%d）" % [tag, who, int(row["cells"])], 14, UiPalette.FG if kind != "off" else UiPalette.DIM)
	label.name = "SlotName_" + slot
	label.custom_minimum_size.x = 220
	line.add_child(label)
	if kind == P07ExpeditionBags.L.LOAN:
		var sw := _key(P07ExpeditionBags.tx("swap"), "Swap_" + slot, swap.bind(slot))
		sw.tooltip_text = P07ExpeditionBags.tx("swap_tip")
		sw.disabled = P07ExpeditionBags.own_for(flow.meta, board, slot) == null
		line.add_child(sw)
		line.add_child(_key(P07ExpeditionBags.tx("unload"), "Unload_" + slot, preview.bind(slot)))
	elif kind == "off":
		line.add_child(_key(P07ExpeditionBags.tx("put_back"), "PutBack_" + slot, put_back.bind(slot)))
	return line


func _preview_rows() -> VBoxContainer:
	var box := UiTheme.vbox(4)
	box.name = "UnloadPreview"
	var p := Mod16LoanRules.step(eff(), board, ch, flow.meta, flow.items, off, "preview", [pending])
	var moves: Array = p["note"].get("moves", [])
	var stuck: Array = p["note"].get("stuck", [])
	var text := ""
	if String(p["why"]) == Mod16LoanRules.WHY_OFF:
		text = Mod27LoanGate.tx("off")     # MOD-27：关着，不讲挪不挪
	elif not stuck.is_empty():
		text = P07ExpeditionBags.tx("stuck") % _names(stuck)
	elif moves.is_empty():
		text = P07ExpeditionBags.tx("no_moves")
	else:
		text = P07ExpeditionBags.tx("moves") % _names(moves)
	var l := UiTheme.make_wrapped(text, 13, UiPalette.FG, WIDTH)
	l.name = "UnloadLines"
	box.add_child(l)
	var keys := UiTheme.hbox(10)
	box.add_child(keys)
	var ok := _key(P07ExpeditionBags.tx("confirm"), "UnloadConfirm", unload.bind(pending))
	ok.disabled = not bool(p["ok"])
	keys.add_child(ok)
	keys.add_child(_key(P07ExpeditionBags.tx("cancel"), "UnloadCancel", cancel))
	return box


func _names(rows: Array) -> String:
	var out: Array[String] = []
	for r in rows:
		var d := flow.items.get_def(StringName((r as Dictionary)["id"]))
		out.append(Names.of(d) if d != null else String((r as Dictionary)["id"]))
	return "、".join(out)


func _key(t: String, id: String, on_press: Callable) -> Button:
	var k := UiTheme.flat_key(t, UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 14)
	k.name = id
	k.pressed.connect(on_press)
	return k


## MOD-27：有效值（关着时每一步都拒绝，棋盘不动）
func eff() -> Dictionary:
	if eff_of.is_valid():
		return eff_of.call()
	return {"on": true, "why": ""}


func _after(r: Dictionary) -> bool:
	if bool(r["ok"]):
		_note = ""
	elif String(r["why"]) == Mod16LoanRules.WHY_OFF:
		_note = Mod27LoanGate.tx("off")
	else:
		_note = P07ExpeditionBags.L.text(String(r["why"]), UiText.lang)
	pending = ""
	rebuild()
	if bool(r["ok"]):
		stepped.emit()
	return bool(r["ok"])


## 「换自有」：包架里同款的第一只原位换上
func swap(slot: String) -> bool:
	var own := P07ExpeditionBags.own_for(flow.meta, board, slot)
	if own == null:
		return false
	return _after(Mod16LoanRules.step(eff(), board, ch, flow.meta, flow.items, off, "swap", [slot, own.uid]))


## 「卸下」：先预览
func preview(slot: String) -> void:
	pending = slot
	_note = ""
	rebuild()


func cancel() -> void:
	pending = ""
	rebuild()


func unload(slot: String) -> bool:
	return _after(Mod16LoanRules.step(eff(), board, ch, flow.meta, flow.items, off, "unload", [slot]))


func put_back(slot: String) -> bool:
	return _after(Mod16LoanRules.step(eff(), board, ch, flow.meta, flow.items, off, "put_back", [slot]))


func restore() -> bool:
	return _after(Mod16LoanRules.step(eff(), board, ch, flow.meta, flow.items, off, "restore"))
