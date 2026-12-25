## CHK-1225-30：退役的道具不管放在哪，读旧档都换成接班的那件；退役表写折钱的折钱，不许无声没了
extends RefCounted

const Pawn := preload("res://tests/run/test_pawn_01.gd")
const HEIR := "twin_blades"
const GONE := "twin_blades_earth"
const PACK := "run-1-2"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _make(db: ItemDatabase, id: String, uid: int) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(StringName(id)), 0)
	inst.uid = uid
	return inst


## 把存档文字里的 [param id] 换成退役的 [param old]
static func _age(text: String, id: String, old: String) -> String:
	return text.replace("\"def\":\"%s\"" % id, "\"def\":\"%s\"" % old).replace("\"def\": \"%s\"" % id, "\"def\": \"%s\"" % old)


## 小摊、待入库、行囊各放一件 [param id]；行囊里再放一把长剑
static func _meta(db: ItemDatabase, id: String) -> MetaState:
	var m := MetaState.new()
	m.funds = 5
	m.stall.grid.try_add(_make(db, id, 7001))
	m.reward_pending.append(_make(db, id, 7002))
	m.map_parcels["free_mode"] = {"map": "free_mode", "event": PACK, "started": 1, "at": 1,
		"items": [P06MapParcels.entry_of(PACK, _make(db, id, 7003)), P06MapParcels.entry_of(PACK, _make(db, "longsword", 7004))]}
	return m


static func run_meta_heir(t: TestCase) -> void:
	t.begin("局外：小摊、待入库、遗失行囊、封在箱子里的，都换成接班的那件")
	var db := _db()
	t.check(db.get_def(&"longsword") != null and db.get_def(StringName(HEIR)) != null and not db.has_exact(StringName(GONE)), "【构造】")
	var m := _meta(db, HEIR)
	var box := LoanCase.make(db.get_def(&"knife"), 7005)
	LoanCase.pack(box, [_make(db, HEIR, 7006)] as Array[ItemInstance])
	m.warehouse.rescue(box)
	m.vault.rows.append([HEIR])
	var d: Dictionary = JSON.parse_string(_age(JSON.stringify(m.to_dict()), HEIR, GONE))
	d["collector_vault"]["rows"] = [[GONE]]
	var report := SaveReport.new()
	var back := MetaSave.from_text(JSON.stringify(d), db, null, [], report)
	t.eq(back.stall.grid.items().map(func(i: ItemInstance) -> String: return String(i.def.id)), [HEIR], "小摊")
	t.eq(back.reward_pending.map(func(i: ItemInstance) -> String: return String(i.def.id)), [HEIR], "待入库")
	t.eq(P06MapParcels.instances(P06MapParcels.of(back, &"free_mode"), db).map(func(i: ItemInstance) -> String: return String(i.def.id)), [HEIR, "longsword"], "行囊打得开，长剑也在")
	t.check(back.parcel_history.is_empty(), "行囊没进历史")
	var got := back.warehouse.items().filter(func(i: ItemInstance) -> bool: return LoanCase.is_filled(i))
	t.eq(LoanCase.members(got[0], db).map(func(i: ItemInstance) -> String: return String(i.def.id)) if not got.is_empty() else [], [HEIR], "封在箱子里的")
	t.eq(back.vault.rows, [[HEIR]], "宝库等着领的")
	t.eq(back.funds, 5, "换件不给钱")
	t.eq(report.replaced.size(), 4, "四件都写进报告")


