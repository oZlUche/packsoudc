## P07-1I practice core ([P07EarthChoices]): samples from the real card table (tools/p07/earth_choices.gd);
## the batch is what the run's LevelModule draws; looking picks on an independent copy (practice batch,
## draw counter and sample untouched); confirm picks for real once (repeat, stale, special refused);
## the same card without previews gives the same level state, next batch and numbers; moves after confirm
## list who gains / loses against confirm time; keep / start over / close; level order rules (opening,
## regular before earth slot on one level, upgrades need their base, quals() shows the upgrade,
## pillar_sky after pillar, generic when every earth card is taken, select first and not an earth slot);
## the sample runs, the item uid counter and the global random stream stay as they were.
extends RefCounted

const C := preload("res://core/run/faith/p07_earth_choices.gd")
const TOOL := preload("res://tools/p07/earth_choices.gd")
const ROCK := &"god_earth_rock"
const PILLAR := &"god_earth_pillar"
const SKY := &"god_earth_sky"
const SHIELD := TOOL.UID_BASE
const SWORD := TOOL.UID_BASE + 1
const TWIN := TOOL.UID_BASE + 2
const ARMOR := TOOL.UID_BASE + 3
const KNIFE := TOOL.UID_BASE + 4


static func _sample(samples: Array, key: String) -> Dictionary:
	for s in samples:
		if s["key"] == key:
			return s
	return {}


static func _ids(a: Array) -> Array:
	var out: Array = []
	for x in a:
		out.append(String(x))
	out.sort()
	return out


static func run_samples(t: TestCase) -> void:
	t.begin("P07-1I · 样例：真实牌表开局、7×7 演练棋盘五件借来的装备、各样例当前批次的种类与可抽范围（应测与实测差集）、隐藏牌不出")
	var samples := TOOL.make_samples()
	t.eq(samples.size(), TOOL.SAMPLES.size(), "六份样例都开得出来")
	var kit: Array = []
	for inst in (samples[0]["run"] as RunState).board.items():
		kit.append(inst.uid)
	kit.sort()
	t.eq([kit, ItemInstance._next_uid < TOOL.UID_BASE], [[SHIELD, SWORD, TWIN, ARMOR, KNIFE], true], "五件装备用借来的编号，借完拨回（计数器没有跳到借用段）")
	var kinds := {"opening": C.QUAL, "same_level": C.NORMAL, "upgrade": C.QUAL, "pillar": C.NORMAL, "exhausted": C.GENERIC, "select": C.SPECIAL}
	for s in samples:
		var p := C.new(s)
		var b := p.batch()
		t.eq(b["kind"], kinds[s["key"]], "%s：当前批次是 %s" % [s["key"], kinds[s["key"]]])
		var lv := p.level()
		var pool := TOOL.expected_pool(lv, b["kind"] == C.QUAL or b["kind"] == C.GENERIC)
		var outside: Array = (b["cards"] as Array).filter(func(c): return not pool.has(c))
		var hidden: Array = (b["cards"] as Array).filter(func(c): return bool(lv.rules().card(c).get("hidden", false)))
		var uniq := {}
		for c in b["cards"]:
			uniq[c] = true
		var dup: bool = uniq.size() != (b["cards"] as Array).size()
		t.check(outside.is_empty() and hidden.is_empty() and not dup, "%s：批次 %s 都在可抽范围（%d 张）里，差集 %s，隐藏 %s" % [s["key"], b["cards"], pool.size(), outside, hidden])
		if b["kind"] != C.SPECIAL:
			t.eq((b["cards"] as Array).size(), pool.size() if s["key"] == "opening" else mini(lv.rules().choices, pool.size()), "%s：开局全摆，别的摆三张（不够就有几张摆几张）" % s["key"])
		p.close()
	var p0 := C.new(_sample(samples, "opening"))
	var roles := EarthHeaven.roles(p0.board, true)
	t.eq([roles.get(SHIELD), roles.get(SWORD), roles.get(TWIN), roles.get(ARMOR), roles.get(KNIFE)],
		[EarthHeaven.GROUND, EarthHeaven.PILLAR, EarthHeaven.PILLAR, EarthHeaven.DOME, EarthHeaven.GROUND], "开始摆法：盾、匕首贴边是大地，长剑、双刃夹在中间是支柱，皮甲压中央是穹顶")
	var control: Array = LevelModule.of(C.copy_run(_sample(samples, "opening")["run"])).offer()
	t.eq(p0.batch()["cards"], control, "开局批次 = 同一局自己抽出来的那一批（种子 %d）" % p0.source().run_seed)
	t.check(EarthPool.ids(p0.level().rules()).size() > 0, "牌表里有大地的牌")
	TOOL.dispose(samples)


