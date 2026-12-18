extends RefCounted
## MOD-207：读取存档前保护原档与未落盘进度（宿主 GameFlow.load_slot 接 Mod192Switch）。
## 临时目录两档：A（第 1 位）金币 111、B（第 2 位）金币 222；A 内存改 999 后用目录占住局外文件位置让写入真失败。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_192/mod192_keys.gd")
const PREFIX := "mod207_"


static func _root(tag: String) -> String:
	return "user://test_mod207_%s_slots" % tag


static func _wipe(tag: String) -> void:
	var s := SaveSlots.new(_root(tag))
	for n in range(1, SaveSlots.COUNT + 1):
		var d := ProjectSettings.globalize_path(AtomicFile.tmp_path(s.meta_path(n)))
		if DirAccess.dir_exists_absolute(d):
			DirAccess.remove_absolute(d)
		s.remove(n)
	S.cleanup(PREFIX + tag)


## A 111（当前位），B 222；run = A 有没有进行中的一局
static func _two(c, tag: String, run := false) -> GameFlow:
	_wipe(tag)
	var f := S.flow(c, PREFIX + tag)
	f.settings = GameSettings.new()
	f.slots = SaveSlots.new(_root(tag))
	f.use_slot(2)
	f.meta.funds = 222
	f.save_meta()
	f.use_slot(1)
	f.meta.funds = 111
	f.save_meta()
	if run:
		f.begin(c.chapter, GF._loadout(c, &"standard"), 1)
		f.save()
	return f


## 真断写（同检验线）：用目录占住局外文件的临时写入位置，原文件原样在盘上
static func _block(f: GameFlow) -> String:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	DirAccess.make_dir_recursive_absolute(tmp)
	return tmp


static func _unblock(tmp: String) -> void:
	DirAccess.remove_absolute(tmp)


static func _disk_funds(f: GameFlow, n: int) -> int:
	var m := MetaSave.read(f.items, f.slots.meta_path(n), f.meta_rules, f.tech_defs)
	return m.funds if m != null else -1


static func _reload(c, tag: String) -> GameFlow:
	var g := S.flow(c, PREFIX + tag, 10000.0, null, true)
	g.slots = SaveSlots.new(_root(tag))
	g.settings = GameSettings.load_from(g.settings_path)
	g.use_slot(g.settings.save_slot)
	return g


static func run_write_failed_stays(t: TestCase) -> void:
	t.begin("MOD-207 · 断写：读 B 不切，原局、路径、设置、内存 999 都留着；磁盘 A 仍 111；重复按也一样；恢复后再读切过去，重启 A = 999")
	var c := GF._content()
	var f := _two(c, "fail")
	f.meta.funds = 999
	var meta := f.meta
	var path := f.meta_path
	var real := _block(f)
	t.check(not f.save_meta(), "（前提）原档确实写不进")
	for i in 2:
		t.check(not f.load_slot(2), "第 %d 次读 B：返回 false" % (i + 1))
		t.eq(String(f.last_slot_switch.get("why", "")), "source_write_failed", "原因 source_write_failed")
		t.check(f.slot == 1 and f.meta == meta and f.meta.funds == 999 and f.meta_path == path, "留在 A：同一份内存 999、路径不变")
		t.eq(f.settings.save_slot, 1, "设置还记 A")
	t.eq(f.slot_switch_notice(), UiText.t("slots.write_failed") % 1, "可重试提示")
	t.eq(f.slot_switch_notice(), "", "提示读一次清一次")
	_unblock(real)
	t.eq(_disk_funds(f, 1), 111, "磁盘 A 仍 111")
	t.eq(_disk_funds(f, 2), 222, "磁盘 B 仍 222")
	t.check(f.load_slot(2), "恢复可写后再读 B：成了")
	t.check(f.slot == 2 and f.meta.funds == 222, "到了 B 222")
	t.eq(String(f.last_slot_switch["source"]), "ok", "原档写成")
	t.check(bool(f.last_slot_switch["opened"]), "B 打开了")
	t.eq(_disk_funds(f, 1), 999, "A 落盘 999")
	for turn in 2:
		var g := _reload(c, "fail")
		t.check(g.slot == 2 and g.meta.funds == 222, "第 %d 次重启：在 B 222" % (turn + 1))
	var h := _reload(c, "fail")
	t.check(h.load_slot(1) and h.meta.funds == 999, "重启后读 A = 999")
	_wipe("fail")


static func run_natural_trade(t: TestCase) -> void:
	t.begin("MOD-207 · 自然交易后断写：仓库卖一件，卖的钱只在内存；读 B 不切，钱和少掉的那件都在内存里，恢复后带进磁盘")
	var c := GF._content()
	var f := _two(c, "trade")
	var def: ItemDef = null
	for id in c.items.ids():
		var d: ItemDef = c.items.get_def(id)
		if MetaState.keeps(d) and not d.is_unique() and not d.is_ticket() and not d.is_commission() and ItemValue.of(d) > 0:
			def = d
			break
	t.check(def != null and f.meta.grant([def]) == 1, "仓库放一件")
	t.check(f.save_meta(), "落盘")
	var uid := -1
	for inst in f.meta.warehouse.items():
		uid = inst.uid
	var real := _block(f)
	var got := f.sell_item(uid)
	t.check(got > 0, "卖了 %d 金（写盘失败，只在内存）" % got)
	var funds := f.meta.funds
	t.check(not f.load_slot(2), "读 B：不切")
	t.check(f.slot == 1 and f.meta.funds == funds and f.meta.warehouse.get_item(uid) == null, "内存仍是卖完的样子")
	_unblock(real)
	t.eq(_disk_funds(f, 1), 111, "磁盘还是卖之前")
	t.check(f.load_slot(2) and f.slot == 2, "恢复后读 B")
	t.eq(_disk_funds(f, 1), funds, "卖的钱落进 A")
	_wipe("trade")


