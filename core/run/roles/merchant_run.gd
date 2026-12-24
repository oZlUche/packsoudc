## 行商在一局里的专属部分（报告 478）：运输单在 [MerchantRoute]，八张牌在 [MerchantCards]，行情在 [MerchantMarket]，这里只管什么时候叫它们
class_name MerchantRun
extends RoleRun


func card_art() -> String:
	return "level/card_next_search"


## 废墟首次成功撤离后
func unlocked(flow: GameFlow) -> bool:
	return MerchantRoute.unlocked(flow.meta)


## 废墟的第一张运输单
func departed(run: RunState) -> void:
	MerchantRoute.offer(run)


## 【议价】【分运】
func modify(run: RunState, ctx: RunContext) -> void:
	ctx.shop_price_mult *= MerchantCards.price_mult(run)
	var haul := MerchantCards.weight_rule(run)
	if not haul.is_empty():
		ctx.weight_pct.append(haul)


## 单子开完了，跑单的牌不再出
func card_useful(run: RunState, card_id: StringName) -> bool:
	return MerchantCards.useful(run, card_id)


## 脚下没动过的单子照新牌重开、补第二单
func card_taken(run: RunState, _card_id: StringName) -> void:
	MerchantRoute.on_picked(run)


func card_note(run: RunState, card_id: StringName) -> String:
	var now := MerchantCards.now_text(run, card_id)
	return " " + now if now != "" else ""


## 【分运】【压秤】【贴身货】【路上吃饱】
func compile(run: RunState, spec: CombatantSpec) -> void:
	MerchantCards.compile(run, spec)
	MerchantCommon.compile(run, spec)


## 交货，或者货没了；没进得去的点不算到
func moved(run: RunState, intent: MoveIntent, entered: bool) -> void:
	if entered:
		MerchantRoute.on_moved(run, intent.to_id)


## 没送到的单子的收货点
func held_nodes(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for order in MerchantRoute.open_orders(run):
		out.append(int(order.get("to", -1)))
	return out


## 【熟客】【样品】【留一手】和行情
func shop_opened(run: RunState, node: MapNode, session: ShopSession) -> void:
	MerchantCards.on_shop(run, node, session)
	MerchantCommon.on_shop(run, node, session)
	MerchantMarket.attach(run, node, session)


## 付 10 金，或交一件普通货物打发；【免单条款】还在时只有免费的一项
func hunter_options(run: RunState) -> Array[EventOption]:
	var out: Array[EventOption] = []
	var free := MerchantCards.free_ready(run)
	for coin: bool in [true] if free else [true, false]:
		var opt := EventOption.new()
		opt.label = MerchantRoute.tx("bribe_free") if free else MerchantRoute.tx("bribe_coin") % MerchantRoute.HUNTER_FEE if coin else MerchantRoute.tx("bribe_goods")
		var can := MerchantCanBribe.new()
		can.coin = coin
		can.free = free
		opt.requires.append(can)
		var pay := MerchantBribe.new()
		pay.coin = coin
		opt.outcomes.append(pay)
		out.append(opt)
	return out


## 打发成了算逃掉
func flee_hunter(run: RunState, uid: int, how: StringName) -> int:
	if how != MerchantBribe.COIN and how != MerchantBribe.GOODS:
		return -1
	return 1 if MerchantRoute.bribe(run, uid, how == MerchantBribe.COIN) == "" else 0


## 卖过哪些东西是整趟的账，改信不清
func kept_on_convert(god_state: Dictionary) -> Dictionary:
	return {MerchantCommon.SOLD_KEY: god_state[MerchantCommon.SOLD_KEY]} if god_state.has(MerchantCommon.SOLD_KEY) else {}


## 见 [method RoleRun.talked_about]
func talked_about(extracted: bool) -> String:
	return "merchant_out" if extracted else ""


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"wool_cloth"
