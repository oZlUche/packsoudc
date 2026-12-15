## P07-1L trial draw with one earth card banned for now (core, [P07EarthPoolDraw]): two independent
## copies of one sample draw the next normal batch through the real LevelModule (default vs banned);
## group 1 (default shows the banned card, the banned side gets another), group 2 (both identical),
## no ban = identical; per-batch checks against the rules (count, out of pool, hidden, duplicates, god /
## guaranteed floors, banned card never on the banned side) for the first draw and every reroll; the
## default side equals a run that never opened the practice; paired reroll (one each, both or neither:
## no rerolls, only one side can (constructed), not drawn); changing the ban, the sample, starting over
## and closing drop both sides; read-only samples (dealt, qual, generic fallback, repick, select,
## faithless), protected / unknown / generic bans, last earth card, short pool (constructed); the
## sample run, random streams, the global stream, the BAN scope and the uid counter untouched.
## Samples come from tools/p07/earth_pool_draw.gd.
extends RefCounted

const D := preload("res://core/run/faith/p07_earth_pool_draw.gd")
const TOOL := preload("res://tools/p07/earth_pool_draw.gd")
const OLD_ID := &"god_earth_retired"
const GENERIC := &"card_hp_flat"


## Everything the practice must not write on a sample
static func _snap(run: RunState) -> String:
	return JSON.stringify([LevelModule.of(run).to_dict(), run.rng.to_dict(), run.run_seed, run.selected_faith, run.faith_rerolls])


static func _sample(samples: Array, key: String) -> Dictionary:
	for s in samples:
		if String(s["key"]) == key:
			return s
	return {}


## Both sides of [param t] pass the per-batch checks (first batch and, after a reroll, the current one)
static func _clean(t: P07EarthPoolDraw) -> bool:
	for side in D.SIDES:
		var row: Dictionary = t.sides[side]
		var ban := t.ban if side == D.BANNED else &""
		if not D.clean(D.audit(t.level_of(side), row["first"], row["pool"], ban)):
			return false
		if bool(row["rerolled"]) and not D.clean(D.audit(t.level_of(side), row["now"], row["pool"], ban, row["before"])):
			return false
	return true


## Default side equals a run that never opened the practice, after [param n] rerolls
static func _control(t: P07EarthPoolDraw, n: int) -> bool:
	var c := D.control(t.source(), n)
	var row: Dictionary = t.sides[D.DEFAULT]
	var copy := t.run_of(D.DEFAULT)
	return c["first"] == row["first"] and c["now"] == row["now"] and c["level"] == LevelModule.of(copy).to_dict() and c["rng"] == copy.rng.to_dict()


static func _sides(t: P07EarthPoolDraw) -> String:
	return JSON.stringify([LevelModule.of(t.run_of(D.DEFAULT)).to_dict(), LevelModule.of(t.run_of(D.BANNED)).to_dict(),
		t.run_of(D.DEFAULT).rng.to_dict(), t.run_of(D.BANNED).rng.to_dict(), t.sides])


