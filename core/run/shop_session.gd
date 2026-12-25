## 在一个商店点上做买卖（架构文档 6.6，M4-5；290 重做，作者 2026-11-07 15:11 定）。
##
## 商人一块大棋盘（[member board]，8 × 6），**开张一次摆满、不刷新**（[EconomyRules.shop_stock] 件，再按概率加一件金银，摆不下的丢掉）；
## 卖掉就空着，这一局这家店不再上货。棋盘整块和商人的钱袋存进 `node.content["shop"]`。
## 包另挂在包架上（[member rack]，作者 2026-12-25），不占棋盘，换货时不动。
##
## **桌上的买卖**（以物易物）：拖过去就是放上桌 —— 商人的货拖进自己的棋盘 / 地上（[member taken]），自己的东西拖进商人的棋盘
## （[member given]）。东西真的挪过去，拖拽层挪、这里只认账：[method sync] 按「谁原来是谁的、现在在哪」算两份清单。
## 天秤：左盘 = 你拿的货的售价 + 放上桌的随身格 + 商人放上的钱；右盘 = 你给的东西的收购价 + 你放上的钱。
## **右 ≥ 左才能成交**（[method can_deal] / [method deal]）。457（作者 2026-12-05）：差价自动补 —— 桌上每变一次（[method settle]），
## 货轻的那一方把差价放上秤、另一方的钱是 0；哪一方的钱袋不够（[method short_side]），能放的全放上、成交键变红按不下。
## 不成交就离开（[method leave]）：桌上的东西各回各家（[method cancel_table]）。
##
## 回购（277 第 4 条）自然成立：卖给他的东西摆在他棋盘上，这次进店内挂的价 = 你拿到的收购价（[member resale]）；离开再来按正常售价。
## 160 补一：「随身」两格（随身技能，不是道具）：点一格放上桌（[method toggle_belt]），成交才进腰带（[member belt_grant]）
class_name ShopSession
extends RefCounted

## 290：商人棋盘的尺寸（UI设计 15:38 按真实格尺寸核过）
const BOARD_SIZE := Vector2i(8, 6)
## 存档格式：v2 = 整块棋盘 + 钱袋（老档只记刷新次数与卖掉的格，读到就按种子重摆一次）
const SAVE_VERSION := 2
## 07M06：破烂摊的存档版本
const STALL_SAVE_VERSION := 1
## 07M06：三种废品 id -> 完好品 id（主程序提供这些 id，这里只按同类完好品正常报价贴现）
const SCRAP_TO_INTACT := {
	"scrap_sword": "shortsword",
	"scrap_shield": "round_shield",
	"scrap_armor": "leather_armor",
}
## 07M06：两件废品的相对权重（每格独立抽，允许同款）
const STALL_SCRAP_WEIGHTS := {
	"scrap_sword": 45.0,
	"scrap_shield": 30.0,
	"scrap_armor": 25.0,
}
## 07M06：普通零件堆的白/绿/蓝相对权重；缺档由 _roll_stall_part 归一
const STALL_PART_RARITY_WEIGHTS: Array[float] = [50.0, 35.0, 15.0]

## 桌上的东西变了（[method sync] 之后、钱袋点过之后）
signal table_changed()
## 成交了：[param got] 你拿到的道具，[param gave] 你给出去的道具，[param paid] 你付的钱，[param change] 他找的钱
signal dealt(got: Array, gave: Array, paid: int, change: int)
## 160 补一：随身技能进了腰带
signal bought_belt(skill_id: StringName, price: int)
signal closed()
## 319：换了一次货（付了 [param price]）
signal restocked(price: int)

var node: MapNode = null
var rules: EconomyRules = null
var items: ItemDatabase = null
var wallet: Wallet = null
var depth: float = 0.0
## buff 给的买价倍数（[RunContext.shop_price_mult]），乘在规则的倍数之上；319：卖价不吃
var price_mult: float = 1.0
## 07A06：拾荒者「按捆卖」等级（0 = 没有；1/2/3 = 同一摞至少两件整批卖价 +10%/+20%/+30%）
var bundle_rank: int = 0
## WEATHER-01 赶集：货架多摆几件；收你的东西贵几成（1 = 平常价）
var more_stock: int = 0
## NIGHT-01：开张时另外摆几件史诗
var epics: int = 0
var sell_mult: float = 1.0
## 行商执照：`func(inst) -> int`，这一件卖价多百分之几；没接 = 不加
var found_bonus: Callable = Callable()
## 209：章节的包池（开张时挂上包架）；null = 不卖包
var bag_pool: BagPool = null
## 160 补一：往腰带里放（`func(id, count) -> int`，[NodeEvents] 接 `belt_grant` hook）；没接 = 随身格上不了桌
var belt_grant: Callable = Callable()
## 自己这边的容器：[0] 棋盘，[1] 地上（[RunState] 开店时接上；测试直开的店自己给）。退回东西往这里放
var home_board: GridInventory = null:
	set(v):
		home_board = v
		_note_spots()
var home_ground: ItemStash = null

var active: bool = true
var returning := false
## 商人的棋盘
var board: GridInventory = GridInventory.new(BOARD_SIZE, 0, false)
## 包架（作者 2026-12-25）：一格一块刚好装下那只包的小棋盘（裂隙双袋两只并排挂一格），卖掉了就空着；没有包架的店是空的
var rack: Array[GridInventory] = []
## 台面几列几行（[LanternStall] 的小一些）
var board_size := BOARD_SIZE
## 07M06：是否开破烂摊（仅学牌时主程序传 true）
var stall_active: bool = false
## 07M06：独立货摊库存。key: StringName id -> {"def": ItemDef, "count": int, "price": int}；count 0 表示售罄条目仍保留给 UI
var stall_offers: Dictionary = {}
## 商人钱袋里的钱
var purse: int = 0
## 160 补一：「随身」那两格，每格 {"id": 随身技能 id, "price": int}；卖掉的下标在 [member belt_sold]
var belt_offers: Array[Dictionary] = []
var belt_sold: Array[int] = []

## 商人的东西（成交过的才算）：uid → [origin, rotation, def, 原来在哪块（棋盘或包架的一格）]（退回时放回去）
var _owned: Dictionary = {}
## 你自己的东西最后摆在背包哪儿：uid → [origin, rotation]（[method cancel_table] 照着放回）
var _spots: Dictionary = {}
## 桌上：你拿的货 uid → 价；你给的东西 uid → 价
var taken: Dictionary = {}
var given: Dictionary = {}
## 放上桌的随身格下标
var belt_on: Array[int] = []
## 两边放上天秤的钱
var my_coins: int = 0
var his_coins: int = 0
## 277 第 4 条：这次进店卖给他的 uid → 你拿到的价（原价买回）；离开就没了（不进存档）
var resale: Dictionary = {}
## 319：这家店能刷新几次（科技给的，[RunContext.shop_refreshes]；开店的人填）、已经刷了几次（进存档，离店读档都不重置）
var refreshes: int = 0
var refreshed: int = 0
## TECH-TREE-01【大单】：这家店头一件货按几折买（1 = 没有这一条；[RunContext.shop_first_mult]，开店的人填）、用掉没有（进存档）。
## 桌上拿了几件时，最贵的那一件算头一件（[member first_uid]），别的原价；买回自己卖掉的、金银和贵重品不算
var first_mult: float = 1.0
var first_used: bool = false
var first_uid: int = -1
## TECH-TREE-01：换货时留下不换的那一件（uid；-1 = 没锁）
var held_uid: int = -1
## COLLECTOR-03：收藏家的随行商人（[code]core/run/roles/private_shop.gd[/code]）。刷新不限次数；店里多一个「服务」键
var private := false
## 服务页的行：Callable() -> Array[{id, name, price, why}]；没给 = 没有服务页
var service_rows: Callable = Callable()
## 买一项服务：Callable(id: StringName) -> String，空串 = 买成了
var buy_service: Callable = Callable()
## COLLECTOR-04：要先选一样的服务，能选哪些 `func(id) -> Array`（行同 [member service_rows]，另带 "arg"：买的时候交回来的那一个）
var service_options: Callable = Callable()
## COLLECTOR-06：普通货自己抽 `func(候选 id, rng, 几件) -> Array[ItemDef]`（随行商人按铺子等级）；没接 = 稀有度 × 深度权重
var picker: Callable = Callable()
## EXTRACT-01：这家店开张时会不会有信号烟
var smoke_slot := false
## DISPUTE-01：这家店总有一件药品打折（[constant Sides.REMEDY_PRICE]），[member deal_uid] 是哪一件（-1 = 没有，进存档）
var remedy_deal := false
var deal_uid: int = -1
## TRADE-01：行商的行情（[MerchantMarket]）；null = 没有，一律照平常价收
var market: MerchantMarket = null
## SHOP-KIND-01：这家是哪种怪店（空 = 普通商店）；一板一板的、猜价的摆出来的货；论斤的已经收了多重
var odd: StringName = &""
var offers: Array[Dictionary] = []
var weighed := 0
## 这次成交另外发生的事（角色牌写的），接在成交那句话后面
var notes: Array[String] = []

