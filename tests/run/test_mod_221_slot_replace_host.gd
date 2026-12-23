extends RefCounted
## MOD-221：新建和删除存档失败时保住原档（宿主 GameFlow.new_game_in / delete_slot + 读档页 new_game_here / delete_slot）。
## 临时目录两档：第 1 位 111 金 + 1 把刀（当前位，内存再改 999），第 2 位 222 金 + 1 把刀。
## 失败用注入（容器里是 root，改目录权限挡不住写），原档写失败用目录占住临时写入位置（同检验线）。

const T := preload("res://tests/run/test_qa_tutorial_claim.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_198/mod198_keys.gd")
const UI := preload("res://ui/game/slots_screen.gd")
const PREFIX := "mod221_"


static func _root(tag: String) -> String:
	return "user://test_mod221_%s_slots" % tag


static func _wipe(tag: String) -> void:
	var s := SaveSlots.new(_root(tag))
	for n in range(1, SaveSlots.COUNT + 1):
		var d := ProjectSettings.globalize_path(AtomicFile.tmp_path(s.meta_path(n)))
		if DirAccess.dir_exists_absolute(d):
			DirAccess.remove_absolute(d)
		for p in Mod198Slots._files(s, n):
			for q in [p, String(p) + GameFlow.STASH_SUFFIX]:
				if FileAccess.file_exists(q):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(q))
		s.remove(n)
	S.cleanup(PREFIX + tag)


static func _two(c: TestSupport.Content, tag: String, second := true) -> GameFlow:
	_wipe(tag)
	var f := S.flow(c, PREFIX + tag, 0.0, c.meta_rules)
	f.chapters = GameFlow.load_chapters(&"")
	f.settings = GameSettings.new()
	f.slots = SaveSlots.new(_root(tag))
	for n in ([2, 1] if second else [1]):
		f.use_slot(n)
		f.meta.funds = 111 * n
		f.meta.warehouse.try_add(ItemInstance.create(c.items.get_def(&"knife")), true)
		f.save_meta()
		f.save_meta()     # 两次：带上一份（.prev），删 / 挪一半才有第二个文件
	f.meta.funds = 999
	return f


static func _state(f: GameFlow) -> Array:
	return [f.slot, f.meta.funds, f.meta.warehouse.item_count(), f.meta_path, f.save_path, f.settings.save_slot]


static func _disk_slot(f: GameFlow) -> int:
	return GameSettings.load_from(f.settings_path).save_slot


static func _disk(f: GameFlow, c: TestSupport.Content, n: int) -> Array:
	var p := f.slots.meta_path(n)
	var m := MetaSave.read(c.items, p, c.meta_rules) if MetaSave.exists(p) else null
	return [m.funds, m.warehouse.item_count()] if m != null else [-1, -1]


static func _stash_left(f: GameFlow, n: int) -> int:
	var k := 0
	for p in Mod198Slots._files(f.slots, n):
		if FileAccess.file_exists(String(p) + GameFlow.STASH_SUFFIX):
			k += 1
	return k


static func _screen(f: GameFlow) -> Node:
	var screen = UI.new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.SLOTS
	f.show_slots()
	screen.open({})
	return screen


static func run_new_ok_once(t: TestCase) -> void:
	t.begin("MOD-221 · 空位新建：原档先存、新档写成读回才切位；设置落盘；新档只建一次；两次重启都在新位")
	var c := T._content()
	var f := _two(c, "ok", false)
	t.check(f.new_game_in(2), "第 2 位新建")
	t.check(f.slot == 2 and f.meta_path == f.slots.meta_path(2) and f.settings.save_slot == 2, "切到第 2 位")
	t.eq(_disk_slot(f), 2, "设置落盘 = 2")
	t.eq(_disk(f, c, 1), [999, 1], "第 1 位先存成 999 + 1 件")
	t.eq(String(f.last_slot_op["created"]), "created", "核到目标真实落盘")
	t.eq(_stash_left(f, 2), 0, "没留暂存")
	for turn in 2:
		var g := S.flow(c, PREFIX + "ok", 0.0, c.meta_rules, true)
		g.slots = SaveSlots.new(_root("ok"))
		g.settings = GameSettings.load_from(g.settings_path)
		g.use_slot(g.settings.save_slot)
		t.eq(g.slot, 2, "第 %d 次重启在第 2 位" % (turn + 1))
	_wipe("ok")