static func run_groups(t: TestCase) -> void:
	t.begin("P07-1L · 两组可复现：默认命中被禁的牌（禁用侧换来别的）/ 两边相同；不禁用两边相同；逐批核对；默认侧 = 从未打开演练的同种子局；原局、随机、偏好、编号不动")
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	t.eq(samples.size(), TOOL.SAMPLES.size(), "样例都开出来了")
	if samples.is_empty():
		return
	var fresh := _sample(samples, "fresh")
	var src: RunState = fresh["run"]
	var lv := LevelModule.of(src)
	t.eq(D.why_not(lv), "", "刚升级的样例：大地之神未发牌的普通选牌")
	t.check(lv.offer_ids.is_empty() and not bool(lv.current_pick().get("qual", true)), "下一次是普通选牌，还没摆出来")
	var options: Array = P07EarthPoolPreview.survey(lv)["options"]
	t.check(options.has(TOOL.HIT) and options.has(TOOL.SAME), "两组用的牌都是 1H 认可的可排除项")
	var before := _snap(src)
	var uid := ItemInstance._next_uid
	seed(4242)
	var r0 := randi()
	seed(4242)
	var pool: Array = P07EarthPoolPreview.pools_of(lv)["normal"]
	# group 1
	var a := D.new(fresh, TOOL.HIT)
	t.eq(a.draw()["reason"], "", "组 1：可以试抽")
	var da: Array = a.sides[D.DEFAULT]["first"]
	var ba: Array = a.sides[D.BANNED]["first"]
	t.check(da.has(TOOL.HIT), "组 1：默认这一批有被禁的牌 %s" % str(da))
	t.check(not ba.has(TOOL.HIT), "组 1：禁用侧没有它 %s" % str(ba))
	t.check((a.diff()["gone"] as Array).has(TOOL.HIT) and not (a.diff()["came"] as Array).is_empty() and not bool(a.diff()["same"]), "组 1：指出换掉的牌和换来的牌")
	t.eq(a.sides[D.DEFAULT]["pool"], pool, "默认侧可抽集合 = 原样例的可抽")
	t.eq(a.sides[D.BANNED]["pool"], pool.filter(func(x): return x != TOOL.HIT), "禁用侧可抽集合 = 只少被禁的那张")
	t.eq(a.sides[D.BANNED]["pool"], P07EarthPoolPreview.preview(lv, TOOL.HIT)["after"], "禁用侧可抽集合和 1H 预览一致")
	t.check(_clean(a), "组 1：两边都过逐批核对（张数、越界、隐藏、重复、神牌保底、必出项、被禁牌）")
	t.check(_control(a, 0), "组 1：默认侧与从未打开演练的同种子局逐项一致（这一批、等级状态、局内随机）")
	t.eq(a.ban_source, "draft", "暂时禁用记作草稿来源")
	t.eq(a.level_of(D.BANNED).removed.size(), lv.removed.size() + 1, "被禁的牌只记在禁用侧副本的本局移除里")
	t.eq(a.level_of(D.DEFAULT).removed, lv.removed, "默认侧的本局移除不变")
	t.check(a.level_of(D.BANNED).removals_used == lv.removals_used and a.level_of(D.DEFAULT).removals_used == lv.removals_used, "两边都不占局内移除次数")
	t.check(a.run_of(D.DEFAULT) != src and a.run_of(D.BANNED) != src and a.run_of(D.DEFAULT) != a.run_of(D.BANNED), "两份隔离局，都不是原样例")
	# group 2
	var b := D.new(fresh, TOOL.SAME)
	t.eq(b.draw()["reason"], "", "组 2：可以试抽")
	t.check(not (b.sides[D.DEFAULT]["first"] as Array).has(TOOL.SAME), "组 2：默认这一批本来就没有被禁的牌")
	t.check(bool(b.diff()["same"]) and b.sides[D.DEFAULT]["first"] == b.sides[D.BANNED]["first"], "组 2：两边完全一样（不强求不同）")
	t.check(_clean(b) and _control(b, 0), "组 2：逐批核对干净，默认侧与对照一致")
	# no ban
	var c := D.new(fresh)
	t.eq(c.draw()["reason"], "", "不禁用：可以试抽")
	t.check(bool(c.diff()["same"]) and c.sides[D.DEFAULT]["pool"] == c.sides[D.BANNED]["pool"], "不禁用：两边完全一样，可抽也一样")
	t.check(_clean(c) and _control(c, 0), "不禁用：逐批核对干净，默认侧与对照一致")
	t.eq(da, c.sides[D.DEFAULT]["first"], "三次试抽的默认侧都一样（各自从样例起步）")
	for one in [a, b, c]:
		(one as P07EarthPoolDraw).close()
	t.eq(_snap(src), before, "原样例的等级状态、抽牌计数、重选次数、局内随机都不动")
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(ItemInstance._next_uid, uid, "物品编号计数不动")
	ItemInstance._next_uid = 777
	var probe := D.clone_run(src)
	t.eq(ItemInstance._next_uid, 777, "复制样例借用的编号段用完就交还（计数回到原值）")
	probe.dispose()
	ItemInstance._next_uid = uid
	t.check(EarthPool.BAN_SCOPE.is_empty(), "出征前禁用偏好（BAN_SCOPE）仍为空")
	for one in runs:
		one.dispose()


