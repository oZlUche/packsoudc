## COLLECTOR-06 收藏家的投资与货色（docs/plans/2026-12-19-collector-investment.md「私人商店的投资栏」）。
##
## - 私人商店的普通货按本表抽：先按铺子等级抽稀有度（没有合法候选的档去掉再归一），再在档内按价值反向加权抽一件，不放回，不乘深度。
##   没有【入股】、或奉神后暂停时按 Ⅰ 级；已经在架上的货不动，付过的钱留着，恢复后接着用
## - 【入股】：在店里一次付一整级；Ⅴ 级之后是追加投资，第 n 次 5000 × n，红档权重各 +1
## - 【分红】：每头一次走到一处按累计实投的千分之几给钱（回头的不给），小数余量单独留着
## - 【定向进货】：选一类货，从下一批起档内权重 ×2／3／5
## 状态在 [member RunState.exhibit] 的 `invest`：{level: 0～4, extra: 追加次数, paid: 累计实投, rem: 分红余量, kind: 进货类别}
extends RefCounted

const KEY := "invest"
const INVEST := &"card_collector_invest"
const DIVIDEND := &"card_collector_dividend"
const ORDER := &"card_collector_order"
## 钱包理由：投资进消费账本（[code]collector_wealth.gd[/code]），分红不进
const PAY_REASON := &"collector_invest"
const DIVIDEND_REASON := &"dividend"

const LEVEL_NAMES := [
	{"zh": "Ⅰ 随行摊", "en": "I Travelling Stall"},
	{"zh": "Ⅱ 铺面", "en": "II Storefront"},
	{"zh": "Ⅲ 商行", "en": "III Trading House"},
	{"zh": "Ⅳ 商会", "en": "IV Merchant Guild"},
	{"zh": "Ⅴ 拍卖行", "en": "V Auction House"},
]
## 第 [param lv] 级的名字；设置里数字写法是阿拉伯时，前面那个数换成阿拉伯数字
static func level_name(lv: int) -> String:
	var s := UiText.pick(LEVEL_NAMES[lv])
	return s if TextTemplate.roman_on else str(lv + 1) + s.substr(s.find(" "))


## 升到下一级要付多少（Ⅰ→Ⅱ 起）
const COSTS: Array[int] = [500, 1500, 4000, 9000]
const EXTRA_COST := 5000
## 每级白、绿、蓝、紫、金、红的权重
const WEIGHTS := [
	[40, 30, 20, 8, 2, 0],
	[30, 30, 25, 12, 3, 0],
	[20, 25, 30, 19, 6, 0],
	[10, 20, 32, 26, 12, 0],
	[5, 10, 30, 34, 20, 1],
]
const RED := 5
const ORDER_MULT: Array[int] = [1, 2, 3, 5]
## 定向进货的类别；空 = 不限。值是算进这一类的标签
const KINDS := {
	"weapon": [&"weapon"],
	"armor": [&"armor", &"shield"],
	"trinket": [&"trinket"],
	"material": [&"material"],
}
const KIND_NAMES := {
	"": {"zh": "不限", "en": "Any"},
	"weapon": {"zh": "武器", "en": "Weapons"},
	"armor": {"zh": "防具", "en": "Armor"},
	"trinket": {"zh": "配件", "en": "Trinkets"},
	"material": {"zh": "材料", "en": "Materials"},
}
## 分红：头一级实投的千分之六，往后每级再加千分之三
const DIVIDEND_FIRST := 6
const DIVIDEND_MORE := 3
const DIVIDEND_DENOM := 1000


static func _rank(run: RunState, id: StringName) -> int:
	if run == null or run.character_id != &"collector":
		return 0
	return preload("res://core/run/role_rules.gd").rank(run, String(id).trim_prefix("card_collector_"))


static func state(run: RunState) -> Dictionary:
	var st: Variant = run.exhibit.get(KEY, {}) if run != null else {}
	return st as Dictionary if st is Dictionary else {}


static func _write(run: RunState, key: String, value: Variant) -> void:
	var st := state(run)
	st[key] = value
	run.exhibit[KEY] = st


#region 投资
## 拿过【入股】（奉神暂停时也算，投资栏照样看得到）
static func opened(run: RunState) -> bool:
	var lv := LevelModule.of(run)
	return run != null and run.character_id == &"collector" and lv != null and lv.count_of(INVEST) > 0


## 付到第几级（0 = Ⅰ）
static func level(run: RunState) -> int:
	return clampi(int(state(run).get("level", 0)), 0, WEIGHTS.size() - 1)


static func extra(run: RunState) -> int:
	return maxi(0, int(state(run).get("extra", 0)))


## 累计实投
static func paid(run: RunState) -> int:
	return maxi(0, int(state(run).get("paid", 0)))


static func next_cost(run: RunState) -> int:
	return COSTS[level(run)] if level(run) < COSTS.size() else EXTRA_COST * (extra(run) + 1)


## 现在投不了的原因；空串 = 能投
static func why_not(run: RunState, session: ShopSession = null) -> String:
	if session != null and (not session.table_empty() or session.my_coins > 0 or session.his_coins > 0):
		return UiText.t("shop.refresh_table")
	if not opened(run):
		return UiText.t("shop.invest_none")
	if _rank(run, INVEST) <= 0:
		return UiText.t("shop.invest_paused")
	return "" if run.wallet != null and run.wallet.can_afford(next_cost(run)) else UiText.t("shop.refresh_poor")


