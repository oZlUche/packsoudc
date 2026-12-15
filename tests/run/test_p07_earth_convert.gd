## P07-1J change-of-faith practice ([P07EarthConvert]) on the real faiths, card table and altar:
## the preview converts a throwaway copy and draws nothing; converting goes through AltarModule (refusals in its own
## words); a qual and its upgrade count once each, a sacrificed qual once, base cards by layers, quals first;
## generic cards, level, XP, items and the altar's used state stay, the old god's progress and cards on display go,
## the earth guard stops; the same as converting straight away; faithless = generic cards in the qual slot and
## never a target; start over / close; the samples, the uid counter and the global random stream untouched.
extends RefCounted

const C := preload("res://core/run/faith/p07_earth_convert.gd")
const TOOL := preload("res://tools/p07/earth_convert.gd")
const SHIELD := TOOL.UID_SAMPLE


static func _sample(samples: Array, key: String) -> Dictionary:
	return samples[TOOL.SAMPLES.find(key)]


## Every card of [param cards] belongs to [param god] (&"" = generic) and is [param qual] or not
static func _all(lv: LevelModule, cards: Array, god: StringName, qual: bool) -> bool:
	return not cards.is_empty() and cards.all(func(c) -> bool:
		return lv.rules().god_of(StringName(String(c))) == god and lv.rules().is_qual(StringName(String(c))) == qual)


## Take the first card of every batch until nothing is owed; returns the kinds seen in order
static func _redraw(p: P07EarthConvert) -> Array:
	var kinds: Array = []
	while not p.finished() and kinds.size() < 12:
		var b := p.batch()
		kinds.append(b["kind"])
		var cards: Array = b["cards"]
		if cards.is_empty() or p.pick(cards[0])["reason"] != "":
			break
	return kinds


static func run_samples(t: TestCase) -> void:
	t.begin("P07-1J · 七个样例：真实开局（自由模式、真实信仰与牌表），站上出生点；开放条件 = 万神院改信节点开、神殿大地与蛮神")
	var samples := TOOL.make_samples()
	t.eq(samples.size(), 7, "七份样例")
	if samples.size() != 7:
		return
	var expect := {
		"earth_brute": [&"earth", "", 0], "brute_earth": [&"brute", "", 2], "faithless": [&"", UiText.t("altar.no_faith"), 1],
		"closed": [&"earth", UiText.t("altar.convert_none"), 0], "only_one": [&"earth", UiText.t("altar.convert_none"), 0],
		"locked": [&"earth", UiText.t("act.faith_locked"), 0], "converted": [&"earth", UiText.t("altar.convert_used"), 0]}
	for s in samples:
		var p := C.new(s)
		var k := String(s["key"])
		t.eq([p.faith(), p.refusal(), p.level().pending()], expect[k], "%s：信仰、神坛怎么回、欠几次选牌" % k)
		t.check(not p.targets().has(&"") and not p.targets().has(p.faith()), "%s：目标里没有无信者，也没有现在奉的神" % k)
		p.close()
	var e := C.new(_sample(samples, "earth_brute"))
	var lv := e.level()
	t.eq(e.targets(), [&"brute"] as Array[StringName], "大地局只能改奉蛮神（开放的另一座神殿）")
	t.eq([lv.level(), lv.count_of(&"god_earth_rock"), lv.count_of(&"god_earth_rock_up"), lv.count_of(TOOL.EARTH_BASE)], [6, 1, 1, 2], "6 级，磐石与升级各 1、脚踏实地 2 层")
	t.check(TempLayers.held(e.run().board.get_item(SHIELD)) and e.run().temp_issued.has(String(TempLayers.EARTH_GUARD)), "圆盾挂着大地守护（这次远征发过）")
	t.check(e.altar().used.has(e.run().travel.current_id) and not e.altar().is_open(), "这座神坛已经献祭过，关了")
	t.eq(e.run()._owned_now().size(), 4, "背包 4 件")
	e.close()
	var b := C.new(_sample(samples, "brute_earth"))
	t.eq([b.level().level(), b.level().sacrifice_due(), b.level().offer_ids.size(), b.level().draws], [7, 1, 3, 1], "蛮神局 7 级，献祭欠 1 次质变，正摆着 3 张（抽过 1 次）")
	t.eq(b.left(), {"repick_qual": 0, "repick_base": 0, "quals": 1, "regular": 1, "pending": 2}, "改信前欠：质变 1（献祭）、普通 1")
	b.close()
	TOOL.dispose(samples)