static func run_reroll(t: TestCase) -> void:
	t.begin("P07-1L · 同时再选一次：两边各花一次，前后两批和剩余次数都记下；再选后仍过核对、被禁牌不回来、默认侧仍和对照一致；没次数 / 只一侧能（构造）/ 没试抽都拒绝，两边都不动")
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	if samples.is_empty():
		t.check(false, "样例")
		return
	var fresh := _sample(samples, "fresh")
	var lv := LevelModule.of(fresh["run"] as RunState)
	var left0 := lv.rerolls_left()
	t.eq(left0, TOOL.REROLLS, "样例可重选 %d 次（万神院给的）" % TOOL.REROLLS)
	var a := D.new(fresh, TOOL.HIT)
	t.eq(a.reroll()["reason"], D.X_NOT_DRAWN, "还没试抽：不能再选")
	a.draw()
	for n in range(1, left0 + 1):
		var first: Array = (a.sides[D.BANNED]["now"] as Array).duplicate()
		var got := a.reroll()
		t.eq(got["reason"], "", "第 %d 次再选：两边都换" % n)
		for side in D.SIDES:
			var row: Dictionary = a.sides[side]
			t.check(bool(row["rerolled"]) and int(row["rerolls_used"]) == lv.rerolls_used + n and int(row["rerolls_left"]) == left0 - n
				and int(row["left_before"]) == left0 - n + 1, "第 %d 次：%s 只花一次（剩 %d → %d）" % [n, side, left0 - n + 1, left0 - n])
		t.eq(a.sides[D.BANNED]["before"], first, "第 %d 次：记下重选之前那一批" % n)
		t.check(_clean(a), "第 %d 次：两边都过核对，被禁牌不出现在禁用侧" % n)
		t.check(_control(a, n), "第 %d 次：默认侧与从未打开演练的同种子局再选 %d 次一致" % [n, n])
	var keep := _sides(a)
	var none := a.reroll()
	t.check(String(none["reason"]) == D.X_NONE_LEFT and String(none["side"]) == D.DEFAULT, "次数用完：拒绝并说出哪一侧没次数")
	t.eq(_sides(a), keep, "拒绝时两边都没变（批次、次数、局内随机）")
	# only one side can (constructed: the banned copy's count used up by hand, labelled as a boundary)
	var o := D.new(fresh, TOOL.HIT)
	o.draw()
	var bl := o.level_of(D.BANNED)
	bl.rerolls_used = bl.rerolls_total()
	o.sides[D.BANNED]["rerolls_left"] = bl.rerolls_left()
	keep = _sides(o)
	var one := o.reroll()
	t.check(String(one["reason"]) == D.X_NONE_LEFT and String(one["side"]) == D.BANNED, "构造边界：只有默认侧能再选 → 拒绝，说明是禁用侧没次数")
	t.eq(_sides(o), keep, "构造边界：默认侧也没花次数、没换牌")
	t.eq(o.level_of(D.DEFAULT).rerolls_used, lv.rerolls_used, "构造边界：默认侧次数没扣")
	# no rerolls sample
	var nr := D.new(_sample(samples, "no_rerolls"), TOOL.HIT)
	t.eq(nr.draw()["reason"], "", "没有重选的样例：可以试抽")
	keep = _sides(nr)
	var x := nr.reroll()
	t.check(String(x["reason"]) == D.X_NONE_LEFT and String(x["side"]) == D.DEFAULT, "没有重选：拒绝")
	t.eq(_sides(nr), keep, "没有重选：两边都不动")
	for d in [a, o, nr]:
		(d as P07EarthPoolDraw).close()
	for r in runs:
		r.dispose()


