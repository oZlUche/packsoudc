## 道具本身的价值（架构文档 6.4）。
##
## 道具有两种用处：**提供战斗力**，以及**本身值钱** —— 撤离结算、买卖、侵蚀损坏时的损失
## 都看后者。一件占 6 格的传说护甲可能打起来不如两把匕首，但背出去的价钱高得多；
## 「为了背它出去牺牲两格战斗力」正是搜刮路线上该有的取舍。
##
## 默认按**稀有度 × 尺寸**算：越稀有每格越贵，越大总价越高。`ItemDef.value` 填正数则覆盖，
## 留给「小而贵」或「大而贱」的特例。
class_name ItemValue
extends RefCounted

## 稀有度 → 每格基础价。**占位数值**，等经济系统（M4 / M5）拍板；
## 这里只保证「越稀有越贵」这个形状成立。
const BASE_PER_CELL: Array[int] = [5, 12, 30, 75, 200]


static func of(def: ItemDef) -> int:
	if def == null:
		return 0
	if def.value > 0:
		return def.value
	var tier := clampi(def.rarity, 0, BASE_PER_CELL.size() - 1)
	var cells := def.cell_count()
	return BASE_PER_CELL[tier] * cells


## 209：放在 [param board] 上的这一件值多少 —— 整件在一个包里就乘那个包的 [member ItemDef.bag_value_mult]（百宝囊），其余同 [method of_instance]
static func of_in(inst: ItemInstance, board: ItemContainer) -> int:
	var base := of_instance(inst)
	var bag := ItemWeight.bag_def_of(inst, board)
	return base if bag == null or bag.bag_value_mult == 1.0 else maxi(1, roundi(float(base) * bag.bag_value_mult))


## 319：结算战利分用的「本局新得」价值 —— 没本金（[method ItemInstance.has_basis]）同 [method of_in]；
## 有本金按「现在值的 − 本金」的那一份算（包的倍率同样乘），不到本金算 0
static func net_in(inst: ItemInstance, board: ItemContainer) -> int:
	var full := of_in(inst, board)
	if inst == null or not inst.has_basis():
		return full
	var own := of_instance(inst)
	if own <= 0:
		return 0
	return roundi(float(full) * float(maxi(0, own - inst.basis())) / float(own))


## Codex 1dedd42dc：实例上的价值分三部分记，读的时候统一算 —— 单价 =（基础 + 提炼加值）× 宝石化倍率，破损最后只结算一次（和重量同一个形状）。
## 基础：实例上有 [constant FIXED_KEY]（铸牌的固定价；旧档里宝石化 / 提炼写下的整数，见 [method legacy_parts]）就用它，否则用定义
const FIXED_KEY := "value"
const ADD_KEY := "value_add"     # 大地之神【提炼】：每个加几点
const MULT_KEY := "value_mult"     # 大地之神【宝石化】：每次 ×2，可以叠


## 一件（一摞里的每一个）没碎时值多少，不乘件数、不算破损。要按件数算的地方（局内出售）从这里出发，不要拿已经乘过件数的 [method of_instance] 再乘一遍
static func unit_of(inst: ItemInstance) -> int:
	if inst == null or inst.def == null:
		return 0
	var lp := legacy_parts(inst)
	if not lp.is_empty():
		return maxi(0, roundi(float(of(inst.def) + int(lp["add"])) * float(lp["mult"])))
	var v := int(inst.state[FIXED_KEY]) if inst.state.has(FIXED_KEY) else of(inst.def)
	v += int(inst.state.get(ADD_KEY, 0))
	if inst.state.has(MULT_KEY):
		v = roundi(float(v) * float(inst.state[MULT_KEY]))
	return maxi(0, v)


## 价值是记死的整数、而且读不成三部分（铸牌的固定价；旧档里认不出来的）：原样当最终价，不再打破损的折
static func frozen(inst: ItemInstance) -> bool:
	return inst != null and inst.state.has(FIXED_KEY) and legacy_parts(inst).is_empty()


## 这一件要不要按破损打折：碎了、且价值不是记死的整数
static func damaged(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.is_broken() and not frozen(inst)


## 旧档（1576bdcf8 及以前）：价值写成一个整数时，认得出是哪种操作写的就读成三部分 {"kind", "add", "mult"}，认不出返回 {}。
## 认的依据是当时一起写下的重量记号（提炼写重量加值、宝石化写重量倍率），不看件数：
##   refine     纯提炼：整数 = 定义 + 重量加值，没有重量倍率
##   gem        没碎时宝石化（之前可能提炼过）：整数 = (定义 + 重量加值) × 重量倍率
##   gem_broken 碎了以后宝石化：整数 = max(1, round((定义 + 重量加值) × 破损系数)) × 重量倍率，且现在是碎的
## 旧版一摞宝石化写下的「件数倍」整数对不上任何一种，认不出，原样保留（[method frozen]）
static func legacy_parts(inst: ItemInstance) -> Dictionary:
	if inst == null or inst.def == null or not inst.state.has(FIXED_KEY) or inst.state.has(ADD_KEY) or inst.state.has(MULT_KEY):
		return {}
	var fixed := int(inst.state[FIXED_KEY])
	var base := of(inst.def)
	var add := int(inst.state.get(ItemInstance.WEIGHT_ADD_KEY, 0))
	if not inst.state.has(ItemWeight.WEIGHT_MULT_KEY):
		return {"kind": "refine", "add": add, "mult": 1.0} if add > 0 and fixed == base + add else {}
	var m := float(inst.state[ItemWeight.WEIGHT_MULT_KEY])
	if m <= 1.0:
		return {}
	if fixed == roundi(float(base + add) * m):
		return {"kind": "gem", "add": add, "mult": m}
	if inst.def.wear != null and inst.is_broken() and fixed == roundi(maxf(1.0, roundf(float(base + add) * inst.def.wear.broken_value_ratio)) * m):
		return {"kind": "gem_broken", "add": add, "mult": m}
	return {}


## 改价值之前叫（宝石化、提炼）：认得出的旧整数改写成三部分，返回认出的种类；认不出的不动，返回 "frozen"；本来就是新记法 / 没记，返回 ""
static func normalize(inst: ItemInstance) -> String:
	if inst == null or not inst.state.has(FIXED_KEY):
		return ""
	var lp := legacy_parts(inst)
	if lp.is_empty():
		return "frozen"
	inst.state.erase(FIXED_KEY)
	if int(lp["add"]) > 0:
		inst.state[ADD_KEY] = int(lp["add"])
	if float(lp["mult"]) != 1.0:
		inst.state[MULT_KEY] = float(lp["mult"])
	return String(lp["kind"])


## 148：这一件值多少 —— 单价 × 件数；碎了（[method damaged]）按 [member WearProfile.broken_value_ratio] 打折一次，至少 1
static func of_instance(inst: ItemInstance) -> int:
	if inst == null or inst.def == null:
		return 0
	var full := unit_of(inst) * inst.stack_count()     # 175：铸牌的价值记在实例上（补充二：固定价）；大地结晶一摞几个乘几
	if damaged(inst):
		return maxi(1, int(roundf(float(full) * inst.def.wear.broken_value_ratio)))
	return full