## 319：你卖给商人的东西带这个记号（跟着道具进存档）；刷新只换没有记号的货，你买回来就摘掉
const SOLD_IN_KEY := "sold_in"


func _init(
	p_node: MapNode, p_rules: EconomyRules, p_items: ItemDatabase, p_wallet: Wallet, p_depth: float = 0.0, p_price_mult: float = 1.0,
	p_bag_pool: BagPool = null, p_stall: bool = false, p_picker: Callable = Callable(), p_more: int = 0, p_smoke: bool = false, p_remedy: bool = false, p_epics: int = 0
) -> void:
	more_stock = p_more
	epics = p_epics
	picker = p_picker
	smoke_slot = p_smoke
	remedy_deal = p_remedy
	bag_pool = p_bag_pool
	node = p_node
	rules = p_rules
	items = p_items
	wallet = p_wallet
	depth = p_depth
	price_mult = maxf(0.0, p_price_mult) * float(node.content.get(PRICE_KEY, 1.0) if node != null else 1.0)
	stall_active = p_stall
	odd = OddShop.of(node)
	if odd != &"":     # SHOP-KIND-01：不砍价，不多摆，也没有信号烟
		price_mult = 1.0
		more_stock = 0
		smoke_slot = false
		remedy_deal = false
		epics = 0
	var saved: Dictionary = node.content.get("shop", {}) if node != null else {}
	if int(saved.get("v", 0)) >= SAVE_VERSION and saved.get("board", null) is Dictionary and items != null:
		board = GridInventory.from_dict(saved["board"], items, _board_size())
		for raw in saved.get("rack", []):
			rack.append(GridInventory.from_dict(raw, items))
		offers = OddShop.read(saved.get("offers", []), items)
		weighed = int(saved.get("weighed", 0))
		purse = int(saved.get("purse", 0))
		refreshed = int(saved.get("refreshed", 0))
		first_used = bool(saved.get("first_used", false))
		deal_uid = int(saved.get("deal", -1))
		for i in saved.get("belt_sold", []):
			belt_sold.append(int(i))
		_roll_belt()
	else:
		purse = rules.purse_at(depth) if rules != null else 0
		_stock()
		_mark_deal()
		_roll_belt()
	if stall_active:
		_setup_stall()
	_commit_owned()
	_persist()


## SHOP-KIND-01：板和猜价的货另外摆，棋盘只用来收你的东西
func _board_size() -> Vector2i:
	return OddShop.DROP_SIZE if odd in [OddShop.SLAB, OddShop.GUESS] else board_size


#region 价钱
func price_of(def: ItemDef) -> int:
	if odd == OddShop.WEIGH and def != null:
		return OddShop.weigh_price(def)
	if def != null and SCRAP_TO_INTACT.has(String(def.id)):
		return _scrap_price(def)
	return price_for(def, rules, price_mult)


## 256：不开店也要估价（求饶的天平按局内出售价算道具）—— 和 [method price_of] / [method sell_price_of] 同一套
static func price_for(def: ItemDef, p_rules: EconomyRules, p_mult: float = 1.0) -> int:
	return price_of_value(def, ItemValue.of(def), p_rules, p_mult)


## 单价公式本身：[param v] 是一件的价值（实例记了自己的价值就用它，见 [method ItemValue.unit_of]）
static func price_of_value(def: ItemDef, v: int, p_rules: EconomyRules, p_mult: float = 1.0) -> int:
	if def != null and (def.is_bullion() or def.is_valuable()):     # 244：面值加手续费，任何倍率都不吃；P05-3b：贵重品（魔晶石等，基地同样面值全收）一样，不然讨价买进、基地卖出就倒挂
		return maxi(1, ceili(float(v) * (p_rules.bullion_premium if p_rules != null else 1.0) - 0.000001))
	return maxi(1, roundi(float(v) * (p_rules.shop_price_mult if p_rules != null else 1.0) * p_mult))


## 卖给店里得多少：一件的定价 × 件数 × 出售比例，整批向下取整（Codex 74fd078e8：整摞按件数算，提炼、破损各生效一次）。
## 246 补充二：给了 [param inst] 且它碎了，单件定价按 [member WearProfile.broken_value_ratio] 打折。
## 319：buff 的倍数（讨价）只管买价，卖价按不打折的定价算
func sell_price_of(def: ItemDef, inst: ItemInstance = null) -> int:
	var price := 0
	if odd == OddShop.WEIGH and def != null:
		price = OddShop.WEIGH_PAYS * (OddShop.weight(inst) if inst != null else maxi(1, ItemWeight.of(def)))
	else:
		price = _plain_sell_price(def, inst)
		if sell_mult != 1.0:
			price = floori(price * sell_mult + 0.000001)
	var more := int(found_bonus.call(inst)) if inst != null and found_bonus.is_valid() else 0
	return price if more == 0 else floori(price * (100 + more) / 100.0)


func _plain_sell_price(def: ItemDef, inst: ItemInstance) -> int:
	if def != null and SCRAP_TO_INTACT.has(String(def.id)):
		return _sell_price_of_scrap(def, inst)
	var base := sell_price_for(def, inst, rules)
	if bundle_rank <= 0 or inst == null:
		return base
	if not inst.state.has("bundle_members") or inst.stack_count() < 2:
		return base
	var pct := clampi(bundle_rank, 0, 3) * 10
	return floori(float(base) * (100 + pct) / 100.0)


static func sell_price_for(def: ItemDef, inst: ItemInstance, p_rules: EconomyRules) -> int:
	if def == null:
		return 0
	var price := float(price_for(def, p_rules) if inst == null else price_of_value(def, ItemValue.unit_of(inst), p_rules))
	if ItemValue.damaged(inst):     # 破损只在这里结算一次（单价是没碎时的，见 ItemValue.unit_of）
		price = maxf(1.0, roundf(price * def.wear.broken_value_ratio))
	var n := inst.stack_count() if inst != null else 1
	return maxi(0, floori(price * float(n) * (p_rules.shop_sell_ratio if p_rules != null else 0.5)))


## 商人这件货挂多少（这次卖给他的按你拿到的价）
func tag_price(inst: ItemInstance) -> int:
	if inst == null:
		return 0
	return int(resale.get(inst.uid, goods_price(inst)))


## 商人卖一件（一摞）货的价：一件的定价 × 件数（Codex 74fd078e8：你卖给他的一摞，离店再来他也按整摞要价，不能按一件的钱买回整摞）。
## 碎了的（卖给他的碎魔晶石）单件定价和收的时候一样只打一次折（Codex 1dedd42dc：破损只结算一次）
func goods_price(inst: ItemInstance) -> int:
	if odd == OddShop.WEIGH:
		return OddShop.WEIGH_PRICE * OddShop.weight(inst)
	var p := price_of_value(inst.def, ItemValue.unit_of(inst), rules, price_mult)
	if ItemValue.damaged(inst):
		p = maxi(1, roundi(float(p) * inst.def.wear.broken_value_ratio))
	if inst.uid == deal_uid:     # DISPUTE-01
		p = maxi(1, roundi(float(p) * Sides.REMEDY_PRICE))
	return p * inst.stack_count()


