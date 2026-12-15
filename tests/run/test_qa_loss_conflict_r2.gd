## QA-Loss-Conflict r2：A、B 两图都有旧包，A 再败时一件合法遗失混进归属不明的（同一件列两次、独有别处已有、去向认不出）。
## 没核清前：同图旧包原样（不清、不覆盖），合法那件也只留证在暂缓区，不出现两处能领的同一件；B 不变；明细与实际去向一致；
## 提交、重读、同事件重试都只记一次。对照：纯空清包、纯不明暂缓、纯合法替换。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Parcels := preload("res://tests/run/test_p06_map_parcels.gd")

const A := &"map_a"
const B := &"map_b"


static func _item(def: ItemDef, uid: int) -> ItemInstance:
	var i := ItemInstance.create(def)
	i.uid = uid
	return i


## A、B 各一份旧包（A 是 run-100，B 是 run-150）
static func _meta(c) -> MetaState:
	var meta := MetaState.new()
	var def := Parcels._plain(c)
	P06MapParcels.commit(meta, P06MapParcels.plan(Parcels._result(Parcels._rid(100), [_item(def, 1)]), meta, c.items, A))
	P06MapParcels.commit(meta, P06MapParcels.plan(Parcels._result(Parcels._rid(150), [_item(def, 2)]), meta, c.items, B))
	return meta


static func _load(meta: MetaState, c) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), c.items)


## 所有能领的包里，某个实物键出现几次
static func _claimable(meta: MetaState, key: String) -> int:
	var n := 0
	for map_id in meta.map_parcels:
		for e in (meta.map_parcels[map_id] as Dictionary).get("items", []):
			if String((e as Dictionary).get("key", "")) == key:
				n += 1
	return n


static func _held_keys(meta: MetaState) -> Array:
	var out: Array = []
	for h in meta.parcel_holds:
		for e in (h as Dictionary).get("items", []):
			out.append(String((e as Dictionary).get("key", "")))
	return out


## 明细里某个组有哪些定义 id
static func _group(r: RunResult, c, key: String) -> Array:
	var out: Array = []
	for g in P06ParcelLedger.groups(r, c.items):
		if String(g["key"]) == key:
			for row in g["rows"]:
				out.append(String((row["def"] as ItemDef).id) if row["def"] != null else "")
	return out


## 三种混入：返回 [标签, 这一局的结算, 合法那件]
static func _mixes(c, meta: MetaState) -> Array:
	var legal_def := Parcels._plain(c)
	var other_def := Parcels._plain(c, [legal_def.id])
	var out: Array = []
	var x1 := _item(legal_def, 10)
	var y := _item(other_def, 11)
	out.append(["同一件列两次", Parcels._result(Parcels._rid(300), [x1, y, y]), x1])
	var u := Parcels._unique(c)
	if u != null:
		meta.warehouse.try_add(ItemInstance.create(u), true)
		var x2 := _item(legal_def, 20)
		out.append(["独有别处已有", Parcels._result(Parcels._rid(400), [x2, _item(u, 21)]), x2])
	var x3 := _item(legal_def, 30)
	var odd := Parcels._result(Parcels._rid(500), [x3])
	odd.destinations[99] = {"source": "found", "target": "mystery"}
	out.append(["去向认不出", odd, x3])
	return out


