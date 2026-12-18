extends RefCounted
## MOD-214：仓库救援入库与临时页回收。每个场景同一份仓库复制两份，一份走原版 rescue、一份走 plan + commit：
## 原有空尾页、仅旋转可放、超大件、拒收过滤、满页、同件反复失败、成功后写盘失败重试、两轮读回。

const K := preload("res://core/run/mod_214/mod214_keys.gd")
const M := preload("res://core/run/mod_214/mod214_rescue.gd")


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["buffs"])


static func _clone(wh: Warehouse, c: TestSupport.Content) -> Warehouse:
	var w := Warehouse.from_dict(JSON.parse_string(JSON.stringify(wh.to_dict())), c.items, wh.page_size)
	w.accept_filter = wh.accept_filter
	return w


static func _item(c: TestSupport.Content, id: StringName, uid: int) -> ItemInstance:
	var i := ItemInstance.create(c.items.get_def(id))
	i.uid = uid
	return i


static func _layout(wh: Warehouse) -> String:
	var out: Array = [wh.page_count()]
	for p in wh.pages:
		out.append(p.items().map(func(i: ItemInstance) -> Array: return [i.uid, i.origin.x, i.origin.y, i.rotation]))
	return JSON.stringify(out)


## 原版一份、候选一份
static func _both(wh: Warehouse, c: TestSupport.Content, inst_id: StringName, uid: int) -> Dictionary:
	var real := _clone(wh, c)
	var got := real.rescue(_item(c, inst_id, uid))
	var mine := _clone(wh, c)
	var inst := _item(c, inst_id, uid)
	var p := M.plan(mine, inst)
	var r := M.commit(mine, inst, p)
	return {"real": real, "real_added": got, "mine": mine, "plan": p, "commit": r, "inst": inst}


static func run_tail_and_full(t: TestCase) -> void:
	t.begin("MOD-214 · 原有空尾页：放进第一张放得下的页，尾页不删；页满才加 1 页；与原版逐件同页同位")
	var c := _c()
	var wh := Warehouse.new(Vector2i(2, 2), MetaState.WAREHOUSE_ID, 3)
	for i in 4:
		wh.pages[0].try_add(_item(c, &"bandage", 100 + i))
	var b := _both(wh, c, &"bandage", 200)
	t.check(bool(b["commit"]["ok"]) and int(b["plan"]["page"]) == 1 and int(b["plan"]["add_pages"]) == 0, "第 0 页满：进第 1 页，不加页")
	t.eq(_layout(b["mine"]), _layout(b["real"]), "同原版（3 页，尾页还在）")
	var full := Warehouse.new(Vector2i(2, 2), MetaState.WAREHOUSE_ID, 1)
	for i in 4:
		full.pages[0].try_add(_item(c, &"bandage", 300 + i))
	var f := _both(full, c, &"bandage", 400)
	t.eq([f["plan"]["add_pages"], f["commit"]["added"], f["real_added"]], [1, 1, 1], "满页：加 1 页（同原版）")
	t.eq(_layout(f["mine"]), _layout(f["real"]), "同页同位")


static func _long_def(c: TestSupport.Content) -> StringName:
	for id in [&"knife", &"spear", &"short_sword", &"longsword", &"bow", &"staff"]:
		var d := c.items.get_def(id)
		if d != null:
			var s := d.shape.size_rotated(0)
			if s.x != s.y:
				return id
	return &""


static func run_rotate_only(t: TestCase) -> void:
	t.begin("MOD-214 · 仅旋转可放：转过来放进原页，与原版同旋转")
	var c := _c()
	var id := _long_def(c)
	t.check(id != &"", "有长条件：%s" % id)
	var s := c.items.get_def(id).shape.size_rotated(0)
	var wh := Warehouse.new(Vector2i(s.y, s.x), MetaState.WAREHOUSE_ID, 1)
	var b := _both(wh, c, id, 500)
	t.check(bool(b["commit"]["ok"]) and int(b["plan"]["rot"]) != 0 and int(b["plan"]["add_pages"]) == 0, "转了才放下，不加页")
	t.eq(_layout(b["mine"]), _layout(b["real"]), "同原版")


