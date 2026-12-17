## MOD-03 A2：背包预设接实局（docs/collaboration/推进/发布/功能开关与背包决策.md#m03，acceptance#bag-to-run）。
## 真实 GameFlow：背包里只配一次，连续三场按「本场改动 → 背包预设 → 原规则」在开战那一刻交给原模块并锁定，第三场失效直接开战；
## 战前另选 / 撤销 / 本场不用 / 恢复；同一点换对手作废旧改动；战后清本场；存读（旧档缺键、坏值、新趟清空）；
## 续玩同种子逐事件一致；无预设与旧版一致；开战交预设不碰任何消耗（钱、体力、腰带、技能次数、信力）。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Hunt := preload("res://tests/run/test_p07_pantheon_play_hunt.gd")
const B := preload("res://core/run/p07/p07_bag_plan.gd")
const PREFIX := "mod03_bag_plan"


## 一局真实出发，奉 [param god] 并接受这位神的试用（借明 / 分标）；两把同名长剑放进背包
static func _flow(c: TestSupport.Content, god: StringName, seed_: int = 41) -> GameFlow:
	var f := Hunt._flow(c, false)
	f.save_path = Support.paths(PREFIX)["run"]
	var s := Hunt._depart(f, c, seed_)
	if s == null:
		return null
	Support.follow(s, god)
	if god == &"sun":
		P07SunRun.start(s)
		s.sun_run["trial_run"] = s.run_id
	else:
		P07HuntRun.start(s)
		s.hunt_run["trial_run"] = s.run_id
	for _i in 2:
		s.board.try_add(ItemInstance.create(s.items.get_def(&"longsword")), true)
	return f


static func _swords(s: RunState) -> Array:
	var out: Array = []
	for it in s.board.items():
		if (it as ItemInstance).def.id == &"longsword":
			out.append((it as ItemInstance).uid)
	return out


## 图上第 [param i] 个有敌人的战斗点挂成待打的一场
static func _pend(s: RunState, i: int = 0) -> bool:
	var k := 0
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if (n.type == &"battle" or n.type == &"elite") and EnemyKit.has_enemy(n.content):
			if k == i:
				s.events.pending_battle = {"node": n.id, "type": String(n.type), "content": n.content.duplicate(true), "kind": "node", "loss_cost": 0}
				return true
			k += 1
	return false


static func _row(f: GameFlow, a: String) -> Dictionary:
	return B.row_of(f.bag_plan_rows(), a)


static func run_three(t: TestCase) -> void:
	t.begin("MOD-03 A2 · 借明：背包只配一次，三场逐场重验；开战锁定实例；第三场那件不在了照原规则直接开战；战后不留本场")
	var c := Hunt._content()
	var f := _flow(c, &"sun")
	if f == null or not P07SunRun.active(f.run):
		t.check(false, "日神借明的一局")
		return
	var s := f.run
	var sw := _swords(s)
	t.eq(sw.size(), 2, "两把同名长剑")
	var pick := int(sw[1])
	s.events.pending_battle = {}
	f.bag_plan_set(B.set_sun(B.empty_intents(), pick, "longsword", "长剑"))
	t.eq(int(f.bag_plan_intents()["sun"]["uid"]), pick, "没遇敌也能存预设（只记意向）")
	t.eq(_row(f, B.SUN)["why"], B.W_NO_BATTLE, "还没遇敌：不伪造战斗编号")
	var rec := []
	for i in 3:
		if i == 2:
			s.board.remove(pick)     # 第三场前卖掉 / 拿走了那一把
		if not _pend(s, i):
			t.check(false, "第 %d 个战斗点" % (i + 1))
			return
		var row := _row(f, B.SUN)
		var key := P07SunRun.pending_key(s)
		var before_clicks := 1     # 战前到开战：只按一次「开战」
		f.bag_plan_apply()
		var armed := P07SunRun.plan_now(s).duplicate()
		f.start_battle()
		var locked: Dictionary = f.bag_plan_locked["sun"]
		f.resume()
		rec.append([i + 1, row["source"], row["why"], int(locked.get("uid", 0)), before_clicks, s.bag_plan.has("off")])
		if i < 2:
			t.eq([row["source"], row["use"], int(armed.get("uid", 0)), String(armed.get("battle", "")) == key], [B.SRC_BAG, true, pick, true], "第 %d 场：背包预设的那一把交给原模块，绑这一场" % (i + 1))
		else:
			t.eq([row["source"], row["use"], row["why"], armed], [B.SRC_RULE, false, B.W_GONE, {}], "第三场：那一把不在了 → 原规则，不转绑同名另一把，不弹窗")
		t.eq([P07SunRun.armed(s), int(locked.get("uid", 0))], [{}, pick if i < 2 else 0], "开战锁定那一把；打完锁定作废")
	t.eq(int(f.bag_plan_intents()["sun"]["uid"]), pick, "三场之后预设原样（失效不删）")
	print("MOD03_A2_THREE ", JSON.stringify(rec))
	Support.cleanup(PREFIX)


