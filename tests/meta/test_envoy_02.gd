## ENVOY-02 · 借展厅、代订、关税协定（docs/collaboration/推进/发布/2026-12-23-内容第二十批.md#envoy-02）
extends RefCounted

const E1 := preload("res://tests/meta/test_envoy_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Licence := preload("res://core/run/specialties/envoy.gd")
const Vault := preload("res://core/meta/collector_vault.gd")


static func _store(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id))
	f.meta.warehouse.admit(it)
	return it


## 第一件够格的：[param kind] 0 武器、1 防具
static func _first(f: GameFlow, kind: int) -> StringName:
	return ExhibitHall.pool(f.items, kind)[0]


static func run_hall(t: TestCase) -> void:
	t.begin("ENVOY-02 · 借展厅：49 声望没有；武器换武器、甲换甲；押着的不能卖不能加工；换押的那件、读档都是同一批；退掉后逐字段一样")
	var f := E1._flow(TestSupport.load_content("free_mode"))
	E1._done(f, [], 49)
	t.check(not ExhibitHall.open(f.meta), "49 没有")
	E1._done(f, [], 50)
	t.check(ExhibitHall.open(f.meta), "50 开")
	for kind: int in ExhibitHall.KINDS:
		var three := ExhibitHall.offers(f.meta, f.items, kind)
		t.eq(three.size(), 3, "三件")
		t.check(three.all(func(id: StringName) -> bool: return GridTidy.kind_of(f.items.get_def(id)) == kind and f.items.get_def(id).rarity in [3, 4]), "同类，史诗或传说")
	var mine := _store(f, _first(f, 0))
	var other := _store(f, ExhibitHall.pool(f.items, 0)[1])
	var low := _store(f, &"shortsword")
	t.eq([ExhibitHall.pledge_why(f.meta, mine), ExhibitHall.pledge_why(f.meta, low)], ["", UiText.t("exhibit.not_this")], "短剑不够格")
	low.set_locked(true)
	mine.set_locked(true)
	t.check(ExhibitHall.pledge_why(f.meta, mine) != "", "玩家锁着的不押")
	mine.set_locked(false)
	var before := JSON.stringify(mine.to_dict())
	var offers := ExhibitHall.offers(f.meta, f.items, 0)
	t.check(ExhibitHall.borrow(f.meta, f.items, mine.uid, ExhibitHall.offers(f.meta, f.items, 1)[0]) != "", "押武器借不到甲")
	t.eq(ExhibitHall.borrow(f.meta, f.items, mine.uid, offers[0]), "", "借到")
	t.check(ExhibitHall.borrow(f.meta, f.items, other.uid, offers[1]) != "", "一趟一件")
	t.eq([f.meta.sell_item(mine.uid), Forge.accepts(mine), AffixFill.plan(f.meta, mine.uid).get("why", "") != "", AffixRefresh.plan(f.meta, mine.uid, 0)["why"] != ""], [-1, false, true, true], "不卖、不附魔、不补槽、不刷新")
	mine.set_locked(false)
	t.check(mine.is_locked_by_player(), "解不开")
	var back := MetaState.from_dict(f.meta.to_dict(), f.items, f.meta_rules, f.tech_defs)
	t.eq([ExhibitHall.borrowed(back), ExhibitHall.pledged(back).uid, back.warehouse.get_item(mine.uid).is_bonded()], [offers[0], mine.uid, true], "读档还借着")
	t.eq(ExhibitHall.offers(back, f.items, 0), offers, "同一批")
	ExhibitHall.release(f.meta)
	t.eq([JSON.stringify(mine.to_dict()), f.meta.commissions.perks.has(ExhibitHall.KEY)], [before, false], "还回来一个字段都不差")
	f.meta.commissions.perks[LogisticsDeals.RETURNS] = 1
	var again := [ExhibitHall.offers(f.meta, f.items, 0), ExhibitHall.offers(f.meta, f.items, 1)]
	f.meta.commissions.perks[LogisticsDeals.RETURNS] = 2
	t.check(again != [ExhibitHall.offers(f.meta, f.items, 0), ExhibitHall.offers(f.meta, f.items, 1)], "打完一局换一批")
	Support.cleanup(E1.PREFIX)


