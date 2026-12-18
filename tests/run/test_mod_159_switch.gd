## MOD-159：局中切换模块与设置保存（真实 GameFlow + 共享设置文件 + 当局 RunState；原入口 = GameFlow.set_module_enabled）。
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const H := preload("res://tests/run/test_hunters.gd")


static func _flow(prefix: String, diff: DifficultyDef = null) -> GameFlow:
	var c := H._content()
	var f := S.flow(c, prefix)
	var s := f.begin(c.chapter, null, 1, [] as Array[int], null, [], diff)
	if s != null:
		s.pick_spawn(s.map.entry_ids[0])
	return f


static func _apply(m: Mod159Run, rid: String, mid: StringName, want: bool) -> Dictionary:
	return m.apply(rid, mid, want, m.look(mid, want)["ticket"])


static func run_live(t: TestCase) -> void:
	t.begin("MOD-159 · 当局生效：已装模块暂停 / 恢复各发一次信号、暂停记在当前步、设置落盘；同值再切 = noop；同号回放")
	var prefix := "mod159_live"
	var f := _flow(prefix)
	t.not_null(f.run, "开局")
	if f.run == null:
		return
	var m := Mod159Run.attach(f)
	for mid in [&"wear", &"belt", &"honor", &"crafting"]:
		var lk := m.look(mid, false)
		t.eq(String(lk["predict"]), Mod159Switch.ST_LIVE, "%s：预计当局生效" % mid)
		var r := _apply(m, "off-%s" % mid, mid, false)
		t.check(bool(r["ok"]), "%s：关 %s" % [mid, str(r.get("check", ""))])
		t.eq(String(r["state"]), Mod159Switch.ST_LIVE, "%s：状态 live" % mid)
		t.eq(int(r["signals"]), 1, "%s：信号一次" % mid)
		t.eq(f.run.module_status(mid).reason, "paused", "%s：当局暂停" % mid)
		t.eq(GameSettings.load_from(f.settings_path).module_switches.get(String(mid), null), false, "%s：设置文件写了" % mid)
		var again := _apply(m, "off2-%s" % mid, mid, false)
		t.eq(String(again["state"]), Mod159Switch.ST_NOOP, "%s：同值再切 = noop" % mid)
		t.eq(int(again["signals"]), 0, "%s：noop 不发信号" % mid)
		t.check(not bool(again["wrote"]) and again["returned"] == null, "%s：同值且已生效不调原入口、不重写设置" % mid)
		t.check(bool(r["saved"]) and bool(r["effective"]), "%s：已保存、当局生效分列" % mid)
		t.check(bool(m.apply("off-%s" % mid, mid, false, {}).get("replay", false)), "%s：同号回放" % mid)
	t.eq(f.run.module_status(&"wear").reason, "paused", "切别项后 wear 仍暂停（别项待办不被清）")
	var on := _apply(m, "on-wear", &"wear", true)
	t.check(bool(on["ok"]) and int(on["signals"]) == 1, "恢复 wear：一次信号")
	t.check(f.run.module_status(&"wear").enabled, "当局恢复")
	t.eq(f.run.module_status(&"belt").reason, "paused", "belt 仍暂停")
	S.cleanup(prefix)


