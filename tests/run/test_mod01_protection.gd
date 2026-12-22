## MOD-01 战败保护分开运行（docs/collaboration/推进/发布/功能开关与背包决策.md#m01）：
## 配置（独立键优先、旧总开关迁移、坏值、缺服务）与出发快照；七项逐项关闭；实际战败同一批物品的去向；
## 遗失包裹关闭期间旧包冻结与重开恢复；免费点 × 远程 × 扩容 × 包裹 16 组穷举。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const Protection := preload("res://tests/run/test_p06_protection.gd")
const Parcels := preload("res://tests/run/test_p06_map_parcels.gd")
const PREFIX := "mod01_protect"
const S := preload("res://core/run/p06/switches.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")


## 一个流程；[param on] 里列的项写成开，其余七项写成关（全部写独立键）
static func _flow(c: TestSupport.Content, on: Array) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.chapters = [c.chapter] as Array[ChapterDef]
	_switch(f, on)
	return f


static func _switch(f: GameFlow, on: Array) -> void:
	for id in S.IDS:
		S.inject(f.settings, id, on.has(id))


static func _go(f: GameFlow, c: TestSupport.Content, seed_: int) -> RunState:
	var run := f.begin(c.chapter, NodeScreens._kit(c), seed_)
	if run != null and run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	return run


## QA-Entrust-Coverage#qa-1799：用例自己开的局（含读回的、流程手上的）用完就放掉 ——
## 局与模块、hook、信号 lambda 成环，引用计数放不掉；正式游戏换局时 [GameFlow] 会放，测试里没人放就每轮漏一整份。同一局只放一次
static func _drop(runs: Array) -> void:
	var seen := {}
	for r in runs:
		if r is GameFlow:
			r = (r as GameFlow).run
		if r is RunState and not seen.has(r):
			seen[r] = true
			(r as RunState).dispose()


## 地上发的试验包（没有为 null）
static func _gift(run: RunState, id: StringName) -> ItemInstance:
	for raw in run.storage.items():
		if (raw as ItemInstance).def.id == id:
			return raw
	return null


static func run_config(t: TestCase) -> void:
	t.begin("MOD-01 · 配置：默认 = 现行行为；独立键优先于旧总开关；旧总开关只管原来三项；坏值不启用候选、正式项取默认；缺服务只停相关项；旧文件迁移一次；未知键保留")
	var st := GameSettings.new()
	var r := S.resolve(st)
	t.eq(S.IDS.map(func(id: String) -> bool: return bool(r[id]["on"])), [true, false, true, true, true, false, false], "默认：免费点、扩容、牺牲匣、归架开；远程、包裹、试发关")
	st.p06_entrust = true
	r = S.resolve(st)
	t.eq([r[S.REMOTE]["on"], r[S.PARCEL]["on"], r[S.TRIAL]["on"], r[S.REMOTE]["why"]], [true, true, true, S.WHY_LEGACY], "只有旧总开关：候选三项按旧含义开")
	S.inject(st, S.PARCEL, false)
	r = S.resolve(st)
	t.eq([r[S.REMOTE]["on"], r[S.PARCEL]["on"], r[S.PARCEL]["why"]], [true, false, S.WHY_SET], "独立键优先：包裹单独关，远程照旧")
	S.inject(st, S.REMOTE, "yes")
	S.inject(st, S.BOX, 3)
	r = S.resolve(st)
	t.eq([r[S.REMOTE]["on"], r[S.REMOTE]["why"], r[S.BOX]["on"], r[S.BOX]["why"]], [false, S.WHY_BAD, true, S.WHY_BAD], "坏值：候选不启用；正式项取默认")
	st = GameSettings.new()
	S.inject(st, S.REMOTE, true)
	r = S.resolve(st, {S.SAFE: false})
	t.eq([r[S.REMOTE]["on"], r[S.REMOTE]["why"], r[S.FREE]["on"], r[S.BOX]["on"], r[S.CAPACITY]["on"]], [false, S.WHY_MISSING + S.SAFE, false, true, true], "缺保管服务：只停两个托付入口，匣、扩容照旧，不暗开别的")
	var old := GameSettings.from_dict({"version": GameSettings.SAVE_VERSION, "p06_entrust": true})
	t.eq(old.p06_switches, {S.REMOTE: true, S.PARCEL: true, S.TRIAL: true}, "旧文件只有总开关：迁移成三个独立键")
	var mixed := GameSettings.from_dict({"version": GameSettings.SAVE_VERSION, "p06_entrust": true, "p06_switches": {S.PARCEL: false, "p06.future": 7}})
	t.eq(mixed.p06_switches, {S.PARCEL: false, "p06.future": 7}, "有独立键：不再迁移，未知键原样留着")
	t.eq(GameSettings.from_dict(mixed.to_dict()).p06_switches, mixed.p06_switches, "存读往返：独立键与未知键都在")
	t.eq(S.read_snapshot({}, true), {S.FREE: true, S.REMOTE: true, S.CAPACITY: true, S.BOX: true, S.HOMING: true, S.PARCEL: true, S.TRIAL: true}, "旧远征存档没有快照：候选三项按出发时的总开关补")
	t.eq(S.read_snapshot({S.PARCEL: true}, false)[S.REMOTE], false, "快照缺项（候选）不启用")
	t.eq(S.report(GameSettings.new()).size(), 7, "开发设置表七行：配的、实际、原因")


