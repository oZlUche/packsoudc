extends RefCounted

const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const S := preload("res://tests/run/flow_support.gd")
const G := preload("res://tests/meta/test_growers_342b3.gd")
const Q := preload("res://tests/meta/test_q119_wish.gd")
const L := preload("res://ui/widgets/market_wish_list.gd")
const ROPE := &"rope_coil"
const SHIELD := &"steel_round_shield"


static func _setup() -> GameFlow:
	var f := W._flow()
	S.pass_tutorials(f)
	G._open(f)
	Q._open(f)
	return f


static func _row(f: GameFlow, id: StringName) -> Dictionary:
	var rows: Array = MarketWishes.plan(f.meta, f.market(), f.items)
	for raw: Variant in rows:
		var row: Dictionary = raw as Dictionary
		if StringName(row.id) == id:
			return row
	return {}


static func run_harvest_plan(t: TestCase) -> void:
	t.begin("Q119 收获前补差 · 成熟、未熟、只读与设施门禁")
	var f := _setup()
	var m := f.meta
	m.grant([f.items.get_def(ROPE)])
	m.market_wishes = {"rope_coil": 3}
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "播绳麻")
	var before: Dictionary = m.to_dict().duplicate(true)
	var next_uid: int = ItemInstance._next_uid
	var row: Dictionary = _row(f, ROPE)
	t.check(int(row.need) == 2 and (row.plots as Array).is_empty() and int(row.post_need) == 2, "未熟不抵扣")
	t.eq(m.to_dict(), before, "只读预览不改状态")
	t.eq(ItemInstance._next_uid, next_uid, "只读预览不分配编号")
	for k: int in 3:
		Nursery.advance(m, "q119hp%d" % k)
	row = _row(f, ROPE)
	var plots: Array = row.plots as Array
	t.check(int(row.need) == 2 and plots.size() == 1 and int(row.harvest_gain) == 1 and int(row.post_need) == 1, "成熟一株抵一卷")
	t.check(int((row.offer as Dictionary).qty) == 1, "收后只补一件")
	var source: Dictionary = plots[0] as Dictionary
	t.eq([int(source.plot), int(source.qty), String(source.status)], [0, 1, "ok"], "逐片标明来源")
	var desc: String = L.describe(row)
	t.check(desc.contains(UiText.pick({"zh":"苗圃第 1 片可收 1", "en":"Plot 1 can yield 1"})), "显示可收来源")
	t.check(desc.contains(UiText.pick({"zh":"收好后还需买 1", "en":"After harvest, buy 1"})), "显示实收后的补差")
	var kept: bool = bool(m.commissions.grants.get("nursery", false))
	m.commissions.grants.erase("nursery")
	row = _row(f, ROPE)
	t.check((row.plots as Array).is_empty(), "苗圃未开放不泄露")
	m.commissions.grants["nursery"] = kept
	var got: Dictionary = f.harvest_crop(0)
	t.eq(String(got.get("why", "")), "", "正式收获")
	row = _row(f, ROPE)
	t.check(int(row.need) == 1 and (row.plots as Array).is_empty() and int(row.harvest_gain) == 0 and int((row.offer as Dictionary).qty) == 1, "实收后按现状重算")
	W._cleanup()


static func run_shared_space(t: TestCase) -> void:
	t.begin("Q119 共用仓位 · 两片争一格与整片保留")
	var f := _setup()
	var m := f.meta
	m.commissions.rep["growers"] = 50
	f.sync_commissions()
	m.grant([f.items.get_def(ROPE)])
	m.market_wishes = {"rope_coil": 4}
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "第一片")
	t.eq(f.sow_crop(1, &"rope_hemp"), "", "第二片")
	for k: int in 3:
		Nursery.advance(m, "q119share%d" % k)
	var flint: ItemDef = f.items.get_def(&"flint")
	var added: Array[int] = []
	for _k: int in 500:
		var inst: ItemInstance = ItemInstance.create(flint)
		inst.uid = m.allocate_uid()
		if not m.warehouse.try_add(inst, true):
			break
		added.append(inst.uid)
	var rope_def: ItemDef = f.items.get_def(ROPE)
	while not added.is_empty() and m.warehouse.room_for(rope_def, 1) == 0:
		var uid: int = int(added.pop_back())
		m.warehouse.remove(uid)
	t.check(m.warehouse.room_for(rope_def, 1) >= 1, "留出一个可放卷的位置")
	var row: Dictionary = _row(f, ROPE)
	var plots: Array = row.plots as Array
	t.check(plots.size() == 2 and bool(row.harvest_blocked), "第二片放不下并暂停补买")
	t.check(int(row.harvest_gain) == 1 and int(row.post_need) == 2 and (row.offer as Dictionary).is_empty(), "整片保留且只计放得下的那片")
	var full_seen: bool = false
	var ok_seen: bool = false
	for raw: Variant in plots:
		var source: Dictionary = raw as Dictionary
		var state: String = String(source.get("status", ""))
		if state == "ok":
			ok_seen = true
		elif state == "full":
			full_seen = true
	t.check(ok_seen and full_seen, "按地块顺序累计试放")
	var desc: String = L.describe(row)
	t.check(desc.contains(UiText.pick({"zh":"先腾位", "en":"Free space"})), "提示腾位")
	W._cleanup()


