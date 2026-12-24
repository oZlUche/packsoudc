## P07-1Q keep one earth card away for a whole practice trip (core, [P07EarthPoolPlan]): the departure
## list (options / protected prerequisite) and the preference check (unknown, duplicate, over the limit,
## another god's card, a generic card, a qual card, protected, a draft for another god: dropped with a
## note); three same-seed trips of several batches with real picks (no plan / the card shows by default /
## the card needs another card first, so it crosses an eligibility change), each batch against the same
## state dealt without the plan; save / load (the trip as it was, the draft not re-read, the next
## departure takes the new draft); counter examples (definition changed, prerequisite, short pool, last
## earth card, guaranteed, faith change with repicks, an earth repick); refusals; the sample, the card
## table, the global random stream, the uid counter and user:// untouched, the run's own removals and
## reroll counts never used. Samples and the pick policy come from tools/p07/earth_pool_plan.gd.
extends RefCounted

const TOOL := preload("res://tools/p07/earth_pool_plan.gd")
const L1 := preload("res://tools/p07/earth_pool_draw.gd")
const PLAN := preload("res://core/run/faith/p07_earth_pool_plan.gd")


static func _snap(run: RunState) -> String:
	return JSON.stringify([LevelModule.of(run).to_dict(), run.rng.to_dict(), run.run_seed, run.selected_faith, run.faith_rerolls])


static func _rules_sig(r: LevelRules) -> String:
	return JSON.stringify([r.cards, r.choices])


## A trip on [param shaped] ([param trip_dict] = a saved trip put in place of the departure one), [param n]
## batches by the tool's policy without rerolls. [session, controls]; the caller closes the session
static func _trip(shaped: RunState, prefs: Dictionary, n: int, trip_dict: Variant = null) -> Array:
	var s := PLAN.new(shaped, prefs)
	s.depart()
	if trip_dict != null:
		var d := s.save()
		d["trip"] = JSON.stringify(trip_dict)
		s.load_save(d)
	var controls := TOOL.play(s, n, -1)
	return [s, controls]


static func _all_same(s: P07EarthPoolPlan, controls: Array[Dictionary]) -> bool:
	for c in TOOL.compare(s, controls):
		if not (c["same_dealt"] and c["same_draws"] and c["same_left"]):
			return false
	return not controls.is_empty()


static func _states(s: P07EarthPoolPlan) -> Array[String]:
	var out: Array[String] = []
	for row in s.trip.batches:
		out.append("%s/%s" % [row["state"], row["reason"]])
	return out


static func _saved_trip(ban: String) -> Dictionary:
	return {"v": PLAN.Trip.VERSION, "god": "earth", "ban": ban, "notes": [], "left": false, "batches": []}


