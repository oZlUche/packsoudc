## QA-Recovery-Identity 合流退回 + QA-Parcel-Box-ID（#1466 1caf41a4a）：
## 一、读档对不上而暂缓的这一趟，回到容器（旧请求、新请求、现取）和开启都先拦下，不交出容器，局外原包原样，下一趟只开出一份；
## 二、容器编号按本局、图、包现算（[method P06ParcelTrip.expected_box]），凭据里记的对不上就暂缓、不删源；
## 对照：编号对的中断只补完一次；合法取空的容器读档后还是空的，不补发。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Trip := preload("res://tests/run/test_p06_parcel_trip.gd")
const PREFIX := "p06_trip"


## 种子 1 败出一包，种子 60 到落点开包、收起，记下回到容器的原请求；[param mutate] 改局内（null = 不改），
## 存局内档；[param cut] = 局外写回开包前（模拟第二次写盘没到）。返回 {f: 读档续局后的流程, parcel, view}
static func _reload(t: TestCase, c, mutate: Variant, cut: bool) -> Dictionary:
	var f := Trip._flow(c)
	var parcel := Trip._seed_parcel(t, f, c)
	var run := Trip._go(f, c, 60)
	Trip._at_parcel(run)
	var old_meta := f.meta.to_dict()
	t.eq(f.open_parcel(), "", "开了")
	f.hide_overlay()
	var view := f.parcel_request(P06ParcelOpen.VIEW)
	if mutate is Callable:
		(mutate as Callable).call(run)
	t.check(f.save(), "局内档")
	if cut:
		MetaSave.write(MetaState.from_dict(old_meta, c.items, f.meta_rules), f.meta_path)
	var f2 := Trip._flow(c, true)
	t.check(f2.continue_run(), "续局")
	return {"f": f2, "parcel": parcel, "view": view}


## 这一趟该是哪个容器：测试自己按本局、图、包算（不借被测的函数）
static func _expected(run: RunState) -> String:
	return P06ParcelOpen.container_of(run.run_id, String(run.parcel_trip.get(P06ParcelTrip.MAP, "")), String(run.parcel_trip.get(P06ParcelTrip.EVENT, "")))


## 存盘读回后数字都成小数（堆叠 3 → 3.0）：两边都走一遍 JSON 再比
static func _same(a: Variant, b: Variant) -> bool:
	return JSON.parse_string(JSON.stringify(a)) == JSON.parse_string(JSON.stringify(b))


static func _on_disk(f: GameFlow, c) -> bool:
	var disk := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	return disk != null and disk.map_parcels.has(String(c.chapter.id))


## 暂缓的这一趟：三种回到容器的请求都不给、开启也不给、4B 判定直接 HOLD；局外原包原样（盘上也是）
static func _shut(t: TestCase, f: GameFlow, c, parcel: Dictionary, view: Dictionary, tag: String) -> void:
	t.check(bool(f.run.parcel_trip.get(P06ParcelTrip.HELD, false)), "%s：这一趟暂缓" % tag)
	t.check(not f.open_parcel_box(view), "%s：旧请求回到容器 → 不给" % tag)
	t.check(not f.open_parcel_box(f.parcel_request(P06ParcelOpen.VIEW)), "%s：新请求回到容器 → 不给" % tag)
	t.check(not f.open_parcel_box(), "%s：现取请求 → 不给" % tag)
	t.check(f.screen != GameFlow.Screen.LOOT, "%s：没进容器界面" % tag)
	t.eq(String(P06ParcelTrip.decide(f.run, f.meta, f.parcel_map(), view, true)["action"]), P06ParcelOpen.HOLD, "%s：判定直接暂缓（不交凭据和容器）" % tag)
	t.eq(P06ParcelTrip.receipts(f.run), [], "%s：不交凭据" % tag)
	t.eq(P06ParcelTrip.containers(f.run), [], "%s：不交容器" % tag)
	t.eq(f.open_parcel(f.parcel_request(P06ParcelOpen.CONFIRM)), P06ParcelTrip.WHY_HELD, "%s：开启 → 待核" % tag)
	t.check(_same(P06MapParcels.of(f.meta, c.chapter.id), parcel) and _on_disk(f, c), "%s：局外原包原样（盘上也在）" % tag)


static func run_held_view(t: TestCase) -> void:
	t.begin("合流退回 ① · 中断后容器里的东西被改而暂缓：旧 / 新 / 现取请求都回不到容器、开不了，原包原样；撤离后下一趟只开出一份")
	var c = NodeScreens._content()
	var s := _reload(t, c, func(run: RunState) -> void: (run.parcel_box.items()[0] as ItemInstance).state["qa_changed"] = 1, true)
	var f: GameFlow = s["f"]
	_shut(t, f, c, s["parcel"], s["view"], "改状态")
	var r := Trip._extract(f, f.run)
	t.check(r != null and _same(P06MapParcels.of(f.meta, c.chapter.id), s["parcel"]), "撤离：原包还是那一包")
	var run2 := Trip._go(f, c, 61)
	Trip._at_parcel(run2)
	t.eq(f.open_parcel(), "", "下一趟到落点开包")
	t.eq(P06ParcelTrip.box_count(run2.parcel_box), P06MapParcels.count_of(s["parcel"]), "只开出一份（和原包件数一样）")
	t.check(not f.meta.map_parcels.has(String(c.chapter.id)), "局外取走")
	Support.cleanup(PREFIX)