static func run_new_failures(t: TestCase) -> void:
	t.begin("MOD-221 · 新建失败（原档写失败 / 目标 not_created / 设置写失败 / 暂存挪一半）：内存、槽号、路径、设置及落盘值不动，目标还原")
	var c := T._content()
	var cases := ["source", "not_created", "settings", "stash_half", "same_slot"]
	for mode: String in cases:
		var f := _two(c, mode)
		var target := 1 if mode == "same_slot" else 2
		var before := _state(f)
		var digest := Mod198Slots.digest(f.slots, target)
		var tmp := ""
		match mode:
			"source":
				tmp = T._block(f)
			"not_created", "same_slot":
				f.slot_meta_writer = func(_m: MetaState, _p: String) -> bool: return false
			"settings":
				f.slot_settings_writer = func() -> bool: return false
			"stash_half":
				var calls := [0]
				f.slot_file_mover = func(a: String, b: String) -> int:
					calls[0] += 1
					return ERR_CANT_CREATE if calls[0] == 2 else DirAccess.rename_absolute(a, b)
		var tk := f.slot_ticket(target, "replace")
		t.check(not f.new_game_in(target, tk), "%s：返回 false" % mode)
		var why := String(f.last_slot_op["why"])
		t.eq(why, {"source": "source_write_failed", "not_created": "not_created", "settings": "settings_write_failed",
			"stash_half": "stash_failed", "same_slot": "not_created"}[mode], "%s：原因" % mode)
		t.eq(_state(f), before, "%s：内存 999 + 1 件、槽号、路径、设置不动" % mode)
		t.eq(_disk_slot(f), 1, "%s：设置落盘仍 1" % mode)
		t.eq(Mod198Slots.digest(f.slots, target), digest, "%s：目标文件原样（摘要一致）" % mode)
		t.eq(_stash_left(f, target), 0, "%s：没留暂存" % mode)
		t.check(mode == "source" or String(f.last_slot_op["rollback"]) == "ok", "%s：还原 ok" % mode)
		t.check(f.slot_op_notice() != "", "%s：有提示" % mode)
		if tmp != "":
			T._unblock(tmp)
		_wipe(mode)


static func run_rollback_failed(t: TestCase) -> void:
	t.begin("MOD-221 · 还原失败：明说、暂存副本留着；不自动重试、不回写空档")
	var c := T._content()
	var f := _two(c, "rb")
	var digest := Mod198Slots.digest(f.slots, 2)
	var back := [false]
	f.slot_meta_writer = func(_m: MetaState, _p: String) -> bool:
		back[0] = true
		return false
	f.slot_file_mover = func(a: String, b: String) -> int: return ERR_CANT_CREATE if back[0] else DirAccess.rename_absolute(a, b)
	t.check(not f.new_game_in(2, f.slot_ticket(2, "replace")), "失败")
	t.eq(String(f.last_slot_op["rollback"]), "failed", "rollback = failed")
	t.check(_stash_left(f, 2) > 0, "暂存副本留着（%d 份）" % _stash_left(f, 2))
	t.check(not f.slots.exists(2), "目标没被写成空档")
	f.module_switches = {K.KEY: false}
	var n := f.slot_op_notice()
	t.check(n.contains(GameFlow.STASH_SUFFIX), "提示点出副本后缀（%s）" % n)
	t.eq(f.slot, 1, "仍在第 1 位")
	# 手动挪回副本后与原来一致
	f.slot_file_mover = Callable()
	for p in Mod198Slots._files(f.slots, 2):
		if FileAccess.file_exists(String(p) + GameFlow.STASH_SUFFIX):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(String(p) + GameFlow.STASH_SUFFIX), ProjectSettings.globalize_path(p))
	t.eq(Mod198Slots.digest(f.slots, 2), digest, "副本挪回 = 原档")
	_wipe("rb")


