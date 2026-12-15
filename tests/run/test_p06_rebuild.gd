## P06-5 基础版重建 · 占用扫描与资格快照（docs/collaboration/推进/发布/P06-5.md，C8、C10 资格部分）：
## 同一件独一装备依次在遗失中、末趟可取（落在局内地上）、已取回（仓库）、待领、到期 —— 快照的状态与占用；
## 5A 判定模块没交出时 evaluate 只给 module_missing，不当资格。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Recovery := preload("res://tests/run/test_p06_recovery.gd")
const LostPack := preload("res://tests/run/test_p06_lost_pack.gd")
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
	t.eq(P06Rebuild.evaluate({}), {"eligible": false, "reason": P06RebuildEligibility.REASON_INVALID}, "接了 5A：空快照判 invalid，不给资格")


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
	dead["active_run"] = ""
	dead["charged_runs"] = ["run-r1", "run-r2", "run-r3"]     # 三次机会各扣一趟、末趟没取（远征编号形如 run-…，QA-Rebuild-Trail）
	dead[P06Recovery.LEFT_RUNS] = (dead["charged_runs"] as Array).duplicate()     # QA-Recovery-Identity：三趟都有没取回的凭据
	f.meta.lost_pack = dead
	var gone := _snap(f, c)
	t.eq([gone["loss_state"], gone["occupancy"], gone["scan_complete"]], ["expired", [], true], "到期：expired、没有占用、扫描完整")
	t.eq(P06Rebuild.evaluate(gone), {"eligible": true, "reason": P06RebuildEligibility.REASON_ELIGIBLE}, "5A：到期、没有占用 → 能重建")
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


## 一份能重建的到期登记（字段齐、三次都扣过、末趟没取）
static func _expired(def: ItemDef, run_id: String) -> Dictionary:
	var r := RunResult.new()
	r.run_id = run_id
	var orig := ItemInstance.create(def)
	var rec := P06LostPack.record_of(r, orig, P06LostPack.key_of(run_id, orig.uid), 3)
	rec["status"] = P06Recovery.EXPIRED
	rec["remaining"] = 0
	rec["active_run"] = ""
	rec["charged_runs"] = [run_id + "-a", run_id + "-b", run_id + "-c"]
	rec[P06Recovery.LEFT_RUNS] = (rec["charged_runs"] as Array).duplicate()     # QA-Recovery-Identity：每一趟都有「确实没取回」的凭据
	return rec


static func run_trust(t: TestCase) -> void:
	t.begin("P06-5 · 依据不全按未确认：旧试验档没有窗口字段、写着到期但次数对不上、读不懂；没登记的判没登记")
	var c = NodeScreens._content()
	var red := _red(c)
	if red == null:
		t.check(false, "名单里有独一装备")
		return
	var ok := _expired(red, "run-t")
	t.eq(P06Rebuild.loss_state(ok, c.items), "expired", "字段齐、三趟都扣过、没有进行中 → expired")
	var cases := {
		"旧试验档（没有 remaining / active_run / charged_runs）": func(r: Dictionary) -> void:
			r.erase("remaining")
			r.erase("active_run")
			r.erase("charged_runs"),
		"写着到期、只扣过一趟": func(r: Dictionary) -> void: r["charged_runs"] = ["x"],
		"写着到期、还剩机会": func(r: Dictionary) -> void: r["remaining"] = 1,
		"写着到期、还有进行中的一趟": func(r: Dictionary) -> void: r["active_run"] = "x",
		"状态不认识": func(r: Dictionary) -> void: r["status"] = "lost",
		"那一件和定义对不上": func(r: Dictionary) -> void: r["def"] = "nothing_here",
	}
	for name in cases:
		var rec := ok.duplicate(true)
		(cases[name] as Callable).call(rec)
		t.eq(P06Rebuild.loss_state(rec, c.items), P06Rebuild.UNCONFIRMED, name + " → unconfirmed")
	var meta := MetaState.new()
	var legacy := ok.duplicate(true)
	legacy.erase("charged_runs")
	meta.lost_pack = legacy
	var out := P06Rebuild.evaluate(P06Rebuild.snapshot(meta, c.items, P06Rebuild.load_allowed()))
	t.eq(out["reason"], P06RebuildEligibility.REASON_NOT_FINAL, "旧试验档：未确认永久损失，不能重建")
	var no_item := ok.duplicate(true)
	no_item.erase("item")
	meta.lost_pack = no_item
	t.eq(P06Rebuild.evaluate(P06Rebuild.snapshot(meta, c.items, P06Rebuild.load_allowed()))["reason"], P06RebuildEligibility.REASON_UNREGISTERED,
		"没有原件：没登记")
	var done := ok.duplicate(true)
	done["rebuilt"] = true
	meta.lost_pack = done
	t.eq(P06Rebuild.evaluate(P06Rebuild.snapshot(meta, c.items, P06Rebuild.load_allowed()))["reason"], P06RebuildEligibility.REASON_ALREADY_REBUILT,
		"重建过的旧键：不能再用")
	var odd := ok.duplicate(true)
	odd["rebuilt"] = "yes"
	meta.lost_pack = odd
	t.eq(P06Rebuild.evaluate(P06Rebuild.snapshot(meta, c.items, P06Rebuild.load_allowed()))["eligible"], false, "重建标记读不懂：按用过算")