## 【大单】：这一件当头一件买要多少（只有一只打折，一摞的其余原价）；没有这一条、用掉了、不算头一件的给 [method tag_price]
func first_price(inst: ItemInstance) -> int:
	var full := tag_price(inst)
	if inst == null or first_mult >= 1.0 or first_used or resale.has(inst.uid) or inst.def.is_bullion() or inst.def.is_valuable():
		return full
	var one := price_of_value(inst.def, ItemValue.unit_of(inst), rules, price_mult)
	var cut := price_of_value(inst.def, ItemValue.unit_of(inst), rules, price_mult * first_mult)
	if ItemValue.damaged(inst):
		one = maxi(1, roundi(float(one) * inst.def.wear.broken_value_ratio))
		cut = maxi(1, roundi(float(cut) * inst.def.wear.broken_value_ratio))
	if inst.uid == deal_uid:     # DISPUTE-01：两种折不叠，取便宜的
		return mini(full, cut)
	return full - maxi(0, one - cut)


## 现在把这一件拿上秤，它自己要多少（桌上已经有更贵的头一件，它就是原价）
func price_if_taken(inst: ItemInstance) -> int:
	if inst == null:
		return 0
	if taken.has(inst.uid):
		return int(taken[inst.uid])
	var full := tag_price(inst)
	var lead := _find_home(first_uid) if first_uid >= 0 else null
	return full if lead != null and tag_price(lead) >= full else first_price(inst)


## 桌上哪一件是头一件：能省的里面挂价最高的（同价取编号小的）；没有 -1
func _pick_first() -> int:
	var best := -1
	var top := 0
	for uid: int in taken:
		var inst := _find_home(uid)
		if inst == null or first_price(inst) >= int(taken[uid]):
			continue
		if best < 0 or int(taken[uid]) > top or (int(taken[uid]) == top and uid < best):
			best = uid
			top = int(taken[uid])
	return best


## 160 补一：随身技能的售价 = 它的标价 × 规则与 buff 的倍数
func belt_price_of(skill_id: StringName) -> int:
	var def := BeltSkillDef.find(skill_id)
	if def == null:
		return 0
	return maxi(1, roundi(float(def.price) * (rules.shop_price_mult if rules != null else 1.0) * price_mult))
#endregion


#region 谁的东西
## 包架上装着 [param uid] 的那一格；不在包架上 = null
func pocket_of(uid: int) -> GridInventory:
	for g in rack:
		if g.has_item(uid):
			return g
	return null


## 他的 [param uid] 原来挂在包架哪一格（拿走没成交的也算）；不是包架上的 = null
func home_pocket(uid: int) -> GridInventory:
	var from: GridInventory = _owned[uid][3] if _owned.has(uid) else board
	return from if from != board else null


## 还在他那边（棋盘上或包架上）的一件；不在 = null
func on_display(uid: int) -> ItemInstance:
	var g := board if board.has_item(uid) else pocket_of(uid)
	return g.get_item(uid) if g != null else null


## 他那边摆着的全部：棋盘上的和包架上的
func display_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	out.append_array(board.items())
	for g in rack:
		out.append_array(g.items())
	return out


## 他的一件放回原处（原位被占了就在他棋盘上另找地方）。都放不下返回 false
func put_home(inst: ItemInstance) -> bool:
	var at: Array = _owned[inst.uid]
	return (at[3] as GridInventory).place(inst, at[0], int(at[1])) or board.try_add(inst)


## 拖到他棋盘上的包自己回包架
func _rehang() -> void:
	for uid: int in _owned:
		var pocket: GridInventory = _owned[uid][3]
		if pocket == board or not board.has_item(uid):
			continue
		var inst := board.get_item(uid)
		var at := inst.origin
		var rot := inst.rotation
		board.remove(uid)
		if not pocket.place(inst, _owned[uid][0], int(_owned[uid][1])):
			board.place(inst, at, rot)


## QA-Shop-Use：店开着时这件还没成交（他的货 —— 在他棋盘上或你拿着没付；你放上秤的）—— 不许吃、合成、附魔、叠堆
func unsettled(uid: int) -> bool:
	return active and (_owned.has(uid) or board.has_item(uid))


## QA-Shop-Use：[param run] 里开着的店说这件还没成交（服务层统一问这一句；没开店 = false）
static func blocks(run: RunState, uid: int) -> bool:
	if run == null or run.events == null or run.events.current_shop == null:
		return false
	return run.events.current_shop.unsettled(uid)


## 这件是商人的（在他棋盘上没被你放上桌的，或你拿着还没成交的）
func is_merchants(uid: int) -> bool:
	return _owned.has(uid)


## 你自己的这件能不能放上桌：空串 = 能，否则是原因（锁着的、随身之物、独一的红武、券、装着东西的包）
func refuse_reason(inst: ItemInstance) -> String:
	if inst == null or inst.def == null:
		return UiText.t("shop.no_table")
	if inst.def.is_unique():     # 281：独一的红武不可出售
		return UiText.t("act.unique")
	if inst.def.is_ticket():     # 285：券也不
		return UiText.t("act.ticket")
	if inst.def.is_commission():     # 336：委托物也不
		return UiText.t(ItemActions.no_sale(inst.def))
	if P07ExpeditionBags.is_loan(inst):     # P07-L1-19：借包本体不卖
		return P07ExpeditionBags.refuse(inst)
	if FungusBag.is_host(inst):     # GARDENER-04：被寄生的包撤离后才复原，这一趟不卖
		return UiText.t("fungus.no_sale")
	if inst.is_issued():     # QA-Entrust-Gift：本局配发的也不
		return UiText.t("act.issued")
	if odd == OddShop.WEIGH and _weight_with(inst) > OddShop.WEIGH_LIMIT:
		return UiText.t("oddshop.full") % OddShop.WEIGH_LIMIT
	if inst.def.id == &"scrap_launcher" or inst.is_locked_by_player() or inst.is_pinned():
		return UiText.t("item.locked_no") % Names.of(inst.def)
	if home_board != null and home_board.has_item(inst.uid):
		if home_board.acts_as_bag(inst.def) and not home_board.contents_of(inst.uid).is_empty():
			return UiText.t("act.bag_full")     # 也盖住「装着随身之物的包」
		if home_board.keeps(inst.uid):
			return UiText.t("notice.rooted")     # 207：扎了根的（随身之物上面已经拦过）
	return ""
#endregion


## 论斤的：算上这一件，他一共收了多重
func _weight_with(inst: ItemInstance) -> int:
	var n := weighed + (0 if board.has_item(inst.uid) else OddShop.weight(inst))
	for it in _offered():
		n += OddShop.weight(it)
	return n


## SHOP-KIND-01：一块板、一件猜价的货出了手（没卖成的 [param got] 空）
func sold_offer(got: Array, paid: int) -> void:
	purse += paid
	_persist()
	if not got.is_empty():
		dealt.emit(got, [], paid, 0)
	table_changed.emit()


#region 桌上
## 拖拽 / 双击 / 按钮挪完东西之后叫：按「谁的、在哪」重算桌上两份清单（价在这里定）
func sync() -> void:
	_note_spots()
	_rehang()
	taken.clear()
	given.clear()
	for uid in _owned:
		if on_display(uid) == null:
			var home := _find_home(uid)
			taken[uid] = int(resale.get(uid, goods_price(home) if home != null else price_of(_owned[uid][2])))
	for it in _offered():
		given[it.uid] = sell_price_of(it.def, it)
	if market != null:
		given = market.quote(_offered())
	first_uid = _pick_first()
	if first_uid >= 0:
		taken[first_uid] = first_price(_find_home(first_uid))
	settle()
	table_changed.emit()


func _note_spots() -> void:
	if home_board == null:
		return
	for v in home_board.items():
		var inst := v as ItemInstance
		if not _owned.has(inst.uid):
			_spots[inst.uid] = [inst.origin, inst.rotation]


## 你放上他棋盘的东西
func _offered() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for v in board.items():
		if not _owned.has((v as ItemInstance).uid):
			out.append(v as ItemInstance)
	return out


## 这件再放上桌，右盘重多少（没有行情 = 平常的收购价）
func offer_price_of(inst: ItemInstance) -> int:
	if market == null or board.has_item(inst.uid):
		return int(given.get(inst.uid, sell_price_of(inst.def, inst)))
	var all := market.quote(_offered() + ([inst] as Array[ItemInstance]))
	var n := 0
	for uid in all:
		n += int(all[uid])
	return n - goods_right()


