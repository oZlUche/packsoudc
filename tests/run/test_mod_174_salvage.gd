## MOD-174：不可续玩局档的物品打捞与备份（真 GameFlow + 真 SaveSlots，隔离存档目录；局档用 173 的冻结样本 run_v4.json）。
extends RefCounted

const Q := preload("res://core/run/mod_174/mod174_salvage.gd")
const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_save_reliability_173.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const ROOT := "user://test_mod174_slots"


static func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		wipe(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


## 一个进程里的游戏：存档位根 [param root]、第 1 位、局外读盘（没有就新的并写一次）
static func open(c: TestSupport.Content, root: String = ROOT) -> GameFlow:
	var f := S.flow(c, "mod174_tmp", 10000.0, null, true)
	f.slots = SaveSlots.new(root)
	f.use_slot(1)
	if not FileAccess.file_exists(f.meta_path):
		MetaSave.write(f.meta, f.meta_path)
	return f


## 一份作废的局档（章节查不到）：棋盘 3 件 + 地上 1 件可捞（皮包是包，仓库不收）
static func void_text(empty: bool = false) -> String:
	var d := R._run_v4()
	d["chapter"] = "no_such_chapter"
	if empty:
		for key in ["board", "storage"]:
			if d[key] is Dictionary:
				(d[key] as Dictionary)["items"] = []
	return JSON.stringify(d)


static func put(f: GameFlow, text: String) -> void:
	R._raw_write(f.save_path, text)


static func ids(f: GameFlow) -> Array:
	var out: Array = f.meta.warehouse.items().map(func(i): return String((i as ItemInstance).def.id))
	out.sort()
	return out


## 盘上那份局外的仓库
static func disk_ids(c: TestSupport.Content, f: GameFlow) -> Array:
	var m := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	var out: Array = m.warehouse.items().map(func(i): return String((i as ItemInstance).def.id)) if m != null else []
	out.sort()
	return out


## 让局外写不进去：把 meta.json 的位置占成目录（读的时候走 .prev）
static func block(path: String) -> String:
	var held := ProjectSettings.globalize_path(path)
	var text := FileAccess.get_file_as_string(path)
	var w := FileAccess.open(AtomicFile.prev_path(path), FileAccess.WRITE)     # 直接写，不留 .prev.prev
	w.store_string(text)
	w.close()
	DirAccess.remove_absolute(held)
	DirAccess.make_dir_recursive_absolute(held)
	return held


static func unblock(held: String) -> void:
	DirAccess.remove_absolute(held)
	DirAccess.rename_absolute(held + AtomicFile.PREV, held)


## 让备份挪不成：接下来几秒的 .bak 名字先占成目录
static func jam(f: GameFlow) -> Array:
	var out: Array = []
	var now := int(Time.get_unix_time_from_system())
	for s in range(now - 1, now + 6):
		var p := ProjectSettings.globalize_path("%s.%d.bak" % [f.save_path, s])
		DirAccess.make_dir_recursive_absolute(p.path_join("x"))
		out.append(p)
	return out


static func unjam(held: Array) -> void:
	for p in held:
		DirAccess.remove_absolute(String(p).path_join("x"))
		DirAccess.remove_absolute(String(p))


static func run_kinds(t: TestCase) -> void:
	t.begin("MOD-174 · 分类：没有 / 读得回 / 新版本 / 坏文件 / 作废有可捞 / 作废无可捞；查不写文件、不动局外")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	t.eq(Q.look(f)["kind"], Q.NONE, "没有局档")
	f.begin_direct(c.chapter, 5)
	f.save()
	t.eq(Q.look(f)["kind"], Q.READABLE, "读得回（交原续玩）")
	var d := R._run_v4()
	d["version"] = RunState.SAVE_VERSION + 1
	put(f, JSON.stringify(d))
	AtomicFile.remove(AtomicFile.prev_path(f.save_path))
	t.eq(Q.look(f)["kind"], Q.NEWER, "新版本档")
	put(f, "{bad")
	AtomicFile.remove(AtomicFile.prev_path(f.save_path))
	t.eq(Q.look(f)["kind"], Q.BROKEN, "坏文件")
	put(f, void_text(true))
	t.eq(Q.look(f)["kind"], Q.VOID_EMPTY, "作废、没有可捞的")
	put(f, void_text())
	var before := FileAccess.get_file_as_string(f.meta_path)
	var seen := Q.look(f)
	t.eq(seen["kind"], Q.VOID, "作废、有可捞的")
	t.eq(seen["items"], ["bag_leather", "bandage", "knife", "round_shield"], "可捞件（含仓库不收的包，放的时候筛）")
	t.eq(FileAccess.get_file_as_string(f.meta_path), before, "查不写局外")
	t.eq(Q.backups(f), [], "查不挪局档")
	t.eq(ids(f), [], "查不动仓库")
	wipe(ROOT)


static func run_salvage(t: TestCase) -> void:
	t.begin("MOD-174 · 打捞：局外写成才入账，进仓库一次；局档挪成备份；提示一次；内容与原流程一致")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	put(f, void_text())
	var funds := f.meta.funds
	var r := Q.salvage(f)
	t.eq(r["account"], "ok", "入账")
	t.eq(r["added"], 3, "进仓库 3 件")
	t.eq(ids(f), ["bandage", "knife", "round_shield"], "仓库（包不带回）")
	t.eq(disk_ids(c, f), ids(f), "盘上那份一样")
	t.eq(f.meta.funds, funds + int(r["funds"]), "折钱进局外（这份 0）")
	t.eq(r["backup_state"], "ok", "局档挪成了备份")
	t.check(not RunSave.exists(f.save_path), "原位不留")
	t.check(bool(r["notice"]) and FileAccess.file_exists(f.slots.repair_path(1)), "提示写了一次")
	t.check(f.repair_notice().contains("放回仓库"), "提示原文")
	# 原流程对照：同一份局档走 continue_run
	var root2 := ROOT + "_orig"
	wipe(root2)
	var g := open(c, root2)
	put(g, void_text())
	g.continue_run()
	t.eq(ids(g), ids(f), "仓库与原流程一致")
	t.eq(g.meta.funds, f.meta.funds, "资金与原流程一致")
	wipe(root2)
	wipe(ROOT)


static func run_restart(t: TestCase) -> void:
	t.begin("MOD-174 · 两次重启：备份没挪成时只补备份，不再入账；原档挪回来也不重复")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	put(f, void_text())
	var held := jam(f)
	var r := Q.salvage(f)
	t.eq(r["account"], "ok", "入账")
	t.eq(r["backup_state"], "failed", "仅入账成功：备份没挪成")
	t.check(RunSave.exists(f.save_path), "局档还在原位")
	unjam(held)
	var g := open(c)     # 第一次重启
	t.eq(Q.look(g)["receipt"], true, "收据跟局外读回来")
	var r2 := Q.salvage(g)
	t.eq(r2["account"], "before", "不再入账")
	t.eq(r2["backup_state"], "ok", "补上备份")
	t.check(not bool(r2["notice"]), "不再提示")
	t.eq(ids(g), ["bandage", "knife", "round_shield"], "仓库还是 3 件")
	var bak: String = r2["backup"]
	DirAccess.rename_absolute(ProjectSettings.globalize_path(bak), ProjectSettings.globalize_path(g.save_path))     # 原档可回退
	var h := open(c)     # 第二次重启
	t.eq(Q.look(h)["kind"], Q.VOID, "挪回来的原档照样认得")
	var r3 := Q.salvage(h)
	t.eq(r3["account"], "before", "摘要相同：不重复")
	t.eq(ids(h), ["bandage", "knife", "round_shield"], "物品不重复")
	t.eq(h.meta.funds, f.meta.funds, "资金不重复")
	wipe(ROOT)


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-174 · 局外写失败：什么都不放（内存也不放），唯一原件留原位供重试；提示关也能重试；写成后入账一次再挪")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	put(f, void_text())
	var text := FileAccess.get_file_as_string(f.save_path)
	var held := block(f.meta_path)
	var r := Q.salvage(f, false)
	t.eq(r["account"], "failed", "没入账")
	t.eq(ids(f), [], "正在用的局外没放")
	t.eq(r["backup_state"], "kept", "原件不挪（仅备份不算入账）")
	t.eq(FileAccess.get_file_as_string(f.save_path), text, "原件原样在原位")
	t.eq(Q.backups(f), [], "没有备份")
	t.check(not bool(r["notice"]), "没入账不提示")
	unblock(held)
	var g := open(c)
	t.eq(Q.look(g)["kind"], Q.VOID, "重启后原位还能捞")
	var r2 := Q.salvage(g, false)
	t.eq([r2["account"], r2["backup_state"]], ["ok", "ok"], "提示关：重试入账，然后挪成备份")
	t.eq(ids(g), ["bandage", "knife", "round_shield"], "进仓库")
	t.eq(disk_ids(c, g), ids(g), "盘上一样")
	var bak: String = r2["backup"]
	t.eq(Q.salvage(g, true, bak)["account"], "before", "从确切备份再来：不重复")
	t.eq(ids(g), ["bandage", "knife", "round_shield"], "仍是 3 件")
	wipe(ROOT)


static func run_exact_backup(t: TestCase) -> void:
	t.begin("MOD-174 · 原流程已挪成备份：凭本位 + 摘要 + 确切备份路径入账；别的位的备份、不是备份的文件不认")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	f.use_slot(2)
	if not FileAccess.file_exists(f.meta_path):
		MetaSave.write(f.meta, f.meta_path)
	put(f, void_text())
	var other := f.slots.backup(2, "run")
	t.check(other != "", "第 2 位挪成了备份")
	f = open(c)
	put(f, void_text())
	var bak := f.slots.backup(1, "run")
	t.check(bak != "" and not RunSave.exists(f.save_path), "第 1 位也挪成了备份（同内容）")
	var cross := Q.salvage(f, true, other)
	t.eq([cross["kind"], cross["account"]], [Q.FOREIGN, "refused"], "别的位的备份：不认")
	t.eq(ids(f), [], "没放")
	var loose := f.save_path.get_base_dir().path_join("run_copy.json")
	R._raw_write(loose, void_text())
	t.eq(Q.salvage(f, true, loose)["kind"], Q.FOREIGN, "不是本位备份的文件：不认")
	AtomicFile.remove(loose)
	t.eq(Q.look(f)["kind"], Q.NONE, "原位已空：不去猜最近一份")
	var r := Q.salvage(f, true, bak)
	t.eq([r["account"], r["backup_state"]], ["ok", "source"], "确切备份：入账，备份不再挪")
	t.eq(ids(f), ["bandage", "knife", "round_shield"], "进仓库")
	var g := open(c)
	t.eq(Q.salvage(g, true, bak)["account"], "before", "重启后再来：不重复")
	wipe(ROOT)


static func run_newer_prev(t: TestCase) -> void:
	t.begin("MOD-174 · 新版主件 + 读得回的上一份：认作新版，不捞不挪，两份都不改写")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	f.begin_direct(c.chapter, 5)
	f.save()
	f.save()
	var prev := AtomicFile.prev_path(f.save_path)
	t.check(FileAccess.file_exists(prev), "有上一份")
	var d := R._run_v4()
	d["version"] = RunState.SAVE_VERSION + 1
	R._raw_write(f.save_path, JSON.stringify(d))
	var main_text := FileAccess.get_file_as_string(f.save_path)
	var prev_text := FileAccess.get_file_as_string(prev)
	t.eq(Q.look(f)["kind"], Q.NEWER, "不退回上一份")
	var r := Q.salvage(f)
	t.eq([r["account"], r["backup_state"]], ["refused", "kept"], "不捞不挪")
	t.eq(FileAccess.get_file_as_string(f.save_path), main_text, "新版主件没被改写")
	t.eq(FileAccess.get_file_as_string(prev), prev_text, "上一份也没动")
	t.eq(Q.backups(f), [], "没有备份")
	AtomicFile.remove(f.save_path)
	R._raw_write(prev, JSON.stringify(d))
	t.eq(Q.look(f)["kind"], Q.NEWER, "只剩新版上一份：也认作新版")
	wipe(ROOT)


static func run_many_receipts(t: TestCase) -> void:
	t.begin("MOD-174 · 收据不按 64 条清掉：先有 70 张别的收据，本档收据仍在；同名不同内容各算各的")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	put(f, void_text())
	t.eq(Q.salvage(f)["account"], "ok", "入账")
	for i in 70:
		f.meta.set_flag(StringName(Q.RECEIPT + "1.x%d" % i))
	MetaSave.write(f.meta, f.meta_path)
	var g := open(c)
	var bak: String = Q.backups(g)[0]
	t.eq(Q.salvage(g, true, bak)["account"], "before", "70 张之后仍认得本档")
	var d := JSON.parse_string(void_text()) as Dictionary
	d["seed"] = int(d.get("seed", 0)) + 1
	put(g, JSON.stringify(d))
	t.check(Q.look(g)["digest"] != Q.look(g, bak)["digest"], "同名不同内容：摘要不同")
	t.eq(Q.salvage(g)["account"], "ok", "另一份照常入账一次")
	wipe(ROOT)


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-174 · 仓库已有同名件：照收，原来的不动，编号不撞")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	var knife := ItemInstance.create(c.items.get_def(&"knife"))
	knife.uid = f.meta.allocate_uid()
	f.meta.warehouse.rescue(knife)
	MetaSave.write(f.meta, f.meta_path)
	put(f, void_text())
	Q.salvage(f)
	t.eq(ids(f), ["bandage", "knife", "knife", "round_shield"], "两把刀")
	var uids: Array = f.meta.warehouse.items().map(func(i): return (i as ItemInstance).uid)
	var uniq := {}
	for u in uids:
		uniq[u] = true
	t.eq(uniq.size(), uids.size(), "编号各不相同")
	t.check(uids.has(knife.uid), "原来那把编号没变")
	wipe(ROOT)


static func run_others(t: TestCase) -> void:
	t.begin("MOD-174 · 无可捞 / 坏文件 / 新版本 / 读得回 / 只读：不入账；提示关闭不影响保全")
	var c = NodeScreens._content()
	wipe(ROOT)
	var f := open(c)
	put(f, void_text(true))
	var r := Q.salvage(f)
	t.eq([r["account"], r["backup_state"]], ["none", "ok"], "无可捞：不入账，照原规则备份")
	put(f, "{bad")
	AtomicFile.remove(AtomicFile.prev_path(f.save_path))
	t.eq(Q.salvage(f)["account"], "none", "坏文件：不入账")
	var d := R._run_v4()
	d["version"] = RunState.SAVE_VERSION + 1
	put(f, JSON.stringify(d))
	var nr := Q.salvage(f)
	t.eq([nr["account"], nr["backup_state"]], ["refused", "kept"], "新版本档：不捞不挪")
	t.check(RunSave.exists(f.save_path), "新版本档原样留着")
	f.begin_direct(c.chapter, 5)
	f.save()
	t.eq(Q.salvage(f)["account"], "refused", "读得回：交原续玩")
	f.newer_slot = 1
	t.eq(Q.salvage(f)["kind"], Q.READ_ONLY, "只读位：不碰")
	f.newer_slot = 0
	RunSave.remove(f.save_path)
	AtomicFile.remove(f.slots.repair_path(1))
	put(f, void_text())
	var off := Q.salvage(f, false)
	t.eq(off["account"], "ok", "提示关：照样入账")
	t.check(not bool(off["notice"]) and not FileAccess.file_exists(f.slots.repair_path(1)), "提示关：不写提示")
	t.eq(disk_ids(c, f), ["bandage", "knife", "round_shield"], "提示关：盘上照样保全")
	wipe(ROOT)


static func run_single_file(t: TestCase) -> void:
	t.begin("MOD-174 · 单文件模式（无存档位）：入账后才挪；没写成不挪")
	var c = NodeScreens._content()
	var f := S.flow(c, "mod174_single")
	MetaSave.write(f.meta, f.meta_path)
	put(f, void_text())
	var held := block(f.meta_path)
	var r := Q.salvage(f)
	t.eq([r["account"], r["backup_state"]], ["failed", "kept"], "没写成：局档留原位，下次再捞")
	unblock(held)
	var r2 := Q.salvage(f)
	t.eq([r2["account"], r2["backup_state"]], ["ok", "ok"], "写成后挪")
	t.check(not bool(r2["notice"]), "单文件模式没有提示文件（同原流程）")
	for p in Q.backups(f):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(String(p)))
	S.cleanup("mod174_single")
