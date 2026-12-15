## P06-3 只保留一份遗失行囊（docs/collaboration/推进/发布/P06-3.md，C5、C9、C10）：
## 战败后从未保护损失里按名单取一件（二线 [P06LossSelector]），原件清临时层、留永久属性，只存一份；
## 已有一份再败保留旧的并说明；无候选照常结算；独一物在行囊里也算有；旧档不补物；存读往返不变。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const PREFIX := "p06_protect"


## 名单里的装备定义，按基础价值从低到高（能进局外、不是独一）
static func _gear(c: TestSupport.Content) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in P06LostPack.load_rules()["eligible"]:
		var d: ItemDef = c.items.get_def(StringName(id))
		if d != null and MetaState.keeps(d) and not d.is_unique() and not d.is_bag:
			out.append(d)
	out.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return ItemValue.of(a) < ItemValue.of(b) or ItemValue.of(a) == ItemValue.of(b) and String(a.id) < String(b.id))
	return out


## 局外（仓库、包架、带回的棋盘、待领）按种类数
static func _count(meta: MetaState, id: StringName) -> int:
	return Protect._count(meta, id)


static func _target(f: GameFlow, uid: int) -> String:
	return String((f.result.destinations.get(uid, {}) as Dictionary).get("target", ""))


static func _row(r: RunResult) -> String:
	for row in LedgerView.rows_for(r, 0):
		if row["key"] == "lost_pack":
			return LedgerView.text_at(row)
	return ""


static func run_rules(t: TestCase) -> void:
	t.begin("P06-3 · 名单配置：读得到、每个都是存在的装备（武器 / 盾 / 防具），机会是正数")
	var c = NodeScreens._content()
	var rules := P06LostPack.load_rules()
	var ids: Array = rules["eligible"]
	t.check(ids.size() > 0, "名单不空（%d 个）" % ids.size())
	var bad := ids.filter(func(id) -> bool: return not P06LostPack.is_equipment(c.items.get_def(StringName(id))))
	t.eq(bad, [], "名单里每个 id 都存在、都是装备")
	t.eq(int(rules["chances"]), 3, "初始机会 3 次")
	t.eq(P06LostPack.load_rules("res://nothing_here.json")["eligible"], [], "读不到配置 = 空名单（不选，结算照常）")


static func run_c5_defeat(t: TestCase) -> void:
	t.begin("P06-3 · C5：甲从匣中托付、乙留匣、丙（合格装备）在棋盘 → 战败：丙只在遗失行囊一处、永久属性在、临时层清掉、账单写明")
	var c = NodeScreens._content()
	var s := Protect._start(c)
	var gear := _gear(c)
	var d1 := Protect._small(c)
	var d2 := Protect._small(c, [d1.id] if d1 != null else [])
	if s["f"] == null or not s.has("box") or not s.has("messenger") or d1 == null or d2 == null or gear.is_empty():
		t.check(false, "开局、地上有匣和信使背囊、有两种 1×1、名单里有装备")
		Support.cleanup(PREFIX)
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var box: ItemInstance = s["box"]
	t.check(Protect._wear(run, s["messenger"]) and Protect._wear(run, box), "信使背囊和匣放上棋盘")
	var a := Entrust._on_ground(run, d1)
	var b := Entrust._on_ground(run, d2)
	t.check(Protect._into(run, a, box) and Protect._into(run, b, box), "甲乙放进匣里")
	var cc := Entrust._on_ground(run, gear[0])     # 丙：地上的一件合格装备（地上也是未保护）
	cc.state[ItemInstance.QUALITY_KEY] = 1     # 永久属性
	cc.state[TempLayers.MARK_KEY] = {"kind": "ward", "faith": ""}     # 局内临时层
	f.lost_pack_rules = {"eligible": [String(cc.def.id)], "chances": 3}
	var plan := f.remote_entrust_plan(a.uid)
	t.eq(f.remote_entrust(a.uid, String(plan["key"])), "", "甲从匣中远程托付")
	var key := P06LostPack.key_of(run.run_id, cc.uid)
	var before := _count(f.meta, cc.def.id)
	var uids := [a.uid, b.uid, cc.uid, box.uid]
	var end_at := run.current_node()
	t.check(run.fail(&"p06_test"), "战败")
	f.resume()
	if f.result == null:
		t.check(false, "结算")
		Support.cleanup(PREFIX)
		return
	t.eq(uids.map(func(u: int) -> String: return _target(f, u)), ["entrusted", "sacrificed", "lost_pack", "box_used"],
		"去向：甲托付、乙牺牲、丙遗失行囊、匣消耗")
	t.eq(f.result.lost_pack_reason, "selected", "选择结果：选中")
	t.eq(String(f.meta.lost_pack.get("key", "")), key, "局外的行囊记录是丙（局 id + 局内编号）")
	t.eq(f.meta.lost_pack, f.result.lost_pack, "局外记录 = 这一局生成的那份")
	t.eq(_count(f.meta, cc.def.id), before, "丙不在仓库、包架、待领里（只在行囊一处）")
	t.check(not f.result.lost_items.has(cc), "未保护损失清单里不再有丙")
	t.check(f.result.lost_pack_item == cc, "行囊那一件就是丙")
	var st: Dictionary = (f.meta.lost_pack["item"] as Dictionary)["state"]
	t.eq([int(st.get(ItemInstance.QUALITY_KEY, 0)), st.has(TempLayers.MARK_KEY)], [1, false], "永久属性留着、临时层清掉")
	t.eq([String(f.meta.lost_pack["chapter"]), String(f.meta.lost_pack["status"]), int(f.meta.lost_pack["chances"])],
		[String(f.result.chapter_id), P06LostPack.STATUS_NEW, 3], "记录：章节、状态、机会")
	t.eq([int(f.meta.lost_pack["node"]), int(f.meta.lost_pack["danger"])], [end_at.id, end_at.danger], "记录：倒下的点和它的危险度")
	t.eq(P06LostPack.why_bad(f.meta.lost_pack, c.items), "", "记录字段齐全")
	t.eq(_row(f.result), UiText.t("ledger.lost_pack_fmt") % Names.of(cc.def), "账单一行写丙的名字")
	t.eq(String(f.result.to_dict().get("lost_pack", "")), String(cc.def.id), "历史记录写了是哪件")
	Support.cleanup(PREFIX)


