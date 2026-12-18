## MOD-176：出发简报与正式出发分离（真实 GameFlow + free_mode 章（出发交代 briefing_legion 与跳过版）；原入口 = departure_briefing / show_briefing / close_briefing）。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod176"
const KEY := &"briefing_legion"


static func _flow(c: TestSupport.Content, keep := false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 10000.0, null, keep)
	f._go(GameFlow.Screen.SETUP, {})
	return f


## 真出发：原 begin_direct（开不了返回 false）
static func _go_real(f: GameFlow, c: TestSupport.Content, ok: bool) -> Callable:
	return func() -> bool:
		return f.begin_direct(c.chapter if ok else null, 23) != null


static func run_first_look(t: TestCase) -> void:
	t.begin("MOD-176 · 首看：弹原稿（= 原 departure_briefing），「知道了」后记一项已读、写档、续行一次、真开了局；重复关闭回放不再出发")
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := _flow(c)
	t.eq(c.chapter.departure_event, KEY, "free_mode 配了出发交代")
	var m := Mod176Run.attach(f)
	var lk := Mod176Briefing.look(f, c.chapter)
	t.check(bool(lk["show"]) and bool(lk["same_as_original"]), "要弹，且与原入口同一稿")
	var o := m.open(c.chapter, _go_real(f, c, true))
	t.check(bool(o["shown"]) and f.screen == GameFlow.Screen.EVENT, "叠了事件屏")
	t.eq(m.calls, 0, "弹出时还没出发")
	t.check(f.run == null, "局还没开")
	var r := m.close()
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.check(bool(r["seen_written"]) and bool(r["saved"]), "记已读、写了档")
	t.eq(int(r["calls"]), 1, "续行一次")
	t.check(f.run != null, "真开了局")
	var again := m.close()
	t.check(bool(again.get("replay", false)) and m.calls == 1, "重复关闭：回放、不再出发")
	t.eq(f.meta.runs, 0, "局数没被出发改动（结算才加）")
	Support.cleanup(PREFIX)


static func run_seen_and_reload(t: TestCase) -> void:
	t.begin("MOD-176 · 已读：两轮读回后不再弹，直接走原出发；不重复记已读")
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := _flow(c)
	var m := Mod176Run.attach(f)
	m.open(c.chapter, _go_real(f, c, true))
	m.close()
	for k in 2:
		var g := _flow(c, true)
		t.check(g.meta.briefing_seen.has(KEY), "第 %d 轮读回：已读还在" % (k + 1))
		var m2 := Mod176Run.attach(g)
		var o := m2.open(c.chapter, _go_real(g, c, true))
		t.check(not bool(o["shown"]) and String(o["why"]) == Mod176Briefing.WHY_SEEN, "第 %d 轮：不弹（seen）" % (k + 1))
		t.check(g.run != null and m2.calls == 1, "第 %d 轮：直接出发一次" % (k + 1))
		t.eq(g.meta.briefing_seen.count(KEY), 1, "第 %d 轮：已读只一项" % (k + 1))
		t.check(g.departure_briefing(c.chapter) == null, "第 %d 轮：原入口也不弹" % (k + 1))
	Support.cleanup(PREFIX)


static func run_skipped_alt(t: TestCase) -> void:
	t.begin("MOD-176 · 跳过序章：弹替代稿，已读记原稿那一项；替代稿缺失照原规则回原稿")
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := _flow(c)
	f.meta.set_flag(GameFlow.PROLOGUE_SKIPPED)
	var m := Mod176Run.attach(f)
	var lk := Mod176Briefing.look(f, c.chapter)
	t.check(bool(lk["alt"]) and String(lk["def"]).ends_with(GameFlow.SKIPPED_SUFFIX), "弹替代稿")
	t.check(bool(lk["same_as_original"]), "与原入口同一稿")
	m.open(c.chapter, _go_real(f, c, true))
	var r := m.close()
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.check(f.meta.briefing_seen.has(KEY) and not f.meta.briefing_seen.has(StringName(String(KEY) + GameFlow.SKIPPED_SUFFIX)), "已读记原稿那一项")
	var g := _flow(c)
	g.meta.set_flag(GameFlow.PROLOGUE_SKIPPED)
	var defs: Dictionary = g.event_defs.duplicate()
	defs.erase(StringName(String(KEY) + GameFlow.SKIPPED_SUFFIX))
	g.event_defs = defs
	var la := Mod176Briefing.look(g, c.chapter)
	t.check(not bool(la["alt"]) and bool(la["alt_missing"]) and String(la["def"]) == String(KEY), "替代稿缺失：回原稿，标 alt_missing")
	t.check(bool(la["same_as_original"]), "与原入口一致")
	Support.cleanup(PREFIX)


