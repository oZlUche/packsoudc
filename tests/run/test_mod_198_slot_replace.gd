extends RefCounted
## MOD-198：覆盖开新局与删除档位的结果核对。只在临时目录：当前与非当前档、只读新版、目标已替换、移除失败（没删 / 删一半）、
## 写入失败、重复请求、重启；备份与其他档字节不变；失败不假报新建成功。对照原版 new_game_in / delete_slot。

const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_198/mod198_keys.gd")
const M := preload("res://core/run/mod_198/mod198_slots.gd")
const PREFIX := "mod198_"


static func _root(tag: String) -> String:
	return "user://test_mod198_%s_slots" % tag


static func _wipe(tag: String) -> void:
	var s := SaveSlots.new(_root(tag))
	for n in range(1, SaveSlots.COUNT + 1):
		s.remove(n)
		if not DirAccess.dir_exists_absolute("%s/%d" % [_root(tag), n]):
			continue     # 全新环境里还没有这一位的目录
		for f in DirAccess.get_files_at("%s/%d" % [_root(tag), n]):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%d/%s" % [_root(tag), n, f]))
	S.cleanup(PREFIX + tag)


## 第 1 位 7 局（当前），第 2 位 3 局；第 3 位空，但有一份旧备份
static func _setup(tag: String) -> GameFlow:
	_wipe(tag)
	var c := TestSupport.load_content("free_mode", ["loadouts"])
	var f := S.flow(c, PREFIX + tag)
	f.slots = SaveSlots.new(_root(tag))
	f.use_slot(2)
	f.meta.runs = 3
	f.save_meta()
	var rf := FileAccess.open(f.slots.run_path(2), FileAccess.WRITE)
	rf.store_string("{}")
	rf.close()
	f.use_slot(1)
	f.meta.runs = 7
	f.save_meta()
	f.slots.ensure_dir(3)
	var fa := FileAccess.open("%s/3/meta.json.1.bak" % _root(tag), FileAccess.WRITE)
	fa.store_string("old backup")
	fa.close()
	return f


static func _bak(tag: String) -> String:
	return FileAccess.get_md5("%s/3/meta.json.1.bak" % _root(tag))


static func run_replace(t: TestCase) -> void:
	t.begin("MOD-198 · 覆盖非当前档：核摘要、先存当前位、删后核原件、新档落盘才开局；其他档与备份字节不变")
	var f := _setup("rep")
	var d1 := FileAccess.get_md5(f.slots.meta_path(1))
	var bak := _bak("rep")
	var tk := M.check(f, 2, "replace")
	t.eq(String(tk["state"]), "occupied", "第 2 位：有档")
	var r := M.replace(f, tk)
	t.check(bool(r["ok"]), "覆盖成功")
	t.eq([r["source"], r["removed"], r["created"]], ["ok", "removed", "created"], "当前位存了、删干净、新档建好")
	t.check(f.slot == 2 and f.meta.runs == 0 and f.slots.exists(2), "切到第 2 位的新档")
	t.eq(FileAccess.get_md5(f.slots.meta_path(1)), d1, "第 1 位局外档字节不变（存档只多一份 .prev）")
	t.eq(_bak("rep"), bak, "第 3 位的旧备份字节不变")
	_wipe("rep")


static func run_switch_and_newer(t: TestCase) -> void:
	t.begin("MOD-198 · 关覆盖：有档的位不覆盖，空位照开；坏值只停覆盖；更新版本的档不覆盖；目标在凭据之后变了 changed")
	var f := _setup("sw")
	var off := M.replace(f, M.check(f, 2, "replace"), {K.KEY: false})
	t.check(not bool(off["ok"]) and String(off["why"]) == "off", "关：不覆盖第 2 位")
	t.eq(int(f.slots.summary(2, f.items)["runs"]), 3, "第 2 位还是 3 局")
	t.eq(String(M.replace(f, M.check(f, 2, "replace"), {K.KEY: 1})["why"]), "bad_value", "坏值：只停覆盖")
	var empty := M.replace(f, M.check(f, 3, "replace"), {K.KEY: false})
	t.check(bool(empty["ok"]) and f.slot == 3, "关：空位照开")
	var g := _setup("nw")
	var fa := FileAccess.open(g.slots.meta_path(2), FileAccess.WRITE)
	fa.store_string(JSON.stringify({"version": MetaState.SAVE_VERSION + 1}))
	fa.close()
	var nk := M.check(g, 2, "replace")
	t.eq(String(nk["state"]), "newer", "第 2 位是更新版本")
	t.eq(String(M.replace(g, nk)["why"]), "newer", "不覆盖更新版本")
	var h := _setup("ch")
	var tk := M.check(h, 2, "replace")
	h.use_slot(2)
	h.meta.runs = 4
	h.save_meta()
	h.use_slot(1)
	t.eq(String(M.replace(h, tk)["why"]), "changed", "凭据之后目标被替换：changed，不删")
	t.eq(int(h.slots.summary(2, h.items)["runs"]), 4, "第 2 位留着新内容")
	for tag in ["sw", "nw", "ch"]:
		_wipe(tag)


