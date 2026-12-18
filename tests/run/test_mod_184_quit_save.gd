## MOD-184：保存退出与未成交交易的恢复（真 GameFlow，出生点旁就是商店；隔离局档 / 存档位）。
extends RefCounted

const Q := preload("res://core/run/mod_184/mod184_quit_save.gd")
const S := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const PREFIX := "mod184_"
const ROOT := "user://test_mod184_slots"


static func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		wipe(path.path_join(d))
	for x in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(x))
	DirAccess.remove_absolute(path)


## 开一局走进商店、写一次局档（最后有效局档）。[param slots_root] 非空 = 用存档位 1。返回 {f, c} 或空
static func shop_flow(tag: String, slots_root: String = "") -> Dictionary:
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var found: Dictionary = NodeScreens._seed_with(c, &"shop", kit.items)
	if found.is_empty():
		return {}
	var f := S.flow(c, PREFIX + tag, 10000.0)
	if slots_root != "":
		f.slots = SaveSlots.new(slots_root)
		f.use_slot(1)
	var run := f.begin(c.chapter, kit, int(found["seed"]))
	if run == null:
		return {}
	f.pick_spawn(int(found["entry"]))
	run.wallet.earn(500, &"test")
	f.step_to(int(found["next"]))
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 5:
		guard += 1
		f.choose_event(0)
	if run.events.current_shop == null:
		return {}
	MetaSave.write(f.meta, f.meta_path)     # 正式出发写过一次局外
	f.save()
	return {"f": f, "c": c}


## 双向摆货：拿商人最便宜的一件进自己棋盘，再把自己能卖的一件放上桌。返回 {theirs, mine}
static func both_ways(f: GameFlow) -> Dictionary:
	var s: ShopSession = f.run.events.current_shop
	var best: ItemInstance = null
	for v in s.board.items():
		var inst := v as ItemInstance
		if best == null or s.tag_price(inst) < s.tag_price(best):
			best = inst
	s.board.remove(best.uid)
	s.home_board.try_add(best, true)
	var mine := -1
	for v in s.home_board.items():
		var inst := v as ItemInstance
		if inst.uid != best.uid and s.refuse_reason(inst) == "" and s.board.try_add(inst, true):
			s.home_board.remove(inst.uid)
			mine = inst.uid
			break
	s.sync()
	return {"theirs": best.uid, "mine": mine}


## 账：自己的编号、商店库存编号、钱包
static func books(f: GameFlow) -> Dictionary:
	var s: ShopSession = f.run.events.current_shop
	var own: Array = []
	for v in f.run.board.items():
		own.append((v as ItemInstance).uid)
	for v in f.run.storage.items():
		own.append((v as ItemInstance).uid)
	own.sort()
	var stock: Array = []
	if s != null:
		for v in s.board.items():
			stock.append((v as ItemInstance).uid)
	stock.sort()
	return {"own": own, "stock": stock, "wallet": f.run.wallet.balance}


## 盘上局档里自己的编号与钱包
static func disk(f: GameFlow, c: TestSupport.Content) -> Dictionary:
	var st := RunSave.read(c.items, c.enemies, c.sets, f.save_path)
	if st == null:
		return {}
	var own: Array = []
	for v in st.board.items():
		own.append((v as ItemInstance).uid)
	for v in st.storage.items():
		own.append((v as ItemInstance).uid)
	own.sort()
	var out := {"own": own, "wallet": st.wallet.balance}
	st.dispose()
	return out


## 让写局档失败：.tmp 的位置占成目录（主文件不动 = 最后有效局档原样）
static func block(f: GameFlow) -> String:
	var held := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	DirAccess.make_dir_recursive_absolute(held)
	return held


