## QA-Recovery-Identity（4 r2）：开包时整包装进本局容器才提交，读不出或重复键的包不开，读档按核对依据补完 / 退回 / 暂缓。
## 对照 QA 压力样本（地上 39 / 40 / 70 件板甲战败后开包）与三种异常注入（单条读不出、重复键、只记已开没有容器），
## 以及双写中断：任何时候都不能一边可取一边可再开，也不能两边都没了。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Trip := preload("res://tests/run/test_p06_parcel_trip.gd")
const PREFIX := "p06_trip"
const PLATE := &"plate_cuirass"


## 第一趟地上放 [param plates] 件板甲再战败，返回生成的包
static func _seed_plates(t: TestCase, f: GameFlow, c, plates: int) -> Dictionary:
	var run := Trip._go(f, c, 1)
	var def: ItemDef = c.items.get_def(PLATE)
	for i in plates:
		Entrust._on_ground(run, def)
	var r := Trip._fail(f, run)
	t.check(r != null and r.parcel_done == P06MapParcels.DONE_CREATED, "%d 件板甲：战败生成包" % plates)
	return P06MapParcels.of(f.meta, c.chapter.id).duplicate(true)


## 能开 / 能取（到容器）各几处：任何时候至多一处
static func _ways(f: GameFlow) -> Array:
	return [1 if f.parcel_open_why() == "" else 0, 1 if f.parcel_box_here() else 0]