static func run_new_guards(t: TestCase) -> void:
	t.begin("MOD-221 · 凭据：过期（确认后目标变了）/ 新版档 / 无效 / 别的 op 都不动")
	var c := T._content()
	var f := _two(c, "guard")
	var tk := f.slot_ticket(2, "replace")
	var fa := FileAccess.open(f.slots.repair_path(2), FileAccess.WRITE)
	fa.store_string("{}")
	fa.close()
	var before := _state(f)
	t.check(not f.new_game_in(2, tk), "过期凭据：不建")
	t.eq(String(f.last_slot_op["why"]), "changed", "原因 changed")
	t.check(not f.new_game_in(2, f.slot_ticket(2, "delete")), "别的 op 的凭据：不建")
	t.check(not f.new_game_in(0) and not f.new_game_in(4), "无效位：不建")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f.slots.meta_path(2)))
	j["version"] = 9999
	var fb := FileAccess.open(f.slots.meta_path(2), FileAccess.WRITE)
	fb.store_string(JSON.stringify(j))
	fb.close()
	var d2 := Mod198Slots.digest(f.slots, 2)
	t.check(not f.new_game_in(2), "新版档：不覆盖")
	t.eq(String(f.last_slot_op["why"]), "newer", "原因 newer")
	t.eq(Mod198Slots.digest(f.slots, 2), d2, "新版档原样")
	t.eq(_state(f), before, "全程内存与设置不动")
	_wipe("guard")


static func run_delete_screen(t: TestCase) -> void:
	t.begin("MOD-221 · 读档页删除：两次确认；删当前位失败 → 解除武装、留页、提示，999 + 1 件在；回菜单与重启仍在；恢复后删干净不复活")
	var c := T._content()
	var f := _two(c, "del")
	var screen = _screen(f)
	var digest := Mod198Slots.digest(f.slots, 1)
	var disk0 := _disk(f, c, 1)
	f.slot_file_mover = func(_a: String, _b: String) -> int: return ERR_FILE_NO_PERMISSION
	t.check(not screen.delete_slot(1), "第一次：只武装")
	t.check(not screen.delete_slot(1), "第二次：删不掉，返回 false")
	t.eq(screen.armed_delete(), -1, "解除武装")
	t.eq(f.screen, GameFlow.Screen.SLOTS, "留在读档页")
	t.check(screen.notice_layer().current_text().contains(UiText.t("slots.delete_failed") % 1), "页顶：没能删除")
	t.eq([f.slot, f.meta.funds, f.meta.warehouse.item_count()], [1, 999, 1], "内存 999 + 1 件")
	t.eq(Mod198Slots.digest(f.slots, 1), digest, "磁盘原样（%s）" % [disk0])
	f.slot_file_mover = Callable()
	f.to_main_menu()
	t.eq(_disk(f, c, 1), [999, 1], "恢复后回菜单：999 + 1 件落盘（%s）" % [f.last_slot_op])
	var g := S.flow(c, PREFIX + "del", 0.0, c.meta_rules, true)
	g.slots = SaveSlots.new(_root("del"))
	g.settings = GameSettings.load_from(g.settings_path)
	g.use_slot(g.settings.save_slot)
	t.eq([g.slot, g.meta.funds, g.meta.warehouse.item_count()], [1, 999, 1], "重启：999 + 1 件")
	# 取消：武装后右键撤掉，再点只是重新武装
	var s2 = _screen(g)
	t.check(not s2.delete_slot(2), "武装第 2 位")
	t.check(s2.disarm_delete(), "取消")
	t.check(not s2.delete_slot(2) and g.slots.exists(2), "取消后再点：只是重新武装，第 2 位还在")
	# 过期：两次点之间第 2 位变了
	var fa := FileAccess.open(g.slots.repair_path(2), FileAccess.WRITE)
	fa.store_string("{}")
	fa.close()
	t.check(not s2.delete_slot(2), "过期：不删")
	t.check(g.slots.exists(2) and String(g.last_slot_op["why"]) == "changed", "第 2 位还在，原因 changed")
	t.check(s2.notice_layer().current_text().contains(UiText.t("slots.op_changed") % 2), "页顶：请重新确认")
	# 正常删当前位
	var first: bool = s2.delete_slot(1)
	var second: bool = s2.delete_slot(1)
	t.check(not first and second, "两次确认删第 1 位（%s / %s，%s）" % [first, second, g.last_slot_op])
	t.check(not g.slots.exists(1) and g.meta.funds == 0 and _stash_left(g, 1) == 0, "删干净，内存换空，没留副本")
	for turn in 2:
		var h := S.flow(c, PREFIX + "del", 0.0, c.meta_rules, true)
		h.slots = SaveSlots.new(_root("del"))
		h.settings = GameSettings.load_from(h.settings_path)
		h.use_slot(h.settings.save_slot)
		t.check(not h.slots.exists(1) or h.meta.funds == 0, "第 %d 次重启：第 1 位不复活" % (turn + 1))
		t.eq(_disk(h, c, 1), [-1, -1], "第 %d 次重启：磁盘没有第 1 位局外" % (turn + 1))
	screen.free()
	s2.free()
	_wipe("del")


