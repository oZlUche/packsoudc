extends RefCounted
## MOD-462：跨容器读回后的正式物品编号续接。隔离物品库；每个场景先存宿主计数、设好起点，结束时还原，不影响别的套件。

const K := preload("res://core/run/mod_462/mod462_keys.gd")
const C := preload("res://core/run/mod_462/mod462_counter.gd")

const A := "m462_a"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	var d := ItemDef.new()
	d.id = StringName(A)
	d.display_name = A
	d.shape = ItemShape.from_ascii(["1"])
	db.register(d)
	return db


static func _it(uid: int, x: int, def: String = A) -> Dictionary:
	return {"uid": uid, "def": def, "rot": 0, "origin": [x, 0], "seq": 0, "state": {}}


static func _grid(id: int, items: Array) -> Dictionary:
	return {"kind": "grid", "data": {"id": id, "size": [8, 1], "requires_bag": false, "blocked": [], "items": items, "place_seq": 0}}


static func _stash(id: int, items: Array) -> Dictionary:
	return {"kind": "stash", "data": {"id": id, "capacity": 0, "items": items, "spots": []}}


## 从 [param start] 起读 [param save]，对照模型；返回 {m, got}。调用方负责还原计数
static func _case(t: TestCase, label: String, start: int, save: Array, db: ItemDatabase) -> Dictionary:
	ItemInstance._next_uid = start
	var m := C.model(start, save, [A])
	var got := C.read(save, db)
	t.eq([got["next"], got["uids"]], [m["next"], m["restored"]], label + "：读回的编号与下一件 = 模型（下一件 %d）" % int(m["next"]))
	return {"m": m, "got": got}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-462 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var keep := C.next_uid()
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: null}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var r := _case(t, "开关", 1, [_grid(1, [_it(5, 0)])], _db())
	t.eq(C.detail(r["m"], r["got"], {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(C.detail(r["m"], r["got"])["next_same"], true, "缺键：照常出明细")
	ItemInstance._next_uid = keep


static func run_order(t: TestCase) -> void:
	t.begin("MOD-462 · 乱序、带空洞；先大号后小号；两容器交换顺序")
	var keep := C.next_uid()
	var db := _db()
	var big_first := _case(t, "先大后小", 1, [_grid(1, [_it(50, 0), _it(7, 1), _it(23, 2)])], db)
	t.eq(big_first["got"]["next"], 51, "网格里 50、7、23：下一件 51，不被后读的小号拉回")
	var a := _case(t, "网格先", 1, [_grid(1, [_it(12, 0)]), _stash(2, [_it(40, 0), _it(3, 0)])], db)
	var b := _case(t, "列表先", 1, [_stash(2, [_it(40, 0), _it(3, 0)]), _grid(1, [_it(12, 0)])], db)
	t.eq([a["got"]["next"], b["got"]["next"]], [41, 41], "网格与列表交换读的先后：下一件都是 41")
	var f := C.fresh(db.get_def(StringName(A)), 3, a["got"]["uids"])
	t.eq([f["uids"], f["clash"], f["monotonic"]], [[41, 42, 43], [], true], "之后新建三件：41、42、43，不撞已读回的号，递增")
	ItemInstance._next_uid = keep


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-462 · 重复读同一档、旧档低于当前计数")
	var keep := C.next_uid()
	var db := _db()
	var save := [_grid(1, [_it(30, 0), _it(9, 1)])]
	var first := _case(t, "第一次读", 1, save, db)
	ItemInstance.create(db.get_def(StringName(A)))     # 读完又建了一件（31），计数到 32
	var m2 := C.model(C.next_uid(), save, [A])
	var second := C.read(save, db)
	t.eq([first["got"]["next"], second["next"], m2["next"]], [31, 32, 32], "同档再读一遍：计数停在 32，不倒拨回 31")
	var both := C.model(1, save + save, [A])
	t.eq(both["dup"], [{"uid": 30, "from": [1, 1]}, {"uid": 9, "from": [1, 1]}], "同一份读两次算重号：只报来源（容器 1 与容器 1），不重编")
	var old := _case(t, "旧档低于计数", 200, [_grid(1, [_it(50, 0)])], db)
	t.eq(old["got"]["next"], 200, "当前计数 200，读入最高 50 的旧档：仍是 200")
	ItemInstance._next_uid = keep


static func run_skipped(t: TestCase) -> void:
	t.begin("MOD-462 · 未知定义与已清空定义：不还原、不占号，单列跳过项")
	var keep := C.next_uid()
	var db := _db()
	var save := [_grid(1, [_it(12, 0), _it(80, 1, "m462_gone"), _it(90, 2, "")])]
	var r := _case(t, "跳过", 1, save, db)
	t.eq([r["got"]["next"], r["m"]["skipped"]], [13, [{"uid": 80, "why": "unknown", "from": 1}, {"uid": 90, "why": "cleared", "from": 1}]],
		"只还原 12，下一件 13；80（未知定义，宿主有 1 条告警）、90（对账清空）不占号")
	ItemInstance._next_uid = 79
	var f := C.fresh(db.get_def(StringName(A)), 2, [80, 90])
	t.eq(f["clash"], [80], "计数走到 80 时，新件会拿到跳过项原来的号（只报来源，不改正式档）")
	ItemInstance._next_uid = keep


static func run_json(t: TestCase) -> void:
	t.begin("MOD-462 · 两轮 JSON 往返：编号、下一件与原记录不变")
	var keep := C.next_uid()
	var db := _db()
	ItemInstance._next_uid = 1
	var r0 := C.read([_grid(1, [_it(17, 0), _it(4, 1)]), _stash(2, [_it(25, 0)])], db)
	var dicts: Array = []
	for i in 2:
		var box: ItemContainer = r0["containers"][i]
		dicts.append(box.to_dict())
	var rows: Array = [dicts]
	for round_i in 2:
		var text := JSON.stringify(rows.back())
		var back: Array = JSON.parse_string(text)
		ItemInstance._next_uid = 1
		var rr := C.read([{"kind": "grid", "data": back[0]}, {"kind": "stash", "data": back[1]}], db)
		var again: Array = [(rr["containers"][0] as ItemContainer).to_dict(), (rr["containers"][1] as ItemContainer).to_dict()]
		t.eq([rr["next"], rr["uids"]], [26, [4, 17, 25]], "第 %d 轮：浮点读回的编号还原成整数，下一件 26" % (round_i + 1))
		t.eq(JSON.stringify(again), JSON.stringify(dicts), "第 %d 轮：再存出来与原记录逐字节相同" % (round_i + 1))
		rows.append(again)
	ItemInstance._next_uid = keep


static func run_preview(t: TestCase) -> void:
	t.begin("MOD-462 · 预览编号与正式编号分开")
	var keep := C.next_uid()
	var db := _db()
	ItemInstance._next_uid = 10
	var p := ItemInstance.create_preview(db.get_def(StringName(A)), 0, 3)
	t.eq([ItemInstance.is_preview_uid(p.uid), C.next_uid()], [true, 10], "预览件编号在预览段，正式计数不动")
	ItemInstance._next_uid = keep