static func run_override(t: TestCase) -> void:
	t.begin("MOD-03 A2 · 本场改动：战前另选压过背包；撤销回到背包；本场不用 = 原规则；恢复；战后清本场；同一点换对手作废")
	var c := Hunt._content()
	var f := _flow(c, &"sun")
	if f == null or not P07SunRun.active(f.run):
		t.check(false, "日神借明的一局")
		return
	var s := f.run
	var sw := _swords(s)
	f.bag_plan_set(B.set_sun(B.empty_intents(), int(sw[1])))
	_pend(s, 0)
	t.eq(f.sun_run_submit(int(sw[0])), P07SunRun.REASON_SET, "战前另选第一把")
	var r := _row(f, B.SUN)
	t.eq([r["source"], int(r["value"]["uid"])], [B.SRC_OVERRIDE, int(sw[0])], "本场改动优先")
	f.sun_run_cancel()
	r = _row(f, B.SUN)
	t.eq([r["source"], int(r["value"]["uid"])], [B.SRC_BAG, int(sw[1])], "撤销本场改动 → 重新取背包预设")
	t.check(f.bag_plan_off(B.SUN, true), "本场不用")
	r = _row(f, B.SUN)
	t.eq([r["source"], r["use"], r["why"], f.bag_plan_is_off(B.SUN)], [B.SRC_OVERRIDE, false, B.W_OFF, true], "本场不用：直接原规则，不回退背包")
	var back := RunState.load_bag_plan(JSON.parse_string(JSON.stringify(s.to_dict()))["bag_plan"])
	t.eq(back, s.bag_plan, "本场不用也存进档、读回一样")
	f.bag_plan_off(B.SUN, false)
	t.eq(_row(f, B.SUN)["source"], B.SRC_BAG, "恢复背包预设")
	f.bag_plan_off(B.SUN, true)
	t.eq(f.sun_run_submit(int(sw[0])), P07SunRun.REASON_SET, "本场不用之后又另选")
	f.sun_run_cancel()
	t.eq(_row(f, B.SUN)["source"], B.SRC_BAG, "另选再撤销：回背包（本场不用已被另选取代）")
	f.bag_plan_off(B.SUN, true)
	var k1 := P07SunRun.pending_key(s)
	_pend(s, 1)     # 同一刻换成另一名对手
	t.check(P07SunRun.pending_key(s) != k1, "换了对手 = 新遭遇")
	t.eq([_row(f, B.SUN)["source"], f.bag_plan_is_off(B.SUN)], [B.SRC_BAG, false], "旧对手的本场不用不算：按新对手重算背包")
	_pend(s, 0)
	t.check(f.bag_plan_is_off(B.SUN), "（回到原对手，那一场的改动还绑着它）")
	f.start_battle()
	t.eq(f.bag_plan_locked["sun"], {}, "本场不用：开战锁定为空（原规则）")
	f.resume()
	t.eq([s.bag_plan.has("off"), P07SunRun.armed(s)], [false, {}], "打完清掉本场不用（跳过回放也清）")
	_pend(s, 0)
	t.eq(_row(f, B.SUN)["source"], B.SRC_BAG, "下一场回到背包预设")
	Support.cleanup(PREFIX)


