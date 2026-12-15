## P06-4 同章追索（docs/collaboration/推进/发布/P06-4.md，C6、C7、C10）：
## 一份等追索的遗失行囊，同章下一趟出发时放到相近危险的可达点并扣一次；读档不重放不重扣；异章、没地方放不扣；
## 走到那个点原件落地；取回再撤离 / 再败 / 再托付，没取回回 waiting，末次没取到期；旧索引不能再领。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const LostPack := preload("res://tests/run/test_p06_lost_pack.gd")
const PREFIX := "p06_protect"


## 第一趟：地上放一件名单里的装备、战败 → 局外有一份 waiting 的行囊。返回 {f, def, key}
static func _lose(c: TestSupport.Content) -> Dictionary:
	var gear := LostPack._gear(c)
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var g := Entrust._on_ground(run, gear[0])
	f.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3}
	var key := P06LostPack.key_of(run.run_id, g.uid)
	run.fail(&"p06_test")
	f.resume()
	return {"f": f, "def": gear[0], "key": key}


## 同章再出发一趟（试验开关开着）
static func _again(c: TestSupport.Content, f: GameFlow) -> RunState:
	f.meta.board = null
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1)
	if run != null and run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	return run


## 走到放了行囊的点，返回落地的那一件（没落 null）
static func _reach(f: GameFlow) -> ItemInstance:
	var at := P06Recovery.placed_node(f.run)
	if at < 0 or not Support.walk_to(f, at):
		return null
	return P06Recovery.tagged(f.run)


## 把地上的 [param inst] 拿进背包（放不下就先把棋盘上别的东西挪到地上腾地方 —— 玩家「腾位取回」）
static func _take(run: RunState, inst: ItemInstance) -> bool:
	for _i in 12:
		if InventoryService.transfer_auto(run.storage, inst.uid, run.board):
			return true
		var spare: ItemInstance = null
		for raw in run.board.items():
			var other := raw as ItemInstance
			if not other.def.is_bag and not run.board.keeps(other.uid) and other != inst:
				spare = other
				break
		if spare == null:
			return false
		InventoryService.transfer_auto(run.board, spare.uid, run.storage)
	return false


static func _status(f: GameFlow) -> Array:
	return [String(f.meta.lost_pack.get("status", "")), int(f.meta.lost_pack.get("remaining", -1))]


static func run_place(t: TestCase) -> void:
	t.begin("P06-4 · C6：同章下一趟放到相近危险的可达点、扣一次、只这一趟可取；读档原样不重扣")
	var c = NodeScreens._content()
	var l := _lose(c)
	var f: GameFlow = l["f"]
	t.eq(_status(f), ["waiting", 3], "第一败：等追索、3 次")
	var danger := int(f.meta.lost_pack["danger"])
	var run := _again(c, f)
	t.eq(f.last_recovery, "placed", "同章再出发：放上了")
	t.eq(_status(f), ["active", 2], "扣一次：2 次、这一趟可取")
	t.eq([String(f.meta.lost_pack["active_run"]), f.meta.lost_pack["charged_runs"]], [run.run_id, [run.run_id]], "记下是这一趟")
	var at := P06Recovery.placed_node(run)
	t.check(at >= 0, "图上有一个点放着行囊")
	if at < 0:
		Support.cleanup(PREFIX)
		return
	var node := run.map.get_node(at)
	var row: Dictionary = P06Recovery.rows_for(run.map).filter(func(r: Dictionary) -> bool: return int(r["node_id"]) == at).front()
	t.check(bool(row["reachable"]) and bool(row["placeable"]) and absi(node.danger - danger) <= P06Recovery.MAX_DELTA, "可达、能放、危险度差不超过 1")
	t.eq(String(node.content[P06Recovery.TAG]), String(l["key"]), "点上的事件键 = 行囊的 key")
	var f2 := Support.flow(c, PREFIX, 10000.0, null, true)
	f2.settings.p06_entrust = true
	t.check(f2.continue_run(), "读档接着玩")
	t.eq([P06Recovery.placed_node(f2.run), _status(f2)], [at, ["active", 2]], "读档：原落点、不重扣")
	Support.cleanup(PREFIX)


