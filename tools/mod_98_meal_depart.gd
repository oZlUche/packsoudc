## MOD-98 出发吃饭对照表（只读，用临时存档路径，不碰正式存档）：
##     godot --headless --path . --script res://tools/mod_98_meal_depart.gd -- --out table.md
## 真实 GameFlow + 真实食堂：有饭、空饭、照格摆、出发失败、换趟回执、报价后换格、关项、设施未开、同趟重试，
## 每行列操作单、执行结果、锅件数前→后、开过饭标记、上次吃饭种类。退出码 0。
extends SceneTree

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const PREFIX := "mod98_tool"


static func _flow(c: TestSupport.Content, open: bool) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	f.meta.funds = 1000
	if open:
		C355._open(f)
	return f


static func _add(f: GameFlow, grid: GridInventory, id: StringName) -> void:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	grid.try_add(inst, true)


static func _kit(c: TestSupport.Content) -> LoadoutDef:
	for l in c.loadouts:
		if l.id == &"standard":
			return l
	return c.loadouts[0] if not c.loadouts.is_empty() else LoadoutDef.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var c := TestSupport.load_content("free_mode")
	var lines: Array[String] = ["# MOD-98 出发失败后保留食堂备饭", "", "| 场景 | 操作单 | 执行 | 锅件数 | 开过饭 | 上次吃饭 |", "|---|---|---|---|---|---|"]
	for sc in ["有饭", "空饭", "照格摆", "出发失败", "换趟回执", "报价后换格", "关项", "设施未开", "同趟重试"]:
		ItemInstance.reset_uid_counter()
		var f := _flow(c, sc != "设施未开")
		var snap := K.snapshot({K.CANTEEN_EAT: false}) if sc == "关项" else K.snapshot({})
		if sc == "照格摆":
			_add(f, f.meta.canteen.store, &"black_bean")
			f.meal_mode = GameFlow.MEAL_CELLS
			f.meal_cells = [{"id": "black_bean", "x": 0, "y": 0, "rot": 0}]
		elif sc != "空饭":
			_add(f, f.meta.canteen.pot, &"black_bean")
			_add(f, f.meta.canteen.pot, &"sour_wheat")
			f.meta.canteen.eat()
		var before := f.meta.canteen.pot.item_count()
		var ticket := Mod98Meal.quote(f, snap, c.chapter, "S1#1")
		var receipt := {"ok": true, "trip": "S1#1"}
		match sc:
			"出发失败":
				receipt = Mod98Meal.receipt_of(f.begin(c.chapter, _kit(c), 3, [] as Array[int], null, [], null, &"", 0, -1, 0, 99999999), "S1#1")
			"换趟回执":
				receipt = {"ok": true, "trip": "S1#2"}
			"报价后换格":
				var it := f.meta.canteen.pot.items()[0] as ItemInstance
				f.meta.canteen.pot.remove(it.uid)
				f.meta.canteen.pot.place(it, Vector2i(3, 3), 0)
		var book := Mod98Meal.fresh_book()
		var r := Mod98Meal.commit(f, snap, c.chapter, book, ticket, receipt)
		if sc == "同趟重试":
			_add(f, f.meta.canteen.pot, &"black_bean")
			before = f.meta.canteen.pot.item_count()
			r = Mod98Meal.commit(f, snap, c.chapter, Mod98Run.restore(JSON.parse_string(JSON.stringify(Mod98Run.save(r["book"])))), ticket, receipt)
		lines.append("| %s | %s | %s | %d→%d | %s | %s |" % [sc, ",".join(ticket["ops"]) if not (ticket["ops"] as Array).is_empty() else "—",
			"执行" if bool(r["ok"]) else String(r["why"]), before, f.meta.canteen.pot.item_count(), str(f.meta.canteen.eaten),
			String(f.meta.canteen.last.get("kind", "—"))])
		Support.cleanup(PREFIX)
	var text := "\n".join(lines) + "\n"
	if path != "":
		var fa := FileAccess.open(path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
