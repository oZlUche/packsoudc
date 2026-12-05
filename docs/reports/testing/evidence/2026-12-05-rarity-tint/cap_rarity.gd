## 截仓库页：六档稀有度道具各摆几件，看每格稀有度底色（2026-12-05 调亮）。
##   DEMO_SCREEN=tech xvfb-run godot --path . --script res://docs/reports/testing/evidence/2026-12-05-rarity-tint/cap_rarity.gd -- <out.png>
extends CliTool

var _frames := 0
var _out := "user://rarity.png"
var _scene: Node = null


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	_scene = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	root.add_child(_scene)
	current_scene = _scene


func _fill() -> void:
	var flow: GameFlow = _scene.get("flow")
	var wh := flow.meta.warehouse
	for p in wh.pages:
		(p as GridInventory).clear()
	var ids := flow.items.ids()
	ids.sort_custom(func(a, b) -> bool:
		var da := flow.items.get_def(a)
		var db := flow.items.get_def(b)
		return da.rarity < db.rarity if da.rarity != db.rarity else String(a) < String(b))
	var per := {}
	for id in ids:
		var d := flow.items.get_def(id)
		if d.is_bag or d.cells_rotated(0).size() > 2:
			continue
		var r := d.rarity
		if int(per.get(r, 0)) >= 6:
			continue
		var inst := ItemInstance.create(d)
		if wh.try_add(inst, false):
			per[r] = int(per.get(r, 0)) + 1
	flow.show_meta()
	(_scene.call("base") as Node).call("show_tab", "warehouse")
	if OS.get_environment("SHOT_DRAG") != "":
		for v in _scene.get_tree().get_nodes_in_group(InventoryView.GROUP):
			(v as InventoryView).footprints = true     # 拿起时那层（239）
			(v as InventoryView).queue_redraw()


## SHOT_RUN=1（配 DEMO_SCREEN=map）：局内背包窗，皮包上的道具
func _fill_run() -> void:
	var flow: GameFlow = _scene.get("flow")
	var board: GridInventory = flow.run.board
	for raw in board.items():
		var inst := raw as ItemInstance
		if not board.acts_as_bag(inst.def):
			board.remove(inst.uid)
	var ids := flow.items.ids()
	ids.sort()
	var per := {}
	for id in ids:
		var d := flow.items.get_def(id)
		if d.is_bag or d.cells_rotated(0).size() > 1:
			continue
		if int(per.get(d.rarity, 0)) >= 3:
			continue
		var inst := ItemInstance.create(d)
		if board.try_add(inst, false):
			per[d.rarity] = int(per.get(d.rarity, 0)) + 1
	var ov: Node = _scene.call("overlay")
	if ov != null:
		ov.queue_free()
	(_scene.call("base") as Node).call("toggle_bag")


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_scene.call("demo_fill")
	if _frames == 3:
		if OS.get_environment("SHOT_RUN") != "":
			_fill_run()
		else:
			_fill()
	if _frames < 8:
		return false
	var img := root.get_texture().get_image()
	img.save_png(_out)
	print("已保存截图: ", _out)
	finish(0)
	return true