## 457：自动补差价 —— 你拿的货重：你的钱放上右盘（钱袋不够就全放上）；你给的东西重：商人的钱放上左盘（同理）；另一方始终是 0。
## 桌上空了两边都是 0。只改两份钱数，不发信号（叫它的人自己发）
func settle() -> void:
	my_coins = 0
	his_coins = 0
	if not active or table_empty():
		return
	var d := goods_left() - goods_right()
	if d > 0:
		my_coins = clampi(d, 0, wallet.balance if wallet != null else 0)
	elif d < 0:
		his_coins = clampi(-d, 0, purse)


## 457：哪一方的钱不够补差价：&"mine" 你 / &"his" 商人 / &"" 都够（桌上空也是 &""）
func short_side() -> StringName:
	if table_empty():
		return &""
	var d := goods_left() - goods_right()
	if d > 0 and (wallet == null or wallet.balance < d):
		return &"mine"
	if d < 0 and purse < -d:
		return &"his"
	return &""


func table_empty() -> bool:
	return taken.is_empty() and given.is_empty() and belt_on.is_empty()


## 天秤左盘的货（你拿的货 + 随身格）
func goods_left() -> int:
	var n := 0
	for uid in taken:
		n += int(taken[uid])
	for i in belt_on:
		n += int(belt_offers[i]["price"])
	return n


## 天秤右盘的货（你给的东西）
func goods_right() -> int:
	var n := 0
	for uid in given:
		n += int(given[uid])
	return n


func left_total() -> int:
	return goods_left() + his_coins


func right_total() -> int:
	return goods_right() + my_coins


## 差额牌：{"kind": "short" 还差（你的钱不够）/ "even" 两盘的货一样重 / "change" 找你 / "cant_pay" 他只付得起（他袋里的全部）, "n": 数}。
## 457：钱是自动补的，差额牌按两盘的货算
func status() -> Dictionary:
	var d := goods_left() - goods_right()
	if d > 0:
		return {"kind": "short", "n": d - my_coins} if my_coins < d else {"kind": "even", "n": 0}
	if d == 0:
		return {"kind": "even", "n": 0}
	return {"kind": "change", "n": -d} if purse >= -d else {"kind": "cant_pay", "n": purse}


## 457：双方都付得起差价才能成交（钱已经由 [method settle] 放好）
func can_deal() -> bool:
	# 只按实物成交。刷新或拖放中途货物已离开双方容器时，不得扣款。
	for uid in taken:
		var inst := _find_home(uid)
		if inst == null or inst.def != _owned[uid][2]:
			return false
	for uid in given:
		if refuse_reason(board.get_item(uid)) != "":
			return false
	if split_pair():
		return false
	return active and not table_empty() and short_side() == &"" and right_total() >= left_total() and wallet != null and wallet.can_afford(my_coins)


## BAG-PACK-01：裂隙双袋要两只一起买、一起卖 —— 桌上哪一边有落单的
func split_pair() -> bool:
	return PackRules.has_odd(taken.keys().map(func(uid: int) -> ItemDef: return _owned[uid][2])) \
		or PackRules.has_odd(given.keys().map(func(uid: int) -> ItemDef: return board.get_item(uid).def))


## 160 补一：随身第 i 格放上桌 / 收回。卖掉的、腰带接不上的放不上：返回原因（空串 = 动了）
func toggle_belt(i: int) -> String:
	if not active or i < 0 or i >= belt_offers.size() or belt_sold.has(i):
		return UiText.t("log.shop_no_slot")
	if belt_on.has(i):
		belt_on.erase(i)
	elif not belt_grant.is_valid():
		return UiText.t("log.no_belt")
	else:
		belt_on.append(i)
	settle()
	table_changed.emit()
	return ""


## 成交：随身格先进腰带（满了那格退回、不算钱），钱换手，东西归新主人。成不了返回 false，一分不动
func deal() -> bool:
	sync()
	if not can_deal():
		return false
	for i in belt_on.duplicate():
		var sid := StringName(String(belt_offers[i]["id"]))
		if int(belt_grant.call(sid, 1)) > 0:
			belt_sold.append(i)
			bought_belt.emit(sid, int(belt_offers[i]["price"]))
		else:
			belt_on.erase(i)     # 腰带满了：那格退回，左盘轻了，右 ≥ 左照样成立
	var paid := mini(my_coins, maxi(0, left_total() - goods_right()))     # 退回的那格不收钱
	belt_on.clear()
	var change := mini(maxi(his_coins, goods_right() - goods_left()), purse)     # 457：退回的那格让右盘重了，照样找钱
	if paid > 0 and not wallet.spend(paid, &"shop"):
		return false
	purse += paid - change
	if change > 0:
		wallet.earn(change, &"shop_sell")
	if market != null:
		market.settle(taken.keys().map(func(uid: int) -> ItemInstance: return _find_home(uid)), _offered())
	var got: Array = []
	var gave: Array = []
	first_used = first_used or first_uid >= 0
	first_uid = -1
	for uid in taken:
		var inst := _find_home(uid)
		if inst != null:
			got.append(inst)
			inst.state.erase(SOLD_IN_KEY)
			if resale.has(uid) and odd == OddShop.WEIGH:
				weighed = maxi(0, weighed - OddShop.weight(inst))
		_owned.erase(uid)
		resale.erase(uid)
	for uid in given:
		var inst := board.get_item(uid)
		if inst != null:
			gave.append(inst)
			inst.state[SOLD_IN_KEY] = true
			resale[uid] = int(given[uid])
			if odd == OddShop.WEIGH:
				weighed += OddShop.weight(inst)
	taken.clear()
	given.clear()
	my_coins = 0
	his_coins = 0
	_commit_owned()
	_persist()
	notes.clear()
	dealt.emit(got, gave, paid, change)
	table_changed.emit()
	return true


## 双方先收回未成交的货，再放回各自棋盘，避免临时占格把原有物品挤到地上。
func cancel_table() -> void:
	returning = true
	var mine: Array[ItemInstance] = []
	for v in board.items():
		var inst := v as ItemInstance
		if _owned.has(inst.uid):
			continue
		if board.remove(inst.uid) != null:
			mine.append(inst)
	for uid in _owned:
		if on_display(uid) != null:
			continue
		var inst := take_back(uid)     # QA-Shop-Bag：装着东西的包先倒空；摘不下就不动（不许两边都有）
		if inst == null:
			continue
		if not put_home(inst) and home_ground != null:
			home_ground.admit(inst)
	mine.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.def.is_bag and not b.def.is_bag)     # 包先回，里面的才有地方放
	var moved: Array[ItemInstance] = []
	for inst in mine:     # 原来的位置空着的先各归各位，剩下的再另找地方
		var spot: Array = _spots.get(inst.uid, [])
		if home_board == null or spot.is_empty() or not home_board.place(inst, spot[0], int(spot[1])):
			moved.append(inst)
	for inst in moved:
		_to_player(inst)
	belt_on.clear()
	my_coins = 0
	his_coins = 0
	returning = false
	sync()


## QA-Shop-Bag：把你拿着没付的 [param uid] 从你这边（棋盘、地上）摘下来交回。是装着东西的包（或有东西跨在它上面）：
## 里面的和跨着的先倒回你这边（棋盘别处放得下就放，放不下到地上），再摘包。摘不下返回 null，什么都不动；
## 不在你这边（已经在他棋盘上、或找不到）也返回 null
func take_back(uid: int) -> ItemInstance:
	var holder := _home_of(uid)
	if holder == null or on_display(uid) != null:
		return null
	var inst := holder.get_item(uid)
	if inst == null:
		return null
	if holder is GridInventory and (holder as GridInventory).acts_as_bag(inst.def):
		var g := holder as GridInventory
		if not g.contents_of(uid).is_empty() or not g.straddlers_of(uid).is_empty():
			var d := g.detach_bag(uid)
			if d.is_empty():
				return null
			var spill: Array = (d["contents"] as Array).duplicate()
			for st in d["straddlers"]:
				spill.append(st["inst"])
			for x in spill:
				_to_player(x as ItemInstance)
			return inst
	return holder.remove(uid)


