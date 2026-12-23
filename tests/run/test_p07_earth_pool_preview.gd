## P07-1H earth card pool preview (core, [P07EarthPoolPreview]): per sample the default pools match
## LevelModule.eligible (no hardcoded counts); each option removes only its own id; protected and
## not-drawable rows say why; the draft (one card, pick / again / replace / restore / rebind / close);
## categories: generic, hidden, qual, taken, upgrade, excludes (in-memory rules overlay, restored),
## prerequisite, run-removed vs draft, old id, last earth card, too few candidates, guaranteed, forced,
## faith change, faithless; same-seed control run (next normal and qual offers, reroll / removal
## counts, save, random streams). Samples come from tools/p07/earth_pool.gd.
extends RefCounted

const P := preload("res://tools/p07/earth_pool.gd")
const S := preload("res://core/run/faith/p07_earth_pool_preview.gd")
const OLD_ID := &"god_earth_retired"
const COMPRESS := &"god_earth_compress"
const REFINE := &"god_earth_refine"
const DIG := &"god_earth_dig"
const CAMP := &"god_earth_camp"
const VITAL := &"god_earth_vital"
const ROCK := &"god_earth_rock"
const ROCK_UP := &"god_earth_rock_up"
const PILLAR_SKY := &"god_earth_pillar_sky"
const GENERIC := &"card_hp_flat"


## Everything the preview must not write, as one string
static func _snap(run: RunState) -> String:
	return JSON.stringify([LevelModule.of(run).to_dict(), run.rng.to_dict(), run.run_seed, run.selected_faith])


## Independent default pools: {normal, qual} straight from eligible / is_qual / god_of
static func _pools(lv: LevelModule) -> Dictionary:
	var r := lv.rules()
	var normal: Array = []
	var quals: Array = []
	var generic: Array = []
	for cid in r.card_ids():
		if not lv.eligible(cid):
			continue
		if r.is_qual(cid):
			quals.append(cid)
		else:
			normal.append(cid)
			if r.god_of(cid) == &"":
				generic.append(cid)
	return {"normal": normal, "qual": quals if lv.has_qual_pool() else generic}


static func _row(s: Dictionary, cid: StringName) -> Dictionary:
	for row in s["rows"]:
		if StringName(row["id"]) == cid:
			return row
	return {}


## [state, reason] of a row
static func _sr(s: Dictionary, cid: StringName) -> Array:
	var row := _row(s, cid)
	return [String(row.get("state", "?")), String(row.get("reason", "?"))]


## Option [param cid] removes only itself; qual pool and cards shown per pick unchanged
static func _only(p: Dictionary, cid: StringName) -> bool:
	var before: Array = p["before"]
	var want := before.filter(func(c): return c != cid)
	return String(p["reason"]) == S.R_PREVIEW and p["gone"] == [cid] and (p["added"] as Array).is_empty() \
		and p["after"] == want and p["qual_after"] == p["qual_before"] and int(p["shown_after"]) == int(p["shown_before"]) \
		and before.size() == want.size() + 1


