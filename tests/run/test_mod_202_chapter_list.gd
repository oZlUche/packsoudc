extends RefCounted
## MOD-202：可选章节与永久开图资格分离。只在临时目录：新档、教程逐段、主图没开、全部解锁往返、空候选兜底、同序号（切片）、
## 老切片档、换档与解锁变化后旧凭据作废、辅助说明开关不改准入；对照原版 available_chapters 顺序，局外字节不变。

const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_202/mod202_keys.gd")
const M := preload("res://core/run/mod_202/mod202_list.gd")
const PREFIX := "mod202_"


static func _root(tag: String) -> String:
	return "user://test_mod202_%s_slots" % tag


static func _wipe(tag: String) -> void:
	var s := SaveSlots.new(_root(tag))
	for n in range(1, SaveSlots.COUNT + 1):
		s.remove(n)
		if not DirAccess.dir_exists_absolute("%s/%d" % [_root(tag), n]):
			continue
		for f in DirAccess.get_files_at("%s/%d" % [_root(tag), n]):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%d/%s" % [_root(tag), n, f]))
	S.cleanup(PREFIX + tag)


static func _flow(tag: String, prof: StringName = &"") -> GameFlow:
	_wipe(tag)
	var c := TestSupport.load_content("free_mode", ["loadouts"])
	var f := S.flow(c, PREFIX + tag)
	if prof != &"":
		f.profile = prof
	f.chapters = GameFlow.load_chapters(f.profile)
	f.slots = SaveSlots.new(_root(tag))
	f.use_slot(1)
	f.save_meta()
	return f


static func _orig(f: GameFlow) -> Array:
	return f.available_chapters().map(func(c: ChapterDef) -> String: return String(c.id))


static func _row(v: Dictionary, id: String) -> Dictionary:
	for r in v["rows"]:
		if String(r["id"]) == id:
			return r
	return {}


static func run_tutorial_steps(t: TestCase) -> void:
	t.begin("MOD-202 · 新档到教程通完：每一步能选的顺序同原版；不能选的分 tutorial_first / cleared / locked / main_closed；不写局外")
	var f := _flow("tut")
	var md5 := FileAccess.get_md5(f.meta_path)
	var v := M.view(f)
	t.eq(v["ids"], _orig(f), "新档：同原版")
	t.eq(v["ids"], ["prologue"], "新档只列第一段")
	t.eq([_row(v, "prologue")["source"], _row(v, "free_mode")["why"]], ["tutorial", "tutorial_first"], "教程段 / 其余等教程")
	f.meta.grant_unlock(&"prologue_done")
	v = M.view(f)
	t.eq(v["ids"], _orig(f), "第一段通了：同原版")
	t.eq(v["gate"], "prologue_2", "现在卡在第二段")
	f.meta.grant_unlock(&"prologue2_done")
	v = M.view(f)
	t.eq(v["ids"], _orig(f), "教程通完：同原版")
	t.eq(v["ids"], ["free_mode"], "只开入口图")
	t.eq([_row(v, "prologue")["why"], _row(v, "prologue_2")["why"], _row(v, "clockwork_hourglass")["why"]],
			["cleared", "cleared", "main_closed"], "通了的教程收起，主图没开")
	t.eq(_row(v, "free_mode")["source"], "permanent", "入口图靠局外记录")
	f.meta.grant_unlock(&"main:clockwork_hourglass")
	v = M.view(f)
	t.eq(v["ids"], _orig(f), "主图开了：同原版")
	t.eq(v["ids"], ["free_mode", "clockwork_hourglass"], "按 order 排")
	t.eq(FileAccess.get_md5(f.meta_path), md5, "只读：局外文件字节不变")
	_wipe("tut")


static func run_unlock_all(t: TestCase) -> void:
	t.begin("MOD-202 · 全部解锁往返：临时开的标 temporary，不进局外；关掉回原样；凭据跟着变")
	var f := _flow("all")
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	f.save_meta()
	var md5 := FileAccess.get_md5(f.meta_path)
	var before := M.view(f)
	f.settings.unlock_all = true
	var on := M.view(f)
	t.eq(on["ids"], _orig(f), "开着：同原版")
	t.eq(_row(on, "clockwork_hourglass")["source"], "temporary", "主图只靠全部解锁：temporary")
	t.eq(_row(on, "free_mode")["source"], "permanent", "入口图仍是局外记着的")
	t.check(not f.meta.has_unlock(&"main:clockwork_hourglass"), "不写永久开图")
	t.check(String(on["stamp"]) != String(before["stamp"]), "凭据变了")
	var tk := {"id": "clockwork_hourglass", "stamp": on["stamp"]}
	t.check(bool(M.confirm(f, tk)["ok"]), "开着时确认主图：能出")
	f.settings.unlock_all = false
	var off := M.view(f)
	t.eq([off["ids"], off["stamp"]], [before["ids"], before["stamp"]], "关掉：列表与凭据回原样")
	t.eq(String(M.confirm(f, tk)["why"]), "changed", "拿开着时的凭据确认：changed，不进主图")
	t.eq(String(M.confirm(f, {"id": "clockwork_hourglass", "stamp": off["stamp"]})["why"]), "main_closed", "新凭据：主图没开")
	t.eq(FileAccess.get_md5(f.meta_path), md5, "局外文件字节不变")
	_wipe("all")