static func run_none_and_off(t: TestCase) -> void:
	t.begin("MOD-176 · 不弹：没配 / 缺定义 / 开关关 / 坏值 —— 直接走原出发校验一次，不伪造已读")
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := _flow(c)
	var defs: Dictionary = f.event_defs.duplicate()
	defs.erase(KEY)
	f.event_defs = defs
	var m := Mod176Run.attach(f)
	var o := m.open(c.chapter, _go_real(f, c, true))
	t.eq(String(o["why"]), Mod176Briefing.WHY_MISSING, "缺定义")
	t.check(f.run != null and m.calls == 1, "直接出发一次")
	t.check(not f.meta.briefing_seen.has(KEY), "没记已读")
	for raw in [{Mod176Briefing.KEY: false}, {Mod176Briefing.KEY: 1}]:
		var g := _flow(c)
		var m2 := Mod176Run.attach(g, raw)
		var o2 := m2.open(c.chapter, _go_real(g, c, true))
		t.check(not bool(o2["shown"]) and g.run != null and m2.calls == 1, "%s：不弹、直接出发一次（%s）" % [str(raw), o2["why"]])
		t.check(not g.meta.briefing_seen.has(KEY), "%s：没记已读" % str(raw))
		t.check(g.departure_briefing(c.chapter) != null, "%s：原入口下次仍会弹（已读没被伪造）" % str(raw))
	var ch := c.chapter.duplicate() as ChapterDef
	ch.departure_event = &""
	t.eq(String(Mod176Briefing.look(f, ch)["why"]), Mod176Briefing.WHY_NO_EVENT, "没配：no_event")
	Support.cleanup(PREFIX)


static func run_depart_fail(t: TestCase) -> void:
	t.begin("MOD-176 · 出发失败（开不了局）：已读照记、续行一次、回来源屏；不开局")
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := _flow(c)
	var m := Mod176Run.attach(f)
	m.open(c.chapter, _go_real(f, c, false))
	var r := m.close()
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.eq(r["went"], false, "续行回报开不了")
	t.eq(f.screen, GameFlow.Screen.SETUP, "回到开局屏")
	t.check(f.run == null, "没开局")
	t.eq(int(r["calls"]), 1, "续行一次")
	Support.cleanup(PREFIX)


static func run_write_failed(t: TestCase) -> void:
	t.begin("MOD-176 · 写档失败（更新版本的存档只读）：撤本次已读，回执 saved = false，不重复出发；读回后仍会弹")
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := _flow(c)
	f.save_meta()
	f.newer_slot = 1
	var m := Mod176Run.attach(f)
	m.open(c.chapter, _go_real(f, c, true))
	var r := m.close()
	t.check(not bool(r["seen_written"]) and not bool(r["saved"]) and bool(r["seen_reverted"]), "没写成：撤本次已读")
	t.check(not f.meta.briefing_seen.has(KEY), "内存里也没有这一项已读")
	t.eq(m.calls, 1, "续行只一次")
	var again := m.close()
	t.check(bool(again.get("replay", false)) and m.calls == 1, "再关 = 回放，不重复出发")
	f.newer_slot = 0
	var g := _flow(c, true)
	t.check(not g.meta.briefing_seen.has(KEY), "读回后没有已读")
	t.check(bool(Mod176Briefing.look(g, c.chapter)["show"]), "下次仍会弹")
	Support.cleanup(PREFIX)


static func run_slot_switch(t: TestCase) -> void:
	t.begin("MOD-176 · 弹出后切档：凭据过期，不记已读（两个档都不记）、不出发、回来源屏")
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := _flow(c)
	var m := Mod176Run.attach(f)
	m.open(c.chapter, _go_real(f, c, true))
	var old := f.meta
	f.meta = MetaState.new(f.meta_rules)
	f.slot = 1
	var r := m.close()
	t.eq(String(r["why"]), Mod176Briefing.WHY_STALE, "stale")
	t.check(not old.briefing_seen.has(KEY) and not f.meta.briefing_seen.has(KEY), "两个档都没记已读")
	t.eq(m.calls, 0, "没出发")
	t.eq(f.screen, GameFlow.Screen.SETUP, "回来源屏")
	t.check(not f._briefing_then.is_valid(), "原入口挂着的续行已清")
	Support.cleanup(PREFIX)