static func run_remove_and_write_fail(t: TestCase) -> void:
	t.begin("MOD-198 · 删不掉 not_removed、删一半 unknown：都不开新档；新档写不下 not_created：不开局、不报成功")
	var f := _setup("rf")
	var d2 := M.digest(f.slots, 2)
	var r := M.replace(f, M.check(f, 2, "replace"), {}, func(_n: int) -> void: pass)
	t.check(not bool(r["ok"]) and String(r["why"]) == "not_removed", "删不掉：not_removed")
	t.eq(M.digest(f.slots, 2), d2, "第 2 位原样")
	t.eq(f.slot, 1, "没切")
	var half := M.replace(f, M.check(f, 2, "replace"), {}, func(n: int) -> void: AtomicFile.remove(f.slots.meta_path(n)))
	t.eq(String(half["why"]), "unknown", "只删了局外：unknown，状态不明")
	t.eq(f.slot, 1, "没切、没开新档")
	var g := _setup("wf")
	var w := M.replace(g, M.check(g, 2, "replace"), {}, Callable(), func() -> bool: return false)
	t.check(not bool(w["ok"]) and String(w["created"]) == "not_created", "新档写不下：not_created")
	t.check(g.run == null and not g.slots.exists(2), "没开局，第 2 位确实没档")
	var h := _setup("sf")
	h.meta_path = h.meta_path + ".dir"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(h.meta_path))
	var sf := M.replace(h, M.check(h, 2, "replace"))
	t.eq(String(sf["why"]), "source_write_failed", "当前位存不下：不删第 2 位")
	t.eq(int(h.slots.summary(2, h.items)["runs"]), 3, "第 2 位还在")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(h.meta_path))
	for tag in ["rf", "wf", "sf"]:
		_wipe(tag)


static func run_delete(t: TestCase) -> void:
	t.begin("MOD-198 · 删除：当前位删干净才换空局外；删不掉不换（原版照换）；非当前位不动内存；重复请求 changed；空位 empty")
	var f := _setup("del")
	var d2 := M.digest(f.slots, 2)
	var keep := M.delete(f, M.check(f, 1, "delete"), func(_n: int) -> void: pass)
	t.check(not bool(keep["ok"]) and String(keep["why"]) == "not_removed", "删不掉：not_removed")
	t.eq(f.meta.runs, 7, "内存里的局外没换")
	var tk := M.check(f, 1, "delete")
	var ok := M.delete(f, tk)
	t.check(bool(ok["ok"]) and bool(ok["reset"]) and f.meta.runs == 0, "当前位删干净：换空局外")
	t.check(not f.slots.exists(1), "第 1 位没了")
	t.eq(M.digest(f.slots, 2), d2, "第 2 位字节不变")
	t.eq(String(M.delete(f, tk)["why"]), "changed", "重复请求：changed")
	t.eq(String(M.delete(f, M.check(f, 3, "delete"))["why"]), "empty", "空位：empty")
	var other := M.delete(f, M.check(f, 2, "delete"))
	t.check(bool(other["ok"]) and not bool(other["reset"]), "非当前位：删了，不动内存")
	var g := _setup("delh")
	g.delete_slot(1)
	t.eq(g.meta.runs, 0, "（对照）原版删当前位：换空局外（不核删没删掉）")
	_wipe("del")
	_wipe("delh")


static func run_restart(t: TestCase) -> void:
	t.begin("MOD-198 · 覆盖后连续两次重启：设置记着新位，新档在、其他档字节不变")
	var f := _setup("boot")
	t.check(bool(M.replace(f, M.check(f, 2, "replace"))["ok"]), "覆盖第 2 位")
	var d := M.digest(f.slots, 1) + "|" + M.digest(f.slots, 2)
	var c := TestSupport.load_content("free_mode", ["loadouts"])
	for turn in 2:
		var g := S.flow(c, PREFIX + "boot", 10000.0, null, true)
		g.slots = SaveSlots.new(_root("boot"))
		g.settings = GameSettings.load_from(g.settings_path)
		g.use_slot(g.settings.save_slot)
		t.check(g.slot == 2 and g.profile_exists(), "第 %d 次重启：在第 2 位，有档" % (turn + 1))
		t.eq(M.digest(g.slots, 1), d.split("|")[0], "第 %d 次重启：第 1 位字节不变" % (turn + 1))
	_wipe("boot")