static func run_book(t: TestCase) -> void:
	t.begin("P06-5 · 下一次遗失不冲掉已确认的损失：终态的旧一份进登记簿，存读往返；还在等追索的不进；资格说明两份都列")
	var c = NodeScreens._content()
	var red := _red(c)
	var gear := LostPack._gear(c)
	if red == null or gear.is_empty():
		t.check(false, "名单里有独一装备和普通装备")
		return
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	f.meta.lost_pack = _expired(red, "run-old")
	var old_key := String(f.meta.lost_pack["key"])
	Entrust._on_ground(s["run"], gear[0])
	f.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3}
	s["run"].fail(&"p06_test")
	f.resume()
	t.eq(String(f.meta.lost_pack.get("def", "")), String(gear[0].id), "新的一份是这次那件")
	t.eq(f.meta.lost_book.map(func(r: Dictionary) -> String: return String(r["key"])), [old_key], "旧的到期登记进了登记簿")
	var text := MetaSave.to_text(f.meta)
	var back := MetaSave.from_text(text, c.items)
	t.eq(back.lost_book, f.meta.lost_book, "登记簿存读往返")
	t.eq(MetaSave.to_text(back), text, "存档逐字节往返")
	var rows := P06Rebuild.report(f.meta, c.items, P06Rebuild.load_allowed())
	t.eq(rows.map(func(r: Dictionary) -> Array: return [r["key"], r["reason"]]),
		[[old_key, P06RebuildEligibility.REASON_ELIGIBLE], [String(f.meta.lost_pack["key"]), P06RebuildEligibility.REASON_NOT_ALLOWED if not P06Rebuild.load_allowed().has(String(gear[0].id)) else P06RebuildEligibility.REASON_RECOVERABLE]],
		"资格说明：旧的到期件能重建，新的一份照它自己的情况")
	var before := MetaSave.to_text(f.meta)
	P06Rebuild.report(f.meta, c.items, P06Rebuild.load_allowed())
	t.eq(MetaSave.to_text(f.meta), before, "说明只读")
	t.check(not f.meta.archive_lost_pack(), "还在等追索的一份不进登记簿")
	t.eq(f.meta.lost_book.size(), 1, "登记簿没变")
	var plain := MetaState.new()
	t.check(not plain.to_dict().has("lost_book"), "没有登记簿：不写键（旧档逐字节不变）")
	Support.cleanup(PREFIX)


static func run_explain(t: TestCase) -> void:
	t.begin("P06-5 · 资格说明中英文：能重建、还能追索、有占用时列出在哪、没确认")
	var c = NodeScreens._content()
	var red := _red(c)
	if red == null:
		t.check(false, "名单里有独一装备")
		return
	var meta := MetaState.new()
	meta.lost_pack = _expired(red, "run-e")
	var allowed := P06Rebuild.load_allowed()
	t.eq(P06Rebuild.report(meta, c.items, allowed)[0]["text"], UiText.t("rebuild.why.eligible"), "能重建")
	meta.warehouse.try_add(ItemInstance.create(red), true)
	meta.reward_pending.append(ItemInstance.create(red))
	var row: Dictionary = P06Rebuild.report(meta, c.items, allowed)[0]
	t.eq([row["eligible"], row["reason"]], [false, P06RebuildEligibility.REASON_OCCUPIED], "仓库和待领里有同名独一物：有占用")
	t.eq(row["text"], "原件或同名独一物还在（待领、仓库）", "中文写出在哪（按类型名排序：pending、warehouse）")
	UiText.lang = "en"
	t.eq(P06Rebuild.report(meta, c.items, allowed)[0]["text"], "The original or another copy is still held (waiting to be placed, storage)", "英文同样")
	UiText.lang = "zh"
	var waiting := _expired(red, "run-w")
	waiting["status"] = P06Recovery.WAITING
	waiting["remaining"] = 2
	waiting["charged_runs"] = ["x"]
	var m2 := MetaState.new()
	m2.lost_pack = waiting
	t.eq(P06Rebuild.report(m2, c.items, allowed)[0]["text"], UiText.t("rebuild.why.recoverable"), "还能追索")
	waiting["status"] = "lost"
	t.eq(P06Rebuild.report(m2, c.items, allowed)[0]["text"], UiText.t("rebuild.why.not_final"), "状态不认识：没确认")
	t.eq(P06Rebuild.explain({}), UiText.t("rebuild.why.module_missing"), "没有判定结果：只说没接上")
