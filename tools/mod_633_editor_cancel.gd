## MOD-633 地图编辑器取消后的按键释放与失焦恢复（注入那一列；真实窗口那一列见 tools/mod_633_real.gd）：
##     godot --headless --path . --script res://tools/mod_633_editor_cancel.gd -- --table
## 实际编辑器放进 1600×1000 子视口，两份：原入口（视图不动）与副本（视图就地换成 [Mod633View]）。
## 同一串输入各走一遍，一帧一个事件；副本再同步跑一遍，逐步对照。只动编辑器手上的内存副本，不写预设与存档。
## 退出 0 = 副本除观察项外每个情形都判对、两遍逐步一致，且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const SEED := 20266330

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _stage := 0
var _runners: Array = []
var _ports: Array = []
var _frames := 0
var _sync_walk: Mod633Walk = null


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid


func _editor(port: SubViewport, as_copy: bool) -> Node:
	var ed: Control = load("res://ui/map_editor/map_editor.tscn").instantiate()
	port.add_child(ed)
	Mod633Walk.settle(ed)
	if as_copy:
		Mod633View.install(ed)
	Mod633Walk.settle(ed)
	Mod633Walk.settle(ed)
	return ed


func _walk(as_copy: bool) -> Mod633Walk:
	var port := SubViewport.new()
	port.size = Vector2i(1600, 1000)
	root.add_child(port)
	_ports.append(port)
	return Mod633Walk.new(_editor(port, as_copy), port, func() -> Node: return _editor(port, as_copy))


func tick(_delta: float) -> bool:
	if _stage == 0:
		_stage = 1
		_runners = [Mod633Survey.Runner.new(_walk(false)), Mod633Survey.Runner.new(_walk(true))]
		return false
	_frames += 1
	var a: bool = _runners[0].next()
	var b: bool = _runners[1].next()
	if a or b:
		return false
	if _sync_walk == null:
		_sync_walk = _walk(true)     # 同步那一遍的编辑器也先过一帧排版，再一口气跑
		return false
	_report()
	return false


func _report() -> void:
	var orig: Array = _runners[0].out
	var framed: Array = _runners[1].out
	var sync := Mod633Survey.run_all(_sync_walk)
	for p in _ports:
		(p as Node).queue_free()
	var same := str(Mod633Report.steps(framed)) == str(Mod633Report.steps(sync))
	var jo := Mod633Survey.judge(orig)
	var jc := Mod633Survey.judge(framed)
	var ok := same
	for j in jc:
		if not (j.case in Mod633Survey.WATCH):
			ok = ok and bool(j.ok)
	print("# MOD-633 地图编辑器取消后的按键释放与失焦恢复（注入）\n")
	print("一帧一个事件共 %d 帧；副本与同步跑一遍逐步对照：%s。\n" % [_frames, "一致" if same else "不一致"])
	if not same:
		var fa := Mod633Report.steps(framed)
		var sa := Mod633Report.steps(sync)
		for i in mini(fa.size(), sa.size()):
			if str(fa[i]) != str(sa[i]):
				print("头一处不同（第 %d 步）：\n帧跑 %s\n同步 %s\n" % [i, str(fa[i]), str(sa[i])])
				break
	var e: MapEdge = _runners[1].tg.cross_with
	print("图：自由模式种子 31 的内存副本，加一条传送（费用 2）。交叉处 = 传送与 %d—%d 两根弦的交点。拖动门槛 6 像素。\n" % [mini(e.from_id, e.to_id), maxi(e.from_id, e.to_id)])
	print("## 总表（原入口 / 副本，同一串输入）\n")
	print("\n".join(Mod633Report.summary(jo, jc)))
	print("\n## 逐步表（原入口 | 副本）\n")
	print("\n".join(Mod633Report.pair_steps(orig, framed)))
	seed(SEED)
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 副本判定 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "全对" if ok else "有错"])
	print("MOD633 %s" % ("OK" if same_rand and same_uid and same_files and ok else "FAIL"))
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
