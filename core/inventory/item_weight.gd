## 129：一件道具有多重（单位「重」）。137：按名称与标签重配，金属更重。
##
## 写死的（[member ItemDef.weight] > 0）用写死的；否则 = 格数 × 每格重，每格重按材质取（250：材质是 [member ItemDef.material] 字段，
## heavy 与轻物仍是标签；[method ItemDef.has_tag] 两样都认，从上到下取第一个命中）：
## [codeblock]
## heavy                                              每格 4
## metal（武器、甲、盾、矿石、锭、枪）                每格 3
## gem / stone（宝石、晶体、石头、盐块）               每格 2
## remedy / food / ammo / keepsake / trinket / valuable   半格一重，向上取整（250：饰物、贵重品顶替符号、珍宝、遗物）
## 其余（木、骨、皮、布、陶、皮包……）                每格 1
## [endcodeblock]
## 161（作者定）：**包不算重** —— 作为包的道具（`is_bag`）一律 0，写死值也不看。
## 公式只是默认值，让新加的道具不填也有一个说得过去的数；名字说它和材质不符的才写死在道具文件里（报告 129 附录 A、137 第二节）
class_name ItemWeight
extends RefCounted

const HEAVY := &"heavy"
const METAL := &"metal"
## 137：石与晶这一档（晶体或石材，任一命中）
const STONE_TAGS: Array[StringName] = [&"gem", &"stone"]
const LIGHT_TAGS: Array[StringName] = [&"remedy", &"food", &"ammo", &"keepsake", &"trinket", &"valuable", &"ticket"]
const PER_CELL_HEAVY := 4
const PER_CELL_METAL := 3
const PER_CELL_STONE := 2
## 记在实例上的重量倍数（大地之神【宝石化】，[member ItemInstance.state]）
const WEIGHT_MULT_KEY := "weight_mult"


static func of(def: ItemDef) -> int:
	if def == null or def.is_bag or not def.haul.is_empty() or Charms.is_charm(def):     # BAG-HAUL-01：搬货器具同包，不算重；CHARM-01：纸符也没有分量
		return 0
	if def.weight > 0:
		return def.weight
	return formula(def)


## 不看写死值的公式值（编辑器、报告对照用）
static func formula(def: ItemDef) -> int:
	if def == null or def.is_bag:
		return 0
	var cells := def.cell_count()
	if def.has_tag(HEAVY):
		return cells * PER_CELL_HEAVY
	if def.has_tag(METAL):
		return cells * PER_CELL_METAL
	for t in STONE_TAGS:
		if def.has_tag(t):
			return cells * PER_CELL_STONE
	for t in LIGHT_TAGS:
		if def.has_tag(t):
			return maxi(1, ceili(cells / 2.0))
	return maxi(1, cells)


## 一块容器里所有东西的重量之和（161：包是 0，所以棋盘上就是不含包）。209：整件在一个包里的乘那个包的 [member ItemDef.bag_weight_mult]
static func total(c: ItemContainer) -> int:
	var sum := 0
	if c == null:
		return sum
	for inst in c.items():
		sum += of_in(inst as ItemInstance, c)
	return sum


## 256（马库斯「操练」）：按标签打折之后的总重 —— [param rules] 是 [member RunContext.weight_pct]（`[{tags, percent}]`），
## 一件命中几条就把那几条的百分数相加（133：乘算相加不相乘）；带 `multiply: true` 的规则（马库斯「行军」）在普通百分数之后相乘。
## 按件算完再求和、最后取整一次。空表 = [method total]
static func total_scaled(c: ItemContainer, rules: Array) -> int:
	if rules.is_empty():
		return total(c)
	var sum := 0.0
	if c == null:
		return 0
	for inst in c.items():
		var item := inst as ItemInstance
		sum += float(of_in(item, c)) * _scale_factor(item.def, rules)
	return roundi(sum)


## 256：这一件按标签打几折（Σ百分数；没命中 0）
static func percent_of(def: ItemDef, rules: Array) -> int:
	var pct := 0
	if def == null:
		return pct
	for r in rules:
		for tag in (r as Dictionary).get("tags", []):
			if def.has_tag(StringName(tag)):
				pct += int((r as Dictionary).get("percent", 0))
				break
	return pct


## 普通规则先相加，multiply 规则再逐条相乘。
static func _scale_factor(def: ItemDef, rules: Array) -> float:
	var additive := 0
	var multiplier := 1.0
	if def == null:
		return multiplier
	for r in rules:
		var rule := r as Dictionary
		var matched := false
		for tag in rule.get("tags", []):
			if def.has_tag(StringName(tag)):
				matched = true
				break
		if not matched:
			continue
		if bool(rule.get("multiply", false)):
			multiplier *= (100.0 + float(int(rule.get("percent", 0)))) / 100.0
		else:
			additive += int(rule.get("percent", 0))
	return (100.0 + float(additive)) / 100.0 * multiplier


## 256：悬浮窗脚注用的这一件的重量（与总重同一套折扣，单件末尾四舍五入）
static func of_in_scaled(inst: ItemInstance, c: ItemContainer, rules: Array) -> int:
	var w := of_in(inst, c)
	if inst == null or rules.is_empty():
		return w
	return roundi(float(w) * _scale_factor(inst.def, rules))


## 209：放在 [param c] 上的这一件有多重 —— 整件在一个包里就乘包的 [member ItemDef.bag_weight_mult]（四舍五入），其余同 [method of]
static func of_in(inst: ItemInstance, c: ItemContainer) -> int:
	if FalseBottom.holds(c, inst, 2):
		return 0     # TECH-NEW-01：二级夹层里的不算
	var w := of(inst.def) + int(inst.state.get(ItemInstance.WEIGHT_ADD_KEY, 0)) + AffixKinds.weight_add(inst) + Cursed.extra_weight(inst)     # 大地之神【提炼】；AFFIX-01【笨重】
	w = LineMarks.weigh(inst, w)     # LINE-01：染过的轻一些
	w *= inst.stack_count()     # 【压缩】的大地结晶：一摞几个
	w += FungusBag.host_weight(inst)     # GARDENER-04：被寄生的包
	w += LoanCase.weight(inst)     # FACTION-01：借来的箱子里封着的，重量不减
	if FoldedGoods.baled(inst):
		w = roundi(w * FoldedGoods.BALE_WEIGHT)     # LINE-01：打成捆的
	if inst.state.has(WEIGHT_MULT_KEY):
		w = roundi(w * float(inst.state[WEIGHT_MULT_KEY]))     # 大地之神【宝石化】：这一件的重量翻倍
	var bag := bag_def_of(inst, c)
	return OddBags.weight_in(c, inst, w if bag == null or bag.bag_weight_mult == 1.0 else roundi(float(w) * bag.bag_weight_mult))     # BAG-PACK-04：棋盘布袋


## 209：这一件整件装在哪个包里（棋盘模式的 [GridInventory]，[method GridInventory.bag_of]）；不在包里 / 不是棋盘返回 null
static func bag_def_of(inst: ItemInstance, c: ItemContainer) -> ItemDef:
	if inst == null or not (c is GridInventory) or not c.has_item(inst.uid):
		return null
	var g := c as GridInventory
	var bag_uid := g.bag_of(inst.uid)
	if bag_uid == GridInventory.EMPTY_UID:
		return null
	var bag := g.get_item(bag_uid)
	return bag.def if bag != null else null