## 你的一件回你这边：棋盘放得下就放，放不下到地上
func _to_player(inst: ItemInstance) -> void:
	if inst == null:
		return
	if home_board == null or not home_board.try_add(inst, true):
		if home_ground != null:
			home_ground.admit(inst)


## ENVOY-02 代订：把一件现货从货架上取下来留着，定金 [param paid] 进商人的钱袋。桌上得是空的；做不成返回 null
func set_aside(uid: int, paid: int) -> ItemInstance:
	if not active or not table_empty() or not board.has_item(uid) or not _owned.has(uid):
		return null
	var inst := board.remove(uid)
	purse += paid
	_commit_owned()
	_persist()
	table_changed.emit()
	return inst


## JOINT-05 晶货鉴样：[param uid] 从货架上换走（0 = 货架上没有），[param mine] 摆到它的位置，差价 [param paid] 进钱袋。桌上得是空的。返回换走的那件
func barter(uid: int, mine: ItemInstance, paid: int) -> ItemInstance:
	var got := board.get_item(uid)
	if got != null:
		board.remove(uid)
		got.state.erase(SOLD_IN_KEY)
	mine.state[SOLD_IN_KEY] = true
	if got == null or not board.place(mine, got.origin, got.rotation):
		board.try_add(mine, true)     # 摆不下就收进里屋
	purse += paid
	_commit_owned()
	_persist()
	table_changed.emit()
	return got


## 补的余款进这家的钱袋
func receive(paid: int) -> void:
	purse += paid
	_persist()
	table_changed.emit()


## PAWN-01 押台：付出（负）或收进一笔现钱。秤上摆着东西也行：存档里那份只改钱袋，棋盘还是开张 / 上次成交时的
func move_cash(delta: int) -> void:
	purse += delta
	if node != null and node.content.get("shop", null) is Dictionary:
		node.content["shop"]["purse"] = purse
	settle()
	table_changed.emit()


func leave() -> void:
	if not active:
		return
	cancel_table()
	active = false
	resale.clear()
	closed.emit()
#endregion


#region 刷新（319）
func refresh_price() -> int:
	return maxi(0, rules.shop_refresh_price) if rules != null else 0


## 能不能刷新：空串 = 能，否则是原因（没科技、刷过了、秤上有东西、钱不够）。拖拽中由界面自己拦
func refresh_reason() -> String:
	if not active or refreshes <= 0:
		return UiText.t("shop.refresh_locked")
	if refreshed >= refreshes:
		return UiText.t("shop.refresh_used")
	if not table_empty() or my_coins > 0 or his_coins > 0:
		return UiText.t("shop.refresh_table")
	if wallet == null or not wallet.can_afford(refresh_price()):
		return UiText.t("shop.refresh_poor")
	return ""


## 换货时这一件能不能留下：商人的普通货，而且不止它一件（只剩一件就只能全换）
func can_hold(uid: int) -> bool:
	var inst := board.get_item(uid)
	return active and refreshes > 0 and refreshed < refreshes and inst != null and _owned.has(uid) and _is_goods(inst) \
		and board.items().filter(func(i: ItemInstance) -> bool: return _owned.has(i.uid) and _is_goods(i)).size() > 1


## 锁上 / 解开一件（最多锁一件，锁新的旧的就松开）；返回现在锁没锁
func toggle_hold(uid: int) -> bool:
	held_uid = uid if held_uid != uid and can_hold(uid) else -1
	table_changed.emit()
	return held_uid == uid


## 换货时会换掉的那种（你卖进来的、包和金银本来就留原位）
static func _is_goods(inst: ItemInstance) -> bool:
	return not inst.state.has(SOLD_IN_KEY) and not inst.def.is_bag and not inst.def.is_bullion()


## 换一次货：你卖进来的东西、包和金银原位不动，其余的普通货换成新抽的一批（种子跟着第几次刷新走，同一局同一家店刷出来一样）；
## 商人的钱袋、随身格不动。新货一件都摆不上就什么都不改、不收钱（返回 false）。扣钱、换棋盘、记次数一起提交
func refresh() -> bool:
	if refresh_reason() != "":
		return false
	if not _swap_goods("%d:shop:refresh%d" % [node.content_seed if node != null else 0, refreshed + 1], refresh_price()):
		return false
	refreshed += 1
	held_uid = -1
	restocked.emit(refresh_price())
	_commit_owned()
	_persist()
	table_changed.emit()
	return true


## 换掉普通货（你卖进来的、包和金银原位不动），新货按 [param seed_key] 抽；[param price] > 0 时收这么多。
## 新货一件都摆不上或钱不够就什么都不改，返回 false
func _swap_goods(seed_key: String, price: int) -> bool:
	var held := board.get_item(held_uid) if price > 0 and can_hold(held_uid) else null
	var old: Array = []     # 换下来的货 [道具, 原位, 朝向]：失败时原样放回
	for v in board.items():
		var inst := v as ItemInstance
		if _is_goods(inst) and inst != held:     # 包和金银那一格留原位；TECH-TREE-01：锁着的那件也留
			old.append([inst, inst.origin, inst.rotation])
	board.begin_batch()
	for o in old:
		board.remove((o[0] as ItemInstance).uid)
	var before := board.items().map(func(i: ItemInstance) -> int: return i.uid)
	var placed := _fill(board, seed_key, false, held.def if held != null else null)
	if placed == 0 or (price > 0 and not wallet.spend(price, &"shop_refresh")):
		for v in board.items():     # 一样都不改：新摆的拿掉，原来的放回原位
			if not before.has((v as ItemInstance).uid):
				board.remove((v as ItemInstance).uid)
		for o in old:
			board.place(o[0], o[1], o[2])
		board.end_batch()
		return false
	board.end_batch()
	_mark_deal()
	return true


## DISPUTE-01：货架上挑一件药品打折；一件都没有就补一件（摆不下让最小的一件普通货）
func _mark_deal() -> void:
	if not remedy_deal or items == null or rules == null:
		return
	deal_uid = _find_remedy()
	if deal_uid >= 0:
		return
	var ids: Array[StringName] = candidates(rules, items).filter(func(id: StringName) -> bool: return items.get_def(id).tags.has(Sides.REMEDY))
	if ids.is_empty():
		return
	var roll := RandomNumberGenerator.new()
	roll.seed = hash("%d:shop_remedy:%d" % [node.content_seed if node != null else 0, refreshed])
	var weights: Array[float] = []
	for id in ids:
		weights.append(rules.shop_rarity_weight(items.get_def(id).rarity, depth))
	var inst := ItemInstance.create(items.get_def(ids[_weighted(roll, weights)]), 0)
	inst.set_basis(ItemValue.of_instance(inst))
	if not board.try_add(inst):
		_make_room_for(inst.def)
	deal_uid = _find_remedy()


func _find_remedy() -> int:
	var best: ItemInstance = null
	for v in board.items():
		var inst := v as ItemInstance
		if _is_goods(inst) and inst.def.tags.has(Sides.REMEDY) and (best == null or inst.uid < best.uid):
			best = inst
	return best.uid if best != null else -1


## JOINT-04 回程配货：订的那件送到了，摆上货架、挂 [param price]。摆不下就从最小的普通货起撤几件；刷新换货不换掉它
func bring_in(inst: ItemInstance, price: int) -> bool:
	inst.set_basis(ItemValue.of_instance(inst))
	inst.state[SOLD_IN_KEY] = true
	var goods: Array = board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag and not i.def.is_bullion() and not i.state.has(SOLD_IN_KEY) and i.uid != deal_uid)
	goods.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.def.cell_count() < b.def.cell_count() or (a.def.cell_count() == b.def.cell_count() and a.uid < b.uid))
	var ok := board.try_add(inst)
	while not ok and not goods.is_empty():
		board.remove((goods.pop_front() as ItemInstance).uid)
		ok = board.try_add(inst)
	if ok:
		resale[inst.uid] = price
	_commit_owned()
	_persist()
	return ok


## COLLECTOR-03：随行商人跟着换了一张图 —— 免费换一批普通货，钱袋、你卖给他的、刷新记录都不动
func restock_free(seed_key: String) -> bool:
	if not table_empty() or my_coins > 0 or his_coins > 0:
		return false
	if not _swap_goods(seed_key, 0):
		return false
	_commit_owned()
	_persist()
	table_changed.emit()
	return true


