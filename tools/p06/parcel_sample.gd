extends SceneTree
## P06-3 r2 真实包裹样本（给 P06-4 开包对接用）：隔离存档 `user://test_p06sample_*`，试验开关在本工具里打开。
## 在 free_mode 种子 1 开局，地上放两件小东西（其中一件堆 3），战败结算；把这张图的包写成 JSON。
##     godot --headless --path . --script res://tools/p06/parcel_sample.gd -- <out.json>
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "p06sample"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://p06_parcel_sample.json"
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	f.settings.p06_entrust = true
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1)
	if run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	var d1: ItemDef = Protect._small(c)
	Entrust._on_ground(run, d1)
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d != null and d.stackable and MetaState.keeps(d) and not d.is_ticket():
			Entrust._on_ground(run, d).set_stack(3)
			break
	run.fail(&"p06_sample")
	f.resume()
	var p := P06MapParcels.of(f.meta, c.chapter.id)
	var text := JSON.stringify({"map": String(c.chapter.id), "done": f.result.parcel_done, "count": P06MapParcels.count_of(p),
		"entries": (p.get("items", []) as Array).size(), "parcel": p}, "  ", false) + "\n"
	var fa := FileAccess.open(out, FileAccess.WRITE)
	fa.store_string(text)
	fa.close()
	print("SAMPLE ", out, " done=", f.result.parcel_done, " entries=", (p.get("items", []) as Array).size(), " count=", P06MapParcels.count_of(p))
	Support.cleanup(PREFIX)
	quit(0)
