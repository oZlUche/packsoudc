extends RefCounted
## MOD-192：切换存档位与当前档写入分开。临时目录两档（局数不同，第 1 位有进行中的一局），对照原版 load_slot：
## 原档写错、只读、空位、无效、坏目标（备份来源）、重复请求、开关、连续两次重启；比对路径、磁盘摘要、当前位与这一局。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_192/mod192_keys.gd")
const W := preload("res://core/run/mod_192/mod192_switch.gd")
const PREFIX := "mod192_"


static func _root(tag: String) -> String:
	return "user://test_mod192_%s_slots" % tag


static func _wipe(tag: String) -> void:
	var s := SaveSlots.new(_root(tag))
	for n in range(1, SaveSlots.COUNT + 1):
		s.remove(n)
	S.cleanup(PREFIX + tag)


## 两档：第 1 位 7 局 + 进行中的一局，第 2 位 3 局；当前在第 1 位
static func _two(c, tag: String) -> GameFlow:
	_wipe(tag)
	var f := S.flow(c, PREFIX + tag)
	f.slots = SaveSlots.new(_root(tag))
	f.use_slot(2)
	f.meta.runs = 3
	f.save_meta()
	f.use_slot(1)
	f.meta.runs = 7
	f.save_meta()
	f.begin(c.chapter, GF._loadout(c, &"standard"), 1)
	f.save()
	return f


static func _md5(f: GameFlow, n: int) -> String:
	return FileAccess.get_md5(f.slots.meta_path(n)) + "/" + FileAccess.get_md5(f.slots.run_path(n))


static func run_normal(t: TestCase) -> void:
	t.begin("MOD-192 · 正常切换：原档写成、切到第 2 位的局外；第 2 位磁盘不变；不跨档覆盖")
	var c := GF._content()
	var f := _two(c, "ok")
	var d2 := _md5(f, 2)
	var r := W.switch(f, 2)
	t.check(bool(r["ok"]) and String(r["source"]) == "ok", "原档写成、切了")
	t.check(f.slot == 2 and f.meta.runs == 3 and f.meta_path == f.slots.meta_path(2), "当前位、局外、路径都是第 2 位")
	t.check(f.run == null, "第 1 位的那一局不带过来")
	t.eq(int(f.slots.summary(1, c.items)["runs"]), 7, "第 1 位磁盘还是 7 局")
	t.check(f.slots.has_run(1), "第 1 位进行中的一局留在磁盘")
	t.eq(FileAccess.get_md5(f.slots.meta_path(2)), d2.split("/")[0], "第 2 位局外文件没被写")
	t.eq(String(W.switch(f, 2)["why"]), "same_slot", "重复请求：same_slot，不重开")
	_wipe("ok")


static func run_write_failed(t: TestCase) -> void:
	t.begin("MOD-192 · 原档写错：候选不切、这一局与局外原样、可再试；原版 load_slot 照切（写失败被切换成功盖住）")
	var c := GF._content()
	var f := _two(c, "fail")
	var run := f.run
	var d := _md5(f, 1) + _md5(f, 2)
	var r := W.switch(f, 2, "load", {}, func() -> bool: return false)
	t.check(not bool(r["ok"]) and String(r["why"]) == "source_write_failed", "写错：不切，原因单列")
	t.check(f.slot == 1 and f.run == run and f.meta.runs == 7, "当前位、这一局、局外原样")
	t.eq(_md5(f, 1) + _md5(f, 2), d, "两档磁盘都没动")
	var again := W.switch(f, 2)
	t.check(bool(again["ok"]) and f.slot == 2, "再试（写得进去）：切了")
	# 原版：真让写失败（局外路径指到一个目录上），load_slot 仍返回成功
	var g := _two(c, "host")
	var dir := g.meta_path + ".dir"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	g.meta_path = dir
	g.meta.runs = 8
	t.check(not g.save_meta(), "（对照）原档确实写不进")
	t.check(not g.load_slot(2) and g.slot == 1 and g.meta.runs == 8, "MOD-207 接线后：宿主 load_slot 写不进就不切，8 局留在内存")
	t.eq(int(g.slots.summary(1, c.items)["runs"]), 7, "第 1 位磁盘仍 7 局（没写成，也没被覆盖）")
	var h := _two(c, "host2")
	h.meta_path = dir
	h.meta.runs = 8
	var hr := W.switch(h, 2)
	t.eq(String(hr["why"]), "source_write_failed", "候选用真存盘：同样写不进时不切")
	t.eq(h.slot, 1, "留在第 1 位")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	for tag in ["fail", "host", "host2"]:
		_wipe(tag)