static func run_prep(t: TestCase) -> void:
	t.begin("P07-1Q · 出发页清单与偏好校验：可暂避 / 受保护（前置），未知、重复、超上限、他神牌、通用牌、质变牌、受保护、非大地开局一律回退并提示")
	var src := TOOL.make_sample()
	t.check(src != null, "样例开得出来")
	if src == null:
		return
	var r := LevelModule.of(src).rules()
	var sig := _rules_sig(r)
	var rows := PLAN.prep_rows(r)
	var opts := PLAN.options(r)
	t.check(opts.size() > 0 and opts.size() < rows.size(), "清单里有可暂避的，也有受保护的（张数运行时读）")
	t.check(opts.has(TOOL.HIT) and opts.has(TOOL.MISS) and opts.has(TOOL.NEXT), "三组用到的牌都是可暂避项")
	var guarded := rows.filter(func(row): return String(row["state"]) == PLAN.PROTECTED)
	var ok_guard := not guarded.is_empty()
	for row in guarded:
		ok_guard = ok_guard and String(row["reason"]) == PLAN.S_PREREQ and not (row["needed_by"] as Array).is_empty()
		for other in row["needed_by"]:
			var c := r.card(other)
			ok_guard = ok_guard and (String(c.get("after", "")) == String(row["id"]) or String(c.get("upgrade_of", "")) == String(row["id"]))
	t.check(ok_guard, "受保护的都是别的大地牌的前置，并写明被谁需要")
	t.check(rows.any(func(row): return StringName(row["id"]) == &"god_earth_compress" and String(row["state"]) == PLAN.PROTECTED), "压实是凝练的前置，受保护")
	var ok_rows := true
	for row in rows:
		var g := EarthPool.group_of(r, row["id"])
		ok_rows = ok_rows and r.god_of(row["id"]) == PLAN.GOD and (g == "base" or g == "once")
	t.check(ok_rows, "清单只列大地普通牌（基础 / 一次性），不列质变、升级、隐藏牌")
	# ids found at run time
	var generic := &""
	var other_god := &""
	for cid in r.cards:
		var god := r.god_of(StringName(cid))
		if generic == &"" and god == &"" and not r.card(StringName(cid)).is_empty():
			generic = StringName(cid)
		if other_god == &"" and god != &"" and god != PLAN.GOD:
			other_god = StringName(cid)
	var qual := &""
	for cid in EarthPool.ids(r):
		var g := EarthPool.group_of(r, cid)
		if qual == &"" and g != "base" and g != "once":
			qual = cid
	t.check(generic != &"" and other_god != &"" and qual != &"", "运行时找到了通用牌、他神牌、大地非普通牌各一张")
	var cases := [
		[[TOOL.HIT], [TOOL.HIT], []],
		[[], [], []],
		[[TOOL.OLD_ID], [], [PLAN.N_UNKNOWN]],
		[[TOOL.HIT, TOOL.HIT], [TOOL.HIT], [PLAN.N_DUPLICATE]],
		[[TOOL.HIT, TOOL.NEXT], [TOOL.HIT], [PLAN.N_OVER]],
		[[generic], [], [PLAN.N_NOT_EARTH_CARD]],
		[[other_god], [], [PLAN.N_NOT_EARTH_CARD]],
		[[qual], [], [PLAN.N_NOT_NORMAL]],
		[[&"god_earth_compress"], [], [PLAN.N_PROTECTED]],
		[[&"", TOOL.NEXT], [TOOL.NEXT], [PLAN.N_UNKNOWN]],
		[[TOOL.OLD_ID, &"god_earth_compress", TOOL.NEXT, TOOL.HIT], [TOOL.NEXT], [PLAN.N_UNKNOWN, PLAN.N_PROTECTED, PLAN.N_OVER]],
	]
	for c in cases:
		var got := PLAN.sanitize(PLAN.GOD, c[0], r)
		var whys: Array = (got["notes"] as Array).map(func(n): return String(n["why"]))
		t.eq([Array(got["ban"]).map(func(x): return String(x)), whys], [Array(c[1]).map(func(x): return String(x)), c[2]], "偏好 %s → 保留 %s，提示 %s" % [str(c[0]), str(c[1]), str(c[2])])
	var other := PLAN.sanitize(&"brute", [TOOL.HIT], r)
	t.check((other["ban"] as Array).is_empty() and String(other["notes"][0]["why"]) == PLAN.N_NOT_EARTH, "别的神没有暂避：提示，不生效")
	var tp := PLAN.Trip.begin({"earth": [String(TOOL.HIT)]}, &"brute", r)
	t.check(tp.ban == &"" and tp.notes.size() == 1 and String(tp.notes[0]["why"]) == PLAN.N_NOT_EARTH, "开局不是大地：大地草稿不带进这一趟，有提示")
	var weird := PLAN.Trip.begin({"earth": "god_earth_thick"}, PLAN.GOD, r)
	t.check(weird.ban == &"" and weird.notes.is_empty(), "偏好格式不对（不是列表）：按默认，不出错")
	# the session's draft: click another = replace, the same = cancel, protected / unknown refused
	var s := PLAN.new(src)
	t.eq(s.draft(), &"", "默认没有草稿")
	t.eq(s.choose(TOOL.HIT)["reason"], "", "点一张可暂避的：成为草稿")
	t.eq(s.choose(TOOL.NEXT), {"reason": "", "cancelled": false}, "点另一张：替换")
	t.eq(s.draft(), TOOL.NEXT, "草稿换成后点的那张")
	t.eq(s.choose(TOOL.NEXT), {"reason": "", "cancelled": true}, "再点同一张：取消")
	t.eq(s.draft(), &"", "取消后回到默认")
	t.eq(s.choose(&"god_earth_compress")["reason"], PLAN.N_PROTECTED, "受保护的点不上")
	t.eq(s.choose(TOOL.OLD_ID)["reason"], PLAN.N_UNKNOWN, "不认识的点不上")
	t.eq(s.draft(), &"", "点不上的不改草稿")
	s.choose(TOOL.HIT)
	s.restore_default()
	t.eq(s.draft(), &"", "恢复默认")
	t.check(s.run == null and LevelModule.of(src).draws == 0 and LevelModule.of(src).offer_ids.is_empty(), "看清单、改草稿不发牌，也不出发")
	s.close()
	t.eq(_rules_sig(r), sig, "牌表没动")
	src.dispose()