## 另外摆出 [param n] 件稀有度不低于 [param min_rarity] 的货，不和架上的重样；摆不下的那种换一种。桌上要空着。返回摆上几件
func add_goods(n: int, min_rarity: int, seed_key: String) -> int:
	if n <= 0 or rules == null or items == null or not table_empty():
		return 0
	var shelf := board.items().map(func(i: ItemInstance) -> StringName: return i.def.id)
	var ids := candidates(rules, items)
	if odd == OddShop.WEIGH:     # SHOP-KIND-01：论斤的只摆够重的，轻的好东西按重量卖就太便宜了
		ids.assign(OddShop.weigh_pool(rules, items).map(func(def: ItemDef) -> StringName: return def.id))
	ids = ids.filter(func(id: StringName) -> bool: return items.get_def(id).rarity >= min_rarity and not shelf.has(id))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_key)
	var placed := 0
	while placed < n and not ids.is_empty():
		var weights: Array[float] = []
		for id in ids:
			weights.append(rules.shop_rarity_weight(items.get_def(id).rarity, depth))
		var id: StringName = ids.pop_at(_weighted(rng, weights))
		var inst := ItemInstance.create(items.get_def(id), 0)
		inst.set_basis(ItemValue.of_instance(inst))     # 319：花钱买的，带出去不算战利分
		if board.try_add(inst):
			placed += 1
	if placed > 0:
		_commit_owned()
		_persist()
	return placed
#endregion


#region 开张
## 一次摆满：候选按稀有度 × 深度权重不重复抽 [member EconomyRules.shop_stock] 件，再按概率加一件金银；大件先放，放不下的丢。包另上包架
func _stock() -> void:
	board = GridInventory.new(_board_size(), 0, false)
	if rules == null or items == null:
		return
	if odd in [OddShop.SLAB, OddShop.GUESS]:
		offers = OddShop.stock(self, odd)
		return
	_fill(board, "%d:shop" % (node.content_seed if node != null else 0), true)
	if node == null or not node.content.has(FIXED_KEY):
		_hang_bags()


## 往 [param into] 上摆一批货（开张与 319 刷新共用）：[param seed_key] 定随机数；[param first] = 开张（写死的货架只在开张时摆）。
## 返回摆上了几件
## [param held] = 留着没换的那一件：少进一件、也不再进同一种
func _fill(into: GridInventory, seed_key: String, first: bool, held: ItemDef = null) -> int:
	if rules == null or items == null:
		return 0
	var seed_ := node.content_seed if node != null else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_key)
	var picks: Array[ItemDef] = []
	var gold: ItemDef = null
	var extra: Array[ItemDef] = []
	if first and node != null and node.content.has(FIXED_KEY):
		picks = fixed_stock(node.content, items)     # 313：节点写死的货架，不抽、不加包和金银
	elif odd == OddShop.WEIGH:     # SHOP-KIND-01：按重量挑的货，也不加包和金银
		picks = OddShop.weigh_picks(rules, items, depth, rng, OddShop.WEIGH_STOCK - (0 if held == null else 1), held)
	else:
		var cands := candidates(rules, items)
		var want := rules.shop_stock + more_stock
		if held != null:
			cands.erase(held.id)
			want -= 1
		if picker.is_valid():
			picks = picker.call(cands, rng, want)
			cands.clear()
		var weights: Array[float] = []
		for id in cands:
			weights.append(rules.shop_rarity_weight(items.get_def(id).rarity, depth) * items.favor_of(id))     # SET-01
		for _n in want:
			if cands.is_empty():
				break
			var k := _weighted(rng, weights)
			for _m in maxi(1, items.get_def(cands[k]).bundle):     # THROW-01：三件一组一起上架
				picks.append(items.get_def(cands[k]))
			cands.remove_at(k)
			weights.remove_at(k)
		if first:     # 319：刷新只换普通货，金银那一格不重抽
			gold = _roll_bullion(seed_)
			if gold != null:
				picks.append(gold)
			picks.append_array(CharmDrops.in_shop(seed_, items))     # CHARM-01
			picks.append_array(SeedDrops.in_shop(seed_, items))
			var smoke := _roll_smoke(seed_)
			if smoke != null:
				picks.append(smoke)
			extra = _roll_epics(seed_, picks)
			picks.append_array(extra)
	var order := range(picks.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var ca := picks[a].shape.cells_rotated(0).size() if picks[a].shape != null else 1
		var cb := picks[b].shape.cells_rotated(0).size() if picks[b].shape != null else 1
		return ca > cb or (ca == cb and a < b))
	var gold_uid := -1
	var placed := 0
	for k in order:
		var inst := ItemInstance.create(picks[k], 0)
		inst.set_basis(ItemValue.of_instance(inst))     # 319：店里的货买走了是花钱买的，带出去不算战利分
		if into.try_add(inst):
			placed += 1
			extra.erase(picks[k])
			if picks[k] == gold:
				gold_uid = inst.uid
	placed -= _drop_lone_pair(into)
	if gold != null and gold_uid < 0:
		_make_room_for(gold)     # 金银那一格是规则给的（概率 1 就一定有）：摆满了让最小的一件普通货
	for def in extra:     # NIGHT-01：摆不下也让普通货腾地方
		_make_room_for(def)
	return placed


## BAG-PACK-01：裂隙双袋只摆下了一只就两只都不卖。返回撤下几只
static func _drop_lone_pair(into: GridInventory) -> int:
	var n := {}
	for inst: ItemInstance in into.items():
		if PackRules.is_paired(inst.def):
			(n.get_or_add(inst.def.id, []) as Array).append(inst.uid)
	var gone := 0
	for id in n:
		if (n[id] as Array).size() % 2 == 1:
			into.remove(n[id][-1])
			gone += 1
	return gone


## 313（试玩切片）：节点内容里写死的货架 —— 道具 id 的表，照写的顺序上架（同一个 id 写两次就两件）
const FIXED_KEY := "shop_stock"
## NIGHT-01：节点内容里写着这家店的货按几折卖（只管买价）
const PRICE_KEY := "shop_price"


## 节点内容里写死的货架换成道具；不认识的 id 跳过（清单核对工具会报出来）
static func fixed_stock(content: Dictionary, p_items: ItemDatabase) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for id in content.get(FIXED_KEY, []):
		var def := p_items.get_def(StringName(String(id)))
		if def != null:
			out.append(def)
	return out


## 摆不下 [param def] 时，从最小的普通货起逐件试着拿掉一件给它腾地方；腾不出来就照旧丢（不拿走任何货）
func _make_room_for(def: ItemDef) -> void:
	var goods: Array = board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag and not i.def.is_bullion())
	goods.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.def.cell_count() < b.def.cell_count() or (a.def.cell_count() == b.def.cell_count() and String(a.def.id) < String(b.def.id)))
	for g in goods:
		var inst := g as ItemInstance
		var at := inst.origin
		var rot := inst.rotation
		board.remove(inst.uid)
		var fresh := ItemInstance.create(def, 0)
		fresh.set_basis(ItemValue.of_instance(fresh))     # 319
		if board.try_add(fresh):
			return
		board.place(inst, at, rot)


## 按权重抽一个下标；总权重 ≤ 0 就等概率抽一个
static func _weighted(rng: RandomNumberGenerator, weights: Array[float]) -> int:
	var k := MapRng.pick_index(weights, rng)
	return k if k >= 0 else rng.randi_range(0, weights.size() - 1)


