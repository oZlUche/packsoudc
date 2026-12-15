## P06-5 基础版重建 · 占用扫描与资格快照（docs/collaboration/推进/发布/P06-5.md，C8、C10 资格部分）：
## 同一件独一装备依次在遗失中、末趟可取（落在局内地上）、已取回（仓库）、待领、到期 —— 快照的状态与占用；
## 5A 判定模块没交出时 evaluate 只给 module_missing，不当资格。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Recovery := preload("res://tests/run/test_p06_recovery.gd")
const PREFIX := "p06_protect"


## 名单里第一件独一装备（能重建的极稀有件）
static func _red(c: TestSupport.Content) -> ItemDef:
	for id in P06Rebuild.load_allowed():
		var d: ItemDef = c.items.get_def(StringName(id))
		if d != null and d.is_unique():
			return d
	return null


static func _snap(f: GameFlow, c: TestSupport.Content, with_run: bool = false) -> Dictionary:
	return P06Rebuild.snapshot(f.meta, c.items, P06Rebuild.load_allowed(), f.run if with_run else null)


static func run_config(t: TestCase) -> void:
	t.begin("P06-5 · 可重建名单：读得到，都在遗失行囊名单里、都是传说及以上的装备")
	var c = NodeScreens._content()
	var allowed := P06Rebuild.load_allowed()
	var loss: Array = P06LostPack.load_rules()["eligible"]
	t.check(allowed.size() > 0, "名单不空（%d 个）" % allowed.size())
	t.eq(allowed.filter(func(id) -> bool: return not loss.has(id) or c.items.get_def(StringName(id)).rarity < 4), [], "都在遗失名单里、传说及以上")
	t.eq(P06Rebuild.load_allowed("res://nothing_here.json"), [], "读不到 = 空名单")
	t.eq(P06Rebuild.evaluate({}), {"eligible": false, "reason": P06Rebuild.MODULE_MISSING}, "5A 没交出：只说模块没到，不给资格")


static func run_states(t: TestCase) -> void:
	t.begin("P06-5 · 同一件独一装备五种状态的快照：遗失中、末趟可取、已取回、待领、到期")
	var c = NodeScreens._content()
	var red := _red(c)
	if red == null:
		t.check(false, "名单里有独一装备")
		return
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	var g := Entrust._on_ground(s["run"], red)
	f.lost_pack_rules = {"eligible": [String(red.id)], "chances": 3}
	var key := P06LostPack.key_of(s["run"].run_id, g.uid)
	s["run"].fail(&"p06_test")
	f.resume()
	var snap := _snap(f, c)
	t.eq(snap, {"def_id": String(red.id), "item_key": key, "allowed": true, "registered": true, "consumed": false,
		"scan_complete": true, "loss_state": "waiting", "occupancy": []}, "遗失中：登记了、在名单里、没有占用、waiting")
	var before := JSON.stringify(f.meta.to_dict())
	_snap(f, c)
	t.eq(JSON.stringify(f.meta.to_dict()), before, "快照只读：局外存档一字不变")
	# 末趟可取：剩 1 次，放上图、走到点上原件落地
	f.meta.lost_pack["remaining"] = 1
	var run := Recovery._again(c, f)
	var inst := Recovery._reach(f)
	t.not_null(inst, "末趟：原件落在局内地上")
	var mid := _snap(f, c, true)
	t.eq([mid["loss_state"], f.meta.lost_pack["remaining"], mid["occupancy"]], ["active", 0, [P06Rebuild.RUN]], "末趟可取：active、0 次、占用在局内")
	if inst == null:
		Support.cleanup(PREFIX)
		return
	# 已取回：拿进背包、撤离 → 仓库里
	t.check(Recovery._take(run, inst), "拿进背包")
	run.force_extract()
	f.resume()
	var back := _snap(f, c)
	t.eq([back["loss_state"], back["occupancy"]], ["recovered", [P06Rebuild.WAREHOUSE]], "已取回：recovered、占用在仓库")
	# 待领：从仓库挪到待领
	var held: ItemInstance = null
	for source in [f.meta.warehouse.items(), f.meta.board.items() if f.meta.board != null else []]:
		for raw in source:
			if (raw as ItemInstance).def == red:
				held = raw
	if held != null:
		if f.meta.warehouse.has_item(held.uid):
			f.meta.warehouse.remove(held.uid)
		elif f.meta.board != null:
			f.meta.board.remove(held.uid)
		f.meta.reward_pending.append(held)
	t.eq(_snap(f, c)["occupancy"], [P06Rebuild.PENDING], "待领：占用在待领")
	# 到期：换一份末趟没取的记录（同一件、空占用）
	f.meta.reward_pending.clear()
	var dead := f.meta.lost_pack.duplicate(true)
	dead["status"] = P06Recovery.EXPIRED
	dead["remaining"] = 0
	f.meta.lost_pack = dead
	var gone := _snap(f, c)
	t.eq([gone["loss_state"], gone["occupancy"], gone["scan_complete"]], ["expired", [], true], "到期：expired、没有占用、扫描完整")
	t.eq(P06Rebuild.evaluate(gone)["reason"], P06Rebuild.MODULE_MISSING, "5A 没交出：到期也不宣称能重建")
	Support.cleanup(PREFIX)


static func run_other_unique(t: TestCase) -> void:
	t.begin("P06-5 · 别处还有一件同名独一物（不是原件）：记 other_unique；这份登记本身不算占用")
	var c = NodeScreens._content()
	var red := _red(c)
	if red == null:
		t.check(false, "名单里有独一装备")
		return
	var meta := MetaState.new()
	var r := RunResult.new()
	r.run_id = "run-x"
	var orig := ItemInstance.create(red)
	meta.lost_pack = P06LostPack.record_of(r, orig, P06LostPack.key_of("run-x", orig.uid), 3)
	meta.lost_pack["status"] = P06Recovery.EXPIRED
	t.eq(P06Rebuild.scan(meta, meta.lost_pack, c.items)["occupancy"], [], "只有登记：没有占用")
	meta.market_stock.append({"id": String(red.id)})
	t.eq(P06Rebuild.scan(meta, meta.lost_pack, c.items)["occupancy"], [P06Rebuild.OTHER_UNIQUE], "市场货架上有一件：other_unique")
	t.check(not meta.lost_pack.is_empty(), "扫描后登记原样")
	var bare := P06Rebuild.scan(null, meta.lost_pack, c.items)
	t.eq(bare["complete"], false, "没有局外：扫描不完整")
