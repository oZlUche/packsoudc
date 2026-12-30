## ANDREUS-02：识货（眼力之后的连续质变）与三张次生专属（残影、轻手轻脚、洞若观火）。
## 构造部分（明写）：持牌写进本趟无信记录、份数写进次数账、躲闪的取样直接给；偷取、锁定、存读、战斗都走实局。
extends RefCounted

const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const DT := preload("res://tests/run/test_p07_andreus_ten_dodge.gd")
const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const S := preload("res://tests/run/test_p07_theft_settlement.gd")
const LC := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/p07/p07_andreus_ten.gd")
const THREE := [["afterimage", "01P3", 5], ["soft_hands", "01S5", 5], ["clear_eye", "01S3", 3]]


static func _offer(run: RunState) -> Array:
	var led := P07EncounterActions.ledger(run)
	return LC.CARDS.filter(func(card: String) -> bool:
		return LC.why_hidden(led, card, 0, {"own": T.own_active(run), "base": 1}) == "")


static func run_hidden(t: TestCase) -> void:
	t.begin("ANDREUS-02 · 没有前置都不出现；持前置后出现，选满退池；改奉神停用，改回来份数还在、不重发")
	var f := E._begin(TT._content(), &"andreus")
	var run := f.run
	TT._hold(run, [])
	t.check(not T.has_system(run, T.KNOW), "没有眼力：识货不列")
	t.eq(_offer(run).filter(func(c: String) -> bool: return LC.NEEDS.has(c)), [], "没有前置：三张都不出现")
	TT._hold(run, [T.EYE])
	t.check(T.has_system(run, T.KNOW) and P07FaithlessRun.open_cards(run).has(T.KNOW), "有眼力：识货进质变候选")
	for row in THREE:
		TT._hold(run, [row[1]])
		t.eq(_offer(run).filter(func(c: String) -> bool: return LC.NEEDS.has(c)), [row[0]], "持 %s：只出 %s" % [row[1], row[0]])
		DT._copies(run, {row[0]: row[2] - 1})
		t.check(_offer(run).has(row[0]), "差一份：还在")
		DT._copies(run, {row[0]: row[2]})
		t.check(not _offer(run).has(row[0]), "%d 份：退池" % row[2])
		t.eq(T.follow_copies(run, row[0]), row[2], "都算数")
	run.select_faith(&"brute")
	t.eq(THREE.map(func(row: Array) -> int: return T.follow_copies(run, row[0])), [0, 0, 0], "改奉神：停用")
	t.eq(LC.copies(P07EncounterActions.ledger(run), LC.C_CLEAR), 3, "份数留在账上")
	run.select_faith(&"")
	t.eq(T.follow_copies(run, LC.C_CLEAR), 3 if T.holds(run, T.PROBE) else 0, "改回来：按前置在不在，不补发")


static func run_take(t: TestCase) -> void:
	t.begin("ANDREUS-02 · 升级窗里点得到：三张各入账一次、占这次选牌；前置停了就不摆、也拿不到；存读一样")
	for row in THREE:
		var run := E._begin(TT._content(), &"andreus").run
		var lv := LevelModule.of(run)
		TT._hold(run, [row[1]])
		var id := E._normal_pick(lv)
		t.check(P07EncounterActions.role_offer(lv).has(row[0]), "%s：摆出来" % row[0])
		TT._hold(run, [])
		t.eq([P07EncounterActions.role_offer(lv).has(row[0]), P07EncounterActions.take(lv, id, row[0])], [false, P07EncounterActions.X_NOT_ROLE], "前置没了：不摆，拿不到")
		TT._hold(run, [row[1]])
		run.select_faith(&"brute")
		t.check(P07EncounterActions.take(lv, P07EncounterActions.up_id(lv), row[0]) != "", "改奉神：拿不到")
		run.select_faith(&"")
		id = P07EncounterActions.up_id(lv)
		var done := lv.picks_done
		t.eq(P07EncounterActions.take(lv, id, row[0]), "", "点了拿到")
		t.check(P07EncounterActions.take(lv, id, row[0]) != "", "再点一次：不重复给")
		var led := P07EncounterActions.ledger(run)
		t.eq([LC.copies(led, row[0]), T.follow_copies(run, row[0]), lv.picks_done], [1, 1, done + 1], "一份，算数，占一次")
		t.eq(T.follow_copies(E._back(run), row[0]), 1, "存读：还是一份")