static func run_look(t: TestCase) -> void:
	t.begin("P07-1I · 预览：在独立副本上真的选这张再量；演练的批次、抽牌计数、已拿的牌和样例都不变；磐石给大地护甲、支柱给支柱增益、天光给穹顶真实伤害，逐件对得上")
	var samples := TOOL.make_samples()
	var s := _sample(samples, "opening")
	var snap := TOOL.snapshot(samples)
	var p := C.new(s)
	var cards: Array = p.batch()["cards"]
	var before := C.snapshot(p.level())
	var rock := p.look(ROCK)
	t.eq([p.shown, rock["card"]], [ROCK, ROCK], "看磐石：在预览")
	t.eq(C.snapshot(p.level()), before, "演练的批次、抽牌计数、已拿、重选与移除次数都没变")
	var per: Dictionary = rock["after"]["per"]
	t.eq([per[SHIELD]["armor"], per[KNIFE]["armor"], per[SWORD]["armor"], per[ARMOR]["armor"], rock["after"]["armor"], rock["before"]["armor"]],
		[32, 16, 0, 0, 48, 0], "磐石：盾 4 格 ×8 = 32、匕首 2 格 ×8 = 16，支柱和穹顶 0；合计 0 → 48（手算）")
	t.eq([rock["after"]["sky"], per[SHIELD]["boons"]], [0, 0], "磐石不给伤害、不给增益")
	var pillar := p.look(PILLAR)
	var pp: Dictionary = pillar["after"]["per"]
	t.eq([p.shown, pp[SWORD]["boons"], pp[TWIN]["boons"], pp[SHIELD]["boons"], pp[ARMOR]["boons"], pillar["after"]["armor"]],
		[PILLAR, 5, 5, 0, 0, 0], "换看支柱：长剑、双刃各 5 层随机增益，大地和穹顶没有，不给护甲（来回对比）")
	t.eq(p.look(ROCK)["after"]["armor"], 48, "再看回磐石：还是 48")
	p.unlook()
	t.eq(p.shown, &"", "收起预览")
	t.eq([p.batch()["cards"], C.snapshot(p.level())], [cards, before], "看了五次：批次和计数原样，没有借预览刷新牌")
	# sky is not in this batch: the same measure on a copy that holds sky
	var copy := C.copy_run(s["run"])
	var clv := LevelModule.of(copy)
	clv.taken[String(SKY)] = 1
	var sky := C.effects(clv, copy.board)
	t.eq([sky["per"][ARMOR]["sky"], sky["sky"], sky["per"][SHIELD]["sky"]], [30, 30, 0], "天光：皮甲 6 格 ×5 = 30 点真实伤害，只给穹顶")
	t.eq(p.look(&"god_earth_retired"), {}, "不在这一批的牌：拒绝")
	t.eq(p.reason, C.R_STALE, "原因：不在这一批")
	t.eq(TOOL.snapshot(samples), snap, "样例局一点没动")
	p.close()
	TOOL.dispose(samples)