static func run_preview(t: TestCase) -> void:
	t.begin("P07-1J · 预览：在另一份副本上真的改信再量；演练本身不动、不抽牌；再点同一位收起；同神、没开放的神拒绝")
	var samples := TOOL.make_samples()
	var p := C.new(_sample(samples, "earth_brute"))
	var lv := p.level()
	var was := C.state_of(p.run())
	var got := p.look(&"brute")
	var info: Dictionary = got["info"]
	t.eq(got["reason"], "", "能预览")
	t.eq(info["lost"], {&"god_earth_rock": 1, &"god_earth_rock_up": 1, &"god_earth_grounded": 2}, "拿掉：磐石、磐石升级、脚踏实地 ×2")
	t.eq(info["kept"], {&"card_hp_flat": 1, &"card_carry": 1, &"card_rest": 1}, "保留三张通用牌")
	t.eq([info["repick_qual"], info["repick_base"], info["regular"]], [2, 2, 0], "补选：质变 2（本体、升级各一）、基础 2（按层数），之后不欠普通")
	t.eq([info["temp_stopped"], (info["items_kept"] as Array).size(), info["items_new"], info["items_gone"]], [[SHIELD], 4, [], []], "圆盾的大地守护停掉；4 件都在，不多不少")
	t.check(bool(info["level_same"]) and bool(info["xp_same"]) and bool(info["altar_same"]) and info["old_offer"] == [] and not bool(info["old_state"]), "等级、经验、神坛用过的状态不变；没有正摆着的牌、没有攒的进度")
	t.eq(C.state_of(p.run()), was, "演练本身一点没动（还是大地、守护还在、没抽牌）")
	t.eq([lv.draws, lv.offer_ids.size()], [0, 0], "预览不抽牌")
	t.eq(p.look(&"brute")["reason"], "hidden", "再点一次收起")
	t.eq(p.shown, &"", "收起后什么也不显示")
	p.look(&"brute")
	p.cancel()
	t.eq([p.shown, p.preview_info], [&"", {}], "取消：预览清掉")
	t.eq(p.look(&"earth")["reason"], C.R_SAME, "改奉现在的神：拒绝")
	t.eq(p.look(&"sun")["reason"], C.R_NOT_TARGET, "没开放的神：拒绝")
	t.eq(p.look(&"")["reason"], C.R_NOT_TARGET, "无信者不是目标")
	t.eq(C.state_of(p.run()), was, "被拒绝的几次也没改任何东西")
	var q := C.new(_sample(samples, "brute_earth"))
	var info2: Dictionary = q.look(&"earth")["info"]
	t.eq([info2["repick_qual"], info2["repick_base"], info2["regular"]], [3, 2, 1], "蛮神局：质变 3（破甲、它的升级、献祭欠的一次）、基础 2，补完照常还欠普通 1")
	t.check((info2["old_offer"] as Array).size() == 3 and bool(info2["old_state"]), "正摆着的三张作废、攒的进度清空（预览说的）")
	t.eq([q.level().offer_ids.size(), q.level().draws, q.level().sacrifice_due()], [3, 1, 1], "预览后演练里正摆着的还在、没再抽、献祭欠的还在")
	t.eq(q.batch()["cards"].size(), 3, "改信前只显示正摆着的，不抽下一批")
	t.eq(q.pick(q.batch()["cards"][0])["reason"], C.R_BEFORE, "改信前不能选")
	var q2 := C.new(_sample(samples, "brute_earth"))
	q2.level().offer_ids.clear()     # owed picks not on display yet
	t.check((q2.batch()["cards"] as Array).is_empty() and q2.level().draws == 1 and q2.level().offer_ids.is_empty(), "欠着选牌、还没摆出来：改信前不抽、不显示")
	q2.close()
	p.close()
	q.close()
	TOOL.dispose(samples)


