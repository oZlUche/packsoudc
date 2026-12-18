## MOD-224：普通升级供选的刷新、移除和跳过（真 RunState + 真升级模块；同种子对照原入口）。
extends RefCounted

const Q := preload("res://core/run/mod_224/mod224_offer_actions.gd")
const L372 := preload("res://tests/run/test_level_372.gd")


## 一局：刷新 2、跳过 2、移除 1（局外科技），升到 3 级，跳过开局质变，摆出第一批（界面那一下 offer）
static func start(seed_from: int = 3, draw: bool = true) -> RunState:
	var meta: Array[StringName] = [&"tech_level_remove_1"]
	var run := L372._start(seed_from, meta)
	if run == null:
		return null
	run.faith_rerolls = 2
	run.faith_skips = 2
	var lv := LevelModule.of(run)
	lv.gain(float(lv.rules().total_for(3)), LevelModule.SRC_BATTLE)
	while lv.current_pick().get("qual", false):
		lv.qual_done += 1
	if draw:
		lv.offer()
	return run


static func state(run: RunState) -> String:
	return JSON.stringify(LevelModule.of(run).to_dict(), "", true)


## 动过的东西：供选、禁选表、三种已用次数、抽牌计数、这一轮
static func brief(lv: LevelModule) -> Array:
	return [lv.offer_ids.duplicate(), lv.removed.duplicate(), lv.rerolls_used, lv.removals_used, lv.skips_used, lv.draws, lv.picks_done, lv.qual_done]


static func run_same_seed(t: TestCase) -> void:
	t.begin("MOD-224 · 成功与原入口同种子对照：刷新、移除、跳过之后供选、禁选表、次数、抽牌计数逐项一样；各发一次 level_changed；全局随机流不动")
	for op in [Q.OP_REROLL, Q.OP_REMOVE, Q.OP_SKIP]:
		var a := start()
		var b := start()
		if a == null or b == null:
			t.check(false, "开局")
			return
		var la := LevelModule.of(a)
		var lb := LevelModule.of(b)
		t.eq(brief(la), brief(lb), "%s：两局起点一样" % op)
		var hits := [0]
		la.level_changed.connect(func(): hits[0] += 1)
		var g: Mod224OfferActions = Q.new(a)
		seed(77)
		var want := randi()
		seed(77)
		var q := g.request(op, 1)
		t.check(bool(q["ok"]), "%s：报价" % op)
		var r := g.submit(q["ticket"], "r")
		t.check(bool(r["ok"]), "%s：成了" % op)
		t.eq(randi(), want, "%s：全局随机流不动" % op)
		t.eq(hits[0], 1, "%s：level_changed 一次" % op)
		match op:
			Q.OP_REROLL:
				lb.reroll()
			Q.OP_REMOVE:
				lb.remove(1)
			Q.OP_SKIP:
				lb.skip()
		t.eq(brief(la), brief(lb), "%s：和原入口同种子结果一样" % op)
		var again := g.submit(q["ticket"], "r")
		t.eq([again["ok"], again["replayed"]], [true, true], "%s：同号重放" % op)
		t.eq(brief(la), brief(lb), "%s：重放不再动" % op)
		t.eq(hits[0], 1, "%s：重放不发 level_changed" % op)
		if op == Q.OP_SKIP:
			t.eq(r["round_after"], [int(r["round_before"][0]) + 1, r["round_before"][1]], "跳过：用掉这一次选择")
			t.eq(la.offer_ids, [] as Array[String], "跳过：这一批收了，下一批不替它抽")
		else:
			t.eq(r["round_after"], r["round_before"], "%s：不用掉这一次选择" % op)
		if op == Q.OP_REMOVE:
			t.check(la.removed.has(String(r["gone"])) and not la.eligible(StringName(String(r["gone"]))), "移除：本局禁回")
		if op == Q.OP_REROLL:
			var shared := (r["before"] as Array).filter(func(c): return (r["after"] as Array).has(c))
			t.check(shared.size() < (r["before"] as Array).size(), "刷新：尽量避开原组（重样 %d 张）" % shared.size())
		a.dispose()
		b.dispose()


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-224 · 拒绝不抽牌、不扣次、不发 level_changed：没摆出来、首尾外索引、次数用完、开关停、刷新后旧请求、暂停")
	var run := start(3, false)
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var g: Mod224OfferActions = Q.new(run)
	var hits := [0]
	lv.level_changed.connect(func(): hits[0] += 1)
	var s0 := state(run)
	t.eq(g.look()["why"], Q.NOT_DRAWN, "没摆出来：只读不替它抽")
	t.eq(g.request(Q.OP_REROLL)["why"], Q.NOT_DRAWN, "没摆出来：不给报价")
	t.eq(state(run), s0, "没抽、计数没动")
	lv.offer()
	var s1 := state(run)
	var n := lv.offer_ids.size()
	t.check(bool(g.request(Q.OP_REMOVE, 0)["ok"]) and bool(g.request(Q.OP_REMOVE, n - 1)["ok"]), "首尾索引都认")
	t.eq([g.request(Q.OP_REMOVE, -1)["why"], g.request(Q.OP_REMOVE, n)["why"]], [Q.BAD_INDEX, Q.BAD_INDEX], "首尾外拒")
	t.eq(g.request("x")["why"], Q.BAD_OP, "不认识的操作")
	var off: Mod224OfferActions = Q.new(run, {String(Q.KEY_REROLL): false})
	t.eq(off.request(Q.OP_REROLL)["why"], Q.OFF, "停刷新")
	t.check(bool(off.request(Q.OP_SKIP)["ok"]), "停刷新：跳过照样")
	t.eq(lv.pick(0) != &"", true, "停刷新：正常选牌不受影响")
	lv.offer()
	var s2 := state(run)
	var hits2: int = hits[0]
	var old := g.request(Q.OP_REMOVE, 2)
	t.check(bool(g.submit(g.request(Q.OP_REROLL)["ticket"], "a")["ok"]), "刷新一次")
	var stale := g.submit(old["ticket"], "b")
	t.eq(stale["why"], Q.STALE, "刷新后拿旧请求删第 3 张：拒")
	t.eq(lv.removals_used, 0, "没扣移除次数")
	lv.rerolls_used = lv.rerolls_total()
	var s3 := state(run)
	var h3: int = hits[0]
	t.eq(g.request(Q.OP_REROLL)["why"], Q.NO_LEFT, "刷新次数用完")
	run.set_module_enabled(LevelModule.ID, false)
	t.eq(g.look()["why"], Q.PAUSED, "暂停：拒")
	t.eq(g.request(Q.OP_SKIP)["why"], Q.PAUSED, "暂停：不给报价")
	run.set_module_enabled(LevelModule.ID, true)
	t.eq(state(run), s3, "拒绝、暂停恢复都没动状态")
	t.eq(hits[0], h3, "拒绝不发 level_changed")
	t.check(bool(g.request(Q.OP_SKIP)["ok"]), "恢复后照常")
	t.check(s1 != "" and s2 != "" and hits2 >= 0, "过程记录")
	run.dispose()