static func run_unrelated_crop(t: TestCase) -> void:
	t.begin("Q119 收获前补差 · 无关成熟作物不占预测仓位")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	m.market_wishes = {String(SHIELD): 1}
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "播无关绳麻")
	for k: int in 3:
		Nursery.advance(m, "q119unrelated%d" % k)
	var shield_def: ItemDef = f.items.get_def(SHIELD)
	var flint: ItemDef = f.items.get_def(&"flint")
	var added: Array[int] = []
	for _k: int in 2000:
		var inst: ItemInstance = ItemInstance.create(flint)
		inst.uid = m.allocate_uid()
		if not m.warehouse.try_add(inst, true):
			break
		added.append(inst.uid)
	var found: bool = false
	while not added.is_empty():
		var uid: int = added.pop_back()
		m.warehouse.remove(uid)
		var built: Dictionary = WishHarvestPlan.build(m, f.items)
		var space: Dictionary = built.get("space", {}) as Dictionary
		var counts: Dictionary = built.get("counts", {}) as Dictionary
		if m.warehouse.room_for(shield_def, 1) > 0 \
				and WishHarvestPlan.room_after(space, shield_def, 1) == 0 \
				and int(counts.get(ROPE, 0)) == 1:
			found = true
			break
	t.check(found, "无关成熟绳麻的预测布局确实挤掉盾牌仓位")
	var units: Array[ItemInstance] = m.nursery.plants(0)
	t.eq(units.size(), 1, "一株无关绳麻")
	var rope_uid: int = units[0].uid
	var growth: Dictionary = m.nursery.growth[rope_uid] as Dictionary
	growth["left"] = 1
	var unripe: Dictionary = _row(f, SHIELD)
	growth["left"] = 0
	var mature: Dictionary = _row(f, SHIELD)
	var unripe_offer: Dictionary = unripe.get("offer", {}) as Dictionary
	var mature_offer: Dictionary = mature.get("offer", {}) as Dictionary
	t.check(int(unripe.get("need", -1)) == 1 and not unripe_offer.is_empty() and int(unripe_offer.get("qty", -1)) == 1, "未熟按原缺口报价")
	t.check((mature.get("plots", []) as Array).is_empty(), "盾牌没有对应成熟作物")
	t.check(int(mature.get("harvest_gain", -1)) == 0 and int(mature.get("post_need", -1)) == 1, "沿用原真实缺口")
	t.eq(mature_offer, unripe_offer, "无关作物成熟不改变原心愿报价")
	W._cleanup()