static func run_groups(t: TestCase) -> void:
	t.begin("P07-1Q · 同种子三组整趟（无配置 / 命中 / 未命中），真实拿牌推进到后面的普通批次并跨过资格变化；每批和同一状态的默认原局对照")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例开得出来")
		return
	var before := _snap(src)
	var uid := ItemInstance._next_uid
	seed(1616)
	var r0 := randi()
	seed(1616)
	var files := L1.user_files()
	var out := {}
	for key in TOOL.GROUPS:
		var g := TOOL.group(src, TOOL.prefs_of(key), TOOL.BATCHES)
		out[key] = g
		var s: P07EarthPoolPlan = g[0]
		t.eq(s.trip.batches.size(), TOOL.BATCHES, "组 %s：%d 批都发了" % [key, TOOL.BATCHES])
		t.check(s.trip.batches.all(func(row): return String(row["picked"]) != ""), "组 %s：每批都真的拿了牌" % key)
		t.check(s.trip.batches.filter(func(row): return String(row["kind"]) == PLAN.K_NORMAL).size() >= 3, "组 %s：至少三批普通选牌" % key)
		var cmp := TOOL.compare(s, g[1])
		t.check(cmp.all(func(c): return c["same_draws"] and c["same_left"]), "组 %s：每批抽牌计数、剩余重选和默认原局一样" % key)
		t.check(cmp.all(func(c): return c["plan_absent"]), "组 %s：生效的批次（首发和重选后）都没有被暂避的牌" % key)
		var rr: Array = s.trip.batches[TOOL.REROLL_AT]["rerolls"]
		t.check(rr.size() == 1 and int(rr[0]["left"][0]) - 1 == int(rr[0]["left"][1]), "组 %s：第 %d 批重选一次，用的是本局自己的重选次数" % [key, TOOL.REROLL_AT + 1])
		var lv := s.practice_level()
		t.check(lv.removed.is_empty() and lv.removals_used == 0, "组 %s：本局移除列表、禁用次数没有用（暂避不记在那里）" % key)
		t.eq(lv.rerolls_used, 1, "组 %s：重选只用了自己重选的那一次" % key)
	var none: P07EarthPoolPlan = out["none"][0]
	t.check(none.trip.batches.all(func(row): return String(row["state"]) == PLAN.V_DEFAULT), "无配置：每批都是默认")
	t.check(_all_same(none, out["none"][1]), "无配置：每批发牌（含重选后）和默认原局完全一样")
	var hit: P07EarthPoolPlan = out["hit"][0]
	var hit_cmp := TOOL.compare(hit, out["hit"][1])
	var applied := 0
	var landed := 0
	for i in hit.trip.batches.size():
		var row: Dictionary = hit.trip.batches[i]
		var c: Dictionary = out["hit"][1][i]
		if String(row["state"]) == PLAN.V_APPLIED:
			applied += 1
			t.eq(row["excluded"], [String(TOOL.HIT)], "命中组第 %d 批：去掉的就是 %s" % [i + 1, TOOL.HIT])
			if (c["dealt"] as Array).has(String(TOOL.HIT)) or (c["after"] as Array).has(String(TOOL.HIT)):
				landed += 1
		elif String(row["kind"]) == PLAN.K_NORMAL:
			t.check(false, "命中组第 %d 批普通选牌却没有生效：%s" % [i + 1, row["state"]])
		else:
			t.check(String(row["state"]) == PLAN.V_KIND and hit_cmp[i]["same_dealt"], "命中组第 %d 批（%s）保持自己的规则，发牌和默认一样" % [i + 1, row["kind"]])
	t.check(applied >= 3, "命中组：普通批次都生效（%d 批）" % applied)
	t.check(landed >= 1, "命中组：至少一批默认原局会发出 %s（真的命中了，%d 批）" % [TOOL.HIT, landed])
	var miss: P07EarthPoolPlan = out["miss"][0]
	var states := _states(miss)
	var first_miss := -1
	var first_applied := -1
	var compress_at := -1
	for i in miss.trip.batches.size():
		var row: Dictionary = miss.trip.batches[i]
		if String(row["state"]) == PLAN.V_MISS and first_miss < 0:
			first_miss = i
			t.eq(String(row["reason"]), "after:god_earth_compress", "未命中组：%s 要先拿压实（真实资格给的原因）" % TOOL.MISS)
		if String(row["state"]) == PLAN.V_APPLIED and first_applied < 0:
			first_applied = i
		if String(row["picked"]) == "god_earth_compress" and compress_at < 0:
			compress_at = i
		if String(row["state"]) == PLAN.V_MISS:
			t.check(TOOL.compare(miss, out["miss"][1])[i]["same_dealt"], "未命中组第 %d 批：没生效，发牌和默认原局完全一样" % (i + 1))
	t.check(first_miss >= 0 and compress_at >= first_miss and first_applied > compress_at,
		"未命中组跨过资格变化：先未命中，拿到压实以后 %s 进了合法集合，暂避才生效（%s）" % [TOOL.MISS, str(states)])
	if first_applied > 0:
		var legal_before: Array = miss.trip.batches[first_miss]["legal"]
		var legal_after: Array = miss.trip.batches[first_applied]["legal"]
		t.check(not legal_before.has(String(TOOL.MISS)) and legal_after.has(String(TOOL.MISS)), "合法集合在两批之间真的变了（%s 从无到有）" % TOOL.MISS)
	# same seed, same start: the groups only differ where the plan applied
	var hit_first: Array = hit.trip.batches[0]["dealt"]
	t.eq(hit_first, none.trip.batches[0]["dealt"], "三组同种子：开局质变批（不受暂避管）三组一样")
	for key in TOOL.GROUPS:
		(out[key][0] as P07EarthPoolPlan).close()
	t.eq(_snap(src), before, "样例没动")
	t.eq(ItemInstance._next_uid, uid, "物品编号计数没动（拿牌给的物品用演练自己的编号段）")
	t.eq(randi(), r0, "全局随机流没动")
	t.eq(L1.user_files(), files, "user:// 下文件没动")
	src.dispose()