static func run_snapshot(t: TestCase) -> void:
	t.begin("MOD-01 · 出发快照：中途改设置这一局不变、下趟生效；存读往返；默认配置不写新键（旧档逐字节）")
	var c = NodeScreens._content()
	var f := _flow(c, [S.FREE, S.REMOTE, S.CAPACITY, S.BOX, S.HOMING, S.TRIAL])
	var run := _go(f, c, 1)
	if run == null:
		t.check(false, "开局")
		_drop([f])
		Support.cleanup(PREFIX)
		return
	t.check(run.p06_on(S.REMOTE) and not run.p06_on(S.PARCEL) and f.remote_on(), "出发时远程开、包裹关")
	S.inject(f.settings, S.REMOTE, false)
	S.inject(f.settings, S.PARCEL, true)
	t.check(f.remote_on() and run.p06_on(S.REMOTE) and not run.p06_on(S.PARCEL), "中途改设置：这一局照快照")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.eq(back.p06_switches if back != null else {}, run.p06_switches, "存读：快照原样")
	t.check(run.to_dict().has("p06_switches"), "和旧总开关推不出的快照：写键")
	run.fail(&"mod01")
	var f2 := _flow(c, [S.FREE, S.CAPACITY, S.BOX, S.HOMING])
	var run2 := _go(f2, c, 2)
	t.check(run2 != null and not run2.to_dict().has("p06_switches") and not run2.to_dict().has("p06_parcel"), "默认配置：不写新键，旧档格式不变")
	_drop([run, back, run2, f, f2])
	Support.cleanup(PREFIX)


static func run_singles(t: TestCase) -> void:
	t.begin("MOD-01 A1 · 逐项关闭：关免费点不关信使；关信使不关免费点；扩容关用基础容量、科技等级不动；试发关不发包")
	var c = NodeScreens._content()
	var all := S.IDS.duplicate()
	for off in [S.FREE, S.REMOTE, S.CAPACITY, S.TRIAL]:
		var on := all.filter(func(id: String) -> bool: return id != off)
		var f := _flow(c, on)
		f.meta.safe_bonus = Vector2i(1, 1)
		var run := _go(f, c, 3)
		if run == null:
			t.check(false, "%s 关：开局" % off)
			_drop([f])
			continue
		var sm := SafeModule.of(run)
		var free := SafeTests.extract_node(run, true)
		var free_ok := sm != null and free != null and sm.entrust_at(free)
		var msg := _gift(run, GameFlow.MESSENGER_ID)
		if msg != null:
			run.equip(msg.uid)
		var remote := f.remote_entrust_why()
		var base: Vector2i = f.meta.rules.safe_size if f.meta.rules != null else Vector2i(3, 3)
		match off:
			S.FREE:
				t.check(not free_ok and remote == "", "免费点关：撤离点不开托付，信使远程照常")
			S.REMOTE:
				t.check(free_ok and remote == GameFlow.WHY_OFF, "远程关：信使不给远程，免费点照常")
			S.CAPACITY:
				t.eq([sm.inventory.size if sm != null else Vector2i.ZERO, f.meta.safe_bonus], [base, Vector2i(1, 1)], "扩容关：保管用基础容量，科技加的格子还记着")
			S.TRIAL:
				t.check(msg == null and _gift(run, Protection.BOX) == null and _gift(run, Protection.OLD) == null, "试发关：地上没有试验包")
		_drop([run, f])
		Support.cleanup(PREFIX)
	var f2 := _flow(c, all)
	f2.meta.safe_bonus = Vector2i(1, 1)
	var run2 := _go(f2, c, 3)
	var base2: Vector2i = f2.meta.rules.safe_size if f2.meta.rules != null else Vector2i(3, 3)
	t.eq(SafeModule.of(run2).inventory.size if run2 != null else Vector2i.ZERO, base2 + Vector2i(1, 1), "扩容开：基础加科技")
	_drop([run2, f2])
	Support.cleanup(PREFIX)