static func run_delete_direct(t: TestCase) -> void:
	t.begin("MOD-221 · 直调删除：非当前位删一半 → 全挪回；空位；关辅助提示不影响保护；暂存清不掉只提示")
	var c := T._content()
	var f := _two(c, "deld")
	var digest := Mod198Slots.digest(f.slots, 2)
	var calls := [0]
	f.slot_file_mover = func(a: String, b: String) -> int:
		calls[0] += 1
		return ERR_CANT_CREATE if calls[0] == 2 else DirAccess.rename_absolute(a, b)
	t.check(not f.delete_slot(2), "删一半：失败")
	t.check(String(f.last_slot_op["why"]) == "not_removed" and String(f.last_slot_op["rollback"]) == "ok", "not_removed，还原 ok")
	t.eq(Mod198Slots.digest(f.slots, 2), digest, "第 2 位原样")
	t.eq([f.slot, f.meta.funds], [1, 999], "当前位不受影响")
	f.slot_file_mover = Callable()
	t.check(not f.delete_slot(3) and String(f.last_slot_op["why"]) == "empty", "空位：empty")
	f.module_switches = {K.KEY: false}
	f.slot_file_mover = func(_a: String, _b: String) -> int: return ERR_FILE_NO_PERMISSION
	t.check(not f.delete_slot(2), "关提示：照样不删")
	t.eq(f.slot_op_notice(), "", "关提示：没有提示")
	t.eq(Mod198Slots.digest(f.slots, 2), digest, "第 2 位原样")
	f.module_switches = {}
	f.slot_file_mover = Callable()
	f.slot_file_remover = func(_p: String) -> int: return ERR_FILE_NO_PERMISSION
	t.check(f.delete_slot(2), "暂存清不掉：仍算删了")
	t.check(not f.slots.exists(2) and bool(f.last_slot_op.get("stash_left", false)), "第 2 位已空，标 stash_left")
	t.eq(f.slot_op_notice(), UiText.t("slots.stash_left") % 2, "只提示")
	f.slot_file_remover = Callable()
	_wipe("deld")


static func run_new_screen(t: TestCase) -> void:
	t.begin("MOD-221 · 读档页「在这一位开新的游戏」：目标写不成 → 留页、提示，A 999 + 1 件不动；中英文提示")
	var c := T._content()
	var keep := UiText.lang
	for lang: String in ["zh", "en"]:
		UiText.lang = lang
		var f := _two(c, "nsc_" + lang, false)
		var screen = _screen(f)
		f.slot_meta_writer = func(_m: MetaState, _p: String) -> bool: return false
		t.check(not screen.new_game_here(2), "%s：没建成" % lang)
		t.eq(f.screen, GameFlow.Screen.SLOTS, "%s：留在读档页" % lang)
		t.check(screen.notice_layer().current_text().contains(UiText.t("slots.new_failed") % 2), "%s：页顶提示" % lang)
		t.eq([f.slot, f.meta.funds, f.meta.warehouse.item_count(), f.slots.exists(2)], [1, 999, 1, false], "%s：A 不动、第 2 位没留空档" % lang)
		screen.free()
		_wipe("nsc_" + lang)
	UiText.lang = keep
