extends SceneTree
## AREA-02 的两个数：不会摆的人头一趟平均做到几条；一趟的报酬值多少，和主图上搜几个点比。
## 用法：godot --headless --path . -s res://tools/moving_day_probe.gd

const TRIPS := 300
const CAP := 20000     # 单件最多按这么多算，免得一件盖过全部


func _init() -> void:
	var f := NodeTrial.new_flow("user://probe_moving")
	f.meta.grant_unlock(&"main:sunken_mine")
	f.meta.core_clears.append(&"sunken_mine")
	f.skip_prologue()
	var hist := {}
	var total := 0
	var worth := [0.0, 0.0, 0.0, 0.0]
	for s in TRIPS:
		f.meta.side_waits.clear()
		var m := MovingModule.of(f.begin(f.chapter_of(&"moving_day"), null, s + 1))
		_careless(m)
		var n := m.picks()
		hist[n] = int(hist.get(n, 0)) + 1
		total += n
		for i in 4:     # 每次都挑三件里最贵的
			worth[i] += m.offer(i).map(func(d: ItemDef) -> int: return mini(ItemValue.of(d), CAP)).max()
	print("随手摆：平均 %.2f 条，分布 %s" % [float(total) / TRIPS, hist])
	print("四次挑选各值：%s，合计 %d" % [worth.map(func(v: float) -> int: return roundi(v / TRIPS)), roundi((worth[0] + worth[1] + worth[2] + worth[3]) / TRIPS)])
	for r in [2, 3, 4]:
		var sum := 0
		for i in 100:
			NodeTrial.enter(f, {"kind": "chest", "chapter": "sunken_mine", "rarity": r, "items": "knife", "seed": i + 1})
			f.open_chest()
			for id in f.run.events.current_search.found:
				sum += mini(ItemValue.of(f.items.get_def(StringName(String(id)))), CAP)
		print("主图上开一只 %d 档宝箱：平均 %d" % [r, roundi(sum / 100.0)])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	quit()


## 一间间走过去，纸条点了名的先搬，别的有空就搬，都放第一个塞得下的地方；知道他的东西和铁炉别要、空位留着
static func _careless(m: MovingModule) -> void:
	for at: int in m.rooms:
		var ground: GridInventory = m.rooms[at]
		var list: Array = ground.items().duplicate()
		list.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _named(m, a) and not _named(m, b))
		for inst: ItemInstance in list:
			var key := HouseThings.key_of(inst)
			if (m.notes.has("his") and HouseThings.HIS.has(key)) or (not _named(m, inst) and m.load_cells() >= 15):
				continue
			InventoryService.transfer_auto(ground, inst.uid, m.cart)


static func _named(m: MovingModule, inst: ItemInstance) -> bool:
	var key := HouseThings.key_of(inst)
	return m.notes.has(key) or (m.notes.has("pots") and HouseThings.POTS.has(key))