## 开张时挂上包架：头一只总是普通或优良的（买得起），第二只按包池权重 × 稀有度权重（随深度），
## 第三只按 [member EconomyRules.shop_bag_slot_chance]；同一种包的几个档次不一起挂。随机数另起一条，货架不受影响
func _hang_bags() -> void:
	if bag_pool == null or odd != &"" or rules.shop_bag_slot_chance <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:shop_bag" % (node.content_seed if node != null else 0))
	var n := 3 if rng.randf() < rules.shop_bag_slot_chance else 2
	var lines := {}
	for i in n:
		var cands := bag_pool.candidates(items, RACK_CHEAP if i == 0 else -1).filter(func(e: BagPoolEntry) -> bool: return not lines.has(bag_line(e.bag)))
		if cands.is_empty():
			continue
		var weights: Array[float] = []
		for e: BagPoolEntry in cands:
			weights.append(e.weight * rules.shop_rarity_weight(items.get_def(e.bag).rarity, depth))
		var def := items.get_def((cands[_weighted(rng, weights)] as BagPoolEntry).bag)
		lines[bag_line(def.id)] = true
		var span := def.shape.size_rotated(0)
		var pocket := GridInventory.new(Vector2i(span.x * PackRules.copies(def), span.y), 0, false)
		for k in PackRules.copies(def):     # BAG-PACK-01：裂隙双袋两只一起卖
			var inst := ItemInstance.create(def, 0)
			inst.set_basis(ItemValue.of_instance(inst))     # 319：买走的带出去不算战利分
			pocket.place(inst, Vector2i(span.x * k, 0), 0)
		rack.append(pocket)


## 包架头一只最高到哪一档
const RACK_CHEAP := 1
const LINE_TAILS := ["_2", "_3", "_4", "_fine", "_master", "_wide", "_long", "_thick", "_large", "_braced"]


## 同一种包的几个档次算一种（`mirror_pack_fine` → `mirror_pack`）
static func bag_line(id: StringName) -> String:
	for tail: String in LINE_TAILS:
		if String(id).ends_with(tail):
			return String(id).trim_suffix(tail)
	return String(id)


## EXTRACT-01：开张时按 [constant SMOKE_CHANCE] 加一支信号烟。随机数另起一条，没掷中的店货架不变
const SMOKE_CHANCE := 0.15


func _roll_smoke(seed_: int) -> ItemDef:
	if not smoke_slot:
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:shop_smoke" % seed_)
	return items.get_def(SignalSmoke.ITEM) if rng.randf() < SMOKE_CHANCE else null


