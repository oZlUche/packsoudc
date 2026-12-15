## QA-Recovery-Switch r2（严重）：第一轮旧行囊迁成 r2 包裹前，要能证明原件从没放到过地图上。
## 旧版取走、卖掉后会误退回 waiting（余次少一、已扣一趟），只看状态或余次就会把卖掉的杖迁成能领的包。
## 对照：真实售后旧档（QA 报告原样记录）、修复前候选版已迁入的同类包、合法未取、处置不明、局内原件、同图新包、反复读档。
## 全程：不补发、不重扣、不扣回已得收益（资金不动）、不覆盖新包，原始记录留在历史区核账。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Parcels := preload("res://tests/run/test_p06_map_parcels.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")

const STAFF := "grand_magus_staff"
const MAP := "free_mode"

## docs/reports/testing/2026-12-15-qa-parcel-upgrade.md：06ca6380d 撤离组卖掉后的旧档原样（局外 260，其中售款 180）
const SOLD_JSON := '{ "key": "run-1a27ad318f2-707594a7#000007", "def": "grand_magus_staff", "item": { "uid": 7, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } }, "run_id": "run-1a27ad318f2-707594a7", "chapter": "free_mode", "node": 1, "danger": 0, "difficulty": 0, "lost_at": 1797356985, "chances": 3, "status": "waiting", "remaining": 2, "active_run": "", "charged_runs": ["run-1a27ad31b12-ee346f4d"] }'
## 同一份报告：d0d26b5ef 读上面那种旧档后迁成、存过盘的包（带局内键、置入序号 7）
const MIGRATED_JSON := '{ "map": "free_mode", "event": "run-1a27ad19f44-89d983db", "started": 1797356887876, "at": 1797356888, "items": [{ "key": "run-1a27ad19f44-89d983db#000007", "item": { "uid": 0, "def": "grand_magus_staff", "rot": 0, "origin": [0, 0], "seq": 7, "state": { "run_in": true, "basis": 600 } } }] }'


static func _sold() -> Dictionary:
	return JSON.parse_string(SOLD_JSON)


## 合法未取：同一件，从没放出过（一趟没扣、余次等于初始）
static func _untaken() -> Dictionary:
	var d := _sold()
	d["key"] = "run-1a27ad40000-11112222#000007"
	d["run_id"] = "run-1a27ad40000-11112222"
	d["remaining"] = 3
	d["charged_runs"] = []
	return d


static func _blank(funds: int = 260) -> Dictionary:
	var d := MetaState.new().to_dict()
	d["funds"] = funds
	return d


## 存档 JSON 往返读一次
static func _load(d: Dictionary, c) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(d)), c.items)


static func _staffs(m: MetaState, c) -> int:
	var n := 0
	for map_id in m.map_parcels:
		for inst: ItemInstance in P06MapParcels.instances(m.map_parcels[map_id], c.items):
			if String(inst.def.id) == STAFF:
				n += 1
	for box in [m.warehouse, m.board]:
		if box != null:
			for raw in box.items():
				if String((raw as ItemInstance).def.id) == STAFF:
					n += 1
	return n


static func _whys(m: MetaState) -> Array:
	var out: Array = []
	for h in m.parcel_history:
		out.append(String((h as Dictionary).get("why", "")))
	return out


## 存 → 读两遍，逐字节不变、不多发
static func _stable(t: TestCase, m: MetaState, c, tag: String) -> void:
	var out := m.to_dict()
	t.check(not out.has(P06MapParcels.LEGACY_KEY), "%s：旧键不再写回" % tag)
	var m2 := _load(out, c)
	var m3 := _load(m2.to_dict(), c)
	t.eq(m2.to_dict(), out, "%s：再读一遍不变" % tag)
	t.eq(m3.to_dict(), out, "%s：第三遍还不变" % tag)