static func run_texts(t: TestCase) -> void:
	t.begin("ANDREUS-02 · 牌面中英文齐")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var f := E._begin(TT._content(), &"andreus")
		for card in [LC.C_AFTER, LC.C_SOFT, LC.C_CLEAR]:
			var face := P07EncounterActions.card_face(f.run, card)
			t.check(String(face["name"]) != card and String(face["body"]) != "" and not String(face["body"]).contains("%") or card == LC.C_AFTER, "%s：%s — %s" % [lang, face["name"], face["body"]])
			t.check(bool(face["live"]), "能拿")
		t.check(T.card_name(T.KNOW) != T.KNOW and T.card_rules(T.KNOW) != "", "%s：%s — %s" % [lang, T.card_name(T.KNOW), T.card_rules(T.KNOW)])
	UiText.lang = keep


static func run_after(t: TestCase) -> void:
	t.begin("ANDREUS-02 残影 · 15% 到 75% 五档：概率闪过后另掷一次，中了不减层；必闪不判；没有份数时账和原来一样")
	for n in range(1, 6):
		var s := D.fresh({"light": 7, "after": n, "hide": 30})
		var pct := 15 * n
		var hit: Dictionary = D.foe(s, {"id": "a", "roll": 0, "after_roll": pct - 1})
		var miss: Dictionary = D.foe(s, {"id": "a", "roll": 0, "after_roll": pct})
		t.eq([int(hit["state"]["layers"]), int(miss["state"]["layers"]), int(hit["res"]["after_pct"])], [8, 4, pct], "%d 份：%d%%" % [n, pct])
	var sure := D.foe(D.fresh({"light": 3, "after": 5, "feint": true}), {"id": "a"})
	t.eq([sure["res"]["src"], int(sure["state"]["layers"]), sure["res"].has("after_roll")], [D.SRC_SURE, 4, false], "必闪：不掷、不耗层")
	t.check(not D.fresh({"light": 3}).has("after"), "没有残影：账上没有这一栏")
	var line := P07AndreusTenText.log_text({"effect": P07AndreusTenText.KEY, "act": P07AndreusTenText.A_DODGE, "src": "chance", "pct": 40, "kept": true}, Callable())
	t.check(line.contains(P07AndreusTenText.tx("l_kept")), "战记写出来：%s" % line)


static func run_clear(t: TestCase) -> void:
	t.begin("ANDREUS-02 洞若观火 · 五层延迟 2.5、3、3.5 秒，前四秒预演和实战一致")
	var got := DT._at_foe()
	var run: RunState = (got[0] as GameFlow).run
	var tgt: MapNode = got[1]
	TT._hold(run, [T.PROBE, T.MARK])
	var foe := T._foe_for(run, tgt)
	foe["marks"] = [1, 2]     # 构造：两处暗记 + 探头 3 = 五层
	foe["probe"] = 3
	var first := T.foe_first(run, tgt)
	for n in 4:
		DT._copies(run, {LC.C_CLEAR: n})
		var add := P07AndreusTenInsight.delay_of(T.insight(run, tgt), T.insight_step(run))
		t.eq(add, StatMath.from_float([2.0, 2.5, 3.0, 3.5][n]), "%d 份：五层晚 %s 秒" % [n, [2.0, 2.5, 3.0, 3.5][n]])
		var enemy := EnemyKit.spec_of(tgt.content, run.enemies, run.events.pool, run.items)
		T.before_battle(run, enemy, &"battle")
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var ctx := BattleContext.create(CombatantRuntime.from_spec(run.compile_player(), 0), CombatantRuntime.from_spec(enemy, 1), rng)
		BattleSim.run_context(ctx, 12.0)
		var fires := ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 1 and String(e.payload.get("kind", "")) == "auto")
		t.check(not fires.is_empty() and (fires[0] as BattleEvent).time == first + add, "实战首次出手 = %s ＋ 延迟" % T._secs(first))
		var four := P07FourSecond.of_run(run, tgt)
		var row: Dictionary = four["rows"][P07FourSecond.FOE_FIRST]
		if first + add <= P07FourSecond.window():
			t.eq(int(row["t"]), first + add, "预演同一刻")
		else:
			t.eq(String(row["state"]), P07FourSecond.NONE, "预演：前四秒未见")


static func _keys(d: Dictionary) -> Array:
	return (d["items"] as Array).map(func(x: Dictionary) -> String: return String(x["key"]))