static func run_convert(t: TestCase) -> void:
	t.begin("P07-1J · 改信：经神坛改奉，一局一次；先质变后基础，逐批归属对；完成后背包同一份、守护已停、通用牌与神坛状态保留；与不看预览直接改的对照局一致")
	var samples := TOOL.make_samples()
	var p := C.new(_sample(samples, "earth_brute"))
	p.look(&"brute")
	p.cancel()
	p.look(&"brute")
	var got := p.confirm(&"brute")
	var lv := p.level()
	t.eq(got["line"], UiText.t("altar.converted") % Names.of(p.run().faith_defs[&"brute"]), "神坛那句：改奉蛮神")
	t.check(p.faith() == &"brute" and p.run().faith_converted and p.converted_to == &"brute", "改奉蛮神，记上这一局改过")
	t.eq([lv.pending(), lv.draws], [4, 0], "欠 4 次，改信本身不抽牌")
	t.eq(p.confirm(&"brute")["reason"], UiText.t("altar.convert_used"), "再确认：神坛原话「这一局已经改过信了」")
	t.eq(p.look(&"earth")["reason"], UiText.t("altar.convert_used"), "改回大地：同样拒绝")
	var kinds: Array = []
	var owners := true
	while not p.finished() and kinds.size() < 8:
		var b := p.batch()
		kinds.append(b["kind"])
		var cards: Array = b["cards"]
		owners = owners and cards.size() == 3 and _all(lv, cards, &"brute", b["kind"] == C.REPICK_QUAL)
		p.pick(cards[0])
	t.eq(kinds, [C.REPICK_QUAL, C.REPICK_QUAL, C.REPICK_BASE, C.REPICK_BASE], "质变 2 批在前，基础 2 批在后")
	t.check(owners, "质变批全是蛮神质变，基础批全是蛮神基础牌，每批 3 张")
	var f := p.final_report()
	t.eq([(f["items_kept"] as Array).size(), f["items_new"], f["items_gone"], f["temp_stopped"]], [4, [], [], [SHIELD]], "同一个背包：4 件都在、没有多给、守护已停")
	t.check(not TempLayers.held(p.run().board.get_item(SHIELD)) and p.run().temp_issued.has(String(TempLayers.EARTH_GUARD)), "守护摘了，次数不退（改信重发不了）")
	t.check(bool(f["level_same"]) and bool(f["xp_same"]) and bool(f["altar_same"]) and p.altar().used.has(p.run().travel.current_id), "等级、经验、这座神坛用过的状态都不变")
	t.eq(f["kept"], {&"card_hp_flat": 1, &"card_carry": 1, &"card_rest": 1}, "通用牌都在")
	t.eq((f["gained"] as Dictionary).keys().size(), 4, "新拿 4 张蛮神的牌")
	t.eq(String(f["refusal"]), UiText.t("altar.convert_used"), "完成后不能改回")
	var seen: Array = []
	var c := C.control(p.source(), &"brute", p.picks, seen)
	t.check(c != null, "对照局：不看预览直接改、选同样的牌")
	if c != null:
		t.eq(seen, p.offered, "逐批候选一样")
		t.eq(LevelModule.of(c).to_dict(), lv.to_dict(), "等级状态一样（拿的牌、抽牌计数、刷新 / 跳过 / 删除次数）")
		t.eq([c.rng.to_dict(), c.wallet.balance], [p.run().rng.to_dict(), p.run().wallet.balance], "局内随机流与钱一样（改信不花钱）")
		t.eq(C.state_of(c), C.state_of(p.run()), "背包与神坛一样")
		c.dispose()
	var q := C.new(_sample(samples, "brute_earth"))
	q.confirm(&"earth")
	var qlv := q.level()
	t.check(not qlv.god_state.has(BruteRagePerk.FLESH_KEY) and qlv.sacrifice_due() == 0, "蛮神攒的进度清空，献祭欠的并进补选")
	var old: Array = q.convert_info["old_offer"]
	var first := q.batch()
	t.check(first["kind"] == C.REPICK_QUAL and first["cards"] != old.map(func(s) -> StringName: return StringName(String(s))), "原来摆着的作废，这一批是新抽的大地质变")
	var kinds2 := [first["kind"]] + _redraw(q).slice(1)
	t.eq(kinds2, [C.REPICK_QUAL, C.REPICK_QUAL, C.REPICK_QUAL, C.REPICK_BASE, C.REPICK_BASE, C.NORMAL], "质变 3、基础 2，然后才是原来欠的那次普通选牌（没被吞掉）")
	t.check(q.finished() and q.level().count_of(TOOL.GENERIC_CARDS[0]) == 1, "补完；通用牌还在")
	var seen2: Array = []
	var c2 := C.control(q.source(), &"earth", q.picks, seen2)
	t.check(c2 != null and seen2 == q.offered and LevelModule.of(c2).to_dict() == qlv.to_dict() and c2.rng.to_dict() == q.run().rng.to_dict(), "蛮神改大地也和对照局一致")
	if c2 != null:
		c2.dispose()
	p.close()
	q.close()
	TOOL.dispose(samples)