## NIGHT-01：夜里开着的店多摆的史诗，不和货架上的重样。随机数另起一条
func _roll_epics(seed_: int, have: Array[ItemDef]) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	if epics <= 0:
		return out
	var pool := candidates(rules, items).filter(func(id: StringName) -> bool:
		return items.get_def(id).rarity == EPIC and not items.get_def(id).is_unique() and not have.has(items.get_def(id)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:shop_epic" % seed_)
	for _i in mini(epics, pool.size()):
		out.append(items.get_def(pool.pop_at(rng.randi_range(0, pool.size() - 1))))
	return out


const EPIC := 3


## 244：按 [member EconomyRules.bullion_slot_chance] 加一件金银：补充一，按深度混合的权重表抽（外环银、内环金）
func _roll_bullion(seed_: int) -> ItemDef:
	if rules == null or rules.bullion_slot_chance <= 0.0:
		return null
	var table := rules.bullion_weights(depth)
	var ids: Array[StringName] = []
	var weights: Array[float] = []
	for id in table:
		if items.get_def(id) != null:
			ids.append(id)
			weights.append(float(table[id]))
	if ids.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:shop_bullion" % seed_)
	if rng.randf() >= rules.bullion_slot_chance:
		return null
	return items.get_def(ids[_weighted(rng, weights)])


## 160 补一：「随身」那一排：按权重不重复抽 1 ～ belt_picks 种（同一家店永远同一排，卖掉的记在 [member belt_sold]）
func _roll_belt() -> void:
	belt_offers = []
	if odd != &"" or rules == null or rules.belt_stock.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:shop_belt:0" % (node.content_seed if node != null else 0))
	var ids: Array[StringName] = []
	for k in rules.belt_stock:
		if BeltSkillDef.find(StringName(String(k))) != null:
			ids.append(StringName(String(k)))
	Ids.sort(ids)
	var n := mini(ids.size(), rng.randi_range(1, maxi(1, rules.belt_picks)))
	for _i in n:
		var weights: Array[float] = []
		for sid in ids:
			weights.append(maxf(0.0, float(rules.belt_stock.get(String(sid), rules.belt_stock.get(sid, 0.0)))))
		var k := _weighted(rng, weights)
		belt_offers.append({"id": String(ids[k]), "price": belt_price_of(ids[k])})
		ids.remove_at(k)


## 能上架的道具：不是包、不是金银、不带排除标签。id 升序，抽出来的才可复现
static func candidates(p_rules: EconomyRules, p_items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in p_items.ids():
		var d := p_items.get_def(id)
		if d == null or d.is_bag or d.is_bullion():     # 244：金银另抽（[method _roll_bullion]），不进权重池
			continue
		if not d.has_any_tag(p_rules.shop_exclude_tags):
			out.append(id)
	Ids.sort(out)
	return out
#endregion


#region 07M06 破烂摊（独立货摊）
## 学牌后开店时调用。若节点已有破烂摊存档，只读入、不补货；否则按种子生成一次。
func _setup_stall() -> void:
	if not stall_active or items == null:
		return
	if _load_stall():
		return
	_roll_stall()
	_persist_stall()


## 读入 node.content["stall"]；已有存档时返回 true，即使条目为空（避免无候选时每次重开都重抽）。
func _load_stall() -> bool:
	if node == null or not node.content.has("stall"):
		return false
	var saved: Dictionary = node.content.get("stall", {})
	if int(saved.get("v", 0)) < STALL_SAVE_VERSION:
		return false
	stall_offers.clear()
	for id_str in saved.get("offers", {}):
		var id := StringName(String(id_str))
		var def := items.get_def(id) if items != null else null
		if def == null:
			continue
		var e: Dictionary = saved["offers"][id_str]
		stall_offers[id] = {"def": def, "count": int(e.get("count", 0)), "price": price_of(def)}
	return true


## 生成两个废品格 + 一摞纯零件（可无纯零件）。
func _roll_stall() -> void:
	stall_offers.clear()
	if items == null or rules == null:
		return
	var seed_ := node.content_seed if node != null else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:shop_stall" % seed_)
	for _i in 2:
		var scrap := _roll_scrap(rng)
		if scrap != null:
			_stall_add(scrap.id, 1)
	var part := _roll_stall_part(rng)
	if not part.is_empty():
		var def: ItemDef = part.get("def", null)
		if def != null:
			_stall_add(def.id, int(part.get("count", 0)))


## 每格独立抽一件废品。只做表内三件；紫色移植候选尚无接口，本组不做。
func _roll_scrap(rng: RandomNumberGenerator) -> ItemDef:
	if items == null:
		return null
	var ids: Array[StringName] = [&"scrap_sword", &"scrap_shield", &"scrap_armor"]
	var weights: Array[float] = []
	for id in ids:
		var def := items.get_def(id)
		if def != null and not items.is_locked(id):
			weights.append(float(STALL_SCRAP_WEIGHTS.get(String(id), 0.0)))
		else:
			weights.append(0.0)
	var total := 0.0
	for w in weights:
		total += w
	if total <= 0.0:
		return null
	var k := _weighted(rng, weights)
	return items.get_def(ids[k])


## 可售纯零件：正常可上架池中的 component、非 material、无战斗/使用效果、非废品、白绿蓝。
func _stall_part_candidates() -> Array:
	var out: Array = []
	if items == null or rules == null:
		return out
	for id in items.ids():
		var def := items.get_def(id)
		if def == null or SCRAP_TO_INTACT.has(String(id)):
			continue
		if def.is_bag or def.is_bullion():
			continue
		if not def.has_tag(&"component") or def.has_tag(&"material"):
			continue
		if def.has_effect():
			continue
		if def.rarity < 0 or def.rarity > 2:
			continue
		if def.has_any_tag(rules.shop_exclude_tags):
			continue
		out.append(def)
	out.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return String(a.id) < String(b.id))
	return out


## 从当地可售纯零件中按白/绿/蓝权重 50/35/15 抽一个品种；缺档归一，无候选不生成。
func _roll_stall_part(rng: RandomNumberGenerator) -> Dictionary:
	var cands := _stall_part_candidates()
	if cands.is_empty():
		return {}
	var by_rarity: Array = [[], [], []]
	for def in cands:
		var r := int((def as ItemDef).rarity)
		if r < 0 or r > 2:
			r = 0
		(by_rarity[r] as Array).append(def)
	var weights: Array[float] = STALL_PART_RARITY_WEIGHTS.duplicate()
	for i in 3:
		if (by_rarity[i] as Array).is_empty():
			weights[i] = 0.0
	var total_w := 0.0
	for w in weights:
		total_w += w
	if total_w <= 0.0:
		return {}
	var pick := _weighted(rng, weights)
	if pick < 0 or pick >= by_rarity.size():
		return {}
	var bucket: Array = by_rarity[pick]
	if bucket.is_empty():
		return {}
	var def: ItemDef = bucket[rng.randi_range(0, bucket.size() - 1)]
	var qty := _stall_qty_for_rarity(def.rarity, rng)
	return {"def": def, "count": qty}


func _stall_qty_for_rarity(rarity: int, rng: RandomNumberGenerator) -> int:
	match rarity:
		0:
			return rng.randi_range(5, 10)
		1:
			return rng.randi_range(3, 5)
		2:
			return rng.randi_range(1, 3)
	return 0


func _stall_add(id: StringName, count: int) -> void:
	if count <= 0:
		return
	var def := items.get_def(id)
	if def == null:
		return
	if not stall_offers.has(id):
		stall_offers[id] = {"def": def, "count": count, "price": price_of(def)}
	else:
		stall_offers[id]["count"] = int(stall_offers[id]["count"]) + count


## 报废品按同类完好品正常报价的 25% 向上取整；普通零件按本地正常单价。
func _scrap_price(def: ItemDef) -> int:
	if def == null:
		return 0
	var intact_id_str := String(SCRAP_TO_INTACT.get(String(def.id), ""))
	var intact: ItemDef = items.get_def(StringName(intact_id_str)) if items != null and intact_id_str != "" else null
	if intact != null:
		return maxi(1, ceili(float(price_for(intact, rules, price_mult)) * 0.25))
	return maxi(1, roundi(float(ItemValue.of(def)) * (rules.shop_price_mult if rules != null else 1.0) * price_mult))


## 卖废品回铺也按废品价值计价，避免买入贴现值再按完好品套利。
func _sell_price_of_scrap(def: ItemDef, inst: ItemInstance) -> int:
	var base := _scrap_price(def)
	if base <= 0:
		return 0
	var count := 1
	if inst != null and inst.state.has("bundle_members"):
		count = inst.stack_count()
	var total := count * maxi(0, floori(float(base) * (rules.shop_sell_ratio if rules != null else 0.5)))
	if bundle_rank > 0 and inst != null and inst.state.has("bundle_members") and inst.stack_count() >= 2:
		var pct := clampi(bundle_rank, 0, 3) * 10
		total = floori(float(total) * (100 + pct) / 100.0)
	return total


## UI：货摊展示用条目。同种实物直接显示单价、数量和合计。
func stall_offer_list() -> Array:
	var out: Array = []
	for id in stall_offers:
		var e: Dictionary = stall_offers[id]
		var def: ItemDef = e["def"]
		var count: int = int(e["count"])
		var price: int = int(e["price"])
		out.append({"id": id, "def": def, "count": count, "price_each": price, "price_total": price * count})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	return out


func stall_count(id: StringName) -> int:
	return int(stall_offers.get(id, {}).get("count", 0))


func stall_unit_price(id: StringName) -> int:
	return int(stall_offers.get(id, {}).get("price", 0))


func stall_price_total(id: StringName) -> int:
	return stall_unit_price(id) * stall_count(id)


## 买卖前的校验：空串 = 能买，否则是原因。"交易未清" 指秤上有东西。
func stall_buy_reason(id: StringName, count: int) -> String:
	if not stall_active:
		return UiText.t("shop.refresh_locked")
	if not active or not table_empty() or my_coins > 0 or his_coins > 0:
		return UiText.t("shop.refresh_table")
	if count <= 0:
		return UiText.t("shop.refresh_used")
	if items != null and items.is_locked(id):
		return UiText.t("shop.refresh_locked")
	if not stall_offers.has(id):
		return UiText.t("shop.refresh_used")
	if stall_count(id) < count:
		return UiText.t("shop.refresh_used")
	if wallet == null or not wallet.can_afford(stall_unit_price(id) * count):
		return UiText.t("shop.refresh_poor")
	return ""


## 按数量买入货摊的货到玩家指定的 [param into] 网格容器。
## 成功扣款、减库存、商人钱袋收钱并发 dealt；任何一步失败（含钱包、空间不足）都回滚，不扣钱、不减库存、不复制。
func buy_stall_item(id: StringName, count: int, into: GridInventory) -> bool:
	if stall_buy_reason(id, count) != "":
		return false
	if into == null or into == board:
		return false
	var entry: Dictionary = stall_offers[id]
	var def: ItemDef = entry["def"]
	var unit: int = int(entry["price"])
	var total: int = unit * count
	var placed: Array = []
	var placed_uids: Array[int] = []
	for _i in count:
		var inst := ItemInstance.create(def, 0)
		inst.set_basis(ItemValue.of_instance(inst))
		if not into.try_add(inst, true):
			for pid in placed_uids:
				into.remove(pid)
			return false
		placed.append(inst)
		placed_uids.append(inst.uid)
	if wallet == null or not wallet.spend(total, &"shop_stall"):
		for pid in placed_uids:
			into.remove(pid)
		return false
	purse += total
	entry["count"] = int(entry["count"]) - count
	if entry["count"] < 0:
		entry["count"] = 0
	_persist()
	dealt.emit(placed, [], total, 0)
	table_changed.emit()
	return true


func _stall_save() -> Dictionary:
	var left := {}
	for id in stall_offers:
		var e: Dictionary = stall_offers[id]
		left[String(id)] = {"count": int(e["count"])}
	return {"v": STALL_SAVE_VERSION, "offers": left}


func _persist_stall() -> void:
	if node != null and stall_active:
		node.content["stall"] = _stall_save()
#endregion


## 成交之后（与开张时）：他棋盘和包架上的东西都是他的，记下原位
func _commit_owned() -> void:
	_owned.clear()
	for v in board.items():
		var inst := v as ItemInstance
		_owned[inst.uid] = [inst.origin, inst.rotation, inst.def, board]
	for g in rack:
		for inst: ItemInstance in g.items():
			_owned[inst.uid] = [inst.origin, inst.rotation, inst.def, g]


## 他的这件现在在哪（他棋盘、包架、你的棋盘、地上）
func _home_of(uid: int) -> ItemContainer:
	if board.has_item(uid):
		return board
	if home_board != null and home_board.has_item(uid):
		return home_board
	if home_ground != null and home_ground.has_item(uid):
		return home_ground
	return pocket_of(uid)


func _find_home(uid: int) -> ItemInstance:
	var c := _home_of(uid)
	return c.get_item(uid) if c != null else null


## 店的存档（`node.content["shop"]`）里摆着的每一件：棋盘上的和包架上的，原始字典
static func saved_items(saved: Variant) -> Array:
	if not (saved is Dictionary) or not ((saved as Dictionary).get("board", null) is Dictionary):
		return []
	var out: Array = (saved["board"] as Dictionary).get("items", []).duplicate()
	for pocket: Dictionary in saved.get("rack", []):
		out.append_array(pocket.get("items", []))
	return out


## 存档只在桌上空着时写（开张、成交之后）：棋盘整块 + 钱袋 + 卖掉的随身格
func _persist() -> void:
	if node != null:
		node.content["shop"] = {"v": SAVE_VERSION, "board": board.to_dict(), "purse": purse, "belt_sold": belt_sold.duplicate()}
		if not rack.is_empty():
			node.content["shop"]["rack"] = rack.map(func(g: GridInventory) -> Dictionary: return g.to_dict())     # 没有包架不写键
		if refreshed > 0:
			node.content["shop"]["refreshed"] = refreshed     # 319：没刷过不写键（老档逐字节不变）
		if not offers.is_empty():
			node.content["shop"]["offers"] = OddShop.save(offers)     # SHOP-KIND-01：同上
		if weighed > 0:
			node.content["shop"]["weighed"] = weighed
		if first_used:
			node.content["shop"]["first_used"] = true     # TECH-TREE-01：同上
		if deal_uid >= 0:
			node.content["shop"]["deal"] = deal_uid     # DISPUTE-01：同上
		if stall_active:
			node.content["stall"] = _stall_save()