static func run_meta_refund(t: TestCase) -> void:
	t.begin("局外：退役表写折钱的，小摊、待入库、行囊里也折；行囊里别的东西照样拿得到；没登记的原样进历史")
	var db := _db()
	var text := _age(JSON.stringify(_meta(db, "knife").to_dict()), "knife", "sniper")
	var back := MetaSave.from_text(text, db)
	t.eq(back.funds, 5 + 900, "三件各折 300")
	t.eq(P06MapParcels.instances(P06MapParcels.of(back, &"free_mode"), db).map(func(i: ItemInstance) -> String: return String(i.def.id)), ["longsword"], "行囊剩长剑")
	var lone := _meta(db, "knife")
	(lone.map_parcels["free_mode"]["items"] as Array).pop_back()
	back = MetaSave.from_text(_age(JSON.stringify(lone.to_dict()), "knife", "sniper"), db)
	t.check(back.map_parcels.is_empty() and back.parcel_history.is_empty(), "整包都折了钱：行囊没了")
	back = MetaSave.from_text(_age(JSON.stringify(_meta(db, "knife").to_dict()), "knife", "never_registered"), db)
	t.check(back.map_parcels.is_empty() and back.parcel_history.size() == 1, "没登记的：整包留在历史里")


static func run_reopen(t: TestCase) -> void:
	t.begin("以前因为退役道具打不开、收进历史的行囊，更新后放回原图；那张图已有新包就不动")
	var db := _db()
	var d: Dictionary = JSON.parse_string(_age(JSON.stringify(_meta(db, HEIR).to_dict()), HEIR, GONE))
	d["parcel_history"] = [{"why": "bad_def", "raw": d["map_parcels"]["free_mode"]}]
	var both := d.duplicate(true)
	d.erase("map_parcels")
	var back := MetaSave.from_text(JSON.stringify(d), db)
	t.eq(P06MapParcels.instances(P06MapParcels.of(back, &"free_mode"), db).size(), 2, "两件都回来了")
	t.check(back.parcel_history.is_empty(), "历史里那条销掉")
	back = MetaSave.from_text(JSON.stringify(both), db)
	t.eq([back.map_parcels.size(), back.parcel_history.size()], [1, 1], "已有新包：旧的留在历史里")


static func run_run_heir(t: TestCase) -> void:
	t.begin("一局：押台、矿车、预定的货、商店货架，都换成接班的那件")
	var f := Pawn.flow()
	var s := Pawn.shop(f, 11)
	var blades := Pawn.give(f, StringName(HEIR))
	t.eq(PawnBoard.of(f.run).pawn(f.run, s, blades.uid), "", "【构造】押得上")
	var cart := GridInventory.new(Vector2i(6, 6), 0, false)
	cart.try_add(_make(f.items, HEIR, 7102))
	var shelf := GridInventory.new(Vector2i(6, 6), 0, false)
	shelf.try_add(_make(f.items, HEIR, 7103))
	var d := JSON.parse_string(RunSave.to_text(f.run)) as Dictionary
	d["modules"]["advance_order"] = {"goods": _make(f.items, HEIR, 7101).to_dict(), "left": 1, "from": 0}
	d["cart"] = cart.to_dict()
	d["map"]["nodes"][0]["content"]["shop"] = {"board": shelf.to_dict()}
	var before := f.run.wallet.balance
	var aged := _age(JSON.stringify(d), HEIR, GONE)
	var back := RunSave.from_text(aged, f.items, f.enemies, f.sets)
	t.not_null(back, "读得回来")
	if back == null:
		return
	t.check(back.pawn != null and back.pawn.board.has_item(blades.uid) and String(back.pawn.board.get_item(blades.uid).def.id) == HEIR, "押台")
	var mine := back.board.get_item(7102) if back.board.has_item(7102) else (back.storage.get_item(7102) if back.storage.has_item(7102) else null)
	t.check(mine != null and String(mine.def.id) == HEIR, "矿车里的退回来")
	var plain := JSON.parse_string(aged) as Dictionary
	SaveReconcile.run(plain, f.items)
	t.eq(String(plain["modules"]["advance_order"]["goods"]["def"]), HEIR, "预定的货")
	t.eq(String(back.map.get_node(int(d["map"]["nodes"][0]["id"])).content["shop"]["board"]["items"][0]["def"]), HEIR, "商店货架")
	t.eq(back.wallet.balance, before, "钱没变")
	Pawn.Support.cleanup(Pawn.PREFIX)