static func run_faithless(t: TestCase) -> void:
	t.begin("P07-1J · 无信者：质变位没有神的质变牌，改从通用牌里选一张；不能改信（神坛原话），也从来不是别人的改信目标")
	var samples := TOOL.make_samples()
	var p := C.new(_sample(samples, "faithless"))
	var b := p.batch()
	t.eq(b["kind"], C.GENERIC, "开局那次质变位改出通用牌")
	t.check(_all(p.level(), b["cards"], &"", false) and (b["cards"] as Array).size() == 3, "三张都是通用牌")
	t.eq([p.refusal(), p.why_not(&"earth"), p.confirm(&"brute")["reason"]], [UiText.t("altar.no_faith"), UiText.t("altar.no_faith"), UiText.t("altar.no_faith")], "不能改信：没有激活的信仰")
	t.check(not p.waiting(), "这局没得改，选牌照常")
	var cid: StringName = b["cards"][0]
	t.eq(p.pick(cid)["reason"], "", "选一张通用牌")
	t.eq([p.level().count_of(cid), p.level().pending(), p.faith()], [1, 0, &""], "拿到了、不欠了、还是无信者")
	var never := true
	for s in samples:
		never = never and not AltarModule.of(s["run"]).convert_targets().has(&"")
	t.check(never, "七份样例的改信目标里都没有无信者")
	p.close()
	TOOL.dispose(samples)


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-1J · 不能改的四种：没开放、只开了一座、不在图上、本局改过；神坛原话，确认什么也不改；用过的神坛照样能改")
	var samples := TOOL.make_samples()
	for k in ["closed", "only_one", "locked", "converted"]:
		var p := C.new(_sample(samples, k))
		var was := C.state_of(p.run())
		var why := String(p.confirm(&"brute")["reason"])
		t.eq(why, p.refusal(), "%s：确认被拒，原因就是神坛的话（%s）" % [k, why])
		t.check(why != "" and C.state_of(p.run()) == was and p.converted_to == &"", "%s：什么也没改" % k)
		p.close()
	var e := C.new(_sample(samples, "earth_brute"))
	t.check(not e.altar().is_open() and e.refusal() == "", "这座神坛献祭过（关了），改信照样可以")
	e.confirm(&"brute")
	t.check(e.faith() == &"brute" and e.altar().used.has(e.run().travel.current_id) and e.altar().used.size() == 1, "改完神坛还是用过的那一处，不多不少")
	e.close()
	TOOL.dispose(samples)


static func run_retry_close(t: TestCase) -> void:
	t.begin("P07-1J · 重练回到样例原样（没改信、正摆着的还在）；关闭后什么都不能做")
	var samples := TOOL.make_samples()
	var p := C.new(_sample(samples, "brute_earth"))
	var fresh := C.state_of(p.run())
	p.confirm(&"earth")
	_redraw(p)
	t.check(p.finished(), "改完、补完")
	p.retry()
	t.eq(C.state_of(p.run()), fresh, "重练：和刚打开时一样")
	t.eq([p.converted_to, p.picks.size(), p.convert_info, p.waiting()], [&"", 0, {}, true], "重练：没改信、没选过")
	p.confirm(&"earth")
	t.eq(p.faith(), &"earth", "重练后可以再改一次")
	p.close()
	t.check(p.is_closed() and p.run() == null, "关闭：演练丢掉")
	t.eq([p.look(&"brute")["reason"], p.confirm(&"brute")["reason"], p.pick(&"god_earth_rock")["reason"]], [C.R_CLOSED, C.R_CLOSED, C.R_CLOSED], "关闭后预览、确认、选牌都拒绝")
	TOOL.dispose(samples)


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-1J · 隔离：七份样例各走一遍（预览、取消、改信、补完、重练、关闭）后，样例局、物品编号计数器、全局随机流都不变")
	var samples := TOOL.make_samples()
	var snap := TOOL.snapshot(samples)
	var uid0 := ItemInstance._next_uid
	seed(9191)
	var r0 := randi()
	seed(9191)
	for s in samples:
		var p := C.new(s)
		for god in p.targets():
			p.look(god)
			p.cancel()
			p.confirm(god)
		_redraw(p)
		p.retry()
		p.close()
	t.eq(TOOL.snapshot(samples), snap, "样例局（整份存档形式）不变")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	TOOL.dispose(samples)