static func run_confirm(t: TestCase) -> void:
	t.begin("P07-1I · 确认：真的选一次；再确认、失效的牌、甄选批次、没有欠的都拒绝；确认前不能挪；与同种子没预览的对照局一样（生效对象、层数、下一批、抽牌计数、重选与移除次数，不重复叠加）")
	var samples := TOOL.make_samples()
	var s := _sample(samples, "opening")
	var p := C.new(s)
	t.eq(p.move(TWIN, Vector2i(5, 0), 0), false, "没确认就挪装备：拒绝")
	t.eq(p.reason, C.R_FIRST, "原因：先选牌")
	p.look(ROCK)
	p.look(PILLAR)
	t.check(p.confirm_card(PILLAR), "看过磐石和支柱后确认支柱")
	var lv := p.level()
	t.eq([p.chosen, lv.count_of(PILLAR), lv.count_of(ROCK), lv.pending(), p.shown], [PILLAR, 1, 0, 0, &""], "拿到一张支柱，磐石没拿，选择用掉")
	t.eq(p.confirm_card(ROCK), false, "再确认另一张：拒绝")
	t.eq([p.reason, lv.count_of(ROCK), lv.count_of(PILLAR)], [C.R_DONE, 0, 1], "原因：已经选过；还是一张")
	t.eq(p.confirm_card(PILLAR), false, "同一张再确认：拒绝，不叠第二层")
	t.eq(lv.count_of(PILLAR), 1, "支柱还是 1 张")
	t.eq(p.confirm(), false, "演练从不写回")
	var ctl := C.control(s["run"], PILLAR)
	var clv := LevelModule.of(ctl)
	t.eq(C.snapshot(lv), C.snapshot(clv), "同种子没预览直接选支柱：已拿、移除、批次、抽牌计数、重选 / 移除 / 跳过次数、欠的选牌都一样")
	t.eq(lv.current_pick(), clv.current_pick(), "下一次选牌的位置一样")
	t.eq(C.effects(lv, p.board), C.effects(clv, ctl.board), "同摆法下支柱件数、每件层数、护甲、伤害一样")
	t.eq(EarthHeavenPerk.pillar_stacks(lv), 5, "每件支柱 5 层（不是 10 层）")
	var nxt := C.copy_run(p.level().run_state())
	var cnx := C.copy_run(ctl)
	LevelModule.of(nxt).xp = float(LevelModule.of(nxt).rules().total_for(2))
	LevelModule.of(cnx).xp = float(LevelModule.of(cnx).rules().total_for(2))
	t.eq(LevelModule.of(nxt).offer(), LevelModule.of(cnx).offer(), "升到 2 级后实际抽到的下一批也一样（预览没有推进抽牌）")
	var sel := C.new(_sample(samples, "select"))
	t.eq([sel.confirm_card(ROCK), sel.reason], [false, C.R_SPECIAL], "甄选批次：不能在这里确认")
	t.eq(sel.look(ROCK), {}, "甄选批次：也不给预览")
	var none := C.new(_sample(samples, "opening"))
	none.confirm_card(none.batch()["cards"][0])
	none.retry()
	LevelModule.of(none._run).taken[String(ROCK)] = 1
	LevelModule.of(none._run).qual_done = 1
	t.eq([none.batch()["kind"], none.confirm_card(ROCK), none.reason], [C.NONE, false, C.R_EMPTY], "没有欠的选牌：拒绝")
	for x in [p, sel, none]:
		x.close()
	ctl.dispose()
	TOOL.dispose(samples)