static func run_no_charge(t: TestCase) -> void:
	t.begin("P06-4 · C6：异章、没地方放、开关关着都不扣，图上也不放")
	var c = NodeScreens._content()
	for case in [{"name": "异章", "patch": {"chapter": "other_chapter"}, "why": "other_chapter"},
			{"name": "没地方放", "patch": {"danger": 99}, "why": "no_location"}]:
		var l := _lose(c)
		var f: GameFlow = l["f"]
		for k in case["patch"]:
			f.meta.lost_pack[k] = case["patch"][k]
		var run := _again(c, f)
		t.eq([f.last_recovery, _status(f), P06Recovery.placed_node(run)], [case["why"], ["waiting", 3], -1], "%s：不放、不扣" % case["name"])
		Support.cleanup(PREFIX)
	var l2 := _lose(c)
	var g: GameFlow = l2["f"]
	g.settings.p06_entrust = false
	var run2 := _again(c, g)
	t.eq([_status(g), P06Recovery.placed_node(run2)], [["waiting", 3], -1], "开关关着：不放、不扣")
	Support.cleanup(PREFIX)


static func run_pick_extract(t: TestCase) -> void:
	t.begin("P06-4 · C7：走到点上原件落地（弹窗写明还没带出）、放进背包、撤离 → 取回；局外多这一件；旧索引不能再领")
	var c = NodeScreens._content()
	var l := _lose(c)
	var f: GameFlow = l["f"]
	var def: ItemDef = l["def"]
	var run := _again(c, f)
	var inst := _reach(f)
	t.not_null(inst, "走到点上：原件落到地上")
	if inst == null:
		Support.cleanup(PREFIX)
		return
	t.check(run.storage.has_item(inst.uid) and inst.def == def, "在这个点的地上，是那一件")
	t.check(f.take_gifts().has(inst), "弹窗给出这一件")
	t.check(_take(run, inst), "腾位放进背包")
	var before := LostPack._count(f.meta, def.id)
	run.force_extract()
	f.resume()
	t.eq([f.result.recovery, _status(f)[0]], ["picked", "recovered"], "撤离：取回、记录终止")
	t.eq(LostPack._count(f.meta, def.id), before + 1, "局外多这一件")
	t.check(not f.meta.has_lost_pack(), "终态不挡下一份")
	var node := run.map.get_node(P06Recovery.placed_node(run))
	node.content.erase(P06Recovery.OUT)
	t.eq(P06Recovery.on_arrive(f.meta, run, node), null, "旧索引：再走到点上也不给")
	Support.cleanup(PREFIX)


static func run_pick_defeat(t: TestCase) -> void:
	t.begin("P06-4 · C7：取回后再败 → 旧记录终止；那件按普通损失，可再选成新的一份（新 key）")
	var c = NodeScreens._content()
	var l := _lose(c)
	var f: GameFlow = l["f"]
	var run := _again(c, f)
	var inst := _reach(f)
	if inst == null:
		t.check(false, "走到点上")
		Support.cleanup(PREFIX)
		return
	t.check(_take(run, inst), "腾位放进背包")
	var new_key := P06LostPack.key_of(run.run_id, inst.uid)
	run.fail(&"p06_test")
	f.resume()
	t.eq(f.result.recovery, "picked", "这一趟算取回")
	t.eq([String(f.meta.lost_pack.get("key", "")), _status(f)], [new_key, ["waiting", 3]], "再败：新的一份（新 key、新 3 次），不是旧的复活")
	t.check(new_key != String(l["key"]), "新旧 key 不同")
	Support.cleanup(PREFIX)