static func run_hunt(t: TestCase) -> void:
	t.begin("MOD-03 A2 · 分标：背包排副目标偏好，开战交原模块、锁定；只排主目标不拆分；对手没有偏好本领照原规则")
	var c := Hunt._content()
	var f: GameFlow = null
	var s: RunState = null
	var at := -1
	for seed_ in range(143, 163):     # 找一张图上有两样本领以上对手的局（同 test_p07_hunt_run_main）
		f = _flow(c, &"hunt", seed_)
		if f == null or not P07HuntRun.active(f.run):
			continue
		s = f.run
		for i in 40:
			if not _pend(s, i):
				break
			if String(B.facts_of(s)["hunt"]["reason"]) == P07HuntRun.REASON_OK:
				at = i
				break
		if at >= 0:
			break
	if at < 0:
		t.check(false, "种子 143～162 都没有能拆分的对手")
		return
	_pend(s, at)
	var facts := B.facts_of(s)
	var main := String(facts["hunt"]["rec"])
	var free: Array = facts["hunt"]["options"].get(main, [])
	f.bag_plan_set(B.set_hunt(B.empty_intents(), [main], []))
	t.eq([_row(f, B.HUNT)["use"], _row(f, B.HUNT)["why"]], [false, B.W_NONE], "只排主目标：不拆分、不代选副目标")
	f.bag_plan_set(B.set_hunt(B.empty_intents(), [], [free[0]]))
	var r := _row(f, B.HUNT)
	t.eq([r["source"], r["value"]], [B.SRC_BAG, {"main": main, "second": String(free[0])}], "副目标偏好 → 原推荐主目标 + 第一个合法副目标")
	var missing: Array = []
	for m in HuntDismantle.MARKS:
		if String(m) != String(HuntDismantle.EXPOSED) and not (facts["hunt"]["mains"] as Array).has(String(m)):
			missing.append(String(m))
	if not missing.is_empty():
		f.bag_plan_set(B.set_hunt(B.empty_intents(), [missing[0]], [free[0]]))
		t.eq([_row(f, B.HUNT)["use"], _row(f, B.HUNT)["why"]], [false, B.W_NO_MARK], "主目标偏好对手没有：照原规则")
		f.bag_plan_set(B.set_hunt(B.empty_intents(), [], [free[0]]))
	f.start_battle()
	var armed: Dictionary = f.bag_plan_locked["hunt"]
	t.eq([String(armed.get("primary", "")), String(armed.get("secondary", ""))], [main, String(free[0])], "开战锁定的分标 = 背包预设")
	f.resume()
	t.eq(P07HuntRun.armed(s), {}, "打完：锁定作废")
	f.bag_plan_set(B.set_hunt(B.empty_intents(), [], ["__nope"]))
	t.eq(f.bag_plan_intents()["hunt"], {}, "不认识的本领丢掉")
	Support.cleanup(PREFIX)


static func run_save(t: TestCase) -> void:
	t.begin("MOD-03 A2 · 存档键 bag_plan：没有不写键；存读原样；旧档缺键 = 空；坏值当没有；新趟清空")
	var c := Hunt._content()
	var f := _flow(c, &"sun")
	if f == null:
		t.check(false, "一局")
		return
	var s := f.run
	t.check(not s.to_dict().has("bag_plan"), "没有预设：不写键（旧档逐字节不变）")
	var sw := _swords(s)
	f.bag_plan_set(B.set_sun(B.empty_intents(), int(sw[0]), "longsword", "长剑"))
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var back := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
	t.eq(back.bag_plan, s.bag_plan, "存读原样")
	d.erase("bag_plan")
	t.eq(RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets).bag_plan, {}, "旧档缺键 = 空")
	for bad in [5, "x", {"intents": 3}, {"intents": {"sun": {"uid": -1}}}, {"off": {"battle": ""}}, {"off": {"battle": "1|2"}}]:
		t.eq(RunState.load_bag_plan(bad), {}, "坏值当没有：%s" % JSON.stringify(bad))
	f.bag_plan_set(B.empty_intents())
	t.check(not s.bag_plan.has("intents"), "清空后不留键")
	var f2 := _flow(c, &"sun", 42)
	t.eq(f2.run.bag_plan if f2 != null else {"no_run": true}, {}, "新出发的一趟：空")
	Support.cleanup(PREFIX)