static func run_samples(t: TestCase) -> void:
	t.begin("P07-1H · 逐样例：默认可抽与 eligible 一致（不写死张数）；每张可排除的牌只少掉自己；受保护 / 抽不到的有原因、不改可抽；奉别的神、无信者保持默认")
	for state in P.STATES:
		var run: RunState = P.make(state)
		if run == null:
			t.check(false, "%s：开局" % state)
			continue
		var lv := LevelModule.of(run)
		var r := lv.rules()
		var before := _snap(run)
		var s := S.survey(lv)
		var want := _pools(lv)
		t.eq(s["normal"], want["normal"], "%s：普通选牌可抽 = 牌表里 eligible 的非质变牌（%d 张）" % [state, (want["normal"] as Array).size()])
		t.eq(s["qual"], want["qual"], "%s：质变位可抽 = %s" % [state, "神的质变牌" if lv.has_qual_pool() else "通用牌"])
		t.eq(s["generic"], EarthPool.generic_ids(lv), "%s：通用牌 = EarthPool.generic_ids" % state)
		t.eq(int(s["choices"]), r.choices, "%s：每次摆的张数取牌表" % state)
		var bad: Array = []
		for cid in EarthPool.ids(r):
			var row := _row(s, cid)
			var why := EarthPool.why_not(lv, cid)
			if (String(row["state"]) == S.UNAVAILABLE) != (why != ""):
				bad.append("state:" + String(cid))
			if why != "" and String(row["reason"]) != why:
				bad.append("why:" + String(cid))
			if String(row["state"]) == S.OPTION and (r.is_qual(cid) or String(row["reason"]) != ""):
				bad.append("option:" + String(cid))
		t.eq(bad, [], "%s：每张大地牌的状态与 eligible 一致，抽不到的原因 = EarthPool.why_not，质变不可排除" % state)
		var wrong: Array = []
		for cid in s["options"]:
			if not _only(S.preview(lv, cid), cid):
				wrong.append(cid)
		t.eq(wrong, [], "%s：%d 张可排除的牌，每张只少掉自己（期望 = 默认减它；没有新增；质变位、每次摆的张数不变）" % [state, (s["options"] as Array).size()])
		var moved: Array = []
		for row in s["rows"]:
			if String(row["state"]) == S.OPTION:
				continue
			var p := S.preview(lv, StringName(row["id"]))
			if p["after"] != p["before"] or not (p["gone"] as Array).is_empty() or String(p["reason"]) == S.R_PREVIEW:
				moved.append(row["id"])
		t.eq(moved, [], "%s：受保护和抽不到的牌点了也不改可抽范围" % state)
		var empty := S.preview(lv, &"")
		t.eq([empty["reason"], empty["after"]], [S.R_DEFAULT, s["normal"]], "%s：没有草稿 = 默认" % state)
		match state:
			"default":
				t.eq([_sr(s, COMPRESS), _row(s, COMPRESS)["needed_by"], _sr(s, REFINE)], [[S.PROTECTED, S.P_PREREQ], [REFINE], [S.UNAVAILABLE, "after:god_earth_compress"]],
					"默认：压缩受保护（提炼还要它当前置）、提炼抽不到（要先拿压缩）—— 前置没满足和被草稿排除是两回事")
				t.eq([_sr(s, ROCK), _sr(s, ROCK_UP), _sr(s, &"god_earth_select_0")], [[S.PROTECTED, S.P_QUAL], [S.UNAVAILABLE, "base:god_earth_rock"], [S.UNAVAILABLE, "hidden"]],
					"默认：关键质变受保护、升级版要原牌、隐藏牌抽不到")
			"prereq":
				t.eq([_sr(s, COMPRESS), _sr(s, REFINE), _sr(s, ROCK_UP), _sr(s, PILLAR_SKY)],
					[[S.UNAVAILABLE, "taken"], [S.OPTION, ""], [S.PROTECTED, S.P_UPGRADE], [S.OPTION, ""]],
					"前置已拿：压缩拿过、提炼和擎天一柱可排除、升级版受保护")
			"all_quals":
				t.eq([_sr(s, COMPRESS), _sr(s, ROCK_UP), lv.has_qual_pool(), s["qual"] == s["generic"]],
					[[S.PROTECTED, S.P_PREREQ], [S.UNAVAILABLE, "taken"], false, true], "质变拿完：压缩仍受保护、升级版拿过、质变位改出通用牌")
		if state in ["brute", "faithless"]:
			t.eq([s["earth"], s["note"], s["options"]], [false, S.N_NOT_EARTH, []], "%s：不是大地之神，没有可排除的牌，保持默认" % state)
			t.eq(S.preview(lv, DIG)["reason"], S.R_UNAVAILABLE, "%s：点大地牌 = 抽不到（奉的不是大地之神）" % state)
		else:
			t.check(bool(s["earth"]) and String(s["note"]) == "" and not (s["options"] as Array).is_empty(), "%s：奉大地之神，有可排除的牌" % state)
		t.eq([S.preview(lv, GENERIC)["reason"], S.preview(lv, OLD_ID)["reason"]], [S.R_NOT_EARTH_CARD, S.R_UNKNOWN], "%s：通用牌不在可排除范围；旧编号认不出" % state)
		t.eq(_snap(run), before, "%s：预览没写这一局（选牌状态、抽牌计数、移除、重选次数、随机流）" % state)
		run.dispose()
	t.check(EarthPool.BAN_SCOPE.is_empty(), "出征前 BAN 可写范围仍为空")


