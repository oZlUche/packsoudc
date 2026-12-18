## MOD-200：食堂菜单保存、改名和删除的独立提交（真 GameFlow + 真食堂；隔离局外档 / 存档位）。
extends RefCounted

const Q := preload("res://core/run/mod_200/mod200_menu_library.gd")
const S := preload("res://tests/run/flow_support.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const PREFIX := "mod200_"
const ROOT := "user://test_mod200_slots"


static func flow(tag: String, root: String = "") -> GameFlow:
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, PREFIX + tag)
	S.pass_tutorials(f)
	if root != "":
		f.slots = SaveSlots.new(root)
		f.use_slot(1)
	C355._open(f)
	MetaSave.write(f.meta, f.meta_path)
	return f


## 锅里放 [param n] 颗黑豆（摆法不同 = 菜单指纹不同）
static func pot(f: GameFlow, n: int) -> void:
	for v in f.meta.canteen.pot.items():
		f.meta.canteen.pot.remove((v as ItemInstance).uid)
	for k in n:
		var inst := ItemInstance.create(f.items.get_def(&"black_bean"), 0)
		inst.uid = f.meta.allocate_uid()
		f.meta.canteen.pot.try_add(inst, true)


## 收三份 A（1 颗）、B（2 颗）、C（3 颗）
static func abc(g: Mod200MenuLibrary) -> void:
	for k in 3:
		pot(g.flow, k + 1)
		g.save(["A", "B", "C"][k])


static func names(f: GameFlow) -> Array:
	return f.meta.canteen.menus.map(func(m): return String((m as Dictionary).get("name", "")))


static func disk_names(f: GameFlow) -> Array:
	var m := MetaSave.read(f.items, f.meta_path, f.meta_rules)
	return m.canteen.menus.map(func(x): return String((x as Dictionary).get("name", ""))) if m != null else ["?"]


## 锅、食材仓库、已吃、上一顿、出发那一锅
static func kitchen(f: GameFlow) -> String:
	var c := f.meta.canteen
	return JSON.stringify([Canteen.layout_of(c.pot), Canteen.layout_of(c.store), c.eaten, c.last, f.meal_snapshot(f.chapters[0])])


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


static func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		wipe(path.path_join(d))
	for x in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(x))
	DirAccess.remove_absolute(path)


static func run_save(t: TestCase) -> void:
	t.begin("MOD-200 · 保存：写成才报成功；同名照原规则可以存；空名用「菜单 N」；锅里空不存；读回一致")
	var f := flow("save")
	var g: Mod200MenuLibrary = Q.new(f)
	t.eq(g.save("A")["why"], Q.EMPTY_POT, "锅空不存")
	pot(f, 1)
	var r := g.save("  A  ")
	t.check(bool(r["ok"]), "存成")
	t.eq([names(f), disk_names(f)], [["A"], ["A"]], "去首尾空白；盘上也有")
	pot(f, 2)
	t.check(bool(g.save("A")["ok"]), "同名照存（原规则）")
	t.check(bool(g.save("")["ok"]), "空名")
	t.eq(names(f), ["A", "A", UiText.t("canteen.menu_default") % 1], "空名 = 原默认名第 1 号")
	t.eq(Q.new(f).list()["ver"], g.list()["ver"], "列表版本只看内容")
	S.cleanup(PREFIX + "save")


static func run_shift(t: TestCase) -> void:
	t.begin("MOD-200 · 删后移位：手里拿着旧序号，改名、删除只落到原来那一份；原入口按序号会改到下一份")
	var f := flow("shift")
	var g: Mod200MenuLibrary = Q.new(f)
	abc(g)
	var refs: Array = g.list()["menus"].map(func(m): return m["ref"])
	t.check(bool(g.delete(refs[0])["ok"]), "删 A")
	var r := g.rename(refs[1], "B2")
	t.eq([r["ok"], r["i"]], [true, 0], "B 已移到 0 号，按名字和摆法找到它")
	t.eq(names(f), ["B2", "C"], "改的是 B，不是 C")
	t.eq(g.delete(refs[0])["why"], Q.MISSING, "A 已删：再删报不在")
	t.check(bool(g.delete(refs[2])["ok"]), "C 的旧序号 2 越界：照样找到 C 删掉")
	t.eq([names(f), disk_names(f)], [["B2"], ["B2"]], "盘上也只剩 B2")
	var h := flow("shift_orig")
	abc(Q.new(h))
	h.canteen_delete_menu(0)
	h.canteen_rename_menu(1, "B2")
	t.eq(names(h), ["B", "B2"], "原入口：拿旧序号 1 改到了 C")
	S.cleanup(PREFIX + "shift")
	S.cleanup(PREFIX + "shift_orig")


static func run_ambiguous(t: TestCase) -> void:
	t.begin("MOD-200 · 两份同名同摆法：序号还对就改那一份；序号失效时不猜，报不唯一")
	var f := flow("twin")
	var g: Mod200MenuLibrary = Q.new(f)
	pot(f, 1)
	g.save("X")
	g.save("X")
	pot(f, 2)
	g.save("Y")
	var refs: Array = g.list()["menus"].map(func(m): return m["ref"])
	t.eq(g.rename(refs[1], "X2")["i"], 1, "序号对：改 1 号")
	t.eq(names(f), ["X", "X2", "Y"], "只改那一份")
	var stale: Dictionary = (refs[0] as Dictionary).duplicate()
	stale["i"] = 9
	pot(f, 1)
	g.save("X")     # 又一份 X（同名同摆法）
	t.eq(g.delete(stale)["why"], Q.AMBIGUOUS, "序号失效、两份 X：不猜")
	t.eq(names(f), ["X", "X2", "Y", "X"], "一份没删")
	S.cleanup(PREFIX + "twin")