static func run_empty_and_both(t: TestCase) -> void:
	t.begin("MOD-184 · 空桌与双向摆货：撤桌退回的编号、商店库存、钱包与盘上局档")
	var got := shop_flow("both")
	if got.is_empty():
		t.uncovered("出生点旁没有商店")
		return
	var f: GameFlow = got["f"]
	var c = got["c"]
	var start := books(f)
	var r := Q.save(f)
	t.check(bool(r["ok"]) and bool(r["wrote"]), "空桌：存成")
	t.eq(r["returned"], {"mine": [], "theirs": []}, "空桌：没退回什么")
	var moved := both_ways(f)
	t.check(int(moved["mine"]) > 0, "摆上了自己的一件")
	var tb := Q.table(f)
	t.eq([tb["mine"], tb["theirs"]], [[moved["mine"]], [moved["theirs"]]], "桌上：我摆的、我拿着没付的")
	r = Q.save(f)
	t.check(bool(r["ok"]), "双向：存成")
	t.eq(r["returned"], {"mine": [moved["mine"]], "theirs": [moved["theirs"]]}, "退回的编号")
	t.eq(books(f), start, "自己的、商店库存、钱包都回到摆货前")
	var d := disk(f, c)
	t.eq([d["own"], d["wallet"]], [start["own"], start["wallet"]], "盘上局档：没付钱的那件不在、自己那件在、钱不动")
	t.check(not (d["own"] as Array).has(moved["theirs"]), "没付款的不能带走")
	t.check(bool(Q.save(f)["ok"]), "再存一次照样成")
	S.cleanup(PREFIX + "both")


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-184 · 写失败：原 save_and_quit 照样回菜单；候选留在原处可重试；提示关不吞失败")
	var got := shop_flow("fail")
	if got.is_empty():
		t.uncovered("出生点旁没有商店")
		return
	var f: GameFlow = got["f"]
	var c = got["c"]
	var last := FileAccess.get_file_as_string(f.save_path)
	var moved := both_ways(f)
	f.run.wallet.earn(77, &"test")
	var held := block(f)
	var r := Q.save_and_quit(f, false)
	t.eq([r["ok"], r["why"], r["left"], r["say"]], [false, Q.WRITE_FAILED, false, ""], "提示关：照样交回失败")
	t.check(f.run != null and f.screen != GameFlow.Screen.MAIN_MENU, "没回菜单，这一局还在")
	t.eq(r["returned"]["theirs"], [moved["theirs"]], "桌照样撤了：没付的不在身上")
	t.eq(FileAccess.get_file_as_string(f.save_path), last, "最后有效局档原样")
	t.eq(Q.save_and_quit(f)["say"], "failed", "提示开：给失败码")
	DirAccess.remove_absolute(held)
	var bal := f.run.wallet.balance
	var r2 := Q.save_and_quit(f)
	t.eq([r2["ok"], r2["left"], r2["say"]], [true, true, "saved"], "拿掉阻碍：重试成了才回菜单")
	t.eq(f.screen, GameFlow.Screen.MAIN_MENU, "回了菜单")
	t.eq(disk(f, c)["wallet"], bal, "盘上钱包是最新的（含后挣的 77）")
	# 原入口对照
	var g_got := shop_flow("fail_orig")
	var g: GameFlow = g_got["f"]
	var g_last := FileAccess.get_file_as_string(g.save_path)
	both_ways(g)
	g.run.wallet.earn(77, &"test")
	var gh := block(g)
	t.check(not g.save_and_quit(), "原 save_and_quit：返回失败")
	t.eq(g.screen, GameFlow.Screen.MAIN_MENU, "原 save_and_quit：照样回了菜单")
	t.eq(FileAccess.get_file_as_string(g.save_path), g_last, "原：盘上只剩上一次的局档，这 77 没了")
	DirAccess.remove_absolute(gh)
	S.cleanup(PREFIX + "fail")
	S.cleanup(PREFIX + "fail_orig")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-184 · 只读位、盘上新版局档：不写；桌照样撤")
	var got := shop_flow("refuse")
	if got.is_empty():
		t.uncovered("出生点旁没有商店")
		return
	var f: GameFlow = got["f"]
	var moved := both_ways(f)
	f.newer_slot = 1
	var r := Q.save(f)
	t.eq([r["ok"], r["why"]], [false, Q.READ_ONLY], "只读位不写")
	t.eq(r["returned"]["mine"], [moved["mine"]], "桌照样撤")
	f.newer_slot = 0
	var newer := JSON.stringify({"version": RunState.SAVE_VERSION + 1, "chapter": "x"})
	var w := FileAccess.open(f.save_path, FileAccess.WRITE)
	w.store_string(newer)
	w.close()
	t.eq(Q.save(f)["why"], Q.NEWER, "盘上局档版本比现在新：不盖")
	t.eq(FileAccess.get_file_as_string(f.save_path), newer, "新版局档原样")
	S.cleanup(PREFIX + "refuse")


static func run_slots_restart(t: TestCase) -> void:
	t.begin("MOD-184 · 切档与独立重启：读回来的局与保存时一致，商店库存一致，没付的仍在商人那")
	wipe(ROOT)
	var got := shop_flow("slots", ROOT)
	if got.is_empty():
		t.uncovered("出生点旁没有商店")
		return
	var f: GameFlow = got["f"]
	var c = got["c"]
	var moved := both_ways(f)
	var r := Q.save_and_quit(f)
	t.check(bool(r["left"]), "存成回菜单")
	var want := disk(f, c)
	f.use_slot(2)
	t.check(not f.continue_run(), "2 号没有局")
	f.use_slot(1)
	t.check(f.continue_run(), "切回 1 号续玩")
	t.eq(books(f)["own"], want["own"], "编号一致")
	var s: ShopSession = f.run.events.current_shop
	var stock_ok := s == null or s.board.has_item(int(moved["theirs"])) or (f.run.current_node().content.get("shop", {}) as Dictionary).size() > 0
	t.check(stock_ok, "商店还在（没付的那件在商人那边）")
	var g := S.flow(c, PREFIX + "slots2", 10000.0)
	g.slots = SaveSlots.new(ROOT)
	g.use_slot(1)
	t.check(g.continue_run(), "独立重启续玩")
	t.eq([books(g)["own"], books(g)["wallet"]], [want["own"], want["wallet"]], "重启后编号、钱包一致")
	t.check(not (books(g)["own"] as Array).has(moved["theirs"]), "没付款的还是带不走")
	wipe(ROOT)
	S.cleanup(PREFIX + "slots")
	S.cleanup(PREFIX + "slots2")
