## QA-Entrust-Session：远程托付的确认钥匙带上「这一局本次载入」的内存标识（[member RunState.session_tag]）和实物完整状态摘要。
## 换档、切回、重读之后旧确认一律不认，零变化；同一局新预览只送一次，重复提交不再扣次数。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "qa_entrust_session"


## 一件在地上、能远程托付的东西的当前样子（判零变化用）
static func _snap(run: RunState, uid: int) -> Array:
	var sm := SafeModule.of(run)
	var inst := run.storage.get_item(uid)
	return [inst != null, str(run.storage.spot_of(uid)) if inst != null else "",
		JSON.stringify(inst.state, "", true) if inst != null else "", sm.remote_used, sm.is_sealed(uid), sm.inventory.has_item(uid)]


static func run_reload(t: TestCase) -> void:
	t.begin("QA-Entrust-Session · 重读后旧确认不认、零变化；新预览送一次；重复提交不扣次数")
	var c = NodeScreens._content()
	var one := Entrust._def_sized(c, Vector2i(1, 1), 1)
	var s := Entrust._start(c)
	if s["f"] == null or one == null:
		t.check(false, "开不了局或没有 1×1 的东西")
		Support.cleanup(Entrust.PREFIX)
		return
	var f: GameFlow = s["f"]
	var item := Entrust._on_ground(f.run, one)
	var uid := item.uid
	var old_tag := f.run.session_tag
	var old_plan := f.remote_entrust_plan(uid)
	t.eq(String(old_plan["why"]), "", "第一次载入：能预览")
	t.check(f.save(), "存档")
	# 重读：新的 RunState，新的标识
	t.check(f.continue_run() and f.run != null, "重读这一局")
	t.check(f.run.session_tag != "" and f.run.session_tag != old_tag, "重读后标识换了")
	var before := _snap(f.run, uid)
	t.check(bool(before[0]), "那件东西还在地上")
	t.eq(f.remote_entrust(uid, String(old_plan["key"])), SafeModule.WHY_STALE, "重读前的确认：不认")
	t.eq(_snap(f.run, uid), before, "零变化（位置、状态、次数、封存、格子）")
	# 切回：再读一次，上一次载入拿到的钥匙也不认
	var mid_plan := f.remote_entrust_plan(uid)
	t.check(f.continue_run(), "再读一次（切回）")
	before = _snap(f.run, uid)
	t.eq(f.remote_entrust(uid, String(mid_plan["key"])), SafeModule.WHY_STALE, "上一次载入的确认：不认")
	t.eq(_snap(f.run, uid), before, "零变化")
	# 实物状态变了：不认
	var fresh := f.remote_entrust_plan(uid)
	f.run.storage.get_item(uid).state["qa_probe"] = 1
	before = _snap(f.run, uid)
	t.eq(f.remote_entrust(uid, String(fresh["key"])), SafeModule.WHY_STALE, "预览后实物状态变了：不认")
	t.eq(_snap(f.run, uid), before, "零变化")
	f.run.storage.get_item(uid).state.erase("qa_probe")
	# 同一局新预览：送一次
	fresh = f.remote_entrust_plan(uid)
	t.eq(f.remote_entrust(uid, String(fresh["key"])), "", "这一次载入的新预览：送出")
	var sm := SafeModule.of(f.run)
	t.check(sm.is_sealed(uid) and sm.remote_used == 1, "封存、记一次")
	t.check(f.remote_entrust(uid, String(fresh["key"])) != "", "同一张确认再交：不认")
	t.eq(sm.remote_used, 1, "不再扣次数")
	Support.cleanup(Entrust.PREFIX)


static func run_cross_save(t: TestCase) -> void:
	t.begin("QA-Entrust-Session · 别的存档（另一局）里拿到的确认：编号、位置、次数都一样也不认")
	var c = NodeScreens._content()
	var one := Entrust._def_sized(c, Vector2i(1, 1), 1)
	var a := Entrust._start(c)
	if a["f"] == null or one == null:
		t.check(false, "开不了局 A")
		Support.cleanup(Entrust.PREFIX)
		return
	var fa: GameFlow = a["f"]
	var ia := Entrust._on_ground(fa.run, one)
	var key_a := String(fa.remote_entrust_plan(ia.uid)["key"])
	# 另一局 B：同一份内容同一个种子，把同号同样的东西放在同样的位置
	var fb := Support.flow(c, PREFIX)
	fb.settings.p06_entrust = true
	var run_b := fb.begin(c.chapter, NodeScreens._kit(c), 1)
	if run_b == null:
		t.check(false, "开不了局 B")
		Support.cleanup(PREFIX)
		Support.cleanup(Entrust.PREFIX)
		return
	fb.pick_spawn(run_b.map.entry_ids[0])
	for raw in run_b.storage.items():
		if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
			run_b.equip((raw as ItemInstance).uid)
	var ib := ItemInstance.create(one, 0)
	ib.uid = ia.uid
	ib.state = ia.state.duplicate(true)
	run_b.storage.insert(ib, -1, fa.run.storage.spot_of(ia.uid))
	var plan_b := fb.remote_entrust_plan(ib.uid)
	t.eq(String(plan_b["why"]), "", "B 里能预览")
	t.check(run_b.session_tag != fa.run.session_tag, "两局的标识不同")
	var before := _snap(run_b, ib.uid)
	t.eq(fb.remote_entrust(ib.uid, key_a), SafeModule.WHY_STALE, "A 的确认拿到 B 交：不认")
	t.eq(_snap(run_b, ib.uid), before, "B 零变化")
	t.eq(fb.remote_entrust(ib.uid, String(plan_b["key"])), "", "B 自己的预览：送出")
	Support.cleanup(PREFIX)
	Support.cleanup(Entrust.PREFIX)
