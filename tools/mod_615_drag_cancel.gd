## MOD-615 编辑器拖动取消和右键删路的输入顺序（只读：只动编辑器手上的内存副本，不改地图视图与编辑器，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_615_drag_cancel.gd -- --table
## 实际编辑器放进 1600×1000 子视口，鼠标经视口的 push_input 投递，一帧一个事件；再同步（一口气）跑一遍，两遍逐步对照。
## 退出 0 = 两遍逐步一致、除「按住左键右键两下」外每个情形都判对，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const SEED := 20266150

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _begun := false
var _runner = null
var _port: SubViewport = null
var _frames := 0


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid


func _editor() -> Array:
	var port := SubViewport.new()
	port.size = Vector2i(1600, 1000)
	root.add_child(port)
	var ed: Control = load("res://ui/map_editor/map_editor.tscn").instantiate()
	port.add_child(ed)
	Mod615Walk.settle(ed)
	Mod615Walk.settle(ed)
	return [Mod615Walk.new(ed, port), port]


func tick(_delta: float) -> bool:
	if not _begun:
		_begun = true
		var wp := _editor()
		_port = wp[1]
		_runner = Mod615Survey.Runner.new(wp[0])
		return false
	_frames += 1
	if _runner.next():
		return false
	_report()
	return false


func _report() -> void:
	var framed: Array = _runner.out
	_port.queue_free()
	var wp := _editor()
	var sync := Mod615Survey.run_all(wp[0])
	(wp[1] as Node).queue_free()
	var same := str(Mod615Survey.step_table(framed)) == str(Mod615Survey.step_table(sync))
	var ok := same
	for r in framed:
		if r.case != "普通路 · 按住左键右键两下":
			ok = ok and bool(r.judge.ok)
	print("# MOD-615 编辑器拖动取消和右键删路的输入顺序\n")
	print("一帧一个事件共 %d 帧；与同步跑一遍逐步对照：%s。\n" % [_frames, "一致" if same else "不一致"])
	var tg: Dictionary = _runner.tg
	var e: MapEdge = tg.cross_with
	print("图：自由模式种子 31 的内存副本，加一条传送 0—20（费用 2）。普通路目标 = 2—3 的弦中点；交叉处 = 传送 0—20 与 %d—%d 两根弦的交点；Shift 起点 %d、终点 %d（不相连）。拖动门槛 6 像素（挪过才算拖）。\n" % [
		mini(e.from_id, e.to_id), maxi(e.from_id, e.to_id), int(tg.a), int(tg.b)])
	print("## 总表\n")
	print("\n".join(Mod615Survey.table(framed)))
	print("\n## 逐步表\n")
	print("\n".join(Mod615Survey.step_table(framed)))
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.sort()
	return out