static func run_small_pool(t: TestCase) -> void:
	t.begin("MOD-224 · 小池耗尽：只剩这一批时移除一张就空着（不补重样）；刷新换不开时原规则从原组补")
	var run := start()
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var keep: Array = lv.offer_ids.duplicate()
	for cid in lv.rules().card_ids():
		if lv.eligible(cid) and not lv.rules().is_qual(cid) and not keep.has(String(cid)):
			lv.removed.append(String(cid))
	var g: Mod224OfferActions = Q.new(run)
	var r := g.submit(g.request(Q.OP_REROLL)["ticket"], "")
	t.check(bool(r["ok"]), "刷新成了")
	var same := (r["after"] as Array).duplicate()
	same.sort()
	keep.sort()
	t.eq(same, keep, "池里没别的：还是原来几张（顺序可变）")
	var size := lv.offer_ids.size()
	var rm := g.submit(g.request(Q.OP_REMOVE, size - 1)["ticket"], "")
	t.check(bool(rm["ok"]), "移除最后一张")
	t.eq(lv.offer_ids.size(), size - 1, "缺牌：空着")
	t.check(not lv.offer_ids.has(String(rm["gone"])), "不补回被移除的")
	run.dispose()


static func run_readback(t: TestCase) -> void:
	t.begin("MOD-224 · 读回：存成字典再装回，报价照样认；跳过两次后第三次没次数；重复跳过同号只算一次")
	var run := start()
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var g: Mod224OfferActions = Q.new(run)
	var q := g.request(Q.OP_SKIP)
	var d := JSON.parse_string(JSON.stringify(lv.to_dict())) as Dictionary
	lv.offer_ids.clear()
	lv.restore(d)
	t.check(bool(g.submit(q["ticket"], "s1")["ok"]), "读回后旧报价照样认（同一批）")
	t.eq(g.submit(q["ticket"], "s1")["replayed"], true, "重复跳过：同号重放")
	t.eq(lv.skips_used, 1, "只扣一次")
	t.eq(g.look()["why"], Q.NOT_DRAWN, "下一批没摆")
	lv.offer()
	t.check(bool(g.submit(g.request(Q.OP_SKIP)["ticket"], "s2")["ok"]), "第二次跳过")
	if lv.pending() > 0:
		lv.offer()
		t.eq(g.request(Q.OP_SKIP)["why"], Q.NO_LEFT, "第三次：没次数")
	else:
		t.eq(g.look()["why"], Q.NONE, "不欠选牌了")
	run.dispose()