static func run_save_load(t: TestCase) -> void:
	t.begin("P07-1Q · 存读演练快照：当趟照旧（读档不重读偏好），出发后改偏好只影响下趟；读档与不存读的继续每批一样；存档里没有暂避的痕迹")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例开得出来")
		return
	var a := PLAN.new(src, TOOL.prefs_of("hit"))
	a.depart()
	TOOL.play(a, TOOL.SAVE_AT)
	a.choose(TOOL.NEXT)
	t.check(a.draft() == TOOL.NEXT and a.trip.ban == TOOL.HIT, "出发后改草稿：本趟仍暂避 %s" % TOOL.HIT)
	var saved := a.save()
	t.check(String(saved["run"]) != "" and String(saved["trip"]) != "", "存档有两份文本：局和本趟快照")
	var run_d: Variant = JSON.parse_string(String(saved["run"]))
	t.check(not String(saved["run"]).contains(String(TOOL.HIT)) or not JSON.stringify(LevelModule.of(a.run).removed).contains(String(TOOL.HIT)),
		"局存档的移除列表里没有暂避的牌")
	t.check(run_d != null, "局存档是真实存档格式（能解析）")
	var b := PLAN.new(src, {"earth": [String(TOOL.NEXT)]})
	var got := b.load_save(saved)
	t.eq(got["reason"], "", "读档成功")
	t.eq(b.trip.ban, TOOL.HIT, "读回的一趟仍暂避 %s（读档那边草稿是 %s，不重读）" % [TOOL.HIT, TOOL.NEXT])
	t.eq(JSON.stringify(b.trip.to_dict()), JSON.stringify(a.trip.to_dict()), "读回的快照和存时一样（每批记录都在）")
	t.eq(JSON.parse_string(JSON.stringify(LevelModule.of(b.run).to_dict())), JSON.parse_string(JSON.stringify(LevelModule.of(a.run).to_dict())),
		"读回的局状态和存时一样（按存档文本的数值比）")
	TOOL.play(a, TOOL.AFTER_SAVE, -1)
	TOOL.play(b, TOOL.AFTER_SAVE, -1)
	var same := a.trip.batches.size() == b.trip.batches.size()
	for i in mini(a.trip.batches.size(), b.trip.batches.size()):
		same = same and JSON.stringify(a.trip.batches[i]) == JSON.stringify(b.trip.batches[i])
	t.check(same, "读档后再玩 %d 批：和没存读的那趟每批发牌、判定、计数都一样" % TOOL.AFTER_SAVE)
	t.check(b.trip.batches.slice(TOOL.SAVE_AT).any(func(row): return String(row["state"]) == PLAN.V_APPLIED), "读档后暂避照样生效")
	b.depart()
	t.check(b.trip.ban == TOOL.NEXT and b.trip.batches.is_empty(), "重新出发：新的一趟用现在的草稿 %s" % TOOL.NEXT)
	var bad := PLAN.new(src)
	t.eq(bad.load_save({"run": "not a save", "trip": "{}"})["reason"], PLAN.X_BAD_SAVE, "坏的局存档：拒绝")
	var odd := PLAN.new(src)
	odd.depart()
	var d := odd.save()
	d["trip"] = "{broken"
	odd.load_save(d)
	t.check(odd.trip.ban == &"" and String(odd.trip.notes[0]["why"]) == PLAN.N_BAD, "坏的快照：按默认继续，有提示")
	a.close()
	b.close()
	bad.close()
	odd.close()
	src.dispose()