static func run_real_sold(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch r2 · 真实售后旧档：waiting 余 2、已扣一趟 → 不迁成包，原样进历史；售款不扣回；反复读不补发")
	var c = NodeScreens._content()
	t.not_null(c.items.get_def(StringName(STAFF)), "有大魔导杖定义")
	var d := _blank(260)
	d[P06MapParcels.LEGACY_KEY] = _sold()
	var m := _load(d, c)
	t.check(m.map_parcels.is_empty(), "free_mode 没有包")
	t.eq(_whys(m), [P06MapParcels.LEGACY_UNPROVEN], "进历史：证不了没取")
	t.eq(JSON.stringify(m.parcel_history[0]["raw"], "", true), JSON.stringify(_sold(), "", true), "原始记录逐字留着核账")
	t.eq([m.funds, _staffs(m, c)], [260, 0], "局外 260 不扣回，哪里都没有大魔导杖")
	t.check(not P06MapParcels.unique_ids(m, c.items).has(StringName(STAFF)), "不占独一")
	_stable(t, m, c, "售后旧档")


static func run_candidate_migrated(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch r2 · 修复前候选版已迁入并存过盘的同类包：读档认出（没经过进包清理），隔离进历史，不能开")
	var c = NodeScreens._content()
	var d := _blank(260)
	d[P06MapParcels.PATH_KEY] = {MAP: JSON.parse_string(MIGRATED_JSON)}
	var m := _load(d, c)
	t.check(m.map_parcels.is_empty(), "包不再能开")
	t.eq(_whys(m), [P06MapParcels.LEGACY_UNCHECKED], "进历史：候选版原样迁入，证不了")
	t.eq(JSON.stringify(m.parcel_history[0]["raw"], "", true), JSON.stringify(JSON.parse_string(MIGRATED_JSON), "", true), "原包逐字留着")
	t.eq([m.funds, _staffs(m, c)], [260, 0], "资金不动，不补发")
	_stable(t, m, c, "候选版迁入包")
	# 另一张图的正常新包不受牵连
	var d2 := d.duplicate(true)
	var clean := P06MapParcels.entry_of("run-1a27ad50000-33334444", ItemInstance.create(c.items.get_def(StringName(STAFF))))
	d2[P06MapParcels.PATH_KEY][String(Parcels.MAP_B)] = {"map": String(Parcels.MAP_B), "event": "run-1a27ad50000-33334444", "started": 0, "at": 5, "items": [clean]}
	var m2 := _load(d2, c)
	t.eq(m2.map_parcels.keys(), [String(Parcels.MAP_B)], "B 图正常新包照常能开，只隔离可疑那份")
	t.eq(P06MapParcels.count_of(P06MapParcels.of(m2, Parcels.MAP_B)), 1, "B 包一件")


static func run_legit_untaken(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch r2 · 合法未取：从没放出过 → 按原图迁一次，进包前同新包一样清理；原始记录另记一条核账；反复读不多发")
	var c = NodeScreens._content()
	for row in [["waiting 窗口字段齐全", _untaken()], ["P06-3 第一版 active，没有窗口字段", _first_format("active")], ["没有窗口字段的 waiting", _first_format("waiting")]]:
		var tag := String(row[0])
		var d := _blank(260)
		d[P06MapParcels.LEGACY_KEY] = row[1]
		var m := _load(d, c)
		var p := P06MapParcels.of(m, StringName(MAP))
		t.eq(P06MapParcels.count_of(p), 1, "%s：迁到原图一包" % tag)
		t.eq(_whys(m), ["legacy_migrated"], "%s：历史一条核账，不能开" % tag)
		var item: Dictionary = (p["items"][0] as Dictionary)["item"] if not p.is_empty() else {}
		var st: Dictionary = item.get("state", {})
		t.check(int(item.get("seq", -1)) == 0 and int(item.get("uid", -1)) == ItemInstance.NONE and not st.has(ItemInstance.RUN_IN_KEY) and not st.has(ItemInstance.BASIS_KEY), "%s：清掉局内键和序号" % tag)
		t.check(not P06MapParcels.legacy_unchecked(p), "%s：清理后不会被当成候选版迁入" % tag)
		t.eq([m.funds, _staffs(m, c)], [260, 1], "%s：一件，资金不动" % tag)
		_stable(t, m, c, tag)
		t.eq(_staffs(_load(m.to_dict(), c), c), 1, "%s：再读仍一件" % tag)
		# 同一份磁盘旧档（还没存回）被读两次：各自一包，不叠加
		var again := _load(d, c)
		t.eq([again.map_parcels.size(), _staffs(again, c)], [1, 1], "%s：没存回又读一次，仍一包一件" % tag)


static func _first_format(status: String) -> Dictionary:
	var d := _untaken()
	for f in P06MapParcels.LEGACY_WINDOW:
		d.erase(f)
	d["status"] = status
	return d


static func run_unproven(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch r2 · 处置不明：扣过趟次、余次对不上、带进行中局号、指向已结算局、字段残缺、已取回 / 到期 → 都不迁，原样进历史")
	var c = NodeScreens._content()
	var cases := []
	var a := _untaken()
	a["charged_runs"] = ["run-x"]
	cases.append(["余次没少但扣过一趟", a, P06MapParcels.LEGACY_UNPROVEN])
	var b := _untaken()
	b["remaining"] = 2
	cases.append(["一趟没扣但余次少了", b, P06MapParcels.LEGACY_UNPROVEN])
	var e := _untaken()
	e["active_run"] = "run-y"
	cases.append(["waiting 却带进行中局号", e, P06MapParcels.LEGACY_UNPROVEN])
	var g := _untaken()
	g.erase("charged_runs")
	cases.append(["缺已扣趟次", g, P06MapParcels.LEGACY_UNPROVEN])
	var h := _untaken()
	h["remaining"] = "3"
	cases.append(["余次不是数", h, P06MapParcels.LEGACY_UNPROVEN])
	var i := _untaken()
	i["status"] = "active"
	cases.append(["active 有窗口字段、没局号", i, P06MapParcels.LEGACY_UNPROVEN])
	var j := _untaken()
	j["status"] = "active"
	j["active_run"] = "run-settled"
	j["charged_runs"] = ["run-settled"]
	j["remaining"] = 2
	cases.append(["active 指向已结算局（残留）", j, "legacy_active"])
	for st in ["recovered", "expired"]:
		var k := _sold()
		k["status"] = st
		cases.append([st, k, "legacy_" + st])
	for row in cases:
		var tag := String(row[0])
		var d := _blank(260)
		d["settled_runs"] = ["run-settled"]
		d[P06MapParcels.LEGACY_KEY] = row[1]
		var m := _load(d, c)
		t.check(m.map_parcels.is_empty() and _staffs(m, c) == 0 and m.funds == 260, "%s：没有包、没有杖、资金不动" % tag)
		t.eq(_whys(m), [row[2]], "%s：历史原因" % tag)
		_stable(t, m, c, tag)


static func run_in_run_original(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch r2 · 局内原件：旧记录指向正在进行的那一局、原件已落在这局地上 → 旧记录隔离，原件按这局真实战败进包；全程只有一件")
	var c = NodeScreens._content()
	var f := Parcels._flow(c)
	var run := Parcels._go(f, c, f.chapters[0], 1)
	var staff_def: ItemDef = c.items.get_def(StringName(STAFF))
	if run == null or staff_def == null:
		t.check(false, "开局、有大魔导杖")
		Support.cleanup(Parcels.PREFIX)
		return
	var rec := _untaken()
	rec["status"] = "active"
	rec["active_run"] = run.run_id
	rec["charged_runs"] = [run.run_id]
	rec["remaining"] = 2
	var d := f.meta.to_dict()
	d[P06MapParcels.LEGACY_KEY] = rec
	f.meta = _load(d, c)
	t.check(f.meta.map_parcels.is_empty() and _whys(f.meta) == ["legacy_active"], "读档：旧记录隔离，不迁成包")
	var orig := Entrust._on_ground(run, staff_def)
	orig.state["p06_pack"] = String(rec["key"])     # 第一轮已经落到这局地上的那一件
	var r := Parcels._fail(f, run)
	t.not_null(r, "这局战败结算")
	var p := P06MapParcels.of(f.meta, StringName(MAP))
	var keys := Parcels._keys(p)
	t.check(keys.has(P06MapParcels.key_of(run.run_id, orig.uid)), "原件按这局的键进包")
	t.eq(_staffs(f.meta, c), 1, "全程一件大魔导杖（包里那件，没再从旧记录补一件）")
	t.eq(_whys(f.meta), ["legacy_active"], "旧记录仍在历史，没复活")
	var back := _load(f.meta.to_dict(), c)
	t.eq([_staffs(back, c), back.map_parcels.size()], [1, 1], "存读后仍一件一包")
	Support.cleanup(Parcels.PREFIX)


static func run_same_map(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch r2 · 同图新包与两图：原图已有更晚的包，合法旧记录也不覆盖；另一张图的旧记录各迁各的；同一件不发两次")
	var c = NodeScreens._content()
	var staff_def: ItemDef = c.items.get_def(StringName(STAFF))
	var fresh := ItemInstance.create(staff_def)
	fresh.uid = 3
	var newer := {"map": MAP, "event": "run-1a27ae00000-55556666", "started": 0, "at": 9, "items": [P06MapParcels.entry_of("run-1a27ae00000-55556666", fresh)]}
	var d := _blank(260)
	d[P06MapParcels.PATH_KEY] = {MAP: newer}
	d[P06MapParcels.LEGACY_KEY] = _untaken()
	var m := _load(d, c)
	t.eq(String(P06MapParcels.of(m, StringName(MAP)).get("event", "")), "run-1a27ae00000-55556666", "原图新包不动")
	t.eq(_whys(m), ["legacy_superseded"], "旧记录进历史")
	t.eq(_staffs(m, c), 1, "只有新包那一件")
	_stable(t, m, c, "同图新包")
	# 旧记录在 B 图，A 图另有新包：各自一包
	var d2 := _blank(260)
	d2[P06MapParcels.PATH_KEY] = {MAP: newer}
	var lb := _untaken()
	lb["chapter"] = String(Parcels.MAP_B)
	d2[P06MapParcels.LEGACY_KEY] = lb
	var m2 := _load(d2, c)
	var ks: Array = m2.map_parcels.keys()
	ks.sort()
	var want: Array = [MAP, String(Parcels.MAP_B)]
	want.sort()
	t.eq(ks, want, "A 新包、B 旧记录迁入，互不覆盖")
	t.eq(_staffs(m2, c), 2, "两件各一")
	_stable(t, m2, c, "两图")
	# 旧记录那件已经在某个包里（同键）：不再发
	var d3 := _blank(260)
	var dup := _untaken()
	var row := {"key": String(dup["key"]), "item": P06MapParcels.clean_item(ItemInstance.create(staff_def))}
	d3[P06MapParcels.PATH_KEY] = {String(Parcels.MAP_B): {"map": String(Parcels.MAP_B), "event": "run-1a27ae10000-77778888", "started": 0, "at": 9, "items": [row]}}
	d3[P06MapParcels.LEGACY_KEY] = dup
	var m3 := _load(d3, c)
	t.eq([_whys(m3), _staffs(m3, c), m3.map_parcels.has(MAP)], [["legacy_seen"], 1, false], "同键已在包里：旧记录进历史，不再发")


static func run_identity(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch r2 退回 · 从没放出过的旧行囊也要身份和结构对得上才解析、才迁：编号与键、外层与物品定义、位置、朝向、状态、来源局、次数；r2 包结构不对也不解析")
	var c = NodeScreens._content()
	var cases := []
	var a := _untaken()
	a["item"]["uid"] = 8
	cases.append(["那件编号和键不符", a, "legacy_bad_key"])
	var b := _untaken()
	b["def"] = "knife"
	cases.append(["外层定义和那件不符", b, "legacy_bad_def"])
	var e := _untaken()
	e["item"]["origin"] = []
	cases.append(["位置是空数组", e, "legacy_bad_item_origin"])
	var f := _untaken()
	f["item"]["rot"] = "x"
	cases.append(["朝向不是数", f, "legacy_bad_item_rot"])
	var g := _untaken()
	g["item"]["state"] = []
	cases.append(["状态不是字典", g, "legacy_bad_item_state"])
	var h := _untaken()
	h["item"].erase("uid")
	cases.append(["那件没有编号", h, "legacy_bad_item_uid"])
	var i := _untaken()
	i["item"]["uid"] = 0
	cases.append(["那件编号是 0", i, "legacy_bad_item_uid"])
	var j := _untaken()
	j["run_id"] = ""
	cases.append(["没有来源局", j, "legacy_bad_run_id"])
	var k := _untaken()
	k["chances"] = 0
	k["remaining"] = 0
	cases.append(["初始次数是 0", k, "legacy_bad_chances"])
	var l := _first_format("active")
	l["item"]["uid"] = 9
	cases.append(["第一版、编号和键不符", l, "legacy_bad_key"])
	for row in cases:
		var tag := String(row[0])
		var d := _blank(260)
		d[P06MapParcels.LEGACY_KEY] = row[1]
		var m := _load(d, c)
		t.check(m.map_parcels.is_empty() and _staffs(m, c) == 0 and m.funds == 260, "%s：不迁、没有杖、资金不动" % tag)
		t.eq(_whys(m), [row[2]], "%s：历史原因" % tag)
		t.eq(JSON.stringify(m.parcel_history[0]["raw"], "", true) if not m.parcel_history.is_empty() else "", JSON.stringify(JSON.parse_string(JSON.stringify(row[1])), "", true), "%s：原始记录逐字留着" % tag)
		_stable(t, m, c, tag)
	# r2 包里那件结构不对：不解析，进历史
	var bad := JSON.parse_string(MIGRATED_JSON) as Dictionary
	bad["items"][0]["item"]["seq"] = 0
	bad["items"][0]["item"]["state"] = {}
	bad["items"][0]["item"]["origin"] = []
	var d2 := _blank(260)
	d2[P06MapParcels.PATH_KEY] = {MAP: bad}
	var m2 := _load(d2, c)
	t.eq([m2.map_parcels.size(), _whys(m2)], [0, ["bad_item"]], "r2 包那件位置是空数组：不解析、不能开，进历史")
	_stable(t, m2, c, "r2 包结构不对")
