extends RefCounted
## MOD-180：读档修复报告的生成、按档一次消费、多屏展示分开。隔离临时目录里真写 last_repair.json，对照原版 repair_notice：
## 同档多次追加、主菜单与读取存档屏换顺序、切档再回、坏报告、删不掉（替身）、重启两轮、关摘要不藏警示；局外档物品与钱不变。

const S := preload("res://tests/run/flow_support.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const K := preload("res://core/run/mod_180/mod180_keys.gd")
const N := preload("res://core/run/mod_180/mod180_notice.gd")
const PREFIX := "mod180_"
const ROOT := "user://test_mod180"


static func _flow(tag: String, slot: int = 1) -> GameFlow:
	var f := S.flow(GF._content(), PREFIX + tag)
	f.slots = SaveSlots.new(ROOT + "_" + tag)
	f.slot = slot
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/%d" % [f.slots.root, slot]))
	return f


static func _report(f: GameFlow, refunds: int) -> void:
	var r := SaveReport.new()
	for i in refunds:
		r.refund(&"knife", 10 + i, "warehouse")
	f._note_repair(r)     # 原版的生成入口：写这一位的 last_repair.json


static func _wipe(tag: String) -> void:
	S.cleanup(PREFIX + tag)
	var full := ProjectSettings.globalize_path(ROOT + "_" + tag)
	if DirAccess.dir_exists_absolute(full):
		_rm(full)


static func _rm(full: String) -> void:
	for d in DirAccess.get_directories_at(full):
		_rm(full.path_join(d))
	for f in DirAccess.get_files_at(full):
		DirAccess.remove_absolute(full.path_join(f))
	DirAccess.remove_absolute(full)


static func run_same_as_host(t: TestCase) -> void:
	t.begin("MOD-180 · 同原版：同一份报告读出同一句；读完文件删掉；预览不删")
	var host := _flow("host")
	var cand := _flow("cand")
	_report(host, 2)
	_report(cand, 2)
	var pv := N.preview(N.path_of(cand))
	t.eq(String(pv["state"]), "ok", "预览：读得出")
	t.check(FileAccess.file_exists(N.path_of(cand)), "预览不删")
	var n := N.new()
	var a := host.repair_notice()
	var b := n.take(cand)
	t.check(a != "", "原版有一句（%s）" % a)
	t.eq(b, a, "候选同一句")
	t.eq(String(pv["summary"]), a, "预览也同一句")
	t.check(not FileAccess.file_exists(N.path_of(host)) and not FileAccess.file_exists(N.path_of(cand)), "两边读完都删")
	_wipe("host")
	_wipe("cand")


static func run_append_and_screens(t: TestCase) -> void:
	t.begin("MOD-180 · 同档多次追加并成一句；主菜单与读取存档屏谁先谁后都是同一句；本次开机只读一次文件；之后又来新报告换新的")
	var f := _flow("multi")
	_report(f, 1)
	_report(f, 2)
	var r := SaveReport.read(N.path_of(f))
	t.eq(r.refunded.size(), 3, "两次追加并成一份（3 件）")
	var n := N.new()
	var menu := n.notices(f)
	var slots := n.notices(f)
	t.eq(String(menu["repair"]), String(slots["repair"]), "主菜单、读取存档屏同一句")
	t.eq(n.takes, 1, "文件只读一次")
	var m := N.new()
	var g := _flow("multi2")
	_report(g, 3)
	var first := m.notices(g)
	var second := m.notices(g)
	t.eq(String(first["repair"]), String(second["repair"]), "换顺序：仍同一句")
	_report(f, 1)
	var fresh := n.take(f)
	t.check(fresh != String(menu["repair"]) and fresh != "", "又来新报告：换成新的一句")
	t.eq(n.takes, 2, "新报告才再读")
	_wipe("multi")
	_wipe("multi2")


static func run_switch_slot(t: TestCase) -> void:
	t.begin("MOD-180 · 切档再回：别的档不显示这一档的摘要（原版缓存不分档，会串）；回来仍是这一档的")
	var c := GF._content()
	var f := S.flow(c, PREFIX + "sw")
	f.slots = SaveSlots.new(ROOT + "_sw")
	for s in [1, 2]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/%d" % [f.slots.root, s]))
	f.slot = 1
	_report(f, 2)
	var n := N.new()
	var one := n.take(f)
	var host_one := ""
	var h := S.flow(c, PREFIX + "swh")
	h.slots = SaveSlots.new(ROOT + "_swh")
	for s in [1, 2]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/%d" % [h.slots.root, s]))
	h.slot = 1
	_report(h, 2)
	host_one = h.repair_notice()
	f.slot = 2
	h.slot = 2
	t.eq(n.take(f), "", "候选：二号档没有报告 → 空")
	t.eq(h.repair_notice(), host_one, "原版：二号档仍显示一号档那句（缓存不分档）")
	f.slot = 1
	t.eq(n.take(f), one, "候选：回到一号档仍是那句")
	_wipe("sw")
	_wipe("swh")


static func run_bad_and_kept(t: TestCase) -> void:
	t.begin("MOD-180 · 坏报告不删不显示（原版读不出也删）；删不掉（替身）不算确认，下次开机再显示")
	var f := _flow("bad")
	var path := N.path_of(f)
	var w := FileAccess.open(path, FileAccess.WRITE)
	w.store_string("{ not json")
	w.close()
	var n := N.new()
	t.eq(n.take(f), "", "坏报告：不显示")
	t.eq(String(n.states[N.slot_key(f)]), "bad", "状态 bad 单列")
	t.check(FileAccess.file_exists(path), "坏报告留着")
	var bn := n.notices(f)
	t.check(bool(bn["bad_notice"]), "摘要开着：给一次非阻断提示")
	t.check(not bool(n.notices(f)["bad_notice"]), "同一开机不再重复提示")
	t.check(not bool(N.new().notices(f, {K.KEY: false})["bad_notice"]), "摘要关着：不提示")
	# 先读出一句、之后同档变成坏报告：不拿旧摘要替代
	var o := _flow("oldtext")
	_report(o, 1)
	var on := N.new()
	t.check(on.take(o) != "", "先读出一句")
	var w2 := FileAccess.open(N.path_of(o), FileAccess.WRITE)
	w2.store_string("{ bad")
	w2.close()
	t.eq(on.take(o), "", "随后坏报告：不拿旧摘要替代")
	var h := _flow("badh")
	var hp := N.path_of(h)
	w = FileAccess.open(hp, FileAccess.WRITE)
	w.store_string("{ not json")
	w.close()
	t.eq(h.repair_notice(), "", "原版：坏报告也不显示")
	t.check(not FileAccess.file_exists(hp), "原版：坏报告被删了（无从核对）")
	var k := _flow("kept")
	_report(k, 1)
	var stuck := N.new()
	stuck.remover = func(_p: String) -> Error: return ERR_FILE_CANT_WRITE
	var text := stuck.take(k)
	t.check(text != "", "删不掉：本次照样显示")
	t.eq(String(stuck.states[N.slot_key(k)]), "kept", "状态 kept：不算确认")
	t.check(FileAccess.file_exists(N.path_of(k)), "文件还在")
	var restart := N.new()
	t.eq(restart.take(k), text, "重启：再显示一次，这回删掉")
	t.check(not FileAccess.file_exists(N.path_of(k)), "删掉了")
	for tag in ["bad", "badh", "kept", "oldtext"]:
		_wipe(tag)


static func run_restart_two(t: TestCase) -> void:
	t.begin("MOD-180 · 重启两轮：确认过的不再显示；第二轮又生成的只显示新的；局外档物品与钱不变")
	var f := _flow("restart")
	_report(f, 2)
	var meta0 := JSON.stringify(f.meta.to_dict())
	var r1 := N.new()
	var first := r1.take(f)
	t.check(first != "", "第一轮显示")
	var r2 := N.new()
	t.eq(r2.take(f), "", "第二轮（新开机）：确认过的不再显示")
	_report(f, 1)
	var r3 := N.new()
	var third := r3.take(f)
	t.check(third != "" and third != first, "又生成一份：只显示新的")
	t.eq(JSON.stringify(f.meta.to_dict()), meta0, "局外档（物品、钱）没动：不重复打捞或补偿")
	_wipe("restart")


static func run_switch_off(t: TestCase) -> void:
	t.begin("MOD-180 · 关可选摘要：不显示、不消费（文件留着）；新版只读与备份位置警示照原版显示；坏值只停摘要")
	var f := _flow("off")
	_report(f, 1)
	f.newer_slot = 3
	var n := N.new()
	var off := n.notices(f, {K.KEY: false})
	t.eq(String(off["repair"]), "", "摘要不显示")
	t.eq(String(off["warn"]), f.backup_notice(), "新版只读警示照原版")
	t.check(String(off["warn"]) != "", "警示不空")
	t.check(FileAccess.file_exists(N.path_of(f)), "没消费：文件留着")
	f.newer_slot = 0
	f.meta_backup = "user://x/meta.json.bak"
	var bad := n.notices(f, {K.KEY: "no"})
	t.eq(String(bad["switch"]["why"]), "bad_value", "坏值：只停摘要")
	t.check(String(bad["warn"]).contains("meta.json.bak"), "备份位置警示照显示")
	var on := n.notices(f)
	t.check(String(on["repair"]) != "", "开回来：显示并消费")
	f.meta_backup = ""
	_wipe("off")
