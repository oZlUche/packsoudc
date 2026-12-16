## P07-L1-01 万神院暂避与真实出征（docs/collaboration/推进/发布/P07-L1-01.md，裁定 acceptance#pack-pool）· 核心：
## 账号偏好（选择、替换、取消、恢复默认、保护、跨神、坏值）→ 出征时复制一次 → 真实 [LevelModule] 发牌与重选只排除这一次
## （先过滤再按原权重抽一次，抽取计数不多）→ 同种子三路对照（不暂避 / 暂避【厚实】/ 暂避尚无资格的【提炼】）
## → 本批暂停（短池）→ 质变批不动 → 离开大地本趟停用 → 存读：已发三张不动、途中改偏好不追。
## 预期按卡与裁定手写（谁不出现、计数一样、无资格那一路逐批与原局相同），不从被测代码生成。
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")
const THICK := &"god_earth_thick"       # 厚实：普通可暂避
const REFINE := &"god_earth_refine"     # 提炼：要先有压缩，开局没有资格
const COMPRESS := &"god_earth_compress"     # 压缩：提炼的前置，受保护
const SEED := 301


static func _run(ban: StringName) -> RunState:
	var run := G._start(SEED, &"earth")
	if run == null:
		return null
	run.faith_rerolls = 1
	var meta := MetaState.new()
	if ban != &"":
		meta.earth_avoid = {"earth": [String(ban)]}
	P07EarthAvoid.start(run, meta)
	return run


## 先把不是普通选牌的那几次按第一张选掉，再加经验直到欠一次普通选牌
static func _to_normal(lv: LevelModule) -> void:
	for _guard in 400:
		if lv.pending() > 0 and P07EarthPoolPlan.kind_of(lv) == P07EarthPoolPlan.K_NORMAL:
			return
		if lv.pending() > 0:
			lv.offer()
			lv.pick(0)
		else:
			lv.gain(5.0, &"test")


static func _strs(ids: Array) -> Array:
	var out: Array = []
	for x in ids:
		out.append(String(x))
	return out


static func _state(run: RunState) -> String:
	return String((run.earth_avoid.get("last", {}) as Dictionary).get("state", ""))


static func run_prefs(t: TestCase) -> void:
	t.begin("P07-L1-01 · 账号偏好：选择、再点取消、替换、恢复默认；受保护、通用牌、质变牌、坏值不进；不奉大地不复制")
	var r := LevelRules.load_rules()
	var meta := MetaState.new()
	t.eq(P07EarthAvoid.draft(meta), &"", "默认：不暂避")
	t.eq(P07EarthAvoid.choose(meta, THICK, r), {"reason": "", "changed": true}, "选【厚实】")
	t.eq(meta.earth_avoid, {"earth": ["god_earth_thick"]}, "账号记下大地一张")
	t.eq(P07EarthAvoid.choose(meta, &"god_earth_ram", r)["changed"], true, "点【冲撞】：替换")
	t.eq(P07EarthAvoid.draft(meta), &"god_earth_ram", "现在是【冲撞】")
	t.eq(P07EarthAvoid.choose(meta, &"god_earth_ram", r)["changed"], true, "再点同一张：取消")
	t.eq(meta.earth_avoid, {}, "取消后没有偏好")
	P07EarthAvoid.choose(meta, THICK, r)
	t.eq(P07EarthAvoid.choose(meta, &"", r)["changed"], true, "恢复默认")
	t.eq(meta.earth_avoid, {}, "恢复默认后没有偏好")
	t.eq(P07EarthAvoid.choose(meta, COMPRESS, r)["reason"], P07EarthPoolPlan.N_PROTECTED, "【压缩】是【提炼】的前置：受保护")
	t.eq(meta.earth_avoid, {}, "受保护：账号不动")
	var generic := &""
	for cid in r.card_ids():
		if r.god_of(cid) == &"" and not r.is_qual(cid) and not bool(r.card(cid).get("hidden", false)):
			generic = cid
			break
	t.eq(P07EarthAvoid.choose(meta, generic, r)["reason"], P07EarthPoolPlan.N_NOT_EARTH_CARD, "通用牌：不是大地的牌")
	var qual := &""
	for cid in r.card_ids():
		if r.god_of(cid) == &"earth" and r.is_qual(cid):
			qual = cid
			break
	t.eq(P07EarthAvoid.choose(meta, qual, r)["reason"], P07EarthPoolPlan.N_NOT_NORMAL, "大地质变牌：不在暂避范围")
	t.eq(P07EarthAvoid.choose(meta, &"no_such_card", r)["reason"], P07EarthPoolPlan.N_UNKNOWN, "牌表里没有")
	t.eq(P07EarthAvoid.prefs_of({"earth": [1, "god_earth_thick"], "sun": "x", 3: []}), {"earth": ["god_earth_thick"]}, "读档：只留字符串牌名")
	t.eq(P07EarthAvoid.prefs_of("bad"), {}, "坏值：不暂避")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(_meta_with(THICK).to_dict())), ItemDatabase.new())
	t.eq(back.earth_avoid if back != null else {}, {"earth": ["god_earth_thick"]}, "账号存读往返")
	var rows := P07EarthAvoid.rows(r, {})
	var states := {}
	for row in rows:
		states[row["id"]] = row["state"]
	t.eq([states.get(THICK, ""), states.get(COMPRESS, ""), states.get(REFINE, "")], [P07EarthPoolPlan.OPTION, P07EarthPoolPlan.PROTECTED, P07EarthPoolPlan.OPTION],
		"大地页：厚实可选、压缩受保护、提炼可选（本批有没有资格出征后再判）")
	# 不奉大地：大地的偏好不带进别的神
	var sun := G._start(SEED, &"sun")
	P07EarthAvoid.start(sun, _meta_with(THICK))
	t.eq(sun.earth_avoid, {}, "开局奉太阳：不复制")
	t.check(not sun.to_dict().has("earth_avoid"), "不写键")
	sun.dispose()