## 同一批：甲远程托付、乙在生效匣里、丙在棋盘上、旧背包背着 → 战败。返回 {r, uids: [甲, 乙, 丙, 匣, 旧包], f}
static func _batch(t: TestCase, c: TestSupport.Content, on: Array, tag: String) -> Dictionary:
	var f := _flow(c, on)
	var run := _go(f, c, 1)
	var d1 := Protection._small(c)
	var d2 := Protection._small(c, [d1.id] if d1 != null else [])
	var box := _gift(run, Protection.BOX) if run != null else null
	var old := _gift(run, Protection.OLD) if run != null else null
	var msg := _gift(run, GameFlow.MESSENGER_ID) if run != null else null
	if run == null or box == null or old == null or msg == null or d1 == null:
		t.check(false, "%s：开局、地上有试验包" % tag)
		_drop([run, f])
		return {}
	Protection._wear(run, msg)
	Protection._wear(run, box)
	Protection._wear(run, old)
	var a := Entrust._on_ground(run, d1)
	var b := Entrust._on_ground(run, d2)
	Protection._into(run, a, box)
	Protection._into(run, b, box)
	var cc := Entrust._board_item(run, [a.uid, b.uid])
	if on.has(S.REMOTE):
		var plan := f.remote_entrust_plan(a.uid)
		t.eq(f.remote_entrust(a.uid, String(plan["key"])), "", "%s：甲远程托付" % tag)
	var uids := [a.uid, b.uid, cc.uid if cc != null else -1, box.uid, old.uid]     # 结算会把实物换成仓库编号：先记下
	var rid := run.run_id
	var r := Parcels._fail(f, run)
	return {"r": r, "f": f, "uids": uids, "run_id": rid, "run": run}


static func _targets(d: Dictionary) -> Array:
	var r: RunResult = d["r"]
	return (d["uids"] as Array).map(func(u: int) -> String: return String(r.destinations.get(u, {}).get("target", "")))


static func run_defeat(t: TestCase) -> void:
	t.begin("MOD-01 A2 · 实际战败同一批：先锁托付、再匣与归架、最后真实未保护的损失交包裹；关包裹不生成包；只开包裹也独立运行；同一件只一个去向")
	var c = NodeScreens._content()
	var everything := S.IDS.duplicate()
	var d := _batch(t, c, everything, "全开")
	if not d.is_empty() and d["r"] != null:
		t.eq(_targets(d), ["entrusted", "sacrificed", "lost", "box_used", "homed"], "全开：甲托付、乙牺牲、丙损失、匣消耗、旧包归架")
		var f: GameFlow = d["f"]
		var keys := Parcels._keys(P06MapParcels.of(f.meta, c.chapter.id))
		var uids: Array = d["uids"]
		t.check(keys.has(P06MapParcels.key_of(d["run_id"], uids[2])) and not keys.has(P06MapParcels.key_of(d["run_id"], uids[0])) and not keys.has(P06MapParcels.key_of(d["run_id"], uids[1])), "包里有丙，没有已托付的甲和已牺牲的乙")
	_drop([d.get("run"), d.get("f")])
	Support.cleanup(PREFIX)
	d = _batch(t, c, everything.filter(func(id: String) -> bool: return id != S.PARCEL), "关包裹")
	if not d.is_empty() and d["r"] != null:
		var f: GameFlow = d["f"]
		t.eq(_targets(d), ["entrusted", "sacrificed", "lost", "box_used", "homed"], "关包裹：甲仍托付、乙仍受保护、丙按普通损失")
		t.check((d["r"] as RunResult).parcel_plan.is_empty() and f.meta.map_parcels.is_empty() and f.parcel_clue().is_empty(), "关包裹：不生成包、没有线索")
	_drop([d.get("run"), d.get("f")])
	Support.cleanup(PREFIX)
	d = _batch(t, c, [S.PARCEL, S.TRIAL], "只开包裹")
	if not d.is_empty() and d["r"] != null:
		var f: GameFlow = d["f"]
		t.eq(_targets(d), ["lost", "lost", "lost", "lost", "lost"], "只开包裹（托付、匣、归架都关）：五件都是普通损失")
		t.eq((d["r"] as RunResult).parcel_done, P06MapParcels.DONE_CREATED, "包裹模块自己照常入包")
		t.check(not P06MapParcels.of(f.meta, c.chapter.id).is_empty(), "这张图有一个包")
	_drop([d.get("run"), d.get("f")])
	Support.cleanup(PREFIX)