static func run_moves(t: TestCase) -> void:
	t.begin("P07-1I · 确认后换位：和确认时的摆法逐件对照谁得谁失；非法位置拒绝；保留原摆法；拿下棋盘也算失去")
	var samples := TOOL.make_samples()
	var p := C.new(_sample(samples, "opening"))
	p.confirm_card(ROCK)
	t.eq(p.changes().filter(func(r): return r["gained"] or r["lost"] or r["role"] != r["role_was"]), [], "刚确认：没有变化")
	t.check(p.move(TWIN, Vector2i(5, 0), 0), "双刃挪到右上角贴边")
	var rows := p.changes()
	var twin: Dictionary = rows.filter(func(r): return r["uid"] == TWIN)[0]
	t.eq([twin["role_was"], twin["role"], twin["was"]["armor"], twin["now"]["armor"], twin["gained"], twin["lost"]],
		[EarthHeaven.PILLAR, EarthHeaven.GROUND, 0, 32, true, false], "双刃：支柱 → 大地，磐石护甲 0 → 32（得）")
	t.eq(rows.filter(func(r): return r["uid"] != TWIN and (r["gained"] or r["lost"])), [], "别的件没变")
	t.eq(p.move(SWORD, Vector2i(0, 5), 0), false, "长剑放到下边伸出棋盘：拒绝")
	t.eq([p.reason, p.board.get_item(SWORD).origin], ["trial.invalid", Vector2i(2, 1)], "原因：放不下；长剑原地")
	p.keep()
	t.eq(p.board.to_dict(), p.baseline.to_dict(), "保留原摆法：回到确认时")
	t.check(p.move(KNIFE, Vector2i(0, 0), 0, [], true), "匕首拿下棋盘")
	var knife: Dictionary = p.changes().filter(func(r): return r["uid"] == KNIFE)[0]
	t.eq([knife["role"], knife["now"].get("armor", 0), knife["lost"]], [&"", 0, true], "匕首不在棋盘：磐石护甲 16 → 0（失）")
	t.check(p.undo(), "撤销")
	t.eq(p.board.get_item(KNIFE).origin, Vector2i(6, 5), "匕首回原位")
	var pp := C.new(_sample(samples, "opening"))
	pp.confirm_card(PILLAR)
	pp.move(TWIN, Vector2i(5, 0), 0)
	var tw: Dictionary = pp.changes().filter(func(r): return r["uid"] == TWIN)[0]
	t.eq([tw["was"]["boons"], tw["now"]["boons"], tw["lost"], tw["gained"]], [5, 0, true, false], "选支柱时把双刃挪到边上：随机增益 5 → 0 层（失）")
	p.close()
	pp.close()
	TOOL.dispose(samples)


static func run_retry_close(t: TestCase) -> void:
	t.begin("P07-1I · 重练与关闭：回到开始的摆法、同一批牌、同样的次数；关掉后什么都不能做")
	var samples := TOOL.make_samples()
	var p := C.new(_sample(samples, "opening"))
	var start := p.board.to_dict()
	var cards: Array = p.batch()["cards"]
	var snap := C.snapshot(p.level())
	var counts := [p.level().rerolls_left(), p.level().removals_left(), p.level().skips_left()]
	p.look(PILLAR)
	p.confirm_card(PILLAR)
	p.move(TWIN, Vector2i(5, 0), 0)
	p.retry()
	t.eq([p.chosen, p.shown, p.baseline, p.board.to_dict()], [&"", &"", null, start], "重练：没选、没预览、开始的摆法")
	t.eq([p.batch()["cards"], C.snapshot(p.level()), [p.level().rerolls_left(), p.level().removals_left(), p.level().skips_left()]],
		[cards, snap, counts], "同一批牌、同样的等级状态和次数")
	t.check(p.confirm_card(ROCK), "重练后可以改选磐石")
	p.close()
	t.eq([p.is_closed(), p.look(PILLAR), p.reason], [true, {}, C.R_STALE], "关掉后预览拒绝")
	t.eq([p.confirm_card(PILLAR), p.move(TWIN, Vector2i(5, 0), 0)], [false, false], "关掉后确认、挪动都拒绝")
	TOOL.dispose(samples)


