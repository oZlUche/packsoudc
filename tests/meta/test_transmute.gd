## 炼金「转换」（[Transmute]）：作物、晶石花尘换成同一类同稀有度的另一种；反复转换赚不到；尘不够不做；次数、所在的仓库跟着走
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
const A354 := preload("res://tests/meta/test_alchemy_354.gd")
const Support := preload("res://tests/run/flow_support.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


static func run_fee(t: TestCase) -> void:
	t.begin("转换 · 每一种：只变成同一类同稀有度的；收的尘不低于平均多出来的价值，反复转赚不到")
	var db := T110._db()
	var kinds := {}
	for id in db.ids():
		var def := db.get_def(id)
		var to := Transmute.pool(def, db)
		if to.is_empty():
			continue
		var kind := Transmute.kind_of(def)
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		var sum := 0.0
		for d in to:
			sum += ItemValue.of(d)
			t.check(d != def and d.rarity == def.rarity and Transmute.kind_of(d) == kind, "%s → %s" % [id, d.id])
		var price := Transmute.fee(def, to)
		t.check(price > 0 and sum / to.size() - ItemValue.of(def) <= price, "%s：平均多 %.1f，收 %d" % [id, sum / to.size() - ItemValue.of(def), price])
	t.eq(kinds.size(), 2, "作物、晶石都有 %s" % kinds)


static func run_transmute(t: TestCase) -> void:
	t.begin("转换 · 尘不够整笔不做；付尘、换掉、用过的次数跟着；锁着的、别的东西不收")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var m := T110._meta()
	var fire := T110._add(m, db, &"fire_crystal_low")
	var ore := T110._add(m, db, &"iron_ore")
	var held := T110._add(m, db, &"ice_crystal_low")
	held.set_locked(true)
	t.eq([Transmute.why_not(m, fire, db), Transmute.why_not(m, ore, db), Transmute.why_not(m, held, db)], ["", Transmute.WHY_KIND, Transmute.WHY_LOCKED], "哪些能转")
	var price := Transmute.cost(m, [fire.uid, ore.uid, held.uid], db)
	t.eq(price, Transmute.fee(fire.def, Transmute.pool(fire.def, db, m)), "只算能转的")
	m.dust = price - 1
	t.check(Transmute.run(m, [fire.uid], db, _rng()).is_empty() and m.dust == price - 1 and m.warehouse.has_item(fire.uid), "尘不够：没动")
	m.dust = price + 3
	var got := Transmute.run(m, [fire.uid, held.uid], db, _rng())
	t.eq([got.size(), m.dust, m.warehouse.has_item(fire.uid), m.warehouse.has_item(held.uid)], [1, 3, false, true], "转一件")
	if got.size() == 1:
		t.check(m.warehouse.has_item(got[0].uid) and got[0].def.has_tag(&"crystal") and got[0].def.id != &"fire_crystal_low", "换来 %s，在仓库里" % got[0].def.id)
	for id in db.ids():     # 用过几次的晶石
		var def := db.get_def(id)
		if def.wear == null or def.wear.max_charges < 2 or Transmute.kind_of(def) != Transmute.CRYSTAL or Transmute.pool(def, db, m).is_empty():
			continue
		var used := T110._add(m, db, id)
		used.state[WearProfile.CHARGES_KEY] = 1
		if Transmute.why_not(m, used, db) != "":
			continue
		m.dust = 9999
		var out := Transmute.run(m, [used.uid], db, _rng())[0]
		t.check(out.def.wear == null or out.charges() < out.def.wear.max_charges or out.def.wear.max_charges == 1, "%s 剩 1 次 → %s 不会变满" % [id, out.def.id])
		break


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("转换 · 炼金页：切过去列出能转的（食材仓库里的作物也在）；加一件写要付的尘；尘不够暗着；按下弹窗列出换来的；切回炼化照旧；字不裸")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	Support.pass_tutorials(f)
	A354._open(f)
	f.meta.commissions.grants[String(Canteen.ID)] = true
	T110._add(f.meta, f.items, &"iron_ore")
	T110._add(f.meta, f.items, &"fire_crystal_low")
	var crop := ItemInstance.create(f.items.get_def(&"cabbage"))
	crop.uid = f.meta.allocate_uid()
	t.check(f.meta.canteen.store.try_add(crop, true), "卷心菜在食材仓库")
	var s: Control = W178._screen(f, root)
	s.show_tab("alchemy")
	var p = s.alchemy_panel()
	(p.find_child("ModeTransmute", true, false) as Button).pressed.emit()
	t.check(p.transmuting and p.row_of(&"iron_ore") == null and p.row_of(&"fire_crystal_low") != null and p.row_of(&"cabbage") != null, "只列能转的")
	f.meta.dust = 0
	t.eq(p.set_count(&"cabbage", 1), 1, "加一件")
	var price := Transmute.cost(f.meta, [crop.uid], f.items)
	t.eq([p.go_btn.disabled, p._gain.text], [true, "−%d" % price], "尘不够：暗着")
	f.meta.dust = 500
	p.refresh()
	t.check(not p.go_btn.disabled, "够了")
	t.eq(Bare.audit(p, "transmute"), [] as Array[String], "字不裸")
	p.go_btn.pressed.emit()
	var crops: Array = (f.meta.warehouse.items() + f.meta.canteen.store.items()).filter(func(i: ItemInstance) -> bool: return Transmute.kind_of(i.def) == Transmute.CROP)
	t.eq([f.meta.dust, crops.size()], [500 - price, 1], "付了尘，作物还是一件")
	t.check(crops[0].def.id != &"cabbage" and f.meta.canteen.store.has_item(crops[0].uid) == Canteen.is_ingredient(crops[0].def), "换来 %s：食材回食材仓库，别的进仓库" % crops[0].def.id)
	(p.find_child("ModeDissolve", true, false) as Button).pressed.emit()
	t.check(not p.transmuting and p._rows.is_empty() and p._sell_row.visible, "切回炼化")
	s.queue_free()
	W178._cleanup()