static func run_switch_off_and_bad(t: TestCase) -> void:
	t.begin("MOD-192 · 开关：关 = 照原版切但照实报原档写失败；坏值同关并说明；缺键 = 拦")
	var c := GF._content()
	var f := _two(c, "off")
	var r := W.switch(f, 2, "load", {K.KEY: false}, func() -> bool: return false)
	t.check(bool(r["ok"]) and f.slot == 2, "关：切了")
	t.check(String(r["source"]) == "write_failed" and String(r["why"]) == "switched_after_write_failed", "关：原档写失败照实报")
	var g := _two(c, "bad")
	var b := W.switch(g, 2, "load", {K.KEY: "x"}, func() -> bool: return false)
	t.check(bool(b["ok"]) and String(b["why"]) == "bad_value", "坏值：照原版切，原因 bad_value")
	t.eq(String(K.resolve({})["why"]), "default", "缺键 = 默认拦")
	_wipe("off")
	_wipe("bad")


static func run_targets(t: TestCase) -> void:
	t.begin("MOD-192 · 目标：无效 / 空位（读取）不写原档、不切；空位（打开）照开；只读原档不写；坏目标只读查询不备份，打开时备份在目标位自己的目录")
	var c := GF._content()
	var f := _two(c, "tgt")
	var d1 := _md5(f, 1)
	for n in [0, 4]:
		var r := W.switch(f, n)
		t.check(String(r["target"]) == "invalid" and String(r["source"]) == "none", "第 %d 位：invalid，没写原档" % n)
	var e := W.switch(f, 3)
	t.check(String(e["why"]) == "empty" and String(e["source"]) == "none" and f.slot == 1, "读空位：empty，没写、没切")
	t.check(not f.load_slot(3), "（对照）原版读空位也是 false")
	t.eq(_md5(f, 1), d1, "第 1 位磁盘没动")
	# 坏目标：第 3 位放一份读不出的局外
	f.slots.ensure_dir(3)
	var fa := FileAccess.open(f.slots.meta_path(3), FileAccess.WRITE)
	fa.store_string("{not json")
	fa.close()
	t.eq(String(W.target(f, 3)["state"]), "bad", "只读查询：bad")
	t.check(FileAccess.file_exists(f.slots.meta_path(3)), "只读查询：没备份走")
	var o := W.switch(f, 3, "open")
	t.check(bool(o["ok"]) and f.slot == 3, "打开坏目标：切过去（新局外）")
	t.check(String(o["backup"]).begins_with(_root("tgt") + "/3/"), "备份在第 3 位自己的目录（%s）" % o["backup"])
	t.eq(int(f.slots.summary(1, c.items)["runs"]), 7, "第 1 位没被覆盖")
	# 只读：当前位是更新版本的档
	var g := _two(c, "ro")
	g.newer_slot = 99
	var r2 := W.switch(g, 2)
	t.check(bool(r2["ok"]) and String(r2["source"]) == "readonly", "只读原档：不写，照切")
	_wipe("tgt")
	_wipe("ro")


static func run_restart(t: TestCase) -> void:
	t.begin("MOD-192 · 连续两次重启：设置记着切过去的位，局外、局与磁盘摘要不变；第 1 位那一局还能接着玩")
	var c := GF._content()
	var f := _two(c, "boot")
	t.check(bool(W.switch(f, 2)["ok"]), "切到第 2 位")
	var d := _md5(f, 1) + _md5(f, 2)
	for turn in 2:
		var g := S.flow(c, PREFIX + "boot", 10000.0, null, true)
		g.slots = SaveSlots.new(_root("boot"))
		g.settings = GameSettings.load_from(g.settings_path)
		g.use_slot(g.settings.save_slot)
		t.check(g.slot == 2 and g.meta.runs == 3, "第 %d 次重启：在第 2 位" % (turn + 1))
		t.eq(_md5(g, 1) + _md5(g, 2), d, "第 %d 次重启：两档磁盘摘要不变" % (turn + 1))
	var h := S.flow(c, PREFIX + "boot", 10000.0, null, true)
	h.slots = SaveSlots.new(_root("boot"))
	h.settings = GameSettings.load_from(h.settings_path)
	h.use_slot(h.settings.save_slot)
	var back := W.switch(h, 1)
	t.check(bool(back["ok"]) and h.slot == 1 and h.run != null, "切回第 1 位：那一局接着玩")
	_wipe("boot")
