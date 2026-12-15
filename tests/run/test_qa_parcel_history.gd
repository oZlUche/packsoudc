## P06-3 r2 · 局外历史的包裹件数：历史行在入账时先写、包裹在那之后才提交，以前历史行永远没有「parcel」。
## 现在：生成 / 替换包的那一局，历史行带上包里的条目数（和对局记录、包本身一致）；撤离不写键；
## 写盘读回仍是整数；只补本局那一行，更早的行和别的图那一行不动。
extends RefCounted

const Parcels := preload("res://tests/run/test_p06_map_parcels.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


## 在 [param chapter] 开一局，地上放 [param n] 件普通物（失败时进包）
static func _lose(f: GameFlow, c, chapter: ChapterDef, seed_: int, n: int) -> RunResult:
	var run := Parcels._go(f, c, chapter, seed_)
	if run == null:
		return null
	for i in n:
		Entrust._on_ground(run, Parcels._plain(c))
	return Parcels._fail(f, run)


static func run_history(t: TestCase) -> void:
	t.begin("P06-3 r2 · 历史行带包裹件数：生成、替换写本局条目数；撤离不写；读回是整数；更早的行和别的图不动")
	var c = NodeScreens._content()
	var f := Parcels._flow(c)
	var a_map: ChapterDef = f.chapters[0]
	var b_map: ChapterDef = f.chapters[1]
	# A 失败两件：生成
	var r1 := _lose(f, c, a_map, 1, 2)
	if r1 == null:
		t.check(false, "A 开局并战败")
		Support.cleanup(Parcels.PREFIX)
		return
	var a1 := P06MapParcels.of(f.meta, a_map.id)
	var n1 := (a1.get("items", []) as Array).size()
	t.eq(r1.parcel_done, P06MapParcels.DONE_CREATED, "A 生成包")
	t.check(n1 >= 2, "包里至少有地上那两件（%d）" % n1)
	var row1: Dictionary = f.meta.history[0]
	t.eq(String(row1.get("run_id", "")), r1.run_id, "最新一行是这一局")
	t.eq(row1.get("parcel", -1), n1, "历史行：包裹件数 = 包里条目数")
	t.eq(row1.get("parcel", -1), r1.to_dict().get("parcel", -2), "和对局记录（runs.jsonl 用的那份）一致")
	var disk := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var back: Dictionary = disk.history[0] if disk != null and not disk.history.is_empty() else {}
	t.check(back.get("parcel") is int and int(back.get("parcel")) == n1, "写盘读回：仍是整数 %d" % n1)
	# A 撤离：不写
	var run2 := Parcels._go(f, c, a_map, 2)
	var r2 := Parcels._extract(f, run2) if run2 != null else null
	t.check(r2 != null and r2.is_extracted(), "A 撤离")
	t.check(not (f.meta.history[0] as Dictionary).has("parcel"), "撤离那一行没有包裹键")
	# B 失败：B 自己的包，写 B 的件数
	var r3 := _lose(f, c, b_map, 3, 1)
	t.check(r3 != null and r3.parcel_done == P06MapParcels.DONE_CREATED, "B 失败：B 生成包")
	var n3 := (P06MapParcels.of(f.meta, b_map.id).get("items", []) as Array).size()
	t.eq((f.meta.history[0] as Dictionary).get("parcel", -1), n3, "B 那一行：B 包件数")
	# A 再败一件：替换，只写本局那一行
	var r4 := _lose(f, c, a_map, 4, 1)
	t.check(r4 != null and r4.parcel_done == P06MapParcels.DONE_REPLACED, "A 再败：替换旧包")
	var n4 := (P06MapParcels.of(f.meta, a_map.id).get("items", []) as Array).size()
	t.eq((f.meta.history[0] as Dictionary).get("parcel", -1), n4, "替换那一行：新包件数")
	var old_row: Dictionary = {}
	for row in f.meta.history:
		if String((row as Dictionary).get("run_id", "")) == r1.run_id:
			old_row = row
	t.eq(old_row.get("parcel", -1), n1, "第一局那一行不变")
	t.eq((f.meta.history[1] as Dictionary).get("parcel", -1), n3, "B 那一行不变")
	var count := 0
	for row in f.meta.history:
		if (row as Dictionary).has("parcel"):
			count += 1
	t.eq(count, 3, "四局里只有入包的三行带包裹键，撤离那行没有")
	Support.cleanup(Parcels.PREFIX)