static func _meta_with(ban: StringName) -> MetaState:
	var m := MetaState.new()
	m.earth_avoid = {"earth": [String(ban)]}
	return m


static func run_three_routes(t: TestCase) -> void:
	t.begin("P07-L1-01 · A1 同种子三路：不暂避 / 暂避【厚实】/ 暂避尚无资格的【提炼】；两批普通牌 + 一次重选；计数一样，无资格那一路逐批与原局相同")
	var a := _run(&"")
	var b := _run(THICK)
	var c := _run(REFINE)
	if a == null or b == null or c == null:
		t.check(false, "三局开出来")
		return
	t.eq(a.earth_avoid, {}, "不暂避：没有本趟快照")
	t.eq([b.earth_avoid.get("ban", ""), b.earth_avoid.get("god", "")], ["god_earth_thick", "earth"], "暂避厚实：本趟快照")
	t.eq(c.earth_avoid.get("ban", ""), "god_earth_refine", "暂避提炼：本趟快照（资格逐批判）")
	var la := LevelModule.of(a)
	var lb := LevelModule.of(b)
	var lc := LevelModule.of(c)
	# 开局质变位：不动
	la.offer()
	lb.offer()
	lc.offer()
	t.eq(_state(b), P07EarthPoolPlan.V_KIND, "开局质变位：暂避不管，按它自己的规则")
	t.eq([_strs(lb.offer_ids), lb.draws], [_strs(la.offer_ids), la.draws], "质变位：和不暂避的一样")
	for n in 2:
		_to_normal(la)
		_to_normal(lb)
		_to_normal(lc)
		var ia := la.offer()
		var ib := lb.offer()
		var ic := lc.offer()
		var legal := P07EarthPoolPlan.legal_of(lb, P07EarthPoolPlan.K_NORMAL)
		print("L1-01 第 %d 批 · 第 %d 级 · 资格 %d 张（厚实 %s，提炼 %s）· 不暂避 %s · 暂避厚实 %s（%s）· 暂避提炼 %s（%s）· 计数 %d/%d/%d" % [n + 1, lb.level(), legal.size(),
			lb.eligible(THICK), lc.eligible(REFINE), _strs(ia), _strs(ib), _state(b), _strs(ic), _state(c), la.draws, lb.draws, lc.draws])
		t.check(not ib.has(THICK), "第 %d 批：暂避那一路没有【厚实】" % (n + 1))
		t.eq(_state(b), P07EarthPoolPlan.V_APPLIED, "第 %d 批：判定 = 避开" % (n + 1))
		t.eq(ib.size(), ia.size(), "第 %d 批：张数一样" % (n + 1))
		t.eq([lb.draws, lc.draws], [la.draws, la.draws], "第 %d 批：抽取计数和原局一样（没有额外抽取）" % (n + 1))
		t.eq(_state(c), P07EarthPoolPlan.V_MISS, "第 %d 批：提炼本批原本就不可选" % (n + 1))
		t.eq(_strs(ic), _strs(ia), "第 %d 批：无资格那一路和原局逐张相同" % (n + 1))
		t.check(not lb.removed.has(String(THICK)), "第 %d 批：没写进永久移除" % (n + 1))
		if n == 1:
			t.check(lb.rerolls_left() > 0 and la.rerolls_left() > 0, "有重选次数")
			var used := [la.rerolls_used, lb.rerolls_used]
			t.check(la.reroll() and lb.reroll() and lc.reroll(), "三路各重选一次")
			t.check(not lb.offer().has(THICK), "重选后仍没有【厚实】")
			t.eq(_state(b), P07EarthPoolPlan.V_APPLIED, "重选：同一状态再判一次 = 避开")
			t.eq([lb.draws, lc.draws, lb.rerolls_used - int(used[1])], [la.draws, la.draws, la.rerolls_used - int(used[0])], "重选：计数、次数和原局一样")
			t.eq(_strs(lc.offer()), _strs(la.offer()), "重选：无资格那一路和原局相同")
		la.pick(0)
		lb.pick(0)
		lc.pick(0)
	t.eq([a.rng.to_dict(), c.rng.to_dict()], [b.rng.to_dict(), b.rng.to_dict()], "局内随机流三路一样（发牌只用自己的计数）")
	t.check(not lb.removed.has(String(THICK)) and lb.removals_used == la.removals_used, "移除列表、移除次数不受影响")
	a.dispose()
	b.dispose()
	c.dispose()