static func run_box_sizes(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity · 39 / 40 / 70 件板甲：开包后容器件数等于包的件数，续局读回不变，局外包取走；不会只装一部分就删包")
	var c = NodeScreens._content()
	for plates in [39, 40, 70]:
		var f := Trip._flow(c)
		var parcel := _seed_plates(t, f, c, plates)
		var n := P06MapParcels.count_of(parcel)
		t.check(n >= plates, "%d：包里至少这么多件（%d）" % [plates, n])
		var run := Trip._go(f, c, 60)
		Trip._at_parcel(run)
		t.eq(f.open_parcel(), "", "%d：开了" % plates)
		t.eq(P06ParcelTrip.box_count(run.parcel_box), n, "%d：容器件数 = 包的件数" % plates)
		t.check(not f.meta.map_parcels.has(String(c.chapter.id)), "%d：局外包取走" % plates)
		var f2 := Trip._flow(c, true)
		t.check(f2.continue_run(), "%d：续局" % plates)
		t.eq(P06ParcelTrip.box_count(f2.run.parcel_box) if f2.run != null else -1, n, "%d：读回容器件数不变" % plates)
		t.check(not f2.meta.map_parcels.has(String(c.chapter.id)), "%d：读回局外仍取走（只一份）" % plates)
		Support.cleanup(PREFIX)
	# 装箱本身：装不下就不给容器
	var few: Array[ItemInstance] = []
	for i in 3:
		few.append(ItemInstance.create(c.items.get_def(PLATE), 0))
	var box := P06ParcelTrip.box_of(few, 6)
	t.check(box != null and P06ParcelTrip.complete(box, few), "三件：全部装下")
	var odd: Array[ItemInstance] = [ItemInstance.create(c.items.get_def(PLATE), 0), null]
	t.is_null(P06ParcelTrip.box_of(odd, 6), "有一件没有定义：不给容器")


static func run_unreadable(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity · 包里一条读不出、两条同键：不显示开启，硬开也不开；包、局内都原样")
	var c = NodeScreens._content()
	for kind in ["unknown", "duplicate"]:
		var f := Trip._flow(c)
		_seed_plates(t, f, c, 6)
		var run := Trip._go(f, c, 60)
		Trip._at_parcel(run)
		var p: Dictionary = f.meta.map_parcels[String(c.chapter.id)]
		var rows: Array = p["items"]
		if kind == "unknown":
			rows[1]["item"]["def"] = "no_such_item_qa"
		else:
			rows[1]["key"] = rows[0]["key"]
		var before := p.duplicate(true)
		t.eq(f.parcel_open_why(), P06ParcelTrip.WHY_UNREADABLE, "%s：不能开" % kind)
		t.check(not f.parcel_visible(), "%s：不显示开启" % kind)
		t.eq(f.open_parcel(), P06ParcelTrip.WHY_UNREADABLE, "%s：硬开也不开" % kind)
		t.eq(P06MapParcels.of(f.meta, c.chapter.id), before, "%s：包原样" % kind)
		t.check(run.parcel_box == null and not bool(run.parcel_trip.get("opened", false)), "%s：没有容器、没记已开" % kind)
		Support.cleanup(PREFIX)


static func run_opened_only(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity · 局内只记已开、没有容器：读档退回开启前，局外包不删，之后照样能开且只一份")
	var c = NodeScreens._content()
	var f := Trip._flow(c)
	var parcel := _seed_plates(t, f, c, 6)
	var run := Trip._go(f, c, 60)
	Trip._at_parcel(run)
	run.parcel_trip["opened"] = true
	run.parcel_box = null
	t.check(f.save(), "局内档写成「只记已开」")
	var f2 := Trip._flow(c, true)
	t.check(f2.continue_run(), "续局")
	t.eq(P06MapParcels.of(f2.meta, c.chapter.id), parcel, "局外包还在")
	var disk := MetaSave.read(c.items, f2.meta_path, f2.meta_rules)
	t.check(disk != null and disk.map_parcels.has(String(c.chapter.id)), "盘上局外包也在")
	t.check(not bool(f2.run.parcel_trip.get("opened", true)) and f2.run.parcel_box == null, "退回开启前")
	var saved := RunSave.read(c.items, c.enemies, c.sets, f2.save_path)
	t.check(saved != null and not bool(saved.parcel_trip.get("opened", true)), "局内档也退回")
	t.eq(_ways(f2), [1, 0], "能开、没有可取的容器")
	t.eq(f2.open_parcel(), "", "照样能开")
	t.eq(P06ParcelTrip.box_count(f2.run.parcel_box), P06MapParcels.count_of(parcel), "容器件数 = 包的件数")
	t.eq(_ways(f2), [0, 1], "开过：只剩容器可取")
	Support.cleanup(PREFIX)


static func run_interrupted(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity · 双写中断（局内已开、局外没写到）：依据对得上补完；容器少一件、依据对不上 → 暂缓，不能开也不能取，局外包原样")
	var c = NodeScreens._content()
	for kind in ["match", "no_tx", "box_short", "tx_keys"]:
		var f := Trip._flow(c)
		var parcel := _seed_plates(t, f, c, 6)
		var run := Trip._go(f, c, 60)
		Trip._at_parcel(run)
		var old_meta := f.meta.to_dict()
		t.eq(f.open_parcel(), "", "%s：开了" % kind)
		match kind:
			"no_tx":
				run.parcel_trip.erase("tx")     # 修复前的局内档没有依据
			"box_short":
				run.parcel_box.remove((run.parcel_box.items()[0] as ItemInstance).uid)
			"tx_keys":
				(run.parcel_trip["tx"]["keys"] as Array)[0] = "run-other#000001"
		t.check(f.save(), "%s：局内档" % kind)
		MetaSave.write(MetaState.from_dict(old_meta, c.items, f.meta_rules), f.meta_path)     # 局外那一步没写到
		var f2 := Trip._flow(c, true)
		t.check(f2.continue_run(), "%s：续局" % kind)
		var has := f2.meta.map_parcels.has(String(c.chapter.id))
		var disk := MetaSave.read(c.items, f2.meta_path, f2.meta_rules)
		if kind in ["match", "no_tx"]:
			t.check(not has and disk != null and not disk.map_parcels.has(String(c.chapter.id)), "%s：补完，局外取走（盘上也是）" % kind)
			t.eq(P06ParcelTrip.box_count(f2.run.parcel_box), P06MapParcels.count_of(parcel), "%s：容器完整" % kind)
			t.eq(_ways(f2), [0, 1], "%s：只剩容器可取" % kind)
		else:
			t.check(has and disk != null and disk.map_parcels.has(String(c.chapter.id)), "%s：局外包原样（盘上也在）" % kind)
			t.check(bool(f2.run.parcel_trip.get("held", false)), "%s：这一趟暂缓" % kind)
			t.eq(f2.parcel_open_why(), P06ParcelTrip.WHY_HELD, "%s：不能开" % kind)
			t.eq(_ways(f2), [0, 0], "%s：不能开、不能取" % kind)
			t.eq(P06ParcelTrip.clue(f2.run, f2.meta), {}, "%s：没有线索" % kind)
			var saved := RunSave.read(c.items, c.enemies, c.sets, f2.save_path)
			t.check(saved != null and bool(saved.parcel_trip.get("held", false)), "%s：暂缓写进局内档" % kind)
			var f3 := Trip._flow(c, true)
			t.check(f3.continue_run() and _ways(f3) == [0, 0] and f3.meta.map_parcels.has(String(c.chapter.id)), "%s：再读一次仍暂缓、包仍在" % kind)
			var r := Trip._extract(f3, f3.run)
			t.check(r != null and P06MapParcels.of(f3.meta, c.chapter.id) == parcel, "%s：撤离后局外包仍是原来那包（下一趟可开）" % kind)
		Support.cleanup(PREFIX)


## 把局内档里容器中第一件 [param from] 改成 [param to]（编号、位置不动），模拟存档被改；返回改到没有
static func _swap_in_save(path: String, from: StringName, to: StringName) -> bool:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (d is Dictionary) or not ((d as Dictionary).get("parcel_box", null) is Dictionary):
		return false
	for e in ((d as Dictionary)["parcel_box"] as Dictionary).get("items", []):
		if String((e as Dictionary).get("def", "")) == String(from):
			e["def"] = String(to)
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f == null:
				return false
			f.store_string(JSON.stringify(d, "  ", false) + "\n")
			f.close()
			return true
	return false


## 一种不在包里的东西（优先 QA 用的大法师之杖）
static func _other_def(c, p: Dictionary) -> ItemDef:
	var inside := {}
	for e in p.get("items", []):
		inside[String(((e as Dictionary)["item"] as Dictionary).get("def", ""))] = true
	var staff: ItemDef = c.items.get_def(&"grand_magus_staff")
	if staff != null and not inside.has(String(staff.id)):
		return staff
	for id in c.items.all_ids():
		var d: ItemDef = c.items.get_def(id)
		if d != null and not inside.has(String(id)) and not d.stackable and MetaState.keeps(d) and not d.is_bag:
			return d
	return null


static func run_swapped(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 复测退回 · 双写中断后容器里的东西被换（板甲 → 法杖）、状态被改、对应关系被打乱：件数和键都对也不补完，局外包原样、这一趟暂缓；不改的对照照常补完、板甲在")
	var c = NodeScreens._content()
	for kind in ["control", "def", "def_no_tx", "def_old_tx", "state", "crossed", "uids_bad"]:
		var f := Trip._flow(c)
		var parcel := _seed_plates(t, f, c, 1)
		var other := _other_def(c, parcel)
		var run := Trip._go(f, c, 60)
		Trip._at_parcel(run)
		var old_meta := f.meta.to_dict()
		t.eq(f.open_parcel(), "", "%s：开了" % kind)
		var tx: Dictionary = run.parcel_trip.get("tx", {})
		t.eq((tx.get("uids", []) as Array).size(), (parcel["items"] as Array).size(), "%s：依据逐条记了对应的那一件" % kind)
		match kind:
			"def_no_tx":
				run.parcel_trip.erase("tx")     # 更早的局内档：没有依据
			"def_old_tx":
				tx.erase("uids")     # 只有键和件数的依据
			"state":
				for raw in run.parcel_box.items():
					if (raw as ItemInstance).def.id == PLATE:
						(raw as ItemInstance).state["p06_test"] = 1
						break
			"crossed":
				var u: Array = tx["uids"]
				var a: Variant = u[0]
				u[0] = u[u.size() - 1]
				u[u.size() - 1] = a
			"uids_bad":
				tx["uids"] = "1,2,3"
		t.check(f.save(), "%s：局内档" % kind)
		if kind.begins_with("def"):
			t.check(other != null and _swap_in_save(f.save_path, PLATE, other.id), "%s：存档里容器中的板甲改成 %s" % [kind, String(other.id) if other != null else "?"])
		MetaSave.write(MetaState.from_dict(old_meta, c.items, f.meta_rules), f.meta_path)     # 局外那一步没写到
		for pass_i in 2:     # 连续两次续局
			var f2 := Trip._flow(c, true)
			t.check(f2.continue_run(), "%s 第 %d 次：续局" % [kind, pass_i + 1])
			var has := f2.meta.map_parcels.has(String(c.chapter.id))
			var plate_in_box := false
			for raw in f2.run.parcel_box.items() if f2.run.parcel_box != null else []:
				plate_in_box = plate_in_box or (raw as ItemInstance).def.id == PLATE
			if kind == "control":
				t.check(not has and plate_in_box, "%s 第 %d 次：补完，局外取走，板甲在容器里" % [kind, pass_i + 1])
				t.eq(_ways(f2), [0, 1], "%s 第 %d 次：只剩容器可取" % [kind, pass_i + 1])
			else:
				t.check(has and P06MapParcels.of(f2.meta, c.chapter.id) == parcel, "%s 第 %d 次：局外包原样（板甲还在来源）" % [kind, pass_i + 1])
				t.eq(_ways(f2), [0, 0], "%s 第 %d 次：暂缓，不能开、不能取" % [kind, pass_i + 1])
				var disk := MetaSave.read(c.items, f2.meta_path, f2.meta_rules)
				t.check(disk != null and disk.map_parcels.has(String(c.chapter.id)), "%s 第 %d 次：盘上的包也在" % [kind, pass_i + 1])
		Support.cleanup(PREFIX)