static func run_counters(t: TestCase) -> void:
	t.begin("P07-1Q · 反例：变更定义、前置、短池、最后一张、保底、改信补选、大地补选；暂停只管这一批、不重抽；和默认原局逐批对照")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例开得出来")
		return
	var r := LevelModule.of(src).rules()
	var sig := _rules_sig(r)
	var keep_cards: Dictionary = r.cards.duplicate(true)
	var keep_choices := r.choices
	# definition changed: the saved trip names a card the table no longer has
	var g := _trip(src, {}, 3, _saved_trip(String(TOOL.OLD_ID)))
	var s: P07EarthPoolPlan = g[0]
	t.check(s.trip.ban == &"" and s.trip.notes.any(func(n): return String(n["why"]) == PLAN.N_UNKNOWN), "变更定义：读回时丢掉不认识的牌，有提示")
	t.check(_all_same(s, g[1]) and s.trip.batches.all(func(row): return String(row["state"]) == PLAN.V_DEFAULT), "变更定义：按默认继续，每批和默认原局一样")
	s.close()
	# prerequisite: an old trip keeps Compress away while Refine still needs it
	g = _trip(src, {}, 4, _saved_trip("god_earth_compress"))
	s = g[0]
	var paused := s.trip.batches.filter(func(row): return String(row["state"]) == PLAN.V_PAUSED)
	t.check(not paused.is_empty() and paused.all(func(row): return String(row["reason"]) == P07EarthPoolPreview.P_PREREQ), "前置：压实还被凝练需要，这批暂停（原因 prereq）")
	t.check(_all_same(s, g[1]), "前置：暂停的批次和默认原局完全一样（不重抽）")
	s.close()
	# short pool: a pick shows as many cards as the pool holds
	var short := PLAN.copy_run(src)
	var sl := LevelModule.of(short)
	PLAN.level_up(sl)
	sl.qual_done = 1
	r.choices = (P07EarthPoolPreview.pools_of(sl)["normal"] as Array).size()
	g = _trip(short, TOOL.prefs_of("hit"), 1)
	s = g[0]
	t.eq(_states(s), ["%s/%s" % [PLAN.V_PAUSED, P07EarthPoolPreview.P_SHORT]], "短池（构造：每次摆的张数 = 合法张数）：这批暂停，原因 short_pool")
	t.check(_all_same(s, g[1]), "短池：发牌和默认原局一样")
	s.close()
	r.choices = keep_choices
	short.dispose()
	# last earth card: every other earth normal card already removed in this run
	var last := PLAN.copy_run(src)
	var ll := LevelModule.of(last)
	ll.qual_done = 1
	PLAN.level_up(ll)
	for cid in P07EarthPoolPreview.pools_of(ll)["normal"]:
		if r.god_of(cid) == EarthPool.GOD and cid != TOOL.HIT:
			ll.removed.append(String(cid))
	var removed0 := ll.removed.duplicate()
	g = _trip(last, TOOL.prefs_of("hit"), 2)
	s = g[0]
	t.eq(String(s.trip.batches[0]["state"]) + "/" + String(s.trip.batches[0]["reason"]), PLAN.V_PAUSED + "/" + P07EarthPoolPreview.P_LAST, "最后一张（构造：其余大地普通牌已在本局移除）：暂停，原因 last_earth")
	t.check(_all_same(s, g[1]), "最后一张：发牌和默认原局一样")
	t.eq(LevelModule.of(s.run).removed, removed0, "本局移除列表原样（暂避不加、不退）")
	s.close()
	last.dispose()
	# guaranteed: the kept-away card is guaranteed by a taken card
	(r.cards[String(TOOL.HIT)] as Dictionary)["guaranteed_by"] = "god_earth_camp"
	var guard := PLAN.copy_run(src)
	LevelModule.of(guard).qual_done = 1
	LevelModule.of(guard).taken["god_earth_camp"] = 1
	PLAN.level_up(LevelModule.of(guard))
	g = _trip(guard, TOOL.prefs_of("hit"), 2)
	s = g[0]
	t.eq(String(s.trip.batches[0]["state"]) + "/" + String(s.trip.batches[0]["reason"]), PLAN.V_PAUSED + "/" + P07EarthPoolPreview.P_GUARANTEED, "保底（构造：牌表覆盖）：暂停，原因 guaranteed")
	t.check(_all_same(s, g[1]), "保底：发牌和默认原局一样")
	s.close()
	r.cards = keep_cards.duplicate(true)
	guard.dispose()
	t.eq(_rules_sig(r), sig, "构造用的牌表覆盖都还原了")
	# earth repick owed: keeps its own rules
	var rep := PLAN.copy_run(src)
	LevelModule.of(rep).qual_done = 1
	LevelModule.of(rep).god_state[LevelModule.REPICK_BASE] = 1
	g = _trip(rep, TOOL.prefs_of("hit"), 2)
	s = g[0]
	t.eq(String(s.trip.batches[0]["kind"]) + "/" + String(s.trip.batches[0]["state"]), PLAN.K_REPICK + "/" + PLAN.V_KIND, "大地补选（构造）：按自己的规则发，不暂避")
	t.check(TOOL.compare(s, g[1])[0]["same_dealt"], "大地补选：这批发牌和默认原局一样")
	t.eq(String(s.trip.batches[1]["kind"]) + "/" + String(s.trip.batches[1]["state"]), PLAN.K_NORMAL + "/" + PLAN.V_APPLIED, "补完以后的普通批次照常暂避")
	s.close()
	rep.dispose()
	_convert(t, src)
	t.eq(_rules_sig(r), sig, "牌表没动")
	src.dispose()