static func run_many(t: TestCase) -> void:
	t.begin("P06-3 · 多个候选：取基础价值高的；同值取实物键小的；名单外、消耗品不入选")
	var c = NodeScreens._content()
	var gear := _gear(c)
	var lo: ItemDef = gear[0] if not gear.is_empty() else null
	var hi: ItemDef = null
	for d in gear:
		if hi == null and ItemValue.of(d) > ItemValue.of(lo):
			hi = d
	var outside: ItemDef = gear.back() if not gear.is_empty() else null     # 这一例名单外、价值更高的装备
	if outside != null and hi != null and ItemValue.of(outside) <= ItemValue.of(hi):
		outside = null
	if lo == null or hi == null or outside == null:
		t.check(false, "名单里有两种价值不同的装备，名单外有一件更贵的")
		return
	for case in [{"name": "高价优先", "defs": [lo, hi, outside], "list": [lo.id, hi.id], "pick": 1},
			{"name": "同值取键小", "defs": [lo, lo, outside], "list": [lo.id], "pick": 0}]:
		var s := Protect._start(c)
		var f: GameFlow = s["f"]
		var run: RunState = s["run"]
		var made: Array[ItemInstance] = []
		for d in case["defs"]:
			made.append(Entrust._on_ground(run, d))
		f.lost_pack_rules = {"eligible": (case["list"] as Array).map(func(x) -> String: return String(x)), "chances": 3}
		var want: ItemInstance = made[int(case["pick"])]
		run.fail(&"p06_test")
		f.resume()
		t.eq(String(f.meta.lost_pack.get("key", "")), P06LostPack.key_of(run.run_id, want.uid), "%s：选中的是预期那件" % case["name"])
		t.eq(_target(f, made[2].uid), "lost", "%s：名单外的照常损失" % case["name"])
		Support.cleanup(PREFIX)


static func run_none(t: TestCase) -> void:
	t.begin("P06-3 · 无候选：名单空 → 不生成、照常结算、账单不加行；开关关着不走选择")
	var c = NodeScreens._content()
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	f.lost_pack_rules = {"eligible": [], "chances": 3}
	var deaths := f.meta.deaths
	s["run"].fail(&"p06_test")
	f.resume()
	t.eq([f.result.lost_pack_reason, f.meta.lost_pack, _row(f.result)], ["none", {}, ""], "无候选：none、没有记录、不加行")
	t.eq(f.meta.deaths, deaths + 1, "照常记一次战败")
	t.check(not f.meta.to_dict().has("lost_pack"), "存档不写键")
	Support.cleanup(PREFIX)
	var gear := _gear(c)
	var off := Support.flow(c, PREFIX)
	var run := off.begin(c.chapter, NodeScreens._kit(c), 1)
	off.pick_spawn(run.map.entry_ids[0])
	var g := Entrust._on_ground(run, gear[0])
	off.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3}
	run.fail(&"p06_test")
	off.resume()
	t.eq([off.result.lost_pack_reason, _target(off, g.uid), off.meta.lost_pack], ["", "lost", {}], "开关关着：不选、照常损失")
	Support.cleanup(PREFIX)