static func run_mixed_plot(t: TestCase) -> void:
	t.begin("Q119 收获前补差 · 混种有对应时按整片推算")
	var f: GameFlow = _setup()
	var m: MetaState = f.meta
	m.market_wishes = {String(ROPE): 3}
	m.grant([f.items.get_def(&"dried_herbs")])
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "混种绳麻")
	t.eq(f.sow_crop(0, &"bitter_leaf"), "", "混种苦叶草")
	for k: int in 3:
		Nursery.advance(m, "q119mixed%d" % k)
	var plants: Array[ItemInstance] = m.nursery.plants(0)
	var rope_uid: int = -1
	var bitter_uid: int = -1
	for inst: ItemInstance in plants:
		var crop: StringName = m.nursery.crop_of(inst.uid)
		if crop == &"rope_hemp":
			rope_uid = inst.uid
		elif crop == &"bitter_leaf":
			bitter_uid = inst.uid
	t.check(rope_uid > 0 and bitter_uid > 0, "同片两株均种下")
	var bitter_growth: Dictionary = m.nursery.growth[bitter_uid] as Dictionary
	bitter_growth["left"] = 0
	var flint: ItemDef = f.items.get_def(&"flint")
	var added: Array[int] = []
	for _k: int in 2000:
		var inst: ItemInstance = ItemInstance.create(flint)
		inst.uid = m.allocate_uid()
		if not m.warehouse.try_add(inst, true):
			break
		added.append(inst.uid)
	var found: bool = false
	var single: Dictionary = {}
	var mixed: Dictionary = {}
	while not added.is_empty():
		var uid: int = added.pop_back()
		m.warehouse.remove(uid)
		bitter_growth["left"] = 1
		single = _row(f, ROPE)
		bitter_growth["left"] = 0
		mixed = _row(f, ROPE)
		if not bool(single.get("harvest_blocked", false)) \
				and int(single.get("harvest_gain", 0)) == 1 \
				and not bool(single.get("harvest_check", false)) \
				and bool(mixed.get("harvest_blocked", false)):
			found = true
			break
	t.check(found, "苦叶草成熟后同一整片放不下")
	bitter_growth["left"] = 0
	t.check(int(single.get("need", -1)) == 3 and int(single.get("post_need", -1)) == 2, "对应绳麻真实缺口")
	t.check(bool(mixed.get("harvest_blocked", false)) and int(mixed.get("harvest_gain", -1)) == 0, "整片失败不抵扣")
	t.check((mixed.get("offer", {}) as Dictionary).is_empty(), "暂停补买建议")
	var plots: Array = mixed.get("plots", []) as Array
	var full_seen: bool = false
	for raw: Variant in plots:
		var source: Dictionary = raw as Dictionary
		if int(source.get("plot", -1)) == 0 and String(source.get("status", "")) == "full":
			full_seen = true
	t.check(full_seen, "对应作物标明整片放不下")
	W._cleanup()


static func frame_harvest_plan(t: TestCase, root: Window) -> void:
	t.begin("Q119 正式集市 · 心愿进苗圃、实收、手动补一件")
	var f := _setup()
	var m := f.meta
	m.grant([f.items.get_def(ROPE)])
	m.market_wishes = {"rope_coil": 3}
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "播绳麻")
	for k: int in 3:
		Nursery.advance(m, "q119ui%d" % k)
	var s := W._screen(f, root)
	s.show_tab("market")
	s.open_nursery_plot(0)
	s.show_tab("market")
	var p: Object = s.market_panel() as Object
	p.call("show_stall", &"goods")
	var before: Dictionary = m.to_dict().duplicate(true)
	var wish_rows: Object = p.get("wish_list") as Object
	var row_node: Node = wish_rows.get("rows") as Node
	var first_row: Node = row_node.get_child(0) as Node
	var link: Button = first_row.find_child("PlotLink_0", true, false) as Button
	t.check(link != null, "心愿行有对应地块入口")
	link.pressed.emit()
	t.eq(s.page(), "nursery", "进入原后勤苗圃页")
	var np: Node = s.nursery_panel() as Node
	t.eq(int(np.get("shown_plot")), 0, "定位对应地块")
	var after := m.to_dict()
	for d: Dictionary in [before, after]:
		d.erase("camp_pages")     # CAMP-TIDY-01：只记上回看的是哪一页，不是资产
	t.eq(after, before, "查看跳转不改资产")
	var harvest_btn: Button = np.find_child("Harvest_0", true, false) as Button
	harvest_btn.pressed.emit()
	s.show_tab("market")
	var p2: Object = s.market_panel() as Object
	var funds: int = m.funds
	var bought: int = int(p2.call("buy_listed_n", ROPE, 1))
	t.eq(bought, 1, "按现状手动买一件")
	t.check(m.funds < funds, "实扣当时价格")
	var row: Dictionary = _row(f, ROPE)
	t.check(int(row.need) == 0 and int(row.held.stored) == 3, "持有 1 → 2 → 3")
	s.free()
	W._cleanup()
