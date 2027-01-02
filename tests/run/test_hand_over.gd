## 委托道具写明交给谁、交到哪（[HandOver]）：每一件委托物都说得出来（新加的漏了就红），这一局的收货点跟着账走
extends RefCounted

const C := preload("res://tests/run/test_cargo_01.gd")


static func run_all_items(t: TestCase) -> void:
	t.begin("委托道具 · 每一件都写得出交给谁或交到哪")
	var c := TestSupport.load_content()
	var ids := c.items.ids_where(func(d: ItemDef) -> bool: return d.has_tag(ItemDef.COMMISSION))
	t.check(ids.size() >= 10, "看了 %d 件委托物" % ids.size())
	for id: StringName in ids:
		var def := c.items.get_def(id)
		if SpecialtyModule.OLD_BOXES.has(id) or id in [MerchantRoute.CARGO, MerchantRoute.PACK]:
			continue     # 旧箱子早就不发了；承运货的收货点在这一局的单子上
		t.check(not HandOver.rows(ItemInstance.create(def)).is_empty(), "%s 写了交给谁" % id)
	t.eq(HandOver.rows(ItemInstance.create(c.items.get_def(&"commission_letter"))),
		[[UiText.t("hand.to"), UiText.t("hand.attendant")], [UiText.t("hand.at"), UiText.t("hand.extract_free")]], "信：免费撤离点的接应员")
	t.eq(HandOver.rows(ItemInstance.create(c.items.get_def(&"iron_ore"))), [], "普通材料不写")


static func run_cargo(t: TestCase) -> void:
	t.begin("委托道具 · 捎的货：营地里写哪张图，局里写收货点")
	var flow: GameFlow = C._camp()
	var goods := Cargo.make(flow.items.get_def(&"cargo_eggs"))
	flow.meta.cargo = {"id": "cargo_eggs", "chapter": "free_mode"}
	t.eq(HandOver.rows(goods, flow)[1][1], Names.of(flow.chapter_of(&"free_mode")), "营地：那张图")
	flow.run = C._with(TestSupport.load_content(), &"cargo_eggs", Vector2i(0, 1))
	var place := NodeText.label_of(NodeEvents.effective_type(flow.run.map.get_node(CargoModule.of(flow.run).to)))
	t.eq(HandOver.rows(goods, flow)[1][1], UiText.t("hand.marked") % place, "局里：那个点")
	flow.run.dispose()