static func run_again(t: TestCase) -> void:
	t.begin("P06-3 · 已有一份再败：保留旧记录（不覆盖）、这次的照常损失、账单说明这次没留")
	var c = NodeScreens._content()
	var gear := _gear(c)
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	var first := Entrust._on_ground(s["run"], gear[0])
	f.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3}
	s["run"].fail(&"p06_test")
	f.resume()
	var old := f.meta.lost_pack.duplicate(true)
	t.eq(String(old.get("key", "")), P06LostPack.key_of(s["run"].run_id, first.uid), "第一次战败留下一份")
	f.meta.board = null     # 清掉带回的待置入，好开下一局
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1)
	f.pick_spawn(run.map.entry_ids[0])
	var second := Entrust._on_ground(run, gear[0])
	var second_uid := second.uid
	run.fail(&"p06_test")
	f.resume()
	t.eq(f.result.lost_pack_reason, "pending", "再败：已有一份 → pending")
	var kept := old.duplicate(true)     # P06-4 起：同章这一趟放上了行囊、没取 → 扣了一次、回到等追索；别的一字不改
	kept["remaining"] = int(old["remaining"]) - 1
	kept["charged_runs"] = [run.run_id]
	kept[P06Recovery.LEFT_RUNS] = [run.run_id]     # QA-Recovery-Identity：这一趟确实没取回的凭据
	t.eq(f.meta.lost_pack, kept, "旧记录保留（只记了这一趟的追索机会和没取回的凭据）")
	t.eq(_target(f, second_uid), "lost", "这次的照常损失（不当行囊）")
	t.eq(_row(f.result), UiText.t("ledger.lost_pack_pending"), "账单说明这次没留")
	Support.cleanup(PREFIX)


static func run_save(t: TestCase) -> void:
	t.begin("P06-3 · C10：存读往返不变；旧档没有键 = 没有行囊；读不懂的原样留着并照样挡住下一份")
	var c = NodeScreens._content()
	var gear := _gear(c)
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	Entrust._on_ground(s["run"], gear[0])
	f.lost_pack_rules = {"eligible": [String(gear[0].id)], "chances": 3}
	s["run"].fail(&"p06_test")
	f.resume()
	var text := JSON.stringify(f.meta.to_dict())
	var back := MetaState.from_dict(JSON.parse_string(text), c.items)
	t.eq(JSON.stringify(back.lost_pack), JSON.stringify(f.meta.lost_pack), "存读往返：记录逐字相同")
	t.eq(JSON.stringify(MetaState.from_dict(JSON.parse_string(JSON.stringify(back.to_dict())), c.items).lost_pack), JSON.stringify(back.lost_pack), "再往返一次仍相同")
	var plain := f.meta.to_dict()
	plain.erase("lost_pack")
	var legacy := MetaState.from_dict(JSON.parse_string(JSON.stringify(plain)), c.items)
	t.eq([legacy.lost_pack, legacy.has_lost_pack()], [{}, false], "旧档没有键：没有行囊，不补物")
	var broken := f.meta.to_dict()
	(broken["lost_pack"] as Dictionary)["item"]["def"] = "no_such_item"
	(broken["lost_pack"] as Dictionary)["def"] = "no_such_item"
	var odd := MetaState.from_dict(JSON.parse_string(JSON.stringify(broken)), c.items)
	t.eq(P06LostPack.why_bad(odd.lost_pack, c.items), "unknown_def", "读不懂（定义没了）")
	t.eq(String(odd.lost_pack.get("def", "")), "no_such_item", "原样留着")
	t.check(odd.has_lost_pack(), "照样算已有一份（不会被下一份覆盖）")
	Support.cleanup(PREFIX)


static func run_unique(t: TestCase) -> void:
	t.begin("P06-3 · 独有占用：独一物在行囊里也算有（商店、奖励不再生成第二件）；旧背包在包架上也算有")
	var c = NodeScreens._content()
	var red: ItemDef = null
	for id in c.items.ids(true):
		var d: ItemDef = c.items.get_def(id)
		if d.is_unique() and P06LostPack.is_equipment(d):
			red = d
			break
	if red == null:
		t.check(false, "有独一装备")
		return
	var meta := MetaState.new()
	t.check(UniqueItems.can_give(red, meta, null, c.items), "没有行囊：能给")
	var inst := ItemInstance.create(red)
	var r := RunResult.new()
	r.run_id = "run-x"
	meta.lost_pack = P06LostPack.record_of(r, inst, P06LostPack.key_of("run-x", inst.uid), 3)
	t.check(not UniqueItems.can_give(red, meta, null, c.items), "行囊里有：不再给")
	t.check(UniqueItems.owned(red.id, meta), "只看局外（不给定义库）也算有")
	var old: ItemDef = c.items.get_def(&"travelers_old_pack")
	var m2 := MetaState.new()
	t.check(UniqueItems.can_give(old, m2, null, c.items), "包架空：旧背包能给")
	m2.put_bag(ItemInstance.create(old))
	t.check(not UniqueItems.can_give(old, m2, null, c.items), "包架上有：不再给")
