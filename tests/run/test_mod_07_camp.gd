extends RefCounted
## MOD-07 A2：营地开关（MOD-05）接进 GameFlow 真实入口。先问再交：拒绝时不扣、不抽、不写。

const A2 := preload("res://tests/run/test_mod_05_camp_a2.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const G342 := preload("res://tests/meta/test_growers_342b3.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")


static func _flow(c: TestSupport.Content, tag: String, keys: Dictionary = {}) -> GameFlow:
	var f := A2._flow(c, "m07_" + tag)
	f.module_switches = keys
	return f


static func run_market_sell(t: TestCase) -> void:
	t.begin("MOD-07 · 集市与卖出分开；换货依赖集市；拒绝不动存档")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "market", {K.MARKET: false})
	var st := Market.stall(&"remedy")
	var id := Market.catalogue(f.market(), f.items, st, 1)[0]
	var before: Dictionary = f.meta.to_dict()
	t.eq(f.buy_listed(&"remedy", id), UiText.t("camp.off"), "关集市：固定摊拒绝")
	t.eq(f.buy_listed_n(&"remedy", id, 3), 0, "按数量买也拒绝")
	t.eq(f.refresh_market(), UiText.t("camp.off"), "换货依赖集市，一起拒绝")
	t.eq(f.meta.to_dict(), before, "拒绝不扣钱、不抽、不写")
	t.check(not f.facility_open(&"market"), "集市页关上")
	var sword := A2._new(f, &"shortsword")
	f.meta.warehouse.try_add(sword, true)
	var funds := f.meta.funds
	t.check(f.sell_item(sword.uid) >= 0 and f.meta.funds > funds, "关集市仍可卖（卖出独立）")
	f.module_switches = {K.SELL: false}
	var axe := A2._new(f, &"shortsword")
	f.meta.warehouse.try_add(axe, true)
	var b2: Dictionary = f.meta.to_dict()
	t.eq(f.sell_item(axe.uid), -1, "关卖出：单件拒绝")
	t.eq(int(f.sell_selected([axe.uid])["count"]), 0, "批量同判")
	t.eq(f.sell_bag(axe.uid), -1, "整包同判")
	t.eq(f.meta.to_dict(), b2, "拒绝不动存档")
	t.eq(f.buy_listed(&"remedy", id), "", "关卖出仍可买")
	t.eq(Market.price_of(f.market(), f.items.get_def(id)) > 0, true, "估价照算")
	f.module_switches = {K.BARTER: false}
	var stock: Variant = f.meta.to_dict().get("market_stock", null)
	f.after_run_market()
	t.eq(f.meta.to_dict().get("market_stock", null), stock, "关换货：局后不补货、不抽")
	f.module_switches = {}
	t.eq(f.refresh_market() != UiText.t("camp.off"), true, "全开照旧")
	S.cleanup(A2.PREFIX + "m07_market")


static func run_smithy_fletch(t: TestCase) -> void:
	t.begin("MOD-07 · 关锻造仍进铁匠铺只补箭；都关不留入口")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "smith", {K.SMITHY: false})
	t.check(f.facility_open(&"smithy"), "补箭开着：铁匠铺能进")
	t.eq(f.forge(&"any_recipe"), UiText.t("camp.off"), "直调锻造拒绝（先问再查配方）")
	t.ne(f.refill_arrows(-1), UiText.t("camp.off"), "补箭走自己的判断")
	f.module_switches = {K.SMITHY: false, K.FLETCHING: false}
	t.check(not f.facility_open(&"smithy"), "都关：不留空入口")
	f.module_switches = {K.FLETCHING: false}
	t.eq(f.refill_arrows(-1), UiText.t("camp.off"), "关补箭直调拒绝")
	t.eq(int(f.refill_all_arrows()["count"]), 0, "全部补满也拒绝")
	t.check(f.facility_open(&"smithy"), "关补箭不关铁匠铺")
	S.cleanup(A2.PREFIX + "m07_smith")


