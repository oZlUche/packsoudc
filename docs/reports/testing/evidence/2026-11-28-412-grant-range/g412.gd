extends SceneTree
## 412：八件史诗 / 传说道具的增益格（十字、斜角、隔一格）在棋盘上的标记和悬浮窗。xvfb + opengl3 跑：
##   xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --script res://docs/reports/testing/evidence/2026-11-28-412-grant-range/g412.gd -- <输出目录>
const IDS := [&"molten_scale", &"permafrost_marrow", &"thunder_plume", &"bonesplit_claw", &"undying_ember", &"frigid_tear", &"thunder_marrow", &"unclotting_blood"]
var out := ""
var host: Control
var view: InventoryView
var tip: HoverTip
var items: ItemDatabase
var i := -1
var f := 0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://g412"
	DirAccess.make_dir_recursive_absolute(out)
	items = ItemDatabase.new()
	items.load_dir()
	root.size = Vector2i(1280, 800)
	host = Control.new()
	host.size = Vector2(1280, 800)
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.12, 0.14)
	bg.size = host.size
	host.add_child(bg)
	root.add_child(host)

func _setup(id: StringName) -> void:
	if view != null:
		view.queue_free()
	if tip != null:
		tip.queue_free()
	var board := GridInventory.new(Vector2i(7, 7), 1)
	var inst := ItemInstance.create(items.get_def(id))
	board.place(inst, Vector2i(3, 2), 0)
	# 几把一格宽的武器压在部分增益格上：点亮的和没点亮的都看得到
	for at in [Vector2i(3, 0), Vector2i(1, 1), Vector2i(5, 3), Vector2i(0, 5)]:
		board.place(ItemInstance.create(items.get_def(&"knife")), at, 0)
	view = InventoryView.new()
	view.inventory = board
	view.show_adjacency = true
	view.position = Vector2(40, 40)
	view.size = Vector2(board.size) * InventoryView.CELL
	host.add_child(view)
	tip = HoverTip.new()
	host.add_child(tip)
	tip.watch(view)
	InventoryView.focused = inst
	var on := InputEventMouseMotion.new()
	on.position = Vector2(3.5, 2.5) * InventoryView.CELL
	view.gui_input.emit(on)
	print("G412 %s 增益格 %d：%s" % [id, inst.def.adjacency.grant_cells.size(), ItemTooltip.describe(inst, board).replace("\n", " / ")])

func _process(_d: float) -> bool:
	f += 1
	if i < 0 or f % 8 == 0:
		if i >= 0:
			var img := root.get_texture().get_image()
			if img != null:
				img.save_png("%s/g412_%d_%s.png" % [out, i + 1, IDS[i]])
		i += 1
		if i >= IDS.size():
			return true
		_setup(IDS[i])
	return false