static func run_pick_entrust(t: TestCase) -> void:
	t.begin("P06-4 · C7：取回后远程托付再败 → 取回；那件走托付回局外")
	var c = NodeScreens._content()
	var l := _lose(c)
	var f: GameFlow = l["f"]
	var def: ItemDef = l["def"]
	var run := _again(c, f)
	var bag: ItemInstance = null
	for raw in run.storage.items():
		if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
			bag = raw
	var worn := bag != null and Protect._wear(run, bag)     # 出发就背上（地上的东西走开会留在原点）
	var inst := _reach(f)
	if inst == null or not worn:
		t.check(false, "背上信使背囊、走到点上（%s）" % ("没背上" if not worn else "没落地"))
		Support.cleanup(PREFIX)
		return
	t.check(_take(run, inst), "腾位放进背包")
	var plan := f.remote_entrust_plan(inst.uid)
	t.eq(String(plan.get("why", "?")), "", "能远程托付")
	if String(plan.get("why", "?")) != "":
		Support.cleanup(PREFIX)
		return
	t.eq(f.remote_entrust(inst.uid, String(plan["key"])), "", "托付出去")
	var before := LostPack._count(f.meta, def.id)
	var uid := inst.uid     # 结算后进局外会重编号：先记下局内编号
	run.fail(&"p06_test")
	f.resume()
	t.eq([f.result.recovery, _status(f)[0], _target(f, uid)], ["picked", "recovered", "entrusted"], "取回、终止、那件走托付")
	t.eq(LostPack._count(f.meta, def.id), before + 1, "局外多这一件")
	Support.cleanup(PREFIX)


static func _target(f: GameFlow, uid: int) -> String:
	return String((f.result.destinations.get(uid, {}) as Dictionary).get("target", ""))


static func run_left(t: TestCase) -> void:
	t.begin("P06-4 · C6 / C7：没取（满包留地上）撤离 → 回 waiting，地上那件不算玩家的；末次（剩 0）没取才到期")
	var c = NodeScreens._content()
	var l := _lose(c)
	var f: GameFlow = l["f"]
	var def: ItemDef = l["def"]
	var run := _again(c, f)
	var inst := _reach(f)
	if inst == null:
		t.check(false, "走到点上")
		Support.cleanup(PREFIX)
		return
	var before := LostPack._count(f.meta, def.id)
	var uid := inst.uid
	run.force_extract()
	f.resume()
	t.eq([f.result.recovery, _status(f)], ["left", ["waiting", 2]], "没取撤离：回 waiting，2 次")
	t.eq([_target(f, uid), LostPack._count(f.meta, def.id)], [P06Recovery.LEFT, before], "地上那件不带回、不算损失")
	f.meta.lost_pack["remaining"] = 1     # 直接到末次
	var run2 := _again(c, f)
	t.eq(_status(f), ["active", 0], "末次放上：0 次但这一趟可取")
	t.check(_reach(f) != null, "末次全程可取：照样落地")
	run2.fail(&"p06_test")
	f.resume()
	t.eq([f.result.recovery, _status(f)], ["left", ["expired", 0]], "末次没取：到期")
	t.eq(f.result.lost_pack_reason, "none", "到期不挡这次重新选（地上那件不当新损失）")
	Support.cleanup(PREFIX)


static func run_window(t: TestCase) -> void:
	t.begin("P06-4 · 次数表走正式 4B（716557d78）：原趟、已扣的趟、错 key、异章不扣；同趟只扣一次；终态不复活；坏状态判 invalid")
	var rec := {"key": "run-a#000001", "chapter": "free_mode", "run_id": "run-a", "remaining": 3, "status": "waiting", "active_run": "", "charged_runs": []}
	var st := P06Recovery.window_state(rec)
	var ev := func(run_key: String, kind: String, key: String, ch: String) -> Dictionary:
		return {"loss_key": key, "chapter_id": ch, "run_key": run_key, "kind": kind}
	t.eq(bool(P06Recovery.advance(st, ev.call("run-a", "placed", "run-a#000001", "free_mode"))["charged"]), false, "原趟不扣")
	t.eq(bool(P06Recovery.advance(st, ev.call("run-b", "placed", "run-x#000001", "free_mode"))["charged"]), false, "错 key 不扣")
	t.eq(bool(P06Recovery.advance(st, ev.call("run-b", "placed", "run-a#000001", "other"))["charged"]), false, "异章不扣")
	var placed := P06Recovery.advance(st, ev.call("run-b", "placed", "run-a#000001", "free_mode"))
	t.eq([bool(placed["charged"]), int(placed["next"]["remaining"]), String(placed["next"]["status"])], [true, 2, "active"], "新一趟放上：扣一次")
	t.eq(bool(P06Recovery.advance(placed["next"], ev.call("run-b", "placed", "run-a#000001", "free_mode"))["charged"]), false, "同趟再报：不再扣")
	t.eq(String(P06Recovery.advance(placed["next"], ev.call("run-c", "picked", "run-a#000001", "free_mode"))["next"]["status"]), "active", "别的趟取回：不改")
	var got := P06Recovery.advance(placed["next"], ev.call("run-b", "picked", "run-a#000001", "free_mode"))
	t.eq(String(got["next"]["status"]), "recovered", "同趟取回：recovered")
	t.eq(String(P06Recovery.advance(got["next"], ev.call("run-d", "placed", "run-a#000001", "free_mode"))["next"]["status"]), "recovered", "终态不复活")
	t.eq(st, P06Recovery.window_state(rec), "输入不变")
	var bad := st.duplicate(true)
	bad["remaining"] = -1
	t.eq(P06Recovery.advance(bad, ev.call("run-b", "placed", "run-a#000001", "free_mode")),
		{"reason": P06RecoveryWindow.REASON_INVALID, "next": null, "charged": false}, "坏状态：4B 判 invalid（不再有本地表兜底）")
	var shut: Dictionary = (got["next"] as Dictionary).duplicate(true)
	shut["charged_runs"] = []
	t.eq(String(P06Recovery.advance(shut, ev.call("run-d", "placed", "run-a#000001", "free_mode"))["reason"]), P06RecoveryWindow.REASON_INVALID,
		"QA-Window-State：终态却没有扣过的趟 → invalid")