static func run_mixed(t: TestCase) -> void:
	t.begin("QA-Loss-Conflict r2 · 合法遗失混入三种归属不明：整笔暂缓，A、B 旧包原样，合法那件只留证不可领，明细一致；重读、同事件重试只记一次")
	var c = NodeScreens._content()
	var probe := _meta(c)
	var mixes := _mixes(c, probe)
	t.eq(mixes.size(), 3, "三种混入都有")
	for row in mixes:
		var tag := String(row[0])
		var meta := _meta(c)
		if tag == "独有别处已有":
			meta.warehouse.try_add(ItemInstance.create(Parcels._unique(c)), true)
		var a0 := P06MapParcels.of(meta, A).duplicate(true)
		var b0 := P06MapParcels.of(meta, B).duplicate(true)
		var r: RunResult = row[1]
		var x: ItemInstance = row[2]
		var key := P06MapParcels.key_of(r.run_id, x.uid)
		var p := P06MapParcels.plan(r, meta, c.items, A)
		t.eq((p["entries"] as Array).size(), 0, "%s：没有要入包的" % tag)
		t.eq(String((p["routes"][x.uid] as Dictionary)["to"]), P06MapParcels.TO_HELD, "%s：合法那件也暂缓" % tag)
		r.parcel_plan = p
		r.parcel_done = P06MapParcels.commit(meta, p)
		t.eq(r.parcel_done, P06MapParcels.DONE_HELD, "%s：提交结果是暂缓" % tag)
		t.eq([P06MapParcels.of(meta, A), P06MapParcels.of(meta, B)], [a0, b0], "%s：A、B 旧包原样" % tag)
		t.eq([_claimable(meta, key), _held_keys(meta).count(key)], [0, 1], "%s：合法那件不可领、暂缓区一份" % tag)
		t.eq(meta.parcel_holds.size(), 1, "%s：暂缓一条" % tag)
		t.check(_group(r, c, P06ParcelLedger.LOST).is_empty(), "%s：明细没有「遗失」行（实际没入包）" % tag)
		t.check(_group(r, c, P06ParcelLedger.UNVERIFIED).has(String(x.def.id)), "%s：合法那件列在「去向待核实」" % tag)
		# 同事件重试
		t.eq(P06MapParcels.commit(meta, p), P06MapParcels.DONE_DUPLICATE, "%s：同事件再提交：不动" % tag)
		t.eq(meta.parcel_holds.size(), 1, "%s：不再记一份" % tag)
		# 重读后重算、再提交
		var back := _load(meta, c)
		var keys := [P06MapParcels.PATH_KEY, P06MapParcels.HOLDS_KEY, P06MapParcels.HISTORY_KEY]
		var want := {}
		var got := {}
		for k in keys:
			want[k] = meta.to_dict().get(k, null)
			got[k] = back.to_dict().get(k, null)
		t.eq(JSON.stringify(got, "", true), JSON.stringify(want, "", true), "%s：包、暂缓、历史存读逐字" % tag)
		t.eq(_load(back, c).to_dict(), back.to_dict(), "%s：再读一遍不变" % tag)
		t.eq(P06MapParcels.commit(back, P06MapParcels.plan(r, back, c.items, A)), P06MapParcels.DONE_DUPLICATE, "%s：重读后同事件重试：不动" % tag)
		t.eq([back.parcel_holds.size(), P06MapParcels.of(back, A), P06MapParcels.of(back, B)], [1, a0, b0], "%s：重读后仍一条暂缓、旧包原样" % tag)


static func run_controls(t: TestCase) -> void:
	t.begin("QA-Loss-Conflict r2 · 对照：纯空清 A 包；纯不明暂缓 A 包原样；纯合法替换 A 包；B 都不变")
	var c = NodeScreens._content()
	var def := Parcels._plain(c)
	# 纯空
	var m1 := _meta(c)
	var b0 := P06MapParcels.of(m1, B).duplicate(true)
	t.eq(P06MapParcels.commit(m1, P06MapParcels.plan(Parcels._result(Parcels._rid(300), []), m1, c.items, A)), P06MapParcels.DONE_CLEARED, "纯空：清包")
	t.eq([m1.map_parcels.has(String(A)), P06MapParcels.of(m1, B)], [false, b0], "A 清掉、B 不变")
	# 纯不明
	var m2 := _meta(c)
	var a2 := P06MapParcels.of(m2, A).duplicate(true)
	var odd := Parcels._result(Parcels._rid(300), [])
	odd.destinations[99] = {"source": "found", "target": "mystery"}
	t.eq(P06MapParcels.commit(m2, P06MapParcels.plan(odd, m2, c.items, A)), P06MapParcels.DONE_HELD, "纯不明：暂缓")
	t.eq([P06MapParcels.of(m2, A), P06MapParcels.of(m2, B), m2.parcel_holds.size()], [a2, b0, 1], "A 原样、B 不变、暂缓一条")
	# 纯合法
	var m3 := _meta(c)
	var x := _item(def, 40)
	var r := Parcels._result(Parcels._rid(300), [x])
	var p := P06MapParcels.plan(r, m3, c.items, A)
	r.parcel_plan = p
	r.parcel_done = P06MapParcels.commit(m3, p)
	t.eq(r.parcel_done, P06MapParcels.DONE_REPLACED, "纯合法：替换")
	t.eq([_claimable(m3, P06MapParcels.key_of(r.run_id, 40)), m3.parcel_holds.size(), P06MapParcels.of(m3, B)], [1, 0, b0], "合法那件可领一份、没有暂缓、B 不变")
	t.eq(_group(r, c, P06ParcelLedger.LOST), [String(def.id)], "明细「遗失」行就是那件")
