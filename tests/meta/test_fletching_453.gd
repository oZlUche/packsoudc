## 453（作者 2026-12-05「在基地里加补箭途径，可以是铁匠铺再加个子条目」）：铁匠铺左列【补箭】——
## 仓库里没满的箭捆一捆一格，点一格补满（钱 = 集市价 × 缺的比例，向上取整），【全部补满】钱不够那捆起停
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")


static func _bundle(m: MetaState, db: ItemDatabase, id: StringName, left: int) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), m.allocate_uid())
	inst.state[WearProfile.CHARGES_KEY] = left
	m.warehouse.try_add(inst, true)
	return inst


static func run_costs_and_refill(t: TestCase) -> void:
	t.begin("453：没满的箭捆列出来，补一捆按缺的比例收钱，补完回满、钱扣对")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var rules := Market.load_rules()
	var m := T110._meta()
	var wood := _bundle(m, db, &"arrows", 10)
	var pierce := _bundle(m, db, &"piercing_arrows", 3)
	var full := ItemInstance.create(db.get_def(&"arrows"), m.allocate_uid())
	m.warehouse.try_add(full, true)
	var sword := ItemInstance.create(db.get_def(&"iron_ore"), m.allocate_uid())
	m.warehouse.try_add(sword, true)
	var list := Fletching.bundles(m)
	t.eq(list.size(), 2, "只列没满的箭捆（满的、别的东西不算）")
	var wood_cost := Fletching.cost_of(rules, wood)
	t.eq(wood_cost, maxi(1, ceili(Market.price_of(rules, wood.def) * 20 / 30.0)), "木箭缺 20 / 30：集市价 × 2/3 向上取整")
	t.eq(Fletching.cost_of(rules, full), 0, "满的不要钱")
	m.funds = 0
	t.check(Fletching.refill(m, rules, wood.uid) != "", "没钱补不了")
	t.eq(wood.charges(), 10, "补不了：次数不动")
	m.funds = 1000
	t.eq(Fletching.refill(m, rules, wood.uid), "", "有钱就补")
	t.eq(wood.charges(), 30, "补满了")
	t.eq(m.funds, 1000 - wood_cost, "钱扣对")
	t.check(Fletching.refill(m, rules, wood.uid) != "", "满了再点：不收钱")
	t.eq(m.funds, 1000 - wood_cost, "满了再点：钱不动")
	var pc := Fletching.cost_of(rules, pierce)
	t.check(pc >= 1, "破甲箭也有价（%d）" % pc)
	t.eq(Fletching.total_cost(m, rules), pc, "全部补满的总价 = 剩下几捆的和")


static func run_refill_all_stops_when_poor(t: TestCase) -> void:
	t.begin("453：【全部补满】按顺序补，钱不够那捆起停，不透支")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var rules := Market.load_rules()
	var m := T110._meta()
	var a := _bundle(m, db, &"arrows", 1)
	var b := _bundle(m, db, &"piercing_arrows", 1)
	var ca := Fletching.cost_of(rules, a)
	var cb := Fletching.cost_of(rules, b)
	m.funds = ca + cb
	var out := Fletching.refill_all(m, rules)
	t.eq([int(out["count"]), int(out["left"]), m.funds], [2, 0, 0], "钱正好够：两捆都补、钱花光")
	t.eq([a.charges(), b.charges()], [a.def.wear.max_charges, b.def.wear.max_charges], "都回满")
	a.state[WearProfile.CHARGES_KEY] = 1
	b.state[WearProfile.CHARGES_KEY] = 1
	var first := Fletching.bundles(m)[0]
	m.funds = Fletching.cost_of(rules, first)
	out = Fletching.refill_all(m, rules)
	t.eq([int(out["count"]), int(out["left"]), m.funds], [1, 1, 0], "钱只够第一捆：补一捆、停下")
	m.funds = 0
	out = Fletching.refill_all(m, rules)
	t.eq(int(out["count"]), 0, "没钱：一捆不补")


static func frame_smithy_fletch_key(t: TestCase, root: Window) -> void:
	t.begin("453：铁匠铺左列有【补箭】键；点开列出没满的箭捆，点一格补满，【全部补满】补剩下的")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	f.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 0, "smithy": 0}
	f.derive_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	var key: Button = p.group_key("fletch")
	t.not_null(key, "补箭键在")
	if key == null:
		s.queue_free()
		return
	t.check(not key.disabled, "没箭也能点")
	p.show_group("fletch")
	t.check(p._empty.visible, "没箭要补：空签")
	t.check(not p._fletch_bar.visible, "没箭要补：不露全部补满")
	var a := _bundle(f.meta, f.items, &"arrows", 5)
	var b := _bundle(f.meta, f.items, &"iron_arrows", 2)
	t.not_null(p.arrow_cell(0), "仓库进了箭：格子出来")
	t.not_null(p.arrow_cell(1), "两捆两格")
	t.check(p._fletch_bar.visible and not p.fletch_all_button().disabled, "露出全部补满、能按")
	t.check(p.arrow_cell(0).tooltip_text.contains("/"), "悬浮窗写剩几 / 满几")
	var before := f.meta.funds
	var first_uid: int = p._arrow_uids[StringName("arrow_0")]
	t.eq(p.refill_arrow(first_uid), "", "点一格补满")
	t.check(f.meta.funds < before, "扣了钱")
	t.eq(Fletching.bundles(f.meta).size(), 1, "剩一捆没满")
	p.refill_all()
	t.eq([a.charges(), b.charges()], [a.def.wear.max_charges, b.def.wear.max_charges], "全部补满后两捆都满")
	t.check(p._empty.visible and not p._fletch_bar.visible, "都满了：回到空签")
	s.queue_free()
