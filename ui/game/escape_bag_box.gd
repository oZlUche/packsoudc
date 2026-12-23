## ESCAPE-BAG-01「抛包」确认框的内容：选哪一只 → 逐件写会失去什么、合计值多少 → 能换的几样各一颗键，按下就扔。
## 地图、事件屏、战前屏共用；规则都在 [EscapeBag]，这里只画、只转交 [method GameFlow.throw_bag]
class_name EscapeBagBox
extends VBoxContainer

signal closed()
## 扔成了；[param line] 是要在地图上说一句的话（没有 = 空串）
signal thrown(line: String)

const WIDTH := 520.0
const LIST_MAX := 330.0

var _flow: GameFlow = null
var _uid := -1
var _busy := false


func _init(flow: GameFlow) -> void:
	_flow = flow
	add_theme_constant_override("separation", 10)
	custom_minimum_size.x = WIDTH
	var ready_bags := EscapeBag.bags(flow.run)
	ready_bags.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:     # 走够步数的排前面，默认选它
		var ra := EscapeBag.steps_of(flow.run, a.uid) >= EscapeBag.STEPS
		var rb := EscapeBag.steps_of(flow.run, b.uid) >= EscapeBag.STEPS
		return ra if ra != rb else a.uid < b.uid)
	if not ready_bags.is_empty():
		_uid = ready_bags[0].uid


func _ready() -> void:
	_fill()


func pick(uid: int) -> void:
	_uid = uid
	_fill()


func bag_uid() -> int:
	return _uid


func _fill(note: String = "") -> void:
	UiTheme.clear_children(self)
	var run := _flow.run
	var p := EscapeBag.plan(run, _uid)
	var all := EscapeBag.bags(run)
	if all.size() > 1:
		var tabs := HFlowContainer.new()
		for i in all.size():
			var uid := all[i].uid
			var tab := UiTheme.make_button("%d · %s" % [i + 1, Names.of_item(all[i])], func(): pick(uid), UiPalette.Tier.SECONDARY if uid == _uid else UiPalette.Tier.MINOR, 14)
			tab.name = "Bag%d" % uid
			tabs.add_child(tab)
		add_child(tabs)
	if p["bag"] == null:
		_line(EscapeBag.tx("x_changed"), UiPalette.HP)
	else:
		_ledger(p)
	if p["why"] != "":
		_line(EscapeBag.reason_text(run, p["why"], _uid), UiPalette.HP)
	elif note != "":
		_line(note, UiPalette.HP)
	for e: Dictionary in p["effects"]:
		var why := String(e["why"])
		var text := String(e["text"])
		if why == "need":
			text = EscapeBag.tx("need") % [text, int(e["need"])]
		elif why != "":
			text += "\n" + EscapeBag.tx(why)
		var b := UiTheme.make_button(text, throw_for.bind(String(e["id"]), int(e["target"]), String(p["key"])), UiPalette.Tier.SECONDARY, 14)
		b.name = "Do_%s_%d" % [e["id"], e["target"]]
		b.disabled = p["why"] != "" or why != ""
		add_child(b)
	var no := UiTheme.make_button(EscapeBag.tx("cancel"), func(): closed.emit(), UiPalette.Tier.MINOR, 14)
	no.name = "Cancel"
	add_child(no)


## 会失去的每一件一行：包本身、里面的、跨着的；拿不走的标红写原因
func _ledger(p: Dictionary) -> void:
	_line(EscapeBag.tx("lose"), UiPalette.DIM)
	var rows := LedgerRows.new()
	rows.name = "Losses"
	rows.add_row(Names.of_item(p["bag"]), "")
	for r: Dictionary in p["items"]:
		var it: ItemInstance = r["inst"]
		var label := Names.of_item(it) + (" ×%d" % it.stack_count() if it.stack_count() > 1 else "")
		if r["why"] != "":
			rows.add_row(label, EscapeBag.tx(r["why"]), UiPalette.HP)
		else:
			rows.add_row(label, "%d%s" % [r["value"], LedgerRows.COIN])
	var scroll := UiTheme.vscroll()
	scroll.size_flags_vertical = Control.SIZE_FILL
	scroll.add_child(rows)
	scroll.custom_minimum_size.y = minf(rows.get_combined_minimum_size().y, LIST_MAX)
	add_child(scroll)
	var sum := LedgerRows.new()
	sum.name = "Total"
	sum.add_row(EscapeBag.tx("empty") if (p["items"] as Array).is_empty() else EscapeBag.tx("total"), "%d%s" % [p["value"], LedgerRows.COIN])
	add_child(sum)


func _line(text: String, color: Color) -> void:
	add_child(UiTheme.make_wrapped(text, 14, color, WIDTH))


## 按下某一样：扔成了报 [signal thrown]；没扔成重画一遍、写原因，什么都没失去。返回空串 = 扔成了
func throw_for(id: String, target: int, key: String) -> String:
	if _busy:
		return EscapeBag.tx("x_changed")
	_busy = true
	var run := _flow.run
	var line := ""
	if id == EscapeBag.DELAY and run.hunters != null and run.hunters.by_uid(target) != null:
		line = EscapeBag.tx("done_delay") % EscapeBag.hunter_name(run, run.hunters.by_uid(target))
	elif id == EscapeBag.CUT:
		line = EscapeBag.tx("done_cut") % EscapeBag.EXIT_CUT
	var why := _flow.throw_bag(_uid, id, target, key)
	if why == "":
		thrown.emit(line)
		return ""
	_busy = false
	_fill(why)
	return why