static func run_draft(t: TestCase) -> void:
	t.begin("P07-1H · 草稿：点一下预览、再点取消、点另一张替换（最多一张）；拒绝时草稿不变；恢复默认得到同一份；换样例重新校验，失效的丢掉、不挪到别的牌；关掉即销毁")
	var runs: Array[RunState] = []
	var lvs: Array[LevelModule] = []
	for state in ["default", "prereq", "all_quals"]:
		var one: RunState = P.make(state)
		runs.append(one)
		lvs.append(LevelModule.of(one))
	var snaps: Array[String] = []
	for one in runs:
		snaps.append(_snap(one))
	var d := S.Draft.new(lvs[0])
	var opts: Array = d.info["options"]
	var a: StringName = opts[0]
	var b: StringName = opts[1]
	var default_after: Array = d.result()["after"]
	t.eq([d.ban, S.LIMIT], [&"", 1], "开窗时没有草稿，这一轮最多排除 1 张")
	t.eq(d.pick(a)["reason"], S.R_PREVIEW, "点 %s：预览" % a)
	t.check(d.ban == a and _only(d.result(), a), "草稿只排除 %s" % a)
	t.eq([d.pick(a)["reason"], d.ban], [S.R_DEFAULT, &""], "再点一次：取消")
	t.eq(d.result()["after"], default_after, "取消后可抽与默认完全一样")
	d.pick(a)
	t.eq([d.pick(b)["reason"], d.ban], [S.R_PREVIEW, b], "点另一张：替换，草稿只剩 %s" % b)
	t.check(_only(d.result(), b) and (d.result()["after"] as Array).has(a), "%s 回到可抽" % a)
	var got := d.pick(COMPRESS)
	t.eq([got["reason"], got["why"], d.ban], [S.R_PROTECTED, S.P_PREREQ, b], "点压缩：受保护（提炼还要它），草稿不变")
	t.eq([d.pick(OLD_ID)["reason"], d.ban], [S.R_UNKNOWN, b], "旧编号：认不出，草稿不变")
	t.eq([d.pick(&"god_earth_select_0")["reason"], d.ban], [S.R_UNAVAILABLE, b], "隐藏牌：抽不到，草稿不变")
	t.eq([d.pick(GENERIC)["reason"], d.ban], [S.R_NOT_EARTH_CARD, b], "通用牌：不在可排除范围，草稿不变")
	t.eq([d.pick(ROCK)["reason"], d.ban], [S.R_PROTECTED, b], "关键质变：受保护，草稿不变")
	d.clear()
	t.eq([d.ban, d.result()["after"]], [&"", default_after], "恢复默认：同一份可抽")
	# switch samples
	d.pick(b)
	t.eq([d.rebind(lvs[1]), d.ban], [&"", b], "换到前置已拿：%s 在那里也可排除，保留" % b)
	t.check(_only(d.result(), b), "换样例后按新样例重算，仍只少 %s" % b)
	t.eq([d.pick(REFINE)["reason"], d.ban], [S.R_PREVIEW, REFINE], "前置已拿：提炼可排除")
	t.eq([d.rebind(lvs[2]), d.ban], [REFINE, &""], "换到质变拿完：提炼在那里抽不到，草稿丢掉、恢复默认")
	t.eq(d.result()["after"], S.survey(lvs[2])["normal"], "丢掉后就是那份样例的默认，没挪到别的牌")
	d.ban = OLD_ID     # an old draft carried over from somewhere
	t.eq([d.rebind(lvs[0]), d.ban], [OLD_ID, &""], "带着旧编号换样例：丢掉，不套到别的牌上")
	d.ban = COMPRESS
	t.eq([d.rebind(lvs[0]), d.ban], [COMPRESS, &""], "带着受保护的牌换样例：同样丢掉")
	d.pick(a)
	d.close()
	t.eq([d.is_closed(), d.ban, d.lv, d.info, d.result()], [true, &"", null, {}, {}], "关掉：草稿销毁")
	t.eq(d.pick(b)["reason"], S.R_UNAVAILABLE, "关掉以后点不了")
	var same := true
	for i in runs.size():
		same = same and _snap(runs[i]) == snaps[i]
	t.check(same, "三份样例一个字都没改")
	for one in runs:
		one.dispose()


