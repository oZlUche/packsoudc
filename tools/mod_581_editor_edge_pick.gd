## MOD-581 编辑器鼠标改边时选中的道路与实际删除对象（只读：每个情形拿一份新 build 的副本交给编辑器，不写文件）：
##     godot --headless --path . --script res://tools/mod_581_editor_edge_pick.gd -- --table
## 退出 0 = 每次鼠标点击视图发的信号都等于独立按「先点、再按边序第一条直线」算的、编辑器删改的正是信号里那条，
## 且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const S := preload("res://core/run/mod_581/mod581_survey.gd")
const SCENE := "res://ui/map_editor/map_editor.tscn"
const SEED := 20265810

static var all_ok := true

var _ed: Node = null
var _files0: Array = []
var _want := 0
var _uid0 := 0


## 编辑器要进了场景树才搭界面（_ready），所以放到第一帧再做
func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid
	_ed = load(SCENE).instantiate()
	root.add_child(_ed)


func tick(_delta: float) -> bool:
	if _done:
		return true
	if not _ed.is_node_ready():
		return false
	seed(SEED)
	print(table(_ed))
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	_ed.queue_free()
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)
	return true


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _hits(list: Array) -> String:
	if list.is_empty():
		return "—"
	return "<br>".join(PackedStringArray(list.map(func(x): return "#%d %s（%.1f）" % [int(x[1]), x[2], float(x[0])])))


static func _ok(row: Dictionary) -> bool:
	if row.entry != "鼠标":
		return true
	if not (row.hit_nodes as Array).is_empty():
		return row.signal == "node_pressed"
	if not (row.hit_edges as Array).is_empty():
		var first: Array = (row.hit_edges as Array).duplicate()
		first.sort_custom(func(a, b): return int(a[1]) < int(b[1]))
		if String(row.signal_arg) != String(first[0][2]):
			return false
		return row.button != MOUSE_BUTTON_RIGHT or row.removed == [row.signal_arg]
	return row.signal == "empty_pressed" and (row.removed as Array).is_empty()


static func table(ed: Object) -> String:
	var r := S.run_all(ed)
	var lines: PackedStringArray = ["# MOD-581 编辑器鼠标改边时选中的道路与实际删除对象", ""]
	lines.append("自由模式原配置种子 %d 照生成器重试法 build 的图（%d 条边），每个情形拿一份新副本交给实际编辑器。鼠标入口 = 真实鼠标事件喂地图视图的 `_gui_input`（左键按下 + 松开、右键按下，可带 Shift），经 `press` / `node_at` / `edge_at` 发信号到编辑器。每次点击独立算：节点半径内的点、选边半径内「画出来的线」（看得见的目标：同一环上的画成圆弧，岔路口里的线走路口中心）和「两头连成的直线」（视图命中用的），都写边序与距离（画布单位）。「人工重叠图」= 在真实图副本上加边；「手发信号」= 直接发 `edge_pressed`。歧义点击只标出，不直接判错。" % [int(r.seed), int(r.real.edges)])
	lines.append("")
	lines.append("## 真实图每条边画出来的中点右键会怎样")
	lines.append("")
	lines.append("用视图自己的 `node_at` / `edge_at`（缩放 1.0，不改图）。共 %d 条非传送边，画成岔路口的 %d 组。" % [int(r.real.edges), int(r.real.junctions)])
	lines.append("")
	lines.append("| 画法 · 结果 | 条数 |")
	lines.append("|---|---:|")
	var keys: Array = (r.real.sweep as Dictionary).keys()
	keys.sort()
	for k in keys:
		lines.append("| %s | %d |" % [k, int(r.real.sweep[k])])
	lines.append("")
	lines.append("画出来的中点离直线最远的几条，和点中别的线的：")
	lines.append("")
	lines.append("| 边 | 画法 | 画出来的中点离直线 | 结果 |")
	lines.append("|---|---|---:|---|")
	var sw: Array = (r.sweep as Array).duplicate()
	sw.sort_custom(func(a, b): return float(a.sag) > float(b.sag))
	for s in sw.slice(0, 6):
		lines.append("| %s | %s | %.1f | %s%s |" % [s.row, "弧线或路口折线" if bool(s.arc) else "直线", float(s.sag), s.result, ("：" + String(s.other)) if String(s.other) != "" else ""])
	for s in sw:
		if String(s.result) == "别的线":
			lines.append("| %s | %s | %.1f | %s：%s |" % [s.row, "弧线或路口折线" if bool(s.arc) else "直线", float(s.sag), s.result, s.other])
	lines.append("")
	lines.append("## 逐次点击")
	lines.append("")
	lines.append("| 情形 | 来源 | 入口 | 键 | 模式 | 缩放 | 选中 | 压着的点 | 看得见的线 | 命中用的直线 | 判定 | 视图信号 | 删 | 加 |")
	lines.append("|---|---|---|---|---|---:|---:|---|---|---|---|---|---|---|")
	for row in r.rows:
		if not _ok(row):
			all_ok = false
		lines.append("| %s | %s | %s | %s | %s | %.2f | %s | %s | %s | %s | %s | %s %s | %s | %s |" % [row.case, row.source, row.entry,
			("Shift+左" if bool(row.shift) else "左") if row.button == MOUSE_BUTTON_LEFT else "右", "传送" if bool(row.portal_mode) else "普通",
			float(row.zoom), str(row.selected) if int(row.selected) >= 0 else "—",
			", ".join(PackedStringArray((row.hit_nodes as Array).map(func(x): return str(x[1])))) if not (row.hit_nodes as Array).is_empty() else "—",
			_hits(row.seen), _hits(row.hit_edges), row.kind, row.signal, str(row.signal_arg) if str(row.signal_arg) != "" else "",
			", ".join(PackedStringArray(row.removed)) if not (row.removed as Array).is_empty() else "—",
			", ".join(PackedStringArray(row.added)) if not (row.added as Array).is_empty() else "—"])
	lines.append("")
	var po: Array = r.real.portal_order_swapped
	lines.append("平行重边交换边序时，传送放到了第 %d 条；交给编辑器后（载入时校验）它被挪到第 %d 条（校验里的 `MapGenerator.run_without_portals` 先拿掉传送、校验完再追加到末尾）。" % [int(po[0]), int(po[1])])
	return "\n".join(lines)