static func run_paused_and_left(t: TestCase) -> void:
	t.begin("P07-L1-01 · 本批暂停（避开会让这一批张数不够）→ 照原样出、说明只这一批；离开大地后本趟停用，不带给新神")
	var b := _run(THICK)
	var lb := LevelModule.of(b)
	_to_normal(lb)
	# 只留厚实和另外两张普通牌：避开就凑不满三张
	var keep := [String(THICK)]
	for cid in P07EarthPoolPlan.legal_of(lb, P07EarthPoolPlan.K_NORMAL):
		if keep.size() < 3 and String(cid) != String(THICK) and lb.rules().god_of(cid) == &"earth":
			keep.append(String(cid))
	for cid in P07EarthPoolPlan.legal_of(lb, P07EarthPoolPlan.K_NORMAL):
		if not keep.has(String(cid)):
			lb.removed.append(String(cid))
	var ids := lb.offer()
	t.eq(_state(b), P07EarthPoolPlan.V_PAUSED, "短池：本批暂停")
	t.check(ids.has(THICK), "本批照原样出（有厚实）")
	UiText.lang = "zh"
	t.eq(P07EarthAvoid.note(lb), "本批暂不避开【%s】，保留足够选项" % Names.of(b.buff_defs[THICK]), "选牌说明：本批暂不避开")
	UiText.lang = "en"
	t.eq(P07EarthAvoid.note(lb), "%s kept this time to leave enough choices." % Names.of(b.buff_defs[THICK]), "英文")
	UiText.lang = "zh"
	b.dispose()
	# 离开大地
	var d := _run(THICK)
	var ld := LevelModule.of(d)
	_to_normal(ld)
	ld.offer()
	ld.pick(0)
	var old := d.selected_faith
	d.selected_faith = &"sun"
	d.faith_converted = true
	ld.convert_faith(old, &"sun")
	_to_normal(ld)
	ld.offer()
	t.eq(_state(d), P07EarthPoolPlan.V_LEFT, "改信后：本趟停用")
	t.check(bool(d.earth_avoid.get("left", false)), "记下离开（存档里也在）")
	t.eq(P07EarthAvoid.note(ld), "", "停用后不写说明")
	d.dispose()


static func run_save_and_load(t: TestCase) -> void:
	t.begin("P07-L1-01 · A2 存读：已发三张不动；途中改账号偏好不追，下一趟才变；旧局没有字段走原路；失效的暂避读回来按默认")
	var b := _run(THICK)
	var lb := LevelModule.of(b)
	_to_normal(lb)
	var shown := _strs(lb.offer())
	var meta := _meta_with(&"god_earth_ram")     # 途中改了偏好
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), b.chapter, b.items, b.enemies, b.sets)
	t.check(back != null, "存读往返")
	if back == null:
		return
	back.buff_defs = b.buff_defs
	var lk := LevelModule.of(back)
	t.eq(back.earth_avoid.get("ban", ""), "god_earth_thick", "读回来仍是出发时的【厚实】（不读账号）")
	t.eq(_strs(lk.offer()), shown, "已发三张不动")
	t.eq(P07EarthAvoid.note(lk), P07EarthAvoid.note(lb), "选牌说明同读档前")
	P07EarthAvoid.start(back, meta)     # 不会再调：出发才复制。这里模拟「下一趟出发」
	t.eq(back.earth_avoid.get("ban", ""), "god_earth_ram", "下一趟出发：换成新偏好")
	back.dispose()
	# 旧局
	var a := _run(&"")
	var d := a.to_dict()
	t.check(not d.has("earth_avoid"), "旧局 / 没暂避：存档没有这个键")
	var old := RunState.from_dict(JSON.parse_string(JSON.stringify(d)), a.chapter, a.items, a.enemies, a.sets)
	t.eq(old.earth_avoid if old != null else {"missing": true}, {}, "读回来：原路")
	if old != null:
		old.dispose()
	# 失效：牌表里没有的暂避
	t.eq(P07EarthAvoid.load_state({"v": 1, "god": "earth", "ban": "gone_card", "notes": [], "left": false}, LevelRules.load_rules()), {}, "牌表里没有：本趟按默认")
	t.eq(P07EarthAvoid.load_state("bad", LevelRules.load_rules()), {}, "坏值：原路")
	a.dispose()
	b.dispose()