## 投一次：付下一级的钱，满级后付追加的钱。空串 = 投成了，否则什么都没动。架上的旧货留着，下一批才按新等级抽
static func invest(run: RunState, session: ShopSession = null) -> String:
	var why := why_not(run, session)
	if why != "":
		return why
	var cost := next_cost(run)
	if not run.wallet.spend(cost, PAY_REASON):
		return UiText.t("shop.refresh_poor")
	if level(run) < COSTS.size():
		_write(run, "level", level(run) + 1)
	else:
		_write(run, "extra", extra(run) + 1)
	_write(run, "paid", paid(run) + cost)
	return ""


## [param lv] 级、追加过 [param more] 次的货色
static func weights(lv: int, more: int = 0) -> Array[int]:
	var out: Array[int] = []
	out.assign(WEIGHTS[clampi(lv, 0, WEIGHTS.size() - 1)])
	if lv >= WEIGHTS.size() - 1:
		out[RED] += maxi(0, more)
	return out


## 现在抽货用的货色：没有入股或暂停就是 Ⅰ 级
static func active_weights(run: RunState) -> Array[int]:
	return weights(level(run), extra(run)) if _rank(run, INVEST) > 0 else weights(0)
#endregion


#region 抽货
static func order_kind(run: RunState) -> String:
	var k := String(state(run).get("kind", ""))
	return k if KINDS.has(k) else ""


static func order_open(run: RunState) -> bool:
	return _rank(run, ORDER) > 0


## 换一类：不限 → 武器 → 防具 → 配件 → 材料 → 不限
static func cycle_kind(run: RunState) -> void:
	var all: Array = [""] + KINDS.keys()
	_write(run, "kind", all[(all.find(order_kind(run)) + 1) % all.size()])


static func kind_name(kind: String) -> String:
	return UiText.pick(KIND_NAMES.get(kind, KIND_NAMES[""]))


static func _is_kind(def: ItemDef, kind: String) -> bool:
	return KINDS[kind].any(func(tag: StringName) -> bool: return def.has_tag(tag))


## 档内的权重：类别倍数 × 1000 ÷ 没损坏的价值；没价值的抽不到
static func goods_weight(def: ItemDef, kind: String, mult: int) -> float:
	var v := ItemValue.of(def)
	if v <= 0:
		return 0.0
	var w := 1000.0 / v
	if KINDS.has(kind) and _is_kind(def, kind):
		w *= mult
	return w


## 红档的货：劣化红武。独一的红武、宝物不卖；没解锁的不卖
static func red_goods(items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in items.ids(true):
		var d := items.get_def(id)
		if d != null and d.is_lesser() and int(d.rarity) == RED and not d.is_bag and not items.is_locked(id):
			out.append(StringName(id))
	Ids.sort(out)
	return out


## 抽 [param n] 件普通货，不放回。[param pool] 是普通商店的候选
static func pick(run: RunState, pool: Array[StringName], rng: RandomNumberGenerator, n: int) -> Array[ItemDef]:
	var table := active_weights(run)
	var kind := order_kind(run)
	var mult: int = ORDER_MULT[clampi(_rank(run, ORDER), 0, ORDER_MULT.size() - 1)]
	var all: Array[StringName] = pool.duplicate()
	if table[RED] > 0:
		all.append_array(red_goods(run.items))
	var defs: Array[Array] = [[], [], [], [], [], []]
	var ws: Array[Array] = [[], [], [], [], [], []]
	for id in all:
		var def := run.items.get_def(id)
		var w := goods_weight(def, kind, mult)
		var r := int(def.rarity)
		if w > 0.0 and r >= 0 and r <= RED:
			defs[r].append(def)
			ws[r].append(w)
	var out: Array[ItemDef] = []
	for _i in n:
		var tiers: Array[float] = []
		for r in RED + 1:
			tiers.append(float(table[r]) if not defs[r].is_empty() else 0.0)
		var tier := MapRng.pick_index(tiers, rng)
		if tier < 0:
			break
		var inner: Array[float] = []
		inner.assign(ws[tier])
		var k := MapRng.pick_index(inner, rng)
		if k < 0:
			break
		out.append(defs[tier][k] as ItemDef)
		defs[tier].remove_at(k)
		ws[tier].remove_at(k)
	return out
#endregion


#region 分红
## 每到一处分多少（千分之一金）
static func dividend_milli(run: RunState) -> int:
	var rank := _rank(run, DIVIDEND)
	return paid(run) * (DIVIDEND_FIRST + DIVIDEND_MORE * (rank - 1)) if rank > 0 else 0


## 接连到几处会分多少：[param halves] 是每一处以前到过几次（到过的不给）。返回 {"gold", "rem"}，不改状态
static func dividend(run: RunState, halves: Array[int]) -> Dictionary:
	var milli := dividend_milli(run)
	var due := int(state(run).get("rem", 0))
	if milli <= 0:
		return {"gold": 0, "rem": due}
	for h in halves:
		due += milli if h == 0 else 0
	@warning_ignore("integer_division")
	return {"gold": due / DIVIDEND_DENOM, "rem": due % DIVIDEND_DENOM}


## 到了这几处：给钱、留余量，返回给了多少
static func pay_dividend(run: RunState, halves: Array[int]) -> int:
	if dividend_milli(run) <= 0 or run.wallet == null:
		return 0
	var got := dividend(run, halves)
	_write(run, "rem", got["rem"])
	if int(got["gold"]) > 0:
		run.wallet.earn(int(got["gold"]), DIVIDEND_REASON)
	return int(got["gold"])


## 每到一处的分红写给人看：最多一位小数
static func dividend_text(run: RunState) -> String:
	return String.num(dividend_milli(run) / float(DIVIDEND_DENOM), 1).trim_suffix(".0")
#endregion