static func run_discard(t: TestCase) -> void:
	t.begin("P07-1L · 丢弃：改禁用项、换样例、重练都先丢两边，下次从原样例起步（同一批，刷不出别的）；关闭后什么都不留、不能再抽")
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	if samples.is_empty():
		t.check(false, "样例")
		return
	var fresh := _sample(samples, "fresh")
	var a := D.new(fresh, TOOL.HIT)
	a.draw()
	var first: Array = (a.sides[D.BANNED]["first"] as Array).duplicate()
	a.reroll()
	a.set_ban(TOOL.SAME)
	t.check(not a.drawn() and a.run_of(D.BANNED) == null and a.sides.is_empty(), "改禁用项：两边都丢掉")
	a.set_ban(TOOL.HIT)
	a.draw()
	t.eq(a.sides[D.BANNED]["first"], first, "改回来再抽：还是原样例的那一批（重选次数也回到 %d）" % TOOL.REROLLS)
	t.eq(int(a.sides[D.BANNED]["rerolls_left"]), TOOL.REROLLS, "改回来再抽：次数回到原样例")
	a.discard()
	t.check(not a.drawn(), "重练：两边都丢掉")
	a.draw()
	t.eq(a.sides[D.BANNED]["first"], first, "重练后再抽：同一批")
	a.rebind(_sample(samples, "no_rerolls"))
	t.check(not a.drawn() and a.key == &"no_rerolls" and a.ban == TOOL.HIT, "换样例：两边丢掉，草稿留给调用方重新校验")
	a.draw()
	t.eq(int(a.sides[D.DEFAULT]["rerolls_left"]), 0, "换样例后从新样例起步（没有重选次数）")
	a.close()
	t.check(a.is_closed() and not a.drawn(), "关闭：两边都丢掉")
	t.eq(a.draw()["reason"], D.R_CLOSED, "关闭后不能再抽")
	t.eq(a.reroll()["reason"], D.R_CLOSED, "关闭后不能再选")
	for r in runs:
		r.dispose()


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-1L · 只读样例（已摆出、质变位、质变拿完改出通用牌、改信重选、甄选、无信者）给原因、什么都不做；受保护 / 未知 / 通用牌不能禁用；大地只剩一张只能看默认；候选不足（构造）")
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	if samples.is_empty():
		t.check(false, "样例")
		return
	var want := {"dealt": D.R_DEALT, "qual": D.R_QUAL, "generic": D.R_GENERIC, "repick": D.R_REPICK, "select": D.R_SPECIAL, "faithless": D.R_NOT_EARTH,
		"fresh": "", "no_rerolls": "", "last": ""}
	for s in samples:
		var key := String(s["key"])
		var src: RunState = s["run"]
		var lv := LevelModule.of(src)
		t.eq(D.why_not(lv), want[key], "%s：能否试抽" % key)
		if String(want[key]) == "":
			continue
		var before := _snap(src)
		var d := D.new(s)
		var got := d.draw()
		t.check(String(got["reason"]) == String(want[key]) and not d.drawn() and d.run_of(D.DEFAULT) == null, "%s：只读，什么都没抽、没复制" % key)
		t.eq(_snap(src), before, "%s：样例不动（已摆出的那一批保持原样）" % key)
	var dealt := LevelModule.of(_sample(samples, "dealt")["run"] as RunState)
	t.eq(dealt.offer_ids.size(), dealt.rules().choices, "已摆出：那一批还在")
	t.check(bool(LevelModule.of(_sample(samples, "generic")["run"] as RunState).current_pick().get("generic", false)), "质变拿完：下一次是质变位改出通用牌")
	var fresh := _sample(samples, "fresh")
	var prot := D.new(fresh, EarthHeavenPerk.COMPRESS).check()
	t.check(String(prot["reason"]) == D.R_BAN and String(prot["why"]) == P07EarthPoolPreview.R_PROTECTED and String(prot["detail"]) == P07EarthPoolPreview.P_PREREQ,
		"压缩受保护（提炼还要先拿到它）：不能禁用")
	t.eq(D.new(fresh, OLD_ID).check()["why"], P07EarthPoolPreview.R_UNKNOWN, "未知 ID：不能禁用")
	t.eq(D.new(fresh, GENERIC).check()["why"], P07EarthPoolPreview.R_NOT_EARTH_CARD, "通用牌：不在可禁用范围")
	var bad := D.new(fresh, OLD_ID)
	t.check(String(bad.draw()["reason"]) == D.R_BAN and not bad.drawn(), "不能禁用时：什么都不抽")
	# last earth card
	var last := _sample(samples, "last")
	var llv := LevelModule.of(last["run"] as RunState)
	var s := P07EarthPoolPreview.survey(llv)
	t.check((s["options"] as Array).is_empty() and String(s["note"]) == P07EarthPoolPreview.N_NONE, "大地只剩一张：没有可禁用的牌")
	var only := (P07EarthPoolPreview.pools_of(llv)["normal"] as Array).filter(func(c): return llv.rules().god_of(StringName(c)) == EarthPool.GOD)
	t.eq(only.size(), 1, "大地普通牌只剩一张")
	var lp := D.new(last, StringName(only[0])).check()
	t.check(String(lp["reason"]) == D.R_BAN and String(lp["detail"]) == P07EarthPoolPreview.P_LAST, "唯一那张受保护")
	var ld := D.new(last)
	t.eq(ld.draw()["reason"], "", "没有合法禁用时仍可看默认结果")
	t.check(bool(ld.diff()["same"]) and _clean(ld) and _control(ld, 0), "两边相同、核对干净、与对照一致")
	# short pool (constructed: every normal card but two earth and one generic removed on a copy)
	var short_run := D.clone_run(fresh["run"] as RunState)
	runs.append(short_run)
	var slv := LevelModule.of(short_run)
	var opts: Array = P07EarthPoolPreview.survey(slv)["options"]
	var keep: Array = [opts[0], opts[1], GENERIC]
	for cid in P07EarthPoolPreview.pools_of(slv)["normal"]:
		if not keep.has(cid):
			slv.removed.append(String(cid))
	var short := {"key": "short", "run": short_run}
	var sp := D.new(short, StringName(opts[0])).check()
	t.check(String(sp["reason"]) == D.R_BAN and String(sp["detail"]) == P07EarthPoolPreview.P_SHORT, "构造边界：可抽正好 %d 张 → 每张都受保护（候选不足）" % slv.rules().choices)
	var sd := D.new(short)
	sd.draw()
	var sa := D.audit(sd.level_of(D.DEFAULT), sd.sides[D.DEFAULT]["first"], sd.sides[D.DEFAULT]["pool"])
	t.check(int(sa["want"]) == slv.rules().choices and D.clean(sa) and _control(sd, 0), "构造边界：候选正好够，默认照常摆满")
	slv.removed.append(String(opts[1]))
	var sd2 := D.new(short)
	sd2.draw()
	var sa2 := D.audit(sd2.level_of(D.DEFAULT), sd2.sides[D.DEFAULT]["first"], sd2.sides[D.DEFAULT]["pool"])
	t.check(int(sa2["want"]) == 2 and int(sa2["count"]) == 2 and D.clean(sa2), "构造边界：只剩 2 张可抽 → 应摆 2 张（从规则取），实摆 2 张")
	for d in [ld, sd, sd2]:
		(d as P07EarthPoolDraw).close()
	for r in runs:
		r.dispose()