## Faith change after a few batches: the earth plan stops for good, repicks keep their count and order
static func _convert(t: TestCase, src: RunState) -> void:
	var s := PLAN.new(src, TOOL.prefs_of("hit"))
	s.depart()
	TOOL.play(s, 3, -1)
	var c := PLAN.new(src)
	c.run = PLAN.copy_run(s.run)
	c.trip = PLAN.Trip.new()
	t.check(s.convert_to(&"brute") and c.convert_to(&"brute"), "改信（构造：像神坛一样改奉 brute，对照局同样改）")
	var lv := s.practice_level()
	var cl := c.practice_level()
	t.eq([lv.repicks_left(), lv.god_state], [cl.repicks_left(), cl.god_state], "改信后欠的补选次数和顺序和对照局一样（暂避没碰）")
	var kinds: Array[String] = []
	for i in 4:
		if cl.offer_ids.is_empty() and cl.pending() <= 0:
			PLAN.level_up(cl)
		var b := c.next_batch()
		s.next_batch()
		var row: Dictionary = s.trip.batches[-1]
		kinds.append(String(row["kind"]))
		t.eq(row["dealt"], PLAN._strs(b["ids"]), "改信后第 %d 批：发牌和对照局一样" % (i + 1))
		t.eq(String(row["state"]), PLAN.V_LEFT, "改信后第 %d 批：大地的暂避停了" % (i + 1))
		var at := TOOL.policy(lv.offer_ids)
		s.choose_card(at)
		c.choose_card(at)
	t.check(kinds.has(PLAN.K_REPICK), "改信后先是补选批次（%s）" % str(kinds))
	t.check(s.trip.left and lv.god() == &"brute", "本趟快照记下离开了大地")
	t.eq(LevelModule.of(s.run).to_dict(), LevelModule.of(c.run).to_dict(), "四批之后整局状态和对照局一样")
	s.close()
	c.close()


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-1Q · 拒绝：没出发、摆着的批次先拿、没牌可重选、重选用完、关掉以后；拒绝时什么都不动")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例开得出来")
		return
	var s := PLAN.new(src, TOOL.prefs_of("hit"))
	t.eq(s.next_batch()["reason"], PLAN.X_NO_TRIP, "没出发：不能发牌")
	t.eq(s.reroll_batch()["reason"], PLAN.X_NO_TRIP, "没出发：不能重选")
	t.eq(s.choose_card(0), &"", "没出发：不能拿")
	s.depart()
	t.eq(s.reroll_batch()["reason"], PLAN.X_NO_CARDS, "没摆牌：不能重选")
	s.next_batch()
	var sig := JSON.stringify(s.practice_level().to_dict())
	t.eq(s.next_batch()["reason"], PLAN.X_PICK_FIRST, "摆着一批：先拿")
	t.eq(s.choose_card(99), &"", "拿不存在的位置：拒绝")
	t.eq(JSON.stringify(s.practice_level().to_dict()), sig, "被拒绝时局状态没动")
	t.eq(s.trip.batches.size(), 1, "被拒绝时不记批次")
	var lv := s.practice_level()
	t.check(not lv.reroll(), "开局那一批全摆出来了：没有可换的")
	s.choose_card(0)
	s.next_batch()
	for i in TOOL.REROLLS:
		s.reroll_batch()
	sig = JSON.stringify(lv.to_dict())
	t.eq(s.reroll_batch()["reason"], PLAN.X_NO_REROLLS, "重选用完：拒绝")
	t.eq(JSON.stringify(lv.to_dict()), sig, "重选用完被拒绝时局状态没动")
	t.eq(lv.rerolls_used, TOOL.REROLLS, "只用了本局自己的重选次数（%d）" % TOOL.REROLLS)
	s.close()
	t.check(s.is_closed() and s.run == null and s.trip == null, "关掉：副本和本趟都丢掉")
	t.eq(s.depart()["reason"], PLAN.X_CLOSED, "关掉以后不能再出发")
	t.eq(s.choose(TOOL.HIT)["reason"], PLAN.X_CLOSED, "关掉以后不能改草稿")
	src.dispose()