static func run_fallback(t: TestCase) -> void:
	t.begin("MOD-202 · 空候选兜底：教程通完但一章都没解锁时，列出所有开了图的章（同原版），标 fallback；主图仍按开图条件")
	var f := _flow("fb")
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	var cut: Array[ChapterDef] = []
	for c in f.chapters:
		var d := c.duplicate() as ChapterDef
		if d.hidden_by_unlock == &"":
			d.requires_unlock = &"never_given"
		cut.append(d)
	f.chapters = cut
	var v := M.view(f)
	t.check(bool(v["fallback"]), "走了兜底")
	t.eq(v["ids"], _orig(f), "兜底：同原版")
	t.check(not (v["ids"] as Array).has("clockwork_hourglass"), "主图没开：兜底也不列")
	t.eq(_row(v, "free_mode")["source"], "fallback", "入口图靠兜底")
	_wipe("fb")


static func run_same_order(t: TestCase) -> void:
	t.begin("MOD-202 · 切片：教程与切片地图同序号 0；顺序同原版；上次选的图按 order 找时取后一个（同原版 _restore_last）；老切片档不锁")
	var f := _flow("so", SliceProfile.SLICE)
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	var v := M.view(f)
	t.eq(v["ids"], _orig(f), "切片通完：同原版")
	f.settings.unlock_all = true
	var w := M.view(f)
	var hid := f.chapters.filter(func(c: ChapterDef) -> bool: return c.hidden_by_unlock == &"")
	t.eq(w["ids"], _orig(f), "全部解锁：同原版")
	var p := M.pick_last(w, 0)
	var at := 0
	for i in hid.size():
		if (hid[i] as ChapterDef).order == 0:
			at = i
	t.eq(p["id"], String(hid[at].id), "同序号取后一个：同原版")
	var old := _flow("leg", SliceProfile.SLICE)
	old.meta.runs = 2
	old._open_legacy_slice()
	var lv := M.view(old)
	t.eq(lv["ids"], _orig(old), "老切片档：同原版")
	t.eq(lv["gate"], "", "老切片档不卡教程")
	_wipe("so")
	_wipe("leg")


static func run_confirm(t: TestCase) -> void:
	t.begin("MOD-202 · 确认按标识 + 凭据：解锁变化 / 换档后旧凭据 changed；列表变短不会落到别章；未知章 unknown")
	var f := _flow("cf")
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	f.meta.grant_unlock(&"main:clockwork_hourglass")
	f.save_meta()
	var v := M.view(f)
	var tk := {"id": "clockwork_hourglass", "stamp": v["stamp"]}
	var ok := M.confirm(f, tk)
	t.check(bool(ok["ok"]) and (ok["chapter"] as ChapterDef).id == &"clockwork_hourglass", "按标识确认：就是那一章")
	f.use_slot(2)
	f.save_meta()
	t.eq(String(M.confirm(f, tk)["why"]), "changed", "换到新档：changed")
	var v2 := M.view(f)
	t.eq(v2["ids"], _orig(f), "新档：同原版")
	t.eq(String(M.confirm(f, {"id": "clockwork_hourglass", "stamp": v2["stamp"]})["why"]), "tutorial_first", "新档里主图要先过教程")
	t.eq(String(M.confirm(f, {"id": "nowhere", "stamp": v2["stamp"]})["why"]), "unknown", "没有这章：unknown")
	f.use_slot(1)
	t.check(bool(M.confirm(f, tk)["ok"]), "切回原档、读回后：原凭据又对得上")
	f.meta.grant_unlock(&"extra_unlock")
	t.eq(String(M.confirm(f, tk)["why"]), "changed", "解锁变了：changed")
	_wipe("cf")


static func run_assist_switch(t: TestCase) -> void:
	t.begin("MOD-202 · 辅助说明开关：关 / 坏值只去掉原因，准入、顺序、凭据、确认结果都不变")
	var f := _flow("sw")
	f.meta.grant_unlock(&"prologue_done")
	var on := M.view(f)
	var off := M.view(f, {K.KEY: false})
	var bad := M.view(f, {K.KEY: "yes"})
	t.eq([off["ids"], off["stamp"], off["gate"]], [on["ids"], on["stamp"], on["gate"]], "关：准入、凭据不变")
	t.eq(_row(off, "free_mode")["why"], "", "关：不给原因")
	t.eq([bad["ids"], bad["assist"], bad["assist_why"]], [on["ids"], false, "bad_value"], "坏值：只停说明")
	var tk := {"id": "free_mode", "stamp": on["stamp"]}
	t.eq(String(M.confirm(f, tk, {K.KEY: false})["why"]), "closed", "关着确认教程外的章：一样拦，只是不说原因")
	t.eq(String(M.confirm(f, tk)["why"]), "tutorial_first", "开着：拦并说原因")
	_wipe("sw")


static func run_restart(t: TestCase) -> void:
	t.begin("MOD-202 · 两轮存读：读回后列表与凭据不变，查询不改局外")
	var f := _flow("rs")
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	f.save_meta()
	var v := M.view(f)
	var md5 := FileAccess.get_md5(f.meta_path)
	for turn in 2:
		f.use_slot(1)
		var w := M.view(f)
		t.eq([w["ids"], w["stamp"]], [v["ids"], v["stamp"]], "第 %d 次读回：同列表同凭据" % (turn + 1))
		t.eq(FileAccess.get_md5(f.meta_path), md5, "第 %d 次读回：局外字节不变" % (turn + 1))
	_wipe("rs")