static func run_same_slot(t: TestCase) -> void:
	t.begin("MOD-207 · 同位读取：不调 use_slot、不从磁盘重读；内存 999 保留，走原菜单继续（有局 = 接着这一局）")
	var c := GF._content()
	var f := _two(c, "same")
	f.meta.funds = 999     # 未落盘（原版同位读会 use_slot 从磁盘重读，退回 111）
	var meta := f.meta
	t.check(f.load_slot(1), "同位读 A：成（无局 → 基地）")
	t.check(f.meta == meta and f.meta.funds == 999, "没清内存，仍 999")
	t.eq(String(f.last_slot_switch["why"]), "same_slot", "原因 same_slot")
	t.eq(f.screen, GameFlow.Screen.META, "进基地（原菜单继续）")
	t.eq(_disk_funds(f, 1), 111, "磁盘没被动（同位不写、不读）")
	var g := _two(c, "same_run", true)
	t.check(g.load_slot(1) and g.run != null, "有局：同位读 = 原菜单继续，接着这一局")
	_wipe("same")
	_wipe("same_run")


static func run_targets(t: TestCase) -> void:
	t.begin("MOD-207 · 空位、无效、坏档、只读新版、目标打不开：各自结果分开核，原档已写成时不丢")
	var c := GF._content()
	var f := _two(c, "tgt")
	f.meta.funds = 999
	t.check(not f.load_slot(3), "空位：false")
	t.eq(String(f.last_slot_switch["why"]), "empty", "原因 empty")
	t.check(not f.load_slot(0) and not f.load_slot(4), "无效位：false")
	t.check(f.slot == 1 and f.meta.funds == 999, "都留在 A")
	t.eq(_disk_funds(f, 1), 111, "空位与无效不写原档")
	# 坏档：第 3 位局外读不出，打开会先备份
	f.slots.ensure_dir(3)
	var fa := FileAccess.open(f.slots.meta_path(3), FileAccess.WRITE)
	fa.store_string("{not json")
	fa.close()
	var bad := f.load_slot(3)
	t.eq(String(f.last_slot_switch["target"]), "bad", "坏档：target = bad")
	t.check(String(f.last_slot_switch["source"]) == "ok" and f.slot == 3, "原档写成，切到第 3 位")
	t.check(not bad or f.screen == GameFlow.Screen.META, "坏档：打开了就进基地（新局外）")
	t.check(f.backup_notice() != "", "备份提示在（%s）" % f.backup_notice())
	t.eq(_disk_funds(f, 1), 999, "A 写成 999")
	# 只读新版：B 是更新版本的档
	var g := _two(c, "newer")
	g.meta.funds = 999
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.slots.meta_path(2)))
	j["version"] = 9999
	var fb := FileAccess.open(g.slots.meta_path(2), FileAccess.WRITE)
	fb.store_string(JSON.stringify(j))
	fb.close()
	t.check(not g.load_slot(2), "新版目标：不算打开成功")
	t.eq(String(g.last_slot_switch["target"]), "newer", "target = newer")
	t.check(String(g.last_slot_switch["source"]) == "ok" and not bool(g.last_slot_switch["opened"]), "原档写成、opened = false 分开报")
	t.check(g.backup_notice() != "", "读档页用只读新版那一句")
	t.eq(g.slot_switch_notice(), "", "不再叠一句打开失败")
	t.eq(_disk_funds(g, 1), 999, "A 写成 999，不丢")
	_wipe("tgt")
	_wipe("newer")


static func run_hint_switch(t: TestCase) -> void:
	t.begin("MOD-207 · 关辅助提示（assist.slot_switch_guard = false / 坏值）：照样不切、不丢进度，只是不出提示")
	var c := GF._content()
	for v in [false, "x"]:
		var f := _two(c, "hint")
		f.module_switches = {K.KEY: v}
		f.meta.funds = 999
		var real := _block(f)
		t.check(not f.load_slot(2), "%s：不切" % [v])
		t.check(f.slot == 1 and f.meta.funds == 999, "%s：留在 A 999" % [v])
		t.eq(f.slot_switch_notice(), "", "%s：不出提示" % [v])
		_unblock(real)
		t.eq(_disk_funds(f, 1), 111, "%s：磁盘 A 111" % [v])
		_wipe("hint")


static func run_injected_writer(t: TestCase) -> void:
	t.begin("MOD-207 · 写入口注入写错：与真断写同结果；两轮独立读回磁盘一致")
	var c := GF._content()
	var f := _two(c, "inj", true)
	var run := f.run
	f.slot_switch_writer = func() -> bool: return false
	t.check(not f.load_slot(2), "注入写错：不切")
	t.check(f.run == run and f.slot == 1, "原局实例不换")
	var md5 := FileAccess.get_md5(f.slots.meta_path(1)) + FileAccess.get_md5(f.slots.meta_path(2))
	for turn in 2:
		var g := _reload(c, "inj")
		t.check(g.slot == 1 and g.meta.funds == 111, "第 %d 轮读回：A 111" % (turn + 1))
		t.eq(FileAccess.get_md5(g.slots.meta_path(1)) + FileAccess.get_md5(g.slots.meta_path(2)), md5, "第 %d 轮：两档磁盘不变" % (turn + 1))
	_wipe("inj")