static func run_order(t: TestCase) -> void:
	t.begin("P07-1I · 选牌顺序：同级先普通后质变位；升级只在有本体时出，拿了升级 quals() 显示升级版；支柱前后擎天一柱资格；质变用完改通用；甄选排前面且不冒充质变")
	var samples := TOOL.make_samples()
	var same := C.new(_sample(samples, "same_level"))
	var c0: StringName = same.batch()["cards"][0]
	t.check(same.confirm_card(c0), "同级：先选普通牌 %s" % c0)
	var after := C.copy_run(same.level().run_state())
	t.eq([LevelModule.of(after).current_pick().get("qual"), LevelModule.of(after).current_pick().get("level")], [true, 6], "选完普通牌，轮到同一级的质变位")
	var up := C.new(_sample(samples, "upgrade"))
	var lv := up.level()
	var bad: Array = []
	for cid in lv.rules().card_ids():
		var base := String(lv.rules().card(cid).get("upgrade_of", ""))
		if base != "" and lv.eligible(cid) != (lv.count_of(StringName(base)) > 0):
			bad.append(cid)
	t.eq(bad, [], "升级版能不能出 = 本体拿没拿")
	t.check(lv.eligible(&"god_earth_rock_up") and not lv.eligible(&"god_earth_sky_up"), "拿了磐石：磐石升级能出，天光升级不能")
	var copy := C.copy_run(up.source())
	var clv := LevelModule.of(copy)
	clv.taken[String(&"god_earth_rock_up")] = 1
	var q := clv.quals().filter(func(x): return x["id"] == ROCK)
	t.eq([q.size(), q[0]["upgraded"] if not q.is_empty() else false, q[0]["shown"] if not q.is_empty() else &""], [1, true, &"god_earth_rock_up"], "拿了升级：quals() 里磐石显示升级版")
	var pil := C.new(_sample(samples, "pillar"))
	var ctl := C.copy_run(pil.source())
	LevelModule.of(ctl).taken.erase(String(PILLAR))
	t.eq([pil.level().eligible(&"god_earth_pillar_sky"), LevelModule.of(ctl).eligible(&"god_earth_pillar_sky")], [true, false], "擎天一柱：拿了支柱能出，没拿不能")
	var ex := C.new(_sample(samples, "exhausted"))
	t.eq([ex.batch()["kind"], ex.level().has_qual_pool()], [C.GENERIC, false], "质变都拿完：质变位改出通用牌")
	t.check((ex.batch()["cards"] as Array).all(func(c): return ex.level().rules().god_of(c) == &""), "批次里没有神的牌")
	var sel := C.new(_sample(samples, "select"))
	t.eq([sel.batch()["kind"], sel.level().current_pick().get("earth_select", false), sel.level().current_pick().get("qual", true)], [C.SPECIAL, true, false],
		"甄选欠着：排在质变位前面，标成甄选，不是质变")
	for x in [same, up, pil, ex, sel]:
		x.close()
	after.dispose()
	copy.dispose()
	ctl.dispose()
	TOOL.dispose(samples)


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-1I · 隔离：整套演练（预览、确认、换位、重练、换样例、关闭）后，样例局、物品编号计数器、全局随机流都不动")
	var samples := TOOL.make_samples()
	var snap := TOOL.snapshot(samples)
	var uid0 := ItemInstance._next_uid
	seed(4242)
	var r0 := randi()
	seed(4242)
	for s in samples:
		var p := C.new(s)
		var b := p.batch()
		for cid in b["cards"]:
			p.look(cid)
		if not (b["cards"] as Array).is_empty() and b["kind"] != C.SPECIAL:
			p.confirm_card(b["cards"][0])
			p.move(TWIN, Vector2i(5, 0), 0)
			p.keep()
		p.retry()
		p.close()
	t.eq(randi(), r0, "全局随机流没动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器没动")
	t.eq(TOOL.snapshot(samples), snap, "六份样例局（等级状态、棋盘、随机流、种子）原样")
	TOOL.dispose(samples)
