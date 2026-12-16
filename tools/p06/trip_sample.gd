extends SceneTree
## P06-4 r2 交接样例（给 Codex / 二线 4B 对照）：隔离存档 `user://test_p06tripsample_*`，试验开关在本工具里打开。
## 真实失败形成包 → 新一趟出生 → 边界转换给 4A 的输入与 record → 局内档存读（同点）→ 开启前后局外 / 局内对照
## → 读档重访同一容器（分次取：先取一件再读档）。写成 JSON。
##     godot --headless --path . --script res://tools/p06/trip_sample.gd -- <out.json>
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "p06tripsample"


func _keys(box: GridInventory) -> Array:
	var out: Array = []
	if box == null:
		return out
	for raw in box.items():
		var inst := raw as ItemInstance
		out.append({"def": String(inst.def.id), "stack": inst.stack_count()})
	return out


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://p06_trip_sample.json"
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX, 10000.0)
	f.settings.p06_entrust = true
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1)
	if run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	Entrust._on_ground(run, Protect._small(c))
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d != null and d.stackable and MetaState.keeps(d) and not d.is_ticket():
			Entrust._on_ground(run, d).set_stack(3)
			break
	run.fail(&"p06_sample")
	f.resume()
	f.finish_result()
	var parcel := P06MapParcels.of(f.meta, c.chapter.id).duplicate(true)
	var sample := {"map": String(c.chapter.id), "parcel_before": parcel}
	# 第二趟：出生后落点
	run = f.begin(c.chapter, NodeScreens._kit(c), 2)
	if run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	var ex := {P06ParcelLocation.RUN: run.run_id, P06ParcelLocation.SEED: run.run_seed, P06ParcelLocation.MAP: String(c.chapter.id)}
	var pc := {P06ParcelLocation.MAP: String(c.chapter.id), P06ParcelLocation.EVENT: String(parcel.get("event", "")), P06ParcelLocation.OPEN: false}
	var points := P06ParcelTrip.points_of(run)
	var legal := points.filter(func(p: Dictionary) -> bool: return p[P06ParcelLocation.REACHABLE] and p[P06ParcelLocation.EXPLORABLE] and p[P06ParcelLocation.STANDALONE])
	sample["to_4a"] = {"expedition": ex, "parcel": pc, "points": points.size(), "legal": legal.size()}
	sample["trip_saved"] = run.to_dict().get("parcel_trip", {})
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	sample["reload"] = {"place": P06ParcelTrip.place(back), "same_node": P06ParcelTrip.node_of(back) == P06ParcelTrip.node_of(run)}
	var node := run.map.get_node(P06ParcelTrip.node_of(run))
	SafeTests.stand_on(run, node)
	node.state = MapNode.State.VISITED
	sample["open"] = f.open_parcel()
	sample["after_open"] = {"meta_has_parcel": not P06MapParcels.of(f.meta, c.chapter.id).is_empty(),
		"trip": run.parcel_trip, "box": _keys(run.parcel_box)}
	# 取一件进地上（演示分次取）再存读，重访同一容器
	var first: ItemInstance = run.parcel_box.items()[0]
	run.parcel_box.remove(first.uid)
	run.storage.insert(first)
	f.save()
	var again := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	sample["revisit"] = {"opened": bool(again.parcel_trip.get(P06ParcelTrip.OPENED, false)), "box": _keys(again.parcel_box),
		"place": P06ParcelTrip.place(again), "clue": P06ParcelTrip.clue(again, f.meta)}
	var text := JSON.stringify(sample, "  ", false) + "\n"
	var fa := FileAccess.open(out, FileAccess.WRITE)
	fa.store_string(text)
	fa.close()
	print("SAMPLE ", out, " open=", sample["open"], " box=", (sample["after_open"]["box"] as Array).size(), " revisit=", (sample["revisit"]["box"] as Array).size())
	Support.cleanup(PREFIX)
	quit(0)