static func run_failures(t: TestCase) -> void:
	t.begin("MOD-214 · 超大件、拒收：候选不扩容、件留在调用方；原版白加 4 页；同件反复失败候选仍 0 页")
	var c := _c()
	var wh := Warehouse.new(Vector2i(1, 1), MetaState.WAREHOUSE_ID, 1)
	var id := _long_def(c)
	var b := _both(wh, c, id, 600)
	t.eq([b["plan"]["why"], b["commit"]["why"], (b["mine"] as Warehouse).page_count()], ["oversize", "oversize", 1], "超大件：oversize，不加页")
	t.eq([b["real_added"], (b["real"] as Warehouse).page_count()], [-1, 1 + Warehouse.RESCUE_PAGES], "（对照）原版失败后多出 4 页")
	t.check((b["mine"] as Warehouse).get_item(600) == null, "件还在调用方手里")
	var again := M.plan(b["mine"], b["inst"])
	t.eq([again["why"], (b["mine"] as Warehouse).page_count()], ["oversize", 1], "同件再来：仍不扩容")
	(b["real"] as Warehouse).rescue(_item(c, id, 600))
	t.eq((b["real"] as Warehouse).page_count(), 1 + 2 * Warehouse.RESCUE_PAGES, "（对照）原版再失败又多 4 页")
	var picky := Warehouse.new(Vector2i(4, 4), MetaState.WAREHOUSE_ID, 1)
	picky.accept_filter = func(d: ItemDef) -> bool: return d.id != &"bandage"
	var r := _both(picky, c, &"bandage", 700)
	t.eq([r["plan"]["why"], (r["mine"] as Warehouse).page_count()], ["refused", 1], "拒收：refused，不加页")
	t.eq((r["real"] as Warehouse).page_count(), 1 + Warehouse.RESCUE_PAGES, "（对照）原版拒收也多出 4 页")


static func run_write_retry(t: TestCase) -> void:
	t.begin("MOD-214 · 加页成功后写盘失败：收回本次加的页、件退回；同一份预览重试成功；再交 already_in 不重入；两轮读回")
	var c := _c()
	var wh := Warehouse.new(Vector2i(2, 2), MetaState.WAREHOUSE_ID, 2)
	for i in 4:
		wh.pages[0].try_add(_item(c, &"bandage", 800 + i))
	for i in 4:
		wh.pages[1].try_add(_item(c, &"bandage", 810 + i))
	var before := _layout(wh)
	var inst := _item(c, &"bandage", 900)
	var p := M.plan(wh, inst)
	t.eq(p["add_pages"], 1, "要加 1 页")
	var fail := M.commit(wh, inst, p, func(_w: Warehouse) -> bool: return false)
	t.eq([fail["why"], _layout(wh), wh.get_item(900) == null], ["save_failed", before, true], "写盘失败：页收回、件退回")
	var ok := M.commit(wh, inst, p, func(_w: Warehouse) -> bool: return true)
	t.check(bool(ok["ok"]) and int(ok["added"]) == 1 and wh.get_item(900) == inst, "同一份预览重试：成功")
	t.eq(M.commit(wh, inst, p)["why"], "already_in", "再交：already_in，不重入")
	var lay := _layout(wh)
	var w := wh
	for turn in 2:
		w = _clone(w, c)
		t.eq(_layout(w), lay, "第 %d 次读回：页数与位置一样" % (turn + 1))


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-214 · 明细开关：关 / 坏值只去明细，入库一样")
	var c := _c()
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: 2}]:
		var wh := Warehouse.new(Vector2i(2, 2), MetaState.WAREHOUSE_ID, 1)
		var inst := _item(c, &"bandage", 950)
		var p := M.plan(wh, inst, cfg)
		M.commit(wh, inst, p)
		res.append([(p["detail"] as Dictionary).is_empty(), _layout(wh), p["assist_why"]])
	t.eq([res[0][0], res[1][0], res[2][0], res[2][2]], [false, true, true, "bad_value"], "开有明细；关 / 坏值没有")
	t.eq([res[1][1], res[2][1]], [res[0][1], res[0][1]], "入库一样")