static func run_pending(t: TestCase) -> void:
	t.begin("MOD-159 · 设置有、当局装不上：原入口回 true 但当局不变 → 本层报 pending，不报已生效；下一局按设置")
	var prefix := "mod159_pending"
	var f := _flow(prefix)
	var m := Mod159Run.attach(f)
	var st0 := f.run.module_status(&"erosion")
	t.eq(st0.reason, "not_installed", "本局没装侵蚀")
	var lk := m.look(&"erosion", true)
	t.eq(String(lk["predict"]), Mod159Switch.ST_PENDING, "预计 pending")
	t.check(not bool((lk["run"] as Dictionary)["can_install"]), "章节与难度清单给不出")
	var r := _apply(m, "e1", &"erosion", true)
	t.check(bool(r["returned"]), "原入口照旧回 true")
	t.eq(String(r["state"]), Mod159Switch.ST_PENDING, "本层报 pending")
	t.check(bool(r["ok"]), "核对通过（当局没被动）")
	t.eq(int(r["signals"]), 0, "没有信号")
	t.check(bool(r["saved"]) and not bool(r["effective"]), "已保存、当局未生效（分列）")
	t.eq(String(r.get("wait", "")), Mod159Switch.WAIT_RUN, "标「已保存，待适用局生效」")
	var same := _apply(m, "e1b", &"erosion", true)
	t.eq(String(same["state"]), Mod159Switch.ST_PENDING, "设置相同但仍未安装：保留 pending，不记 noop")
	t.eq(f.run.module_status(&"erosion").reason, "not_installed", "当局仍未装")
	t.eq(f.module_switches.get("erosion", null), true, "设置写了")
	var off := _apply(m, "e2", &"erosion", false)
	t.eq(String(off["state"]), Mod159Switch.ST_PENDING, "关也是 pending（当局本来就没有）")
	S.cleanup(prefix)


static func run_refuse(t: TestCase) -> void:
	t.begin("MOD-159 · 拒绝：空键、未知键、冻结子项（items.*）原入口也不认；设置与当局快照不动")
	var prefix := "mod159_refuse"
	var f := _flow(prefix)
	var m := Mod159Run.attach(f)
	var before := f.module_switches.duplicate()
	var mod08 := JSON.stringify(f.run.mod08)
	t.eq(String(_apply(m, "a", &"", false)["why"]), Mod159Switch.WHY_EMPTY, "空键")
	t.eq(String(_apply(m, "b", &"nope_module", false)["why"]), Mod159Switch.WHY_UNKNOWN, "未知键")
	t.eq(String(_apply(m, "c", &"items.wear", false)["why"]), Mod159Switch.WHY_FROZEN, "冻结子项")
	t.check(not f.set_module_enabled(&"items.wear", false), "原入口也拒绝冻结子项")
	t.eq(f.module_switches, before, "设置不动")
	t.eq(JSON.stringify(f.run.mod08), mod08, "开局快照不动（冻结子项维持原时点）")
	var stale := m.apply("d", &"wear", false, {"stamp": "x"})
	t.eq(String(stale["why"]), Mod159Switch.WHY_STALE, "凭据不对 = stale")
	t.check(f.run.module_status(&"wear").enabled, "stale 不动当局")
	S.cleanup(prefix)


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-159 · 设置写失败：write_failed，设置回滚、当局不变、别项不动")
	var prefix := "mod159_wfail"
	var f := _flow(prefix)
	var m := Mod159Run.attach(f)
	_apply(m, "p", &"belt", false)
	var good := f.settings_path
	f.settings_path = "/proc/mod159/settings.json"
	var r := _apply(m, "w", &"wear", false)
	t.eq(String(r["state"]), Mod159Switch.ST_WRITE_FAILED, "写失败")
	t.check(not bool(r["ok"]) and not r.has("check"), "如实回报失败，且没有半改")
	t.check(f.run.module_status(&"wear").enabled, "当局 wear 仍开")
	t.eq(f.module_switches.get("wear", null), null, "设置回滚")
	t.eq(f.run.module_status(&"belt").reason, "paused", "belt 的暂停还在")
	f.settings_path = good
	t.check(bool(_apply(m, "w2", &"wear", false)["ok"]), "写得进去后照常")
	S.cleanup(prefix)


static func run_no_run_and_over(t: TestCase) -> void:
	t.begin("MOD-159 · 无局 / 已结束：save_only，只写设置；结束的局不动")
	var c := H._content()
	var prefix := "mod159_norun"
	var f := S.flow(c, prefix)
	var m := Mod159Run.attach(f)
	t.eq(String(m.look(&"wear", false)["predict"]), Mod159Switch.ST_SAVE_ONLY, "无局：预计只存设置")
	var r := _apply(m, "n", &"wear", false)
	t.eq(String(r["state"]), Mod159Switch.ST_SAVE_ONLY, "无局：save_only")
	t.eq(f.module_switches.get("wear", null), false, "设置写了")
	var g := _flow(prefix + "_over")
	var mg := Mod159Run.attach(g)
	g.run.events.defeated.emit(&"probe")
	t.check(g.run.is_over(), "局结束")
	var st := JSON.stringify(g.run.module_status(&"wear"))
	var r2 := _apply(mg, "o", &"wear", false)
	t.eq(String(r2["state"]), Mod159Switch.ST_SAVE_ONLY, "已结束：save_only")
	t.eq(JSON.stringify(g.run.module_status(&"wear")), st, "结束的局不动")
	S.cleanup(prefix)
	S.cleanup(prefix + "_over")