static func run_audit(t: TestCase) -> void:
	t.begin("P07-1L · 逐批核对本身能抓错：越界、隐藏牌、重复、少张、被禁牌出现、漏神牌")
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	if samples.is_empty():
		t.check(false, "样例")
		return
	var lv := LevelModule.of(_sample(samples, "fresh")["run"] as RunState)
	var r := lv.rules()
	var pool: Array = P07EarthPoolPreview.pools_of(lv)["normal"]
	var ok := D.audit(lv, pool.slice(0, 3), pool)
	t.eq(int(ok["want"]), r.choices, "应摆张数从规则取（%d）" % r.choices)
	var hidden := &""
	for cid in EarthPool.ids(r):
		if EarthPool.group_of(r, cid) == "hidden":
			hidden = cid
			break
	var gods := pool.filter(func(c): return r.god_of(StringName(c)) != &"")
	var plain := pool.filter(func(c): return r.god_of(StringName(c)) == &"")
	t.check(not (D.audit(lv, [pool[0], pool[1], OLD_ID], pool)["out_of_pool"] as Array).is_empty(), "越界能抓到")
	t.check(hidden == &"" or not (D.audit(lv, [pool[0], pool[1], hidden], pool)["hidden"] as Array).is_empty(), "隐藏牌能抓到")
	t.check(not (D.audit(lv, [pool[0], pool[0], pool[1]], pool)["dupes"] as Array).is_empty(), "重复能抓到")
	t.check(not D.clean(D.audit(lv, [pool[0], pool[1]], pool)), "少张能抓到")
	t.check(bool(D.audit(lv, [TOOL.HIT, pool[1], pool[2]], pool, TOOL.HIT)["banned_seen"]), "被禁牌出现能抓到")
	t.check(plain.size() < 3 or gods.is_empty() or bool(D.audit(lv, plain.slice(0, 3), pool)["missing_god"]), "全是通用牌（漏神牌）能抓到")
	t.check(plain.size() < 3 or gods.is_empty() or not bool(D.audit(lv, plain.slice(0, 3), pool, &"", gods)["missing_god"]), "上一批占了所有神牌时不算漏（和抽牌一样）")
	for one in runs:
		one.dispose()