static func run_categories(t: TestCase) -> void:
	t.begin("P07-1H · 分类：本局已移除 vs 草稿排除、互斥（内存规则覆盖、用完还原）、保底、必定、只剩一张大地牌、候选不足、改信重选、无信者")
	var r := LevelRules.load_rules()
	var keep_cards := r.cards.duplicate(true)
	var keep_choices := r.choices
	# run-removed vs draft
	var run: RunState = P.make("default")
	var lv := LevelModule.of(run)
	lv.removed.append(String(DIG))
	var s := S.survey(lv)
	t.eq(_sr(s, DIG), [S.UNAVAILABLE, "removed"], "本局已移除的牌：抽不到（removed）")
	t.eq(S.preview(lv, DIG)["reason"], S.R_UNAVAILABLE, "本局已移除的牌不能再当草稿")
	var d := S.Draft.new(lv)
	d.pick(CAMP)
	t.check(not lv.removed.has(String(CAMP)) and _sr(S.survey(lv), CAMP) == [S.OPTION, ""], "草稿排除的牌没写进本局移除，仍是可排除")
	t.eq(lv.removed, [String(DIG)] as Array[String], "本局移除只有原来那一张")
	d.close()
	run.dispose()
	# excludes overlay (no earth card has one)
	run = P.make("default")
	lv = LevelModule.of(run)
	(r.cards[String(DIG)] as Dictionary)["excludes"] = [String(CAMP)]
	s = S.survey(lv)
	t.check(_sr(s, DIG) == [S.OPTION, ""] and _only(S.preview(lv, CAMP), CAMP), "覆盖层：发掘与驻扎互斥，都没拿时两张都可排除，排除驻扎只少驻扎")
	lv.taken[String(CAMP)] = 1
	s = S.survey(lv)
	t.eq(_sr(s, DIG), [S.UNAVAILABLE, "excluded_by:god_earth_camp"], "覆盖层：拿了驻扎，发掘因互斥抽不到")
	t.eq(_sr(s, CAMP), [S.OPTION, ""], "驻扎能拿多张，拿过仍可排除")
	r.cards = keep_cards.duplicate(true)
	t.eq(_sr(S.survey(lv), DIG), [S.OPTION, ""], "覆盖层还原：发掘回到可排除")
	run.dispose()
	# guaranteed overlay
	run = P.make("default")
	lv = LevelModule.of(run)
	(r.cards[String(DIG)] as Dictionary)["guaranteed_by"] = String(CAMP)
	t.eq(_sr(S.survey(lv), DIG), [S.OPTION, ""], "覆盖层：保底来源没拿时不保护")
	lv.taken[String(CAMP)] = 1
	t.eq(_sr(S.survey(lv), DIG), [S.PROTECTED, S.P_GUARANTEED], "覆盖层：拿了保底来源，这类牌受保护")
	r.cards = keep_cards.duplicate(true)
	run.dispose()
	# forced overlay
	run = P.make("default")
	lv = LevelModule.of(run)
	(r.cards[String(ROCK)] as Dictionary)["forces_next"] = true
	lv.taken[String(ROCK)] = 1
	t.eq([lv.forced_next(), _sr(S.survey(lv), ROCK_UP)], [ROCK_UP, [S.PROTECTED, S.P_FORCED]], "覆盖层：下一次质变位必定是磐石升级，它受保护（写「必定」）")
	r.cards = keep_cards.duplicate(true)
	run.dispose()
	# only one earth normal card left
	run = P.make("default")
	lv = LevelModule.of(run)
	for cid in EarthPool.ids(r):
		if cid != VITAL and not r.is_qual(cid) and lv.eligible(cid):
			lv.removed.append(String(cid))
	s = S.survey(lv)
	t.eq([_sr(s, VITAL), s["options"], s["note"]], [[S.PROTECTED, S.P_LAST], [], S.N_NONE], "只剩一张大地普通牌：它受保护，没有可排除的，保持默认")
	run.dispose()
	# too few candidates for the cards shown per pick
	run = P.make("default")
	lv = LevelModule.of(run)
	var normal_n := (S.survey(lv)["normal"] as Array).size()
	r.choices = normal_n
	s = S.survey(lv)
	var all_short := true
	for row in s["rows"]:
		if String(row["state"]) == S.PROTECTED and String(row["pool"]) == "normal" and String(row["reason"]) != S.P_PREREQ:
			all_short = all_short and String(row["reason"]) == S.P_SHORT
	t.check(all_short and (s["options"] as Array).is_empty() and String(s["note"]) == S.N_NONE, "每次摆 %d 张、正好只有 %d 张可抽：排除任何一张都摆不满，全部受保护" % [normal_n, normal_n])
	var p := S.preview(lv, DIG)
	t.eq([p["reason"], p["why"], p["after"] == p["before"]], [S.R_PROTECTED, S.P_SHORT, true], "点了也保持默认")
	r.choices = normal_n - 1
	t.check(_only(S.preview(lv, DIG), DIG), "少摆一张时：又可以排除")
	r.choices = keep_choices
	run.dispose()
	# faith change
	run = P.make("brute")
	lv = LevelModule.of(run)
	for cid in [&"god_brute_damage", &"god_brute_armor"]:
		lv.taken[String(cid)] = 1
	run.selected_faith = &"earth"
	lv.convert_faith(&"brute", &"earth")
	s = S.survey(lv)
	var all_repick := lv.repicks_left() > 0
	for row in s["rows"]:
		if String(row["state"]) != S.UNAVAILABLE:
			all_repick = all_repick and String(row["reason"]) == S.P_REPICK
	t.check(all_repick and (s["options"] as Array).is_empty() and String(s["note"]) == S.N_NONE, "改信成大地、重选还没选完：能抽的大地牌全部受保护，保持默认")
	run.dispose()
	# faithless
	run = P.make("faithless")
	lv = LevelModule.of(run)
	d = S.Draft.new(lv)
	t.eq([d.pick(DIG)["reason"], d.ban, d.info["note"]], [S.R_UNAVAILABLE, &"", S.N_NOT_EARTH], "无信者：点大地牌抽不到，保持默认")
	run.dispose()
	t.eq([JSON.stringify(r.cards) == JSON.stringify(keep_cards), r.choices], [true, keep_choices], "牌表覆盖层全部还原")