static func run_full_and_repeat(t: TestCase) -> void:
	t.begin("MOD-200 · 已满（8 份）照原上限；重复请求只做一次")
	var f := flow("full")
	var g: Mod200MenuLibrary = Q.new(f)
	pot(f, 1)
	var a := g.save("A", "req-1")
	var b := g.save("A", "req-1")
	t.eq([a["ok"], b["replayed"], names(f).size()], [true, true, 1], "同一请求号：只存一份")
	var ref: Dictionary = a["ref"]
	t.check(bool(g.delete(ref, "del-1")["ok"]) and bool(g.delete(ref, "del-1")["replayed"]), "重复删：重放，不报不在")
	for k in Canteen.MAX_MENUS:
		g.save("M%d" % k)
	t.eq(names(f).size(), Canteen.MAX_MENUS, "存满 8 份")
	t.eq(g.save("over")["why"], Q.FULL, "第 9 份：已满")
	t.eq(f.canteen_save_menu("over"), -1, "原入口同样不收")
	S.cleanup(PREFIX + "full")


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-200 · 写不进局外：退回原样、不报成功；原入口照报成功；拿掉阻碍后重试成")
	var f := flow("fail")
	var g: Mod200MenuLibrary = Q.new(f)
	abc(g)
	var refs: Array = g.list()["menus"].map(func(m): return m["ref"])
	var ver: String = g.list()["ver"]
	var held := block(f.meta_path)
	pot(f, 4)
	t.eq(g.save("D", "s")["why"], Q.WRITE_FAILED, "保存：失败")
	t.eq(g.rename(refs[0], "A2", "r")["why"], Q.WRITE_FAILED, "改名：失败")
	t.eq(g.delete(refs[1], "d")["why"], Q.WRITE_FAILED, "删除：失败")
	t.eq(g.list()["ver"], ver, "内存原样")
	var orig := f.canteen_rename_menu(0, "A2")
	t.check(orig, "原入口：写不进也报成功")
	f.meta.canteen.menus[0]["name"] = "A"
	unblock(held)
	t.eq(disk_names(f), ["A", "B", "C"], "盘上原样")
	t.check(bool(g.rename(refs[0], "A2", "r")["ok"]), "同一请求号重试：失败的不记，这次做成")
	t.eq(disk_names(f), ["A2", "B", "C"], "写进盘")
	S.cleanup(PREFIX + "fail")


static func run_edit_off(t: TestCase) -> void:
	t.begin("MOD-200 · 编辑关：存、改、删都拒（报开关，不报没开）；列表照读")
	var f := flow("off")
	var g: Mod200MenuLibrary = Q.new(f)
	abc(g)
	var refs: Array = g.list()["menus"].map(func(m): return m["ref"])
	f.module_switches = {Mod05CampKeys.CANTEEN_COOK: false}
	t.eq([g.save("D")["why"], g.rename(refs[0], "Z")["why"], g.delete(refs[0])["why"]], [Q.EDIT_OFF, Q.EDIT_OFF, Q.EDIT_OFF], "三样都拒")
	var l := g.list()
	t.eq([l["edit"], (l["menus"] as Array).size()], [false, 3], "列表照读")
	t.eq(names(f), ["A", "B", "C"], "一份不动")
	f.module_switches = {}
	S.cleanup(PREFIX + "off")


static func run_kitchen(t: TestCase) -> void:
	t.begin("MOD-200 · 菜单管理不碰锅、食材仓库、已吃、上一顿和出发那一锅")
	var f := flow("kitchen")
	var g: Mod200MenuLibrary = Q.new(f)
	pot(f, 2)
	f.meta.canteen.last = {"kind": "free"}
	var before := kitchen(f)
	var r := g.save("K")
	g.rename(r["ref"], "K2")
	pot(f, 2)
	var r2 := g.save("L")
	g.delete(r2["ref"])
	t.eq(kitchen(f), before, "逐项一致")
	S.cleanup(PREFIX + "kitchen")


static func run_slots(t: TestCase) -> void:
	t.begin("MOD-200 · 切档：拿 1 号的菜单去改 2 号，拒；各档各存；独立重开读回一致")
	wipe(ROOT)
	var f := flow("slots", ROOT)
	var g: Mod200MenuLibrary = Q.new(f)
	abc(g)
	var ref: Dictionary = g.list()["menus"][0]["ref"]
	var ver1: String = g.list()["ver"]
	f.use_slot(2)
	C355._open(f)
	t.eq(g.rename(ref, "Z")["why"], Q.OTHER_SLOT, "别的档：拒")
	t.eq(names(f), [], "2 号没有菜单")
	f.use_slot(1)
	t.eq(g.list()["ver"], ver1, "切回 1 号：列表版本一样")
	var h := flow("slots2", ROOT)
	t.eq(Q.new(h).list()["ver"], ver1, "独立重开读回一致")
	wipe(ROOT)
	S.cleanup(PREFIX + "slots")
	S.cleanup(PREFIX + "slots2")