static func run_overlay_and_hunter(t: TestCase) -> void:
	t.begin("MOD-159 · 界面副作用：祭坛屏上关祭坛收叠层；事件屏上关猎手让出提示、回地图开猎手接回；暂停步数随步走")
	var c := H._content()
	var def := H._first_def(c)
	var prefix := "mod159_overlay"
	var f := _flow(prefix, H._difficulty([def.id] as Array[StringName]) if def != null else null)
	var m := Mod159Run.attach(f)
	f.screen = GameFlow.Screen.ALTAR
	var r := _apply(m, "alt", &"altar", false)
	t.check(bool(r["ok"]), "关祭坛 %s" % str(r.get("check", "")))
	t.eq((r["screen"] as Array)[0], GameFlow.Screen.ALTAR, "原在祭坛屏")
	t.check(int((r["screen"] as Array)[1]) != GameFlow.Screen.ALTAR, "叠层收了")
	if def != null and f.run.module_status(&"hunters").enabled:
		f.screen = GameFlow.Screen.EVENT
		f.run.events.pending = {"hunter": true, "node": f.run.travel.current_id}
		var h := _apply(m, "h0", &"hunters", false)
		t.check(bool(h["ok"]), "关猎手 %s" % str(h.get("check", "")))
		t.check(not f.run.events.pending.has("hunter"), "提示让出事件槽")
		t.check(f.run._held_hunter.has("hunter"), "提示被收着")
		f.screen = GameFlow.Screen.MAP
		var h2 := _apply(m, "h1", &"hunters", true)
		t.check(bool(h2["ok"]), "开猎手")
		t.check(f.run.events.pending.has("hunter"), "原地开回：提示接回")
	else:
		t.check(false, "猎手没装上")
	var w := _apply(m, "w", &"wear", false)
	var at := int(f.run._paused.get("wear", -1))
	t.eq(at, f.run._clock_total(), "暂停记在当前步")
	t.eq(int(w["load_signals"]), 0, "负重级别没变：不发负重信号（原规则只在级别变时发）")
	H._step_once(f.run)
	var back := _apply(m, "w2", &"wear", true)
	t.check(bool(back["ok"]), "恢复")
	t.eq(f.run.module_actions(&"wear", f.run._clock_total()), at, "暂停期间的步不算进 wear")
	S.cleanup(prefix)


static func run_continue(t: TestCase) -> void:
	t.begin("MOD-159 · 读档：当局关掉的项写进设置，正式续玩按设置仍关；pending 项续玩仍装不上（同一章节清单）")
	var c := H._content()
	var prefix := "mod159_cont"
	var f := _flow(prefix)
	var m := Mod159Run.attach(f)
	_apply(m, "w", &"wear", false)
	_apply(m, "e", &"erosion", true)
	t.check(f.save(), "存档")
	var g := S.flow(c, prefix, 10000.0, null, true)
	g.settings = GameSettings.load_from(g.settings_path)
	t.check(g.continue_run(), "正式续玩")
	if g.run != null:
		t.eq(g.run.module_status(&"wear").reason, "paused", "wear 续玩仍关")
		t.eq(g.run.module_status(&"erosion").reason, "not_installed", "erosion 续玩仍装不上")
		var mg := Mod159Run.attach(g)
		t.eq(String(mg.look(&"erosion", true)["predict"]), Mod159Switch.ST_PENDING, "读回后仍报 pending")
	S.cleanup(prefix)