static func run_control(t: TestCase) -> void:
	t.begin("P07-1H · 同种子对照：一局开着预览、点满所有草稿、换样例，另一局从没开过；下一次质变位与普通选牌、重选 / 移除次数、存档、随机流全都一样")
	var a: RunState = P.make("default")
	var b: RunState = P.make("default")
	var other: RunState = P.make("prereq")
	var la := LevelModule.of(a)
	var lb := LevelModule.of(b)
	t.eq(_snap(a), _snap(b), "两局同种子、开局一样")
	seed(4242)
	var d := S.Draft.new(la)
	for cid in d.info["options"]:
		d.pick(cid)
		S.preview(la, cid)
	for cid in EarthPool.ids(la.rules()):
		d.pick(cid)
	d.pick(OLD_ID)
	d.clear()
	d.rebind(LevelModule.of(other))
	d.pick(REFINE)
	d.rebind(la)
	d.close()
	var ra := randi()
	seed(4242)
	var rb := randi()
	t.eq(ra, rb, "全局随机流没动")
	t.eq(_snap(a), _snap(b), "存档、抽牌计数、随机流与对照局一样")
	t.eq([la.draws, la.rerolls_used, la.removals_used, la.removed, la.repicks_left()], [lb.draws, lb.rerolls_used, lb.removals_used, lb.removed, lb.repicks_left()],
		"抽牌计数、重选 / 移除次数、本局移除、改信重选与对照局一样")
	var qa := la.offer()
	var qb := lb.offer()
	t.check(la.current_pick().get("qual", false) and qa == qb and not qa.is_empty(), "下一次（开局质变位）出的牌一样：%s" % [qa])
	la.pick(0)
	lb.pick(0)
	la.gain(float(la.rules().cost_at(1)), LevelModule.SRC_EVENT)
	lb.gain(float(lb.rules().cost_at(1)), LevelModule.SRC_EVENT)
	var na := la.offer()
	var nb := lb.offer()
	t.check(not la.current_pick().get("qual", true) and na == nb and not na.is_empty(), "下一次普通选牌出的牌一样：%s" % [na])
	var ok_a := la.reroll()
	var ok_b := lb.reroll()
	t.eq([ok_a, la.rerolls_used, la.removals_used], [ok_b, lb.rerolls_used, lb.removals_used], "重选（开没开都一样）结果与重选、移除次数一样")
	t.eq(la.offer(), lb.offer(), "之后出的牌也一样")
	t.eq(_snap(a), _snap(b), "选牌之后两局仍一模一样")
	t.check(EarthPool.BAN_SCOPE.is_empty(), "出征前 BAN 可写范围仍为空")
	for one in [a, b, other]:
		one.dispose()