static func _tier(f: GameFlow, rep: int) -> void:
	f.meta.commissions.rep[String(P06Recovery.SOCIETY)] = rep


static func run_depart_note(t: TestCase) -> void:
	t.begin("P06-4 · 出发前提示：同章写几次机会、最后一次写明本趟可取离章到期、异章说不扣；没有等追索的一份不写")
	var c = NodeScreens._content()
	var l := _lose(c)
	var f: GameFlow = l["f"]
	var name_ := Names.of(l["def"] as ItemDef)
	t.eq(P06Recovery.departure_note(f.meta, c.chapter, c.items), UiText.t("lost_pack.depart") % [name_, 3], "同章、3 次")
	var other := ChapterDef.new()
	other.id = &"elsewhere"
	t.eq(P06Recovery.departure_note(f.meta, other, c.items, [c.chapter]), UiText.t("lost_pack.depart_other") % [name_, Names.of(c.chapter)], "异章：写那一章、不扣")
	f.meta.lost_pack["remaining"] = 1
	t.eq(P06Recovery.departure_note(f.meta, c.chapter, c.items), UiText.t("lost_pack.depart") % [name_, 1], "最后一次：出发前只说还有 1 次（QA-Recovery-Hints：生成后再说结果）")
	UiText.lang = "en"
	t.check(not P06Recovery.departure_note(f.meta, c.chapter, c.items).contains("expires"), "英文同样不先说到期")
	UiText.lang = "zh"
	var before := f.meta.to_dict()
	P06Recovery.departure_note(f.meta, c.chapter, c.items)
	t.eq(f.meta.to_dict(), before, "只读")
	f.meta.lost_pack["status"] = P06Recovery.EXPIRED
	t.eq(P06Recovery.departure_note(f.meta, c.chapter, c.items), "", "终态：不写")
	f.meta.lost_pack = {}
	t.eq(P06Recovery.departure_note(f.meta, c.chapter, c.items), "", "没有记录：不写")
	Support.cleanup(PREFIX)