static func run_box_id(t: TestCase) -> void:
	t.begin("QA-Parcel-Box-ID · 中断后凭据里的容器编号被改：连续两次续局都暂缓、原包在、回不到容器；编号对的只补完一次")
	var c = NodeScreens._content()
	# 错号
	var s := _reload(t, c, func(run: RunState) -> void: run.parcel_trip[P06ParcelTrip.BOX] = "different-container", true)
	var f: GameFlow = s["f"]
	t.check(P06ParcelTrip.box_id(f.run) != _expected(f.run), "凭据里的编号不是本局、图、包算出来的")
	_shut(t, f, c, s["parcel"], s["view"], "错号第 1 次")
	var f3 := Trip._flow(c, true)
	t.check(f3.continue_run(), "再续一次")
	_shut(t, f3, c, s["parcel"], s["view"], "错号第 2 次")
	Support.cleanup(PREFIX)
	# 对号（对照）
	var ok := _reload(t, c, null, true)
	var g: GameFlow = ok["f"]
	t.check(not bool(g.run.parcel_trip.get(P06ParcelTrip.HELD, false)) and not _on_disk(g, c), "对号：补完，局外取走（盘上也是）")
	t.eq(P06ParcelTrip.box_id(g.run), _expected(g.run), "凭据编号 = 现算编号")
	t.check(g.open_parcel_box(ok["view"]), "旧请求回到容器：给看")
	t.eq(String(g.last_parcel_decision["action"]), P06ParcelOpen.RESTORE, "4B：同一个容器")
	t.eq(P06ParcelTrip.box_count(g.run.parcel_box), P06MapParcels.count_of(ok["parcel"]), "容器完整")
	g.hide_overlay()
	t.check(g.save(), "存一次")
	var g2 := Trip._flow(c, true)
	t.check(g2.continue_run() and not _on_disk(g2, c), "再读：不再补完第二次，局外仍没有")
	t.eq(P06ParcelTrip.box_count(g2.run.parcel_box), P06MapParcels.count_of(ok["parcel"]), "容器件数不变（没有第二份）")
	Support.cleanup(PREFIX)


static func run_live_box_id(t: TestCase) -> void:
	t.begin("QA-Parcel-Box-ID · 没中断、开完后凭据编号被改：回到容器 → 判容器缺失、不给；改回来照常给")
	var c = NodeScreens._content()
	var f := Trip._flow(c)
	Trip._seed_parcel(t, f, c)
	var run := Trip._go(f, c, 60)
	Trip._at_parcel(run)
	t.eq(f.open_parcel(), "", "开了")
	f.hide_overlay()
	var view := f.parcel_request(P06ParcelOpen.VIEW)
	var right := String(run.parcel_trip[P06ParcelTrip.BOX])
	run.parcel_trip[P06ParcelTrip.BOX] = "different-container"
	t.check(not f.open_parcel_box(view), "错号：不给")
	t.eq(String(f.last_parcel_decision["reason"]), P06ParcelOpen.CONTAINER_MISSING, "4B：凭据指的容器不在")
	run.parcel_trip[P06ParcelTrip.BOX] = right
	t.check(f.open_parcel_box(view), "改回：给看")
	Support.cleanup(PREFIX)


static func run_emptied(t: TestCase) -> void:
	t.begin("合法取空：两次写盘都成，容器里的东西全拿走后存档续局，回到容器还是同一个空容器，不补发、局外也没有")
	var c = NodeScreens._content()
	var s := _reload(t, c, func(run: RunState) -> void:
		for raw in run.parcel_box.items():
			run.parcel_box.remove((raw as ItemInstance).uid), false)
	var f: GameFlow = s["f"]
	t.check(not bool(f.run.parcel_trip.get(P06ParcelTrip.HELD, false)) and not _on_disk(f, c), "不暂缓，局外没有那一包")
	t.check(f.open_parcel_box(s["view"]), "回到容器：给看")
	t.eq(String(f.last_parcel_decision["action"]), P06ParcelOpen.RESTORE, "4B：同一个容器")
	t.eq(f.run.parcel_box.item_count(), 0, "还是空的，不补发")
	f.hide_overlay()
	t.eq(f.open_parcel(f.parcel_request(P06ParcelOpen.CONFIRM)), "", "再点开启：只给看")
	t.eq(f.run.parcel_box.item_count(), 0, "仍是空的")
	Support.cleanup(PREFIX)