static func run_freeze(t: TestCase) -> void:
	t.begin("MOD-01 A3 · 包裹关着：旧未开包冻结（不放、不显示、不取、不被新败覆盖、仍占独有）；重开恢复，照旧能开")
	var c = NodeScreens._content()
	var f := _flow(c, [S.FREE, S.CAPACITY, S.BOX, S.HOMING, S.PARCEL])
	var run := _go(f, c, 1)
	if run != null:
		Entrust._on_ground(run, Protection._small(c))
	var r := Parcels._fail(f, run) if run != null else null
	var snap := P06MapParcels.of(f.meta, c.chapter.id).duplicate(true)
	t.check(r != null and not snap.is_empty(), "先败一次：这张图有包")
	var uniq_before := P06MapParcels.unique_ids(f.meta, c.items)
	_switch(f, [S.FREE, S.CAPACITY, S.BOX, S.HOMING])
	var run2 := _go(f, c, 2)
	t.check(run2 != null and run2.parcel_trip.is_empty(), "关着出发：不放包")
	t.eq([f.parcel_open_why(), f.parcel_visible(), f.parcel_clue()], [P06ParcelTrip.WHY_NONE, false, {}], "不显示、不能开、没有线索")
	Entrust._on_ground(run2, Protection._small(c))
	var r2 := Parcels._fail(f, run2)
	t.check(r2 != null and r2.parcel_plan.is_empty() and P06MapParcels.of(f.meta, c.chapter.id) == snap, "关着时又败：旧包原样，不被覆盖")
	t.eq(P06MapParcels.unique_ids(f.meta, c.items), uniq_before, "旧包照样参与独有占用")
	_switch(f, [S.FREE, S.CAPACITY, S.BOX, S.HOMING, S.PARCEL])
	var run3 := _go(f, c, 3)
	t.check(run3 != null and not run3.parcel_trip.is_empty() and P06ParcelTrip.node_of(run3) >= 0, "重开：旧包回到地图上")
	t.eq(String(run3.parcel_trip.get(P06ParcelTrip.EVENT, "")) if run3 != null else "", String(snap.get("event", "")), "是同一个包（同一次失败）")
	_drop([run, run2, run3, f])
	Support.cleanup(PREFIX)


static func run_matrix(t: TestCase) -> void:
	t.begin("MOD-01 A3 · 免费点 × 远程 × 扩容 × 包裹 16 组：撤离点托付、信使远程、保管容量、战败入包各自只看自己那一项；存读快照不变")
	var c = NodeScreens._content()
	var four := [S.FREE, S.REMOTE, S.CAPACITY, S.PARCEL]
	var bad := []
	for mask in 16:
		var on: Array = [S.BOX, S.HOMING, S.TRIAL]
		for i in 4:
			if mask & (1 << i):
				on.append(four[i])
		var f := _flow(c, on)
		f.meta.safe_bonus = Vector2i(1, 0)
		var run := _go(f, c, 10 + mask)
		if run == null:
			bad.append([mask, "start"])
			_drop([f])
			continue
		var base: Vector2i = f.meta.rules.safe_size if f.meta.rules != null else Vector2i(3, 3)
		var sm := SafeModule.of(run)
		var free := SafeTests.extract_node(run, true)
		var msg := _gift(run, GameFlow.MESSENGER_ID)
		if msg != null:
			run.equip(msg.uid)
		var got := [sm != null and free != null and sm.entrust_at(free), f.remote_entrust_why() == "", sm.inventory.size == base + Vector2i(1, 0)]
		var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
		Entrust._on_ground(run, Protection._small(c))
		var r := Parcels._fail(f, run)
		got.append(r != null and r.parcel_done == P06MapParcels.DONE_CREATED)
		var want := four.map(func(id: String) -> bool: return on.has(id))
		if got != want or back == null or back.p06_switches != run.p06_switches:
			bad.append([mask, got, want])
		_drop([run, back, f])
		Support.cleanup(PREFIX)
	t.eq(bad, [], "16 组都只看自己那一项")