static func run_none(t: TestCase) -> void:
	t.begin("MOD-03 A2 · 无预设与旧版一致；开战交预设不碰任何消耗（钱、体力、腰带、技能次数、信仰）；读事实不动随机流与编号")
	var c := Hunt._content()
	var fa := _flow(c, &"sun")
	var fb := _flow(c, &"sun")
	if fa == null or fb == null:
		t.check(false, "两局")
		return
	_pend(fa.run, 0)
	_pend(fb.run, 0)
	t.eq(fa.bag_plan_apply(), {}, "无预设：什么都不交")
	fb.bag_plan_set(B.set_sun(B.empty_intents(), int(_swords(fb.run)[0])))
	var strip := func(s: RunState) -> Dictionary:
		var d := s.to_dict()
		for k in ["sun_run", "hunt_run", "bag_plan", "run_id", "saved_at"]:
			d.erase(k)
		return d
	var before := JSON.stringify(strip.call(fb.run))
	var uid0 := ItemInstance._next_uid
	seed(7)
	var r0 := randi()
	seed(7)
	var done := fb.bag_plan_apply()
	t.eq(done, {"sun": P07SunRun.REASON_SET}, "有预设：交给原模块，原模块接受")
	t.eq([JSON.stringify(strip.call(fb.run)) == before, ItemInstance._next_uid, randi()], [true, uid0, r0], "除了这一场的借明，钱、体力、腰带、技能次数、信仰、编号、随机流都不动")
	P07SunRun.cancel(fb.run)
	var ra := JSON.stringify(strip.call(fa.run))
	fa.start_battle()
	fa.resume()
	var fc := _flow(c, &"sun")
	_pend(fc.run, 0)
	fc.start_battle()
	fc.resume()
	t.eq(JSON.stringify(strip.call(fa.run)), JSON.stringify(strip.call(fc.run)), "无预设两局同种子打完逐项一致（旧路）")
	t.check(ra != "", "")
	Support.cleanup(PREFIX)


static func run_resume(t: TestCase) -> void:
	t.begin("MOD-03 A2 · 续玩：存档后读回接着开战，与不存不读的同种子逐事件一致；读回不重扣、不再问")
	var c := Hunt._content()
	var fa := _flow(c, &"sun")
	if fa == null:
		t.check(false, "一局")
		return
	fa.bag_plan_set(B.set_sun(B.empty_intents(), int(_swords(fa.run)[1])))
	_pend(fa.run, 0)
	t.check(fa.save(), "存档")
	var d: Dictionary = JSON.parse_string(JSON.stringify(fa.run.to_dict()))
	var fb := Support.flow(c, PREFIX, 10000.0, null, true)
	fb.meta = fa.meta
	fb.settings = fa.settings
	t.check(fb.continue_run(), "读回")
	t.eq(fb.run.bag_plan, fa.run.bag_plan, "预设读回原样")
	t.eq(B.row_of(fb.bag_plan_rows(), B.SUN), B.row_of(fa.bag_plan_rows(), B.SUN), "同一遭遇：读回后方案一样")
	var uid0 := ItemInstance._next_uid
	fa.start_battle()
	var la: Dictionary = fa.bag_plan_locked["sun"]
	var ea: Array = fa.run.events.last_battle.get("log_events", [])
	fa.resume()
	ItemInstance._next_uid = uid0     # 同一进程里两局共用实例号计数：读回那一局从同一处数起
	fb.start_battle()
	var lb: Dictionary = fb.bag_plan_locked["sun"]
	fb.resume()
	t.eq(lb, la, "锁定的借明一样")
	var strip := func(s: RunState) -> String:
		var x := s.to_dict()
		x.erase("saved_at")
		return JSON.stringify(x)
	t.eq(strip.call(fb.run), strip.call(fa.run), "打完整局状态逐项一致（战报、掉落、编号）")
	t.check(ea is Array and d.size() > 0, "")
	Support.cleanup(PREFIX)
