extends SceneTree
## AREA-03 的三个数：一路直奔底下和每层慢慢拿各带出多少；铃用掉几次；一趟值多少，和主图开宝箱比。
## 用法：godot --headless --path . -s res://tools/old_well_probe.gd

const TRIPS := 200
const CAP := 20000     # 单件最多按这么多算，免得一件盖过全部


func _init() -> void:
	var f := NodeTrial.new_flow("user://probe_well")
	f.meta.grant_unlock(&"main:tangled_wood")
	f.meta.core_clears.append(&"tangled_wood")
	f.skip_prologue()
	for way: String in ["直奔", "慢慢拿"]:
		var worth: Array[int] = []
		var rings := 0
		var pieces := 0
		for s in TRIPS:
			f.meta.side_waits.clear()
			var m := WellModule.of(f.begin(f.chapter_of(&"old_well"), null, s + 1))
			f.resume()
			if f.screen == GameFlow.Screen.EVENT:
				f.choose_event(0)
				f.resume()
			_trip(f, m, way == "直奔")
			rings += m.rung
			pieces += m.sent.size()
			worth.append(m.sent.reduce(func(sum: int, i: StringName) -> int: return sum + mini(ItemValue.of(f.items.get_def(i)), CAP), 0))
		worth.sort()
		print("%s：平均 %d，中位 %d，拉铃 %.2f 次，带上来 %.1f 件" % [way, worth.reduce(func(a: int, b: int) -> int: return a + b, 0) / float(TRIPS), worth[TRIPS >> 1], rings / float(TRIPS), pieces / float(TRIPS)])
	for r in [2, 3, 4]:
		var sum := 0
		for i in 100:
			NodeTrial.enter(f, {"kind": "chest", "chapter": "tangled_wood", "rarity": r, "items": "knife", "seed": i + 1})
			f.open_chest()
			for id in f.run.events.current_search.found:
				sum += mini(ItemValue.of(f.items.get_def(StringName(String(id)))), CAP)
		print("主图上开一只 %d 档宝箱：平均 %d" % [r, roundi(sum / 100.0)])
	_main_map(f)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	quit()


## 每层都把放得下的往桶里、袋里装，桶在手边就先装桶再拉铃；[param rush] = 前六层只路过。
## 没有光的那几层不知道值多少，按占格大的先拿。到底以后剩下的钟用来等桶
func _trip(f: GameFlow, m: WellModule, rush: bool) -> void:
	while m.next_id() >= 0:
		f.well_down()
		if not rush or m.depth() > 6:
			_grab(f, m)
	while m.depth() == m.bottom() and m.ground.item_count() > 0 and m.rings_left() > 0 and CountdownModule.of(f.run).left() > 1:
		f.well_wait()
		_grab(f, m)
	f.well_up()


func _grab(f: GameFlow, m: WellModule) -> void:
	var list := m.ground.items().duplicate()
	list.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return _guess(a) > _guess(b))
	for inst: ItemInstance in list:
		var pail := m.pail if m.pail_here() and m.rings_left() > 0 else null
		if (pail != null and InventoryService.transfer_auto(m.ground, inst.uid, pail)) or InventoryService.transfer_auto(m.ground, inst.uid, m.sack):
			_from[inst.uid] = m.depth()
			continue
		_swap(m, inst, pail if pail != null else m.sack)
	# 第一次铃随便用，剩下两次留给没有光的那几层
	if m.can_ring() and m.pail.free_cell_count() <= 4 and (m.rings_left() > 2 or m.is_dark()) or m.depth() == m.bottom():
		f.well_ring()


var _from: Dictionary = {}     # 编号 → 哪一层拿的


## 放不下就扔掉浅两层以上拿的，腾地方给它
func _swap(m: WellModule, inst: ItemInstance, to: GridInventory) -> void:
	var old: Array = to.items().filter(func(i: ItemInstance) -> bool: return int(_from.get(i.uid, 0)) <= m.depth() - 2)
	old.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return int(_from[a.uid]) < int(_from[b.uid]))
	while not old.is_empty() and not to.can_admit(inst.def):
		to.remove((old.pop_front() as ItemInstance).uid)
	if InventoryService.transfer_auto(m.ground, inst.uid, to):
		_from[inst.uid] = m.depth()


func _guess(i: ItemInstance) -> float:
	return float(i.def.cell_count()) if WellThings.is_shade(i.def) else ItemValue.of(i.def) / float(i.def.cell_count())


## 林海上随便走 14 步，踩到搜索点、宝箱、普通战斗能拿到的（金币和装不下都不算）
func _main_map(f: GameFlow) -> void:
	var each := {"search": 0.0, "chest": 0.0, "battle": 0.0}
	for kind: String in each:
		for i in 60:
			NodeTrial.enter(f, {"kind": kind, "chapter": "tangled_wood", "seed": i + 1})
			f.run.player_baseline = CombatantBaseline.with_hp(100000)
			var got: Array = []
			if kind == "chest":
				f.open_chest()
				got = f.run.events.current_search.found
			else:
				for row in NodeTrial.play(f):
					got.append_array(row.get("items", []))
			for id: Variant in got:
				var def := f.items.get_def(StringName(String(id)))
				each[kind] += mini(ItemValue.of(def), CAP) / 60.0 if def != null else 0.0
	var nodes := 0
	var hits := {"search": 0, "chest": 0, "battle": 0}
	for s in 40:
		var r := f.begin(f.chapter_of(&"tangled_wood"), null, s + 1)
		for id: int in r.map.node_ids():
			nodes += 1
			var type := String(r.map.get_node(id).type)
			if hits.has(type):
				hits[type] += 1
	var worth := 0.0
	for kind: String in each:
		worth += 14.0 * hits[kind] * each[kind] / nodes
		print("主图 %s：占 %d%% 的点，平均 %d" % [kind, 100 * hits[kind] / nodes, each[kind]])
	print("主图随便走 14 步平均 %d" % worth)