static func run_peek(t: TestCase) -> void:
	t.begin("ANDREUS-02 识货 · 偷之前看到的就是偷到的；取消、读档、回访都不换；看了不偷，打赢照原批次；只看不扣次数")
	var c := TT._content()
	var original := S._win(S._at_point(c, TT.SPOILS))
	var only_eye := S._at_point(c, TT.SPOILS)
	TT._hold(only_eye.run, [T.EYE])
	t.eq([bool(only_eye.steal_peek()["shown"]), (only_eye.run.theft_settlement["foes"] as Dictionary).size()], [false, 0], "只有眼力：看不见，也不锁")
	var look := S._at_point(c, TT.SPOILS)
	TT._hold(look.run, [T.EYE, T.KNOW])
	t.check(bool(look.steal_peek()["shown"]), "识货：看得见")
	t.eq(S._win(look), original, "看了不偷：打赢还是原来那一批")
	var f := S._at_point(c, TT.SPOILS)
	var run := f.run
	TT._hold(run, [T.EYE, T.KNOW, T.CHAOS])
	var d := f.steal_peek()
	t.eq([_keys(d).size(), P07EncounterActions.chances(run)], [2, Vector2i(3, 3)], "下一手两件，不扣次")
	t.eq(_keys(f.steal_peek()), _keys(d), "再看一遍：不换")
	for it in d["items"]:
		var inst := P07TheftSettlement.peek_instance(run, String(it["key"]))
		t.eq([String(inst.def.id), inst.uid, inst.def.cell_count()], [String(it["id"]), int(it["uid"]), int(it["cells"])], "看见真名、占格：%s" % it["id"])
		var want := T.O.odds({"cells": int(it["cells"]), "weight": run.carry_weight() + int(it["weight"]), "capacity": run.carry_capacity(), "rules": run.encumbrance})
		t.eq(int(it["pct"]), int(want["pct"]), "拿走后趁乱脱身 %d%%" % int(it["pct"]))
	var back := E._back(run)
	t.eq(_keys(T.peek(back)), _keys(d), "读档：不换")
	t.eq(String(f.escape_battle(f.escape_view()).get("why", "")), "", "没偷就逃：脱身")
	t.check(not bool(f.steal_peek()["shown"]), "留在点上：没有这一块")
	f.rechallenge()
	t.eq(_keys(f.steal_peek()), _keys(d), "再次挑战：还是这两件")
	var res := f.steal(f.steal_view())
	t.eq(res["offer"], _keys(d), "偷到的就是看见的两件")
	f.steal_pick(String((res["offer"] as Array)[1]))
	f.take_all_loot()
	t.check(not bool(f.steal_peek()["shown"]) or _keys(f.steal_peek()).size() <= 2, "拿完：为下一手更新")
	run.select_faith(&"brute")
	t.check(not bool(f.steal_peek()["shown"]), "改奉神：看不见了")


static func run_peek_few(t: TestCase) -> void:
	t.begin("ANDREUS-02 识货 · 只剩一件照实一件，没有能偷的写空；只剩一次随机应变给提醒；轻手轻脚少算格、最少一格")
	var c := TT._content()
	for row in [[["ale", "gold_bar"], 1], [["gold_bar"], 0]]:
		var f := S._at_point(c, row[0])
		TT._hold(f.run, [T.EYE, T.KNOW])
		var d := f.steal_peek()
		t.eq([bool(d["shown"]), (d["items"] as Array).size()], [true, row[1]], "%s：%d 件" % [row[0], row[1]])
	var g := S._at_point(c, TT.SPOILS)
	TT._hold(g.run, [T.EYE, T.KNOW, T.CHAOS])
	t.eq(bool(g.steal_peek()["last"]), false, "三次：不提醒")
	g.run.skills.uses_left[String(P07EncounterActions.AMBUSH)] = 1
	t.eq(bool(g.steal_peek()["last"]), true, "只剩一次：提醒")
	DT._copies(g.run, {LC.C_SOFT: 2})
	t.eq([T.chaos_cells(g.run, 0), T.chaos_cells(g.run, 1), T.chaos_cells(g.run, 2), T.chaos_cells(g.run, 5)], [0, 1, 1, 3], "两份：5 格算 3，1、2 格算 1，没偷是 0")


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("ANDREUS-02 · 战前屏：识货那一块写两件的名字、占格和把握；没持识货没有这一块")
	var f := S._at_point(TT._content(), TT.SPOILS)
	TT._hold(f.run, [T.EYE, T.KNOW, T.CHAOS])
	var peek := P07AndreusTenPeek.for_page(f)
	root.add_child(peek)
	var d := f.steal_peek()
	for it in d["items"]:
		var tile := peek.find_child("Item_%d" % int(it["uid"]), true, false)
		t.check(tile != null and (tile.find_child("Name", true, false) as Label).text == Names.of(f.run.items.get_def(StringName(it["id"]))), "名字：%s" % it["id"])
		t.check(tile != null and (tile.find_child("Line", true, false) as Label).text.contains("%d%%" % int(it["pct"])), "把握写着")
	peek.free()
	TT._hold(f.run, [T.EYE])
	t.check(P07AndreusTenPeek.for_page(f) == null, "没持识货：没有")
