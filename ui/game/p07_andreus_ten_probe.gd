## P07-L1-18 A1：地图上的「探头」（安德烈乌斯持 01S3）。站在已知、未交战的固定战点旁边时，每个目标一行：洞察几层、
## 付 1／2／3 点的键；选了点数先给看代价（倒计时从几到几、洞察从几到几），再按「确认」才付。走开、目标打完了就收掉。
## 底部居中，在「已脱身」那块上面。付的事交 [method GameFlow.ten_probe]（倒计时、猎手、判负走原路）。
class_name P07AndreusTenProbe
extends PanelContainer

const KEY_SIZE := Vector2(72, 34)
const OK_SIZE := Vector2(110, 34)
const BOTTOM := 150.0

var flow: GameFlow = null
var _rows: Dictionary = {}     # 目标点号 → {node, keys, ok, line}
var _pick: Dictionary = {}     # 目标点号 → 选的点数


func _init(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "TenProbe"
	theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(self, UiTheme.PANEL_HUD_WELL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.name = "Rows"
	add_child(col)
	var run := flow.run
	for t in P07AndreusTen.targets_near(run, run.travel.current_id):
		col.add_child(_row(t))
	resized.connect(_place)


## 地图这一刻要不要这块：持探头、站在至少一个目标旁边、地图上空着
static func wanted(run: RunState) -> bool:
	if not P07AndreusTen.holds(run, P07AndreusTen.PROBE) or run.travel == null or run.phase != RunState.Phase.ON_MAP:
		return false
	if not run.events.pending_battle.is_empty() or not run.events.pending.is_empty():
		return false
	return not P07AndreusTen.targets_near(run, run.travel.current_id).is_empty()


func _row(t: MapNode) -> Control:
	var run := flow.run
	var box := VBoxContainer.new()
	box.name = "Probe_%d" % t.id
	var head := UiTheme.hbox(10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(head)
	var title := UiTheme.make_label(_title(t), 15, UiTheme.INK)
	title.name = "Head"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	var keys: Array[Button] = []
	var paid := P07AndreusTen.probe_paid(run, t)
	if paid > 0:
		var done := UiTheme.make_label(P07AndreusTen.tx("probe_done") % paid, 14, UiTheme.INK)
		done.name = "Done"
		head.add_child(done)
	else:
		for n in range(1, 4):
			var k := UiTheme.flat_key(P07AndreusTen.tx("probe_key") % n, UiTheme.PAPER, LevelPickPanel.KEY_LINE,
				LevelPickPanel.KEY_HOVER, UiTheme.INK, KEY_SIZE, 14)
			k.name = "Pay%d" % n
			k.toggle_mode = true
			var why := P07AndreusTen.probe_why(run, t, n)
			if why != "":
				k.disabled = true
				k.tooltip_text = P07AndreusTen.tx(why)
			k.pressed.connect(func(): choose(t.id, n))
			head.add_child(k)
			keys.append(k)
	var ok := UiTheme.flat_key(P07AndreusTen.tx("probe_ok"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER,
		UiTheme.INK, OK_SIZE, 14)
	ok.name = "Confirm"
	ok.disabled = true
	ok.visible = paid <= 0
	ok.pressed.connect(func(): confirm(t.id))
	head.add_child(ok)
	var line := UiTheme.make_label("", 13, UiTheme.INK)
	line.name = "Cost"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.visible = false
	box.add_child(line)
	var note := UiTheme.make_label("", 13, UiTheme.INK_WARN)     # QA-Action-Ledger ten-write：写档没成功的那一句
	note.name = "SaveNote"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.visible = false
	box.add_child(note)
	if paid > 0:     # ANDREUS-02：付过一次就能随时重看开场预演（换了装备跟着重算），不再花倒计时
		var four := P07FourSecondPanel.for_page(run, t)
		if four != null:
			box.add_child(four)
	_rows[t.id] = {"node": t, "keys": keys, "ok": ok, "line": line, "note": note}
	return box


func _title(t: MapNode) -> String:
	var parts: Array[String] = [P07AndreusTen.tx("probe_head")]
	var m := P07AndreusTen.marks(flow.run, t)
	if m > 0:
		parts.append(P07AndreusTen.tx("marks") % m)
	parts.append(P07AndreusTen.tx("insight") % P07AndreusTen.insight(flow.run, t))
	return " · ".join(parts)


## 选点数：给看代价，「确认」亮起
func choose(target: int, n: int) -> Dictionary:
	if not _rows.has(target):
		return {}
	var row: Dictionary = _rows[target]
	for k in row["keys"]:
		(k as Button).set_pressed_no_signal((k as Button).name == "Pay%d" % n)
	var q := P07AndreusTen.probe_quote(flow.run, row["node"], n)
	var line := row["line"] as Label
	if int(q["left"]) >= 0:
		line.text = P07AndreusTen.tx("probe_cost") % [int(q["left"]), int(q["after"]), int(q["insight"]),
			int(q["insight"]) + int(q["gain"])]
	else:
		line.text = P07AndreusTen.tx("probe_cost_free") % [int(q["insight"]), int(q["insight"]) + int(q["gain"])]
	var first := P07AndreusTen.foe_first(flow.run, row["node"])     # 预演：敌方首击从几秒到几秒
	var per := P07AndreusTen.insight_step(flow.run)
	if first >= 0:
		line.text += " · " + P07AndreusTen.tx("first_at") % [P07AndreusTen._secs(first + P07AndreusTenInsight.delay_of(int(q["insight"]), per)),
			P07AndreusTen._secs(first + P07AndreusTenInsight.delay_of(int(q["insight"]) + int(q["gain"]), per))]
	line.visible = true
	(row["ok"] as Button).disabled = String(q["why"]) != ""
	_pick[target] = n
	if not (row["ok"] as Button).disabled:
		KeyWalk.turn_to(row["ok"])     # KEYS-01：选了点数，框自己到「确认」；写档没成退回来的也停在这儿，按一下就是重试
	return q


## 「确认」：付选好的点数（"" = 付了；这块随地图刷新重建。写档没成功 = 地图整页重建，新的这块见 [method failed]）
func confirm(target: int) -> String:
	if not _pick.has(target) or not _rows.has(target):
		return P07AndreusTen.X_RANGE
	var ok := (_rows[target] as Dictionary)["ok"] as Button
	if ok.disabled:
		return P07AndreusTen.X_RANGE
	ok.disabled = true
	var why := flow.ten_probe(target, int(_pick[target]))
	if why != "":
		ok.disabled = false
	return why


## QA-Action-Ledger ten-write：上一次「确认」写档没成功、整局已退回付之前（这块随地图重建）：选回原来的点数、写「保存失败，本次操作
## 未生效。请重试。」；「确认」接得了键盘焦点就把焦点给它。不自动重试；再失败还是这一句，付成了这块重建就没了
func failed(target: int, n: int) -> void:
	if not _rows.has(target):
		return
	choose(target, n)
	var row: Dictionary = _rows[target]
	var note := row["note"] as Label
	note.text = P07AndreusTen.tx(P07AndreusTen.X_SAVE)
	note.visible = true
	var ok := row["ok"] as Button
	if ok.disabled or ok.focus_mode == Control.FOCUS_NONE:
		return     # 这块的键是扁平键（不接键盘焦点，L1-18 原样）：没有焦点可回
	if ok.is_visible_in_tree():
		ok.grab_focus()
	else:
		ok.grab_focus.call_deferred()


func _ready() -> void:
	_place()


func _place() -> void:
	var host := get_parent_area_size()
	position = Vector2((host.x - size.x) / 2.0, host.y - size.y - BOTTOM)


func row_of(target: int) -> Dictionary:
	return _rows.get(target, {})