static func run_order(t: TestCase) -> void:
	t.begin("ENVOY-02 · 代订：74 声望没有；两成定金留货，货架上没了；刷新换不掉；别家补余款取，落在地上；一局一次；存读一样")
	var c := TestSupport.load_content("free_mode")
	t.check(AdvanceOrderModule.of(E1._trade(c, 74)[1]) == null, "74 没有")
	Support.cleanup(E1.PREFIX)
	var got := E1._trade(c, 75)
	var f: GameFlow = got[0]
	var s: RunState = got[1]
	s.wallet.earn(5000, &"test")
	var o := AdvanceOrderModule.of(s)
	var shop := E1._open(s, int(got[2][0]))
	var goods: ItemInstance = null
	for inst: ItemInstance in shop.board.items():
		if o.offered(inst):
			goods = inst
			break
	var price := shop.tag_price(goods)
	var had := s.wallet.balance
	var purse := shop.purse
	t.check(o.book(goods.uid) != "", "订下")
	var paid := ceili(price * 0.2)
	t.eq([had - s.wallet.balance, shop.purse - purse, o.left], [paid, paid, price - paid], "两成向上取整，余款补齐原价")
	t.check(not shop.board.has_item(goods.uid) and shop.board.items().all(func(i: ItemInstance) -> bool: return not o.offered(i)), "货架上没了，不能再订")
	shop.restock_free("envoy_02")
	t.check(o.goods == goods and not shop.board.has_item(goods.uid), "换货不动它")
	var back := RunSave.from_text(RunSave.to_text(s), f.items, f.enemies, f.sets)
	var o2 := AdvanceOrderModule.of(back)
	t.eq([JSON.stringify(o2.goods.to_dict()), o2.left, o2.from], [JSON.stringify(goods.to_dict()), o.left, o.from], "存读一样")
	back.dispose()
	shop.leave()
	t.check(not o.can_collect() and o.collect() == "", "不在店里取不了")
	E1._open(s, int(got[2][1]))
	var rest := o.left
	had = s.wallet.balance
	s.wallet.spend(had, &"test")
	t.check(o.collect() == "" and o.goods != null, "钱不够：货还留着")
	s.wallet.earn(had, &"test")
	t.check(o.collect() != "", "取货")
	t.eq([had - s.wallet.balance, s.storage.items().has(goods), o.goods, String(s.item_sources[str(goods.uid)]["source"])], [rest, true, null, "shop"], "补余款，在地上，记成买来的")
	t.check(not o.can_collect() and s.events.current_shop.board.items().all(func(i: ItemInstance) -> bool: return not o.offered(i)), "一局一次")
	Support.cleanup(E1.PREFIX)


static func run_pact(t: TestCase) -> void:
	t.begin("ENVOY-02 · 关税协定：99 声望只有一种交法；协定交货多一成、箱子留着；第二件也一成；合计不过 30 金；存读一样")
	t.eq([Licence.bonus_of(100, 10), Licence.bonus_of(500, 10), Licence.bonus_of(500, 10, 25), Licence.bonus_of(500, 10, 30)], [10, 30, 5, 0], "一成，两回合计封顶")
	var c := TestSupport.load_content("free_mode")
	for rep: int in [99, 100]:
		var got := E1._trade(c, rep)
		var s: RunState = got[1]
		var m := SpecialtyModule.of(s)
		var eff = m.effect()
		s.board.try_add(LoanCase.make(s.items.get_def(Licence.CRATE)), true)
		var box := Licence.crate_of(s)
		var one := E1._give(s, &"wooden_idol")
		var shop := E1._open(s, int(got[2][0]))
		var p1 := shop.sell_price_of(one.def, one)
		eff.seal(m, one)
		E1._open(s, int(got[2][1]))
		t.eq(m.actions(box).size(), 1 if rep == 99 else 2, "%d 声望几种交法" % rep)
		if rep == 99:
			t.eq(eff.deliver(m, true), "", "没开协定")
			Support.cleanup(E1.PREFIX)
			continue
		var had := s.wallet.balance
		t.check(eff.deliver(m, true) != "", "按协定交")
		t.eq([s.wallet.balance - had, Licence.crate_of(s) == box, LoanCase.is_filled(box)], [p1 + Licence.bonus_of(p1, 10), true, false], "多一成，箱子空着留下")
		var two := E1._give(s, &"stone_figurine")
		var p2 := s.events.current_shop.sell_price_of(two.def, two)
		t.check(eff.seal(m, two) != "", "再封一件")
		var f: GameFlow = got[0]
		var back := RunSave.from_text(RunSave.to_text(s), f.items, f.enemies, f.sets)
		t.eq(SpecialtyModule.of(back).data, m.data, "存读一样")
		back.dispose()
		E1._open(s, int(got[2][0]))
		t.eq(m.actions(box).size(), 1, "第二回只有一种交法")
		had = s.wallet.balance
		t.check(eff.deliver(m) != "", "交第二件")
		t.eq([s.wallet.balance - had, Licence.crate_of(s)], [p2 + Licence.bonus_of(p2, 10, int(m.data[Licence.PACT_GOT])), null], "也只多一成，箱子交走")
		Support.cleanup(E1.PREFIX)