static func run_nursery_commissions(t: TestCase) -> void:
	t.begin("MOD-07 · 苗圃停用只读；委托关不发新信、不接、不写旁路进度")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "nur", {K.NURSERY: false})
	G342._open(f)
	C355._open(f)
	t.check(f.facility_open(&"nursery"), "已解锁苗圃仍可查看")
	var bean := A2._new(f, &"black_bean")
	f.meta.warehouse.try_add(bean, true)
	var before: Dictionary = f.meta.nursery.to_dict()
	t.eq(f.sow_crop(0, &"black_bean"), UiText.t("camp.off"), "不能播种")
	t.eq(f.plant_dropped(), 0, "拖入也不种")
	t.eq(String(f.harvest_crop(0)["why"]), UiText.t("camp.off"), "不能收获")
	t.check(f.meta.warehouse.has_item(bean.uid) and f.meta.nursery.to_dict() == before, "不扣种、不动苗圃")
	f.module_switches = {K.COMMISSIONS: false}
	var taken: Array = f.meta.commissions.taken().duplicate()
	f.sync_commissions()
	t.eq(f.meta.commissions.taken(), taken, "委托关：不自动接")
	t.eq(f.take_commission(&"growers_first_bed"), UiText.t("camp.off"), "不能接新信")
	t.check(f.facility_open(&"nursery"), "不抹已开设施")
	f.module_switches = {"commission": false, "meal": false}
	t.check(f.camp_on(K.COMMISSIONS) and f.camp_on(K.CANTEEN_EAT), "旧局内键不映射到营地")
	S.cleanup(A2.PREFIX + "m07_nur")


static func run_canteen_eat(t: TestCase) -> void:
	t.begin("MOD-07 · 关出发吃饭：备餐页常驻提示，出发不吃、不清锅、不抹上次")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "eat", {K.CANTEEN_EAT: false})
	C355._open(f)
	t.check(f.canteen_open(), "食堂开着")
	t.eq(f.canteen_eat_note(), UiText.t("camp.no_meal_note"), "备餐页常驻一行")
	var bean := A2._new(f, &"black_bean")
	t.check(f.meta.canteen.pot.try_add(bean, true), "锅里有菜")
	f.meta.canteen.last = {"probe": 1}
	t.eq(f.meal_snapshot(c.chapter), {}, "不带饭进局")
	var s := f.begin(c.chapter, null, 1)
	t.not_null(s, "照常出发（不弹窗）")
	t.eq(f.meta.canteen.pot.item_count(), 1, "不清锅")
	t.eq(f.meta.canteen.last, {"probe": 1}, "不抹上次方案")
	t.check(s == null or MealModule.of(s) == null or not MealModule.of(s).has_meal(), "局内没有这一锅")
	f.module_switches = {}
	t.eq(f.canteen_eat_note(), "", "切回时撤下")
	S.cleanup(A2.PREFIX + "m07_eat")


static func run_tech_effects(t: TestCase) -> void:
	t.begin("MOD-07 · 科技效果按 ID 关停走原编译入口，等级不动；研究关不删已学")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "tech")
	f.meta.tech_levels["board_cols"] = 1
	f.derive_techs()
	var cols := f.meta.board_bonus.x
	t.check(cols > 0, "已学效果生效")
	f.module_switches = {K.TECH_EFFECTS_OFF: ["board_cols"]}
	f.derive_techs()
	t.eq(f.meta.board_bonus.x, 0, "单关这一项")
	t.eq(int(f.meta.tech_levels["board_cols"]), 1, "等级不动")
	f.module_switches = {}
	f.derive_techs()
	t.eq(f.meta.board_bonus.x, cols, "恢复后同一效果，无叠加")
	f.module_switches = {K.TECH_RESEARCH: false}
	var levels: Dictionary = f.meta.tech_levels.duplicate()
	t.check(not f.upgrade_tech(&"board_cols"), "研究关：不能升级")
	t.eq(f.meta.tech_levels, levels, "等级原样")
	f.derive_techs()
	t.eq(f.meta.board_bonus.x, cols, "研究关保留已学效果")
	S.cleanup(A2.PREFIX + "m07_tech")
