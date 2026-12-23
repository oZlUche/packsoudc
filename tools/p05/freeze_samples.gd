## P05-0 冻结样本：在当前代码（功能基线 266dcad74）上走真游戏场景、真出发页，存下 8 份「动手前」的存档副本，
## 给 P05 之后的迁移、读回、往返测试当输入。全是合成数据（新档 + 测试注入），不含任何玩家信息。
##
## 用法（写进仓库的样本目录，已有同名目录先删掉再写）：
##   godot --headless --path . --script res://tools/p05/freeze_samples.gd -- <输出目录，如 tests/fixtures/saves 的绝对路径>
## 退出码：0 全部写好；1 有一步没走通（打印原因，已写的照留）；2 输出目录写不了
##
## 8 份样本（目录名 2026-12-14-p05-<名>）：
##   warehouse     仓库：旧品质 0/1/2、P04 永久词条（普通搜索、带空位）、旧赐福派生、铸牌附魔、玩家锁定、有资金和尘
##   full          同一份仓库再用燧石塞满（仓满）
##   midrun        局中：带着上面那些出发，搜到带词条的钢圆盾、挂着大地守护（临时层）
##   buyback       局中：把一件带品质的东西卖给商人、成交后存档（东西摆在商人棋盘上，可回购）
##   entrust       局中：盾放进免费撤离点的托付格子并确认交出
##   settle_due    撤离后停在结算屏（局外档已按结算写下，待收纳）
##   settle_full   结算收纳时仓库满了，盾等东西留在结算棋盘上待收
##   reentry       结算待收时退出、重开游戏读回（结算重进）后再存一次
extends SceneTree

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const FormalLoop := preload("res://tests/run/test_p04_formal_loop.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const PREFIX := "p05freeze"
const STAMP := "2026-12-14-p05-"

var out_dir := ""
var t := TestCase.new()
var notes: Array[String] = []
var written: Array[String] = []
var g: Node = null


func _init() -> void:
	call_deferred("_main")


func _fail(why: String) -> void:
	printerr("P05 样本 没走通：%s" % why)
	for f in t.failures:
		printerr("  " + f)
	if g != null and is_instance_valid(g):
		g.free()
	Support.cleanup(PREFIX)
	quit(1)


## 把这组测试路径下现在落地的局外 / 局内档原样复制成一份样本
func _snap(name: String, flow: GameFlow, with_run: bool, expect: Dictionary = {}) -> bool:
	var dir := out_dir.path_join(STAMP + name)
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		printerr("P05 样本 写不了 %s" % dir)
		quit(2)
		return false
	var meta_text := FileAccess.get_file_as_string(flow.meta_path)
	if meta_text.is_empty():
		_fail("%s：局外档没落地（%s）" % [name, flow.meta_path])
		return false
	_write(dir.path_join("meta.json"), meta_text)
	if with_run:
		var run_text := FileAccess.get_file_as_string(flow.save_path)
		if run_text.is_empty():
			_fail("%s：局内档没落地（%s）" % [name, flow.save_path])
			return false
		_write(dir.path_join("run.json"), run_text)
	var e := {"refunded": []}
	e.merge(expect, true)
	_write(dir.path_join("expected.json"), JSON.stringify(e, "  ", true) + "\n")
	written.append(STAMP + name)
	print("P05 样本 %s：局外 %d 字节%s" % [STAMP + name, meta_text.length(), "，局内 %d 字节" % FileAccess.get_file_as_string(flow.save_path).length() if with_run else ""])
	return true


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _put(flow: GameFlow, id: StringName) -> ItemInstance:
	var d := flow.items.get_def(id)
	if d == null:
		t.check(false, "没有定义 %s" % id)
		return null
	var inst := ItemInstance.create(d)
	inst.uid = flow.meta.allocate_uid()
	if not flow.meta.warehouse.try_add(inst, true):
		t.check(false, "仓库放不下 %s" % id)
		return null
	return inst


## 仓库里放旧数据：品质、永久词条、旧赐福、附魔、锁定
func _seed_warehouse(flow: GameFlow) -> void:
	var q1 := _put(flow, &"cleaver")
	if q1 != null:
		q1.set_quality(1)
	var q2 := _put(flow, &"longsword")
	if q2 != null:
		q2.set_quality(2)
	_put(flow, &"shortsword")     # 品质 0（不写键）
	# P04 永久词条：普通搜索来源，用正式的 stamp（同搜索点同一套种子派生）
	for pair in [[&"round_shield", 101], [&"leather_armor", 102], [&"scimitar", 103]]:
		var inst := _put(flow, pair[0])
		if inst != null:
			var got := ItemAffixes.stamp(inst, int(pair[1]), "search", flow.items)
			t.check(not got.is_empty(), "%s 盖上词条" % pair[0])
	# 旧赐福：派生定义（本体_神），编号和实例字段不变
	var blessed_def := Blessings.variant_of(flow.items, &"kite_shield", &"earth")
	if blessed_def != null:
		var b := ItemInstance.create(blessed_def)
		b.uid = flow.meta.allocate_uid()
		t.check(flow.meta.warehouse.try_add(b, true), "旧赐福鸢盾入仓")
	else:
		notes.append("kite_shield 没有大地派生，旧赐福样本缺")
	# 铸牌附魔：三件材料铸一枚牌，附到一把武器上（和拖铸牌上去写的是同一个键）
	var mats := [&"knife", &"antler", &"knife"]
	var parts: Array[ItemInstance] = []
	for id in mats:
		var d := flow.items.get_def(id)
		if d != null:
			parts.append(ItemInstance.create(d))
	if parts.size() == 3:
		var token := Forge.make_token(flow.items, parts[0], parts[1], parts[2])
		var w := _put(flow, &"battle_axe")
		if token != null and w != null and Forge.accepts(w):
			w.state[Forge.KEY] = (token.state[Forge.KEY] as Dictionary).duplicate(true)
		else:
			notes.append("铸牌附魔没做成（token=%s）" % [token != null])
	# 玩家锁定：一件带词条的、一件普通的
	var locked := _put(flow, &"chain_mail")
	if locked != null:
		ItemAffixes.stamp(locked, 104, "search", flow.items)
		locked.set_locked(true)
	var locked2 := _put(flow, &"knife")
	if locked2 != null:
		locked2.set_locked(true)
	flow.meta.funds += 731
	flow.meta.dust += 40


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("用法：-- <输出目录>")
		quit(2)
		return
	out_dir = args[0]
	g = Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	_seed_warehouse(flow)
	t.check(flow.save_meta(), "存局外")
	if not t.failures.is_empty():
		_fail("仓库准备")
		return
	if not _snap("warehouse", flow, false):
		return

	# 仓满：再塞燧石，存一份，然后拿掉
	var flint := flow.items.get_def(&"flint")
	var fill: Array[int] = []
	while true:
		var f := ItemInstance.create(flint)
		f.uid = flow.meta.allocate_uid()
		if not flow.meta.warehouse.try_add(f, true):
			break
		fill.append(f.uid)
	t.check(not flow.meta.warehouse.can_admit(flint), "仓库塞满了（%d 块燧石）" % fill.size())
	flow.save_meta()
	if not _snap("full", flow, false):
		return
	for uid in fill:
		flow.meta.warehouse.remove(uid)
	flow.save_meta()

	# 局中：奉大地、带钱出发，搜到带词条的钢圆盾、贴边入包（大地守护）
	var route: Dictionary = FormalLoop.EARTH_ROUTE
	Formal.open_temple(flow, TempLayers.EARTH)
	var run := Formal.depart(g, int(route["seed"]), &"", -1, TempLayers.EARTH, 100)
	if run == null:
		_fail("出发")
		return
	var carried: Array[String] = []
	for raw in run.board.items():
		var ci := raw as ItemInstance
		if not ci.def.is_bag:
			carried.append("%s(q%d%s)" % [ci.def.id, ci.quality(), ",词条" if not ItemAffixes.of(ci).is_empty() else ""])
	notes.append("出发带进包：" + ", ".join(carried))
	var shield := FormalLoop._search_shield(t, flow, run, route)
	if shield == null:
		_fail("搜盾")
		return
	FormalLoop.leave_room(t, run, shield.uid, true)
	t.check(TempLayers.held(shield), "盾挂着大地守护")
	t.check(flow.save(), "局内存档")
	if not _snap("midrun", flow, true):
		return

	# 回购：在当前点开店（和 test_p04_flow 的真实交易同一调用），卖一件带品质的，成交后存档
	run.wallet.earn(1000, &"test")
	run.events._open_shop(run.current_node())
	var shop: ShopSession = run.events.current_shop
	# 优先卖带品质的，其次带词条的（不卖那面盾），再其次任何能卖的
	var sold: ItemInstance = null
	for want in ["quality", "affix", "any"]:
		for raw in run.board.items() + run.storage.items():
			var inst := raw as ItemInstance
			if inst.def.is_bag or inst.is_pinned() or inst.uid == shield.uid or inst.is_locked_by_player():
				continue
			var hit: bool = (want == "quality" and inst.quality() > 0) or (want == "affix" and not ItemAffixes.of(inst).is_empty()) or want == "any"
			if hit:
				sold = inst
				break
		if sold != null:
			break
	if shop == null or sold == null:
		_fail("开店或找不到能卖的东西（shop=%s）" % [shop != null])
		return
	var from_ground := run.storage.has_item(sold.uid)
	if from_ground:
		run.storage.remove(sold.uid)
	else:
		run.board.remove(sold.uid)
	t.check(shop.board.try_add(sold, true), "拖进商人棋盘")
	shop.sync()
	t.check(shop.deal(), "卖出成交")
	t.check(flow.save(), "成交后局内存档")
	notes.append("buyback：在第 %d 号点上开店（不是商店点，和 test_p04_flow 同一做法），卖出%s %s#%d 品质 %d 词条 %s" % [run.travel.current_id, "（地上的）" if from_ground else "（包里的）", sold.def.id, sold.uid, sold.quality(), JSON.stringify(ItemAffixes.of(sold).get("rolls", []))])
	if not _snap("buyback", flow, true):
		return
	# 原价买回，离店
	shop.board.remove(sold.uid)
	t.check(run.storage.admit(sold), "拿回自己这边")
	shop.sync()
	t.check(shop.deal(), "回购成交")
	shop.leave()
	run.storage.remove(sold.uid)
	if not run.board.try_add(sold, true):
		run.storage.admit(sold)

	# 托付：走到免费撤离点，盾放进托付格子、确认交出
	var exit := Loop._nearest_free_extract(run)
	if exit < 0:
		_fail("没有免费撤离点")
		return
	Support.walk_to(flow, exit, GameFlow.Screen.EVENT)
	if not (flow.entrust_open(run.current_node()) and flow.open_safe(run.current_node())):
		_fail("撤离点 %d 打不开托付" % exit)
		return
	var safe := SafeModule.of(run)
	t.check(InventoryService.transfer_auto(run.board, shield.uid, safe.inventory), "盾放进托付格子")
	t.check(flow.close_safe(), "确认托付")
	t.check(safe.is_sealed(shield.uid), "交出去了")
	t.check(flow.save(), "托付后局内存档")
	if not _snap("entrust", flow, true):
		return

	# 撤离 → 结算屏（待收纳）
	FormalLoop._walk_extract(flow, run)
	if flow.result == null or not flow.result.is_extracted():
		_fail("撤离")
		return
	if not _snap("settle_due", flow, FileAccess.file_exists(flow.save_path)):
		return

	# 收纳时仓库满：先塞满再收，东西留在结算棋盘上
	var fill2 := 0
	while true:
		var f2 := ItemInstance.create(flint)
		f2.uid = flow.meta.allocate_uid()
		if not flow.meta.warehouse.try_add(f2, true):
			break
		fill2 += 1
	flow.finish_result()
	var moved: Dictionary = flow.store_all()
	var waiting := flow.meta.board.items().size() if flow.meta.board != null else 0
	t.check(waiting > 0, "仓满（又塞进 %d 块燧石）：%d 件留在结算棋盘上待收（收进 %s）" % [fill2, waiting, moved])
	t.check(flow.save_meta(), "存局外")
	if not _snap("settle_full", flow, FileAccess.file_exists(flow.save_path)):
		return

	# 结算重进：退出重开、读回，再存一次
	g.free()
	g = Formal.game(root, PREFIX, true)
	flow = g.flow
	var back := flow.meta.board.items().size() if flow.meta.board != null else 0
	t.eq(back, waiting, "重开后待收的还在结算棋盘上")
	t.check(flow.save_meta(), "重开后存局外")
	if not _snap("reentry", flow, FileAccess.file_exists(flow.save_path)):
		return
	g.free()
	Support.cleanup(PREFIX)
	for n in notes:
		print("P05 样本 备注：" + n)
	if not t.failures.is_empty():
		for f in t.failures:
			printerr("P05 样本 断言没过：" + f)
		quit(1)
		return
	print("P05 样本 完成：%d 份，%d 项检查" % [written.size(), t.checks])
	quit(0)