static func run_hints(t: TestCase) -> void:
	t.begin("P06-4 · 地图提示：同一落点基础 / 调查 / 结案三档逐档加信息；只读不耗随机数；末次加离章到期；拿走消标")
	var c = NodeScreens._content()
	var l := _lose(c)
	var f: GameFlow = l["f"]
	f.meta.lost_pack["remaining"] = 1     # 这一趟就是末次
	var run := _again(c, f)
	var at := P06Recovery.placed_node(run)
	if at < 0:
		t.check(false, "放上了")
		Support.cleanup(PREFIX)
		return
	var pos := {}
	for id in run.map.node_ids():
		pos[id] = Vector2(float(id % 5), floorf(float(id) / 5.0))     # 测试用坐标：每排 5 个
	var name_ := Names.of(l["def"] as ItemDef)
	var region := UiText.t("lost_pack.hint_region") % [name_, UiText.t("dir." + P06Recovery.region_of(pos, at))]
	_tier(f, 0)
	t.eq(P06Recovery.hint_level(f.meta), P06Recovery.HINT_BASE, "没到场：基础")
	var base := P06Recovery.map_hint(f.meta, run, c.items, pos, P06Recovery.hint_level(f.meta))
	t.eq(base, UiText.t("lost_pack.hint_sep").join([region, UiText.t("lost_pack.hint_last")]), "基础：大致区域 + 末次离章到期")
	_tier(f, 10)
	t.eq(P06Recovery.hint_level(f.meta), P06Recovery.HINT_INQUIRY, "声望 10：调查")
	var dir := P06Recovery.direction(Vector2(pos[run.current_node().id]), Vector2(pos[at]))
	var way := UiText.t("lost_pack.hint_here") if dir == "" else UiText.t("lost_pack.hint_dir") % UiText.t("dir." + dir)
	t.eq(P06Recovery.map_hint(f.meta, run, c.items, pos, P06Recovery.HINT_INQUIRY), UiText.t("lost_pack.hint_sep").join([region, way, UiText.t("lost_pack.hint_last")]), "调查：加从当前位置看的方向")
	_tier(f, 25)
	t.eq(P06Recovery.hint_level(f.meta), P06Recovery.HINT_FINALE, "声望 25：结案")
	var danger := P06Recovery.nearby_danger(run.map, at)
	var expect := maxi(0, run.map.get_node(at).danger)
	for n in run.map.neighbors(at):
		expect = maxi(expect, run.map.get_node(n).danger)
	t.eq(danger, expect, "附近危险 = 这个点和相邻点里最高的")
	t.eq(P06Recovery.map_hint(f.meta, run, c.items, pos, P06Recovery.HINT_FINALE),
		UiText.t("lost_pack.hint_sep").join([region, way, UiText.t("lost_pack.hint_exact") % expect, UiText.t("lost_pack.hint_last")]), "结案：加精确标记和附近危险")
	t.eq(P06Recovery.open_node(f.meta, run), at, "结案标记在落点")
	var meta_before := f.meta.to_dict()
	var content_before := run.map.get_node(at).content.duplicate(true)
	var rng_before := run.rng.to_dict()
	for lv in 3:
		P06Recovery.map_hint(f.meta, run, c.items, pos, lv)
	t.eq([f.meta.to_dict(), run.map.get_node(at).content], [meta_before, content_before], "看线索不改记录、不改节点")
	t.eq(run.rng.to_dict(), rng_before, "不耗随机数（各流序号不变）")
	var inst := _reach(f)
	t.check(inst != null and P06Recovery.open_node(f.meta, run) == at, "走到落点、原件在地上：标记还在")
	if inst != null:
		t.check(_take(run, inst), "拿进背包")
		t.eq(P06Recovery.open_node(f.meta, run), -1, "拿走：消标")
		t.eq(P06Recovery.map_hint(f.meta, run, c.items, pos, P06Recovery.HINT_FINALE), "", "拿走：不再提示")
	Support.cleanup(PREFIX)


static func run_finale_bonus(t: TestCase) -> void:
	t.begin("P06-4 · 结案额外机会：默认加 0；配置加 1 且结案时，新记录初始 4 次；没结案照旧 3 次")
	var c = NodeScreens._content()
	t.eq(int(P06LostPack.load_rules()["finale_bonus"]), 0, "配置默认加 0")
	var gear := LostPack._gear(c)
	for case in [{"rep": 25, "bonus": 1, "want": 4}, {"rep": 10, "bonus": 1, "want": 3}, {"rep": 25, "bonus": 0, "want": 3}]:
		var s := Protect._start(c)
		var f: GameFlow = s["f"]
		_tier(f, int(case["rep"]))
		Entrust._on_ground(s["run"], gear[0])
		f.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3, "finale_bonus": int(case["bonus"])}
		s["run"].fail(&"p06_test")
		f.resume()
		t.eq([int(f.meta.lost_pack.get("chances", 0)), int(f.meta.lost_pack.get("remaining", 0))], [int(case["want"]), int(case["want"])],
			"声望 %d、配置加 %d：初始 %d 次" % [int(case["rep"]), int(case["bonus"]), int(case["want"])])
		Support.cleanup(PREFIX)
