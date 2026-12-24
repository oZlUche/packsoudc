## 一件物品的编译结果：结算后的属性快照 + 它的规则表。
##
## 原名 Ability。改名是因为它承载的已不止「一个能力」——
## 一件物品可以有多条规则（平时按冷却出手、受击时反击、开局加护甲）。
class_name CompiledItem
extends RefCounted

var source_uid: int = 0
var def_id: StringName = &""
## 132：道具的标签（`on_item_fired.source_tags` 按它筛出手的是哪类件）
var tags: Array[StringName] = []
## 结算后的属性快照。战斗中不再回头读背包。
var stats: StatSet = null
var rules: Array[AbilityRule] = []

## 通过增益／受益格与本物品连结的其他物品 uid，升序去重。
##
## 本作没有「主武器」这种设定，所以「跟着某件东西一起触发」只能靠邻接连结来表达：
## 谁占着我的增益格、谁给我点亮了受益格，编译期就已经知道，
## [OnItemFired] 的 LINKED 来源直接查这张表。
##
## 在编译期算好而不是运行时查棋盘：战斗中背包是冻结的（4.1），
## 而且这样战斗层完全不需要认识 [GridInventory]。
var linked_uids: Array[int] = []

## FLASK-01：屏幕上方挨着的参战道具 uid（只有听上方出手的瓶罐才记，[method FlaskToss.compile_into]）
var above: Array[int] = []

## 108（作者定）：**附加规则**的来源 —— 别人挂到我身上的规则（邻居的增益规则、信仰附魔），与 [member rules] 的下标对齐；
## 自己写的规则没有条目。`{"rule_index": int, "origin": StringName}`，origin = 道具 def id（邻居给的）
## 或 `faith:<id>`（信仰给的）、`forge`（附魔）、`applies`（175 补充五：道具自己的「造成伤害后施加」简写）。规则本身仍平铺在 [member rules] 里，战斗层不用认识它；只给悬浮窗写「← 毒箭」用
var attached: Array[Dictionary] = []

## 175（作者定）：法杖**轮读**的晶石，按顺时针排好（[method BattleCompiler.cycle_order]）。
## `{uid: int, id: StringName（晶石 def id）, type: StringName（它把这一下换成的伤害类型）, damage: int（它给这一下加的伤害，定点）,
## applies: {buff: StringName, stacks: int}（175 补充五：这一下打中后给对手施加的元素；空 = 不施加）}`。
## 只有规则里有 [FireLoaded] 的宿主才这样装：晶石的伤害与换型不再常驻挂在法杖上，轮到它那一下才用；别的供给照旧常驻
var loaded: Array[Dictionary] = []

## 273：威力系数（定点；[member CombatProfile.power_mult]）。[FireLoaded] 的一下整下乘它、向下取整
var power_mult: int = StatMath.ONE
## P04-4（Q66/67，测试配置）：这件出手（自主）后调用哪一件（uid）；0 = 不调用。编译器按棋盘解析（[method BattleCompiler.resolve_calls]）
var calls: int = 0
## P04-4：被调用的那件停掉自主出手（只在被调用时出手）
var stopped: bool = false
## WEAPON-01：命中后把谁的下一次出手提前多少 —— `{uids: Array[int], delta: int（定点）}`；空 = 没有
var push: Dictionary = {}
## MINE-BOSS-03（监工的灯）：开战头 [constant AdjacencyProfile.EARLY] 秒急速加几成（定点）
var early: int = 0
## STAGGER-01：第一次出手往后挪多少（定点）；0 = 照常
var late: int = 0


func is_active() -> bool:
	return not rules.is_empty()


## 粗略 DPS，供玩家拖动物品时实时预估。
## 不考虑触发顺序、消耗与状态效果，只做手感参考。[param with_stats] 给了就按那份属性算（[CombatantSpec] 把开战即上身的
## buff 并进去再问，087：护符的「血怒」这类开战增伤要能在统计里看见）
func estimated_dps(with_stats: StatSet = null) -> float:
	var use := with_stats if with_stats != null else stats
	var total := 0.0
	for rule in rules:
		var r := rule as AbilityRule
		if r.cadence == null:
			continue
		var hz := r.cadence.estimated_hz(use)
		if hz <= 0.0:
			continue
		for effect in r.effects:
			var per_hit := (effect as CombatEffect).estimated_damage(use)
			if effect is FireLoaded and per_hit > 0.0:
				per_hit = loaded_hit(per_hit) * StatMath.to_float(power_mult)     # 273
			total += hz * per_hit
	return total


## 175：轮读的晶石平均每下加多少伤害（没装 = 0）
func loaded_damage() -> float:
	if loaded.is_empty():
		return 0.0
	var sum := 0
	for e in loaded:
		sum += int(e.get("damage", 0)) + int(e.get("true", 0))     # 279：箭的真实伤害那段也算
	return StatMath.to_float(sum) / loaded.size()


## 装着的各捆平均一次出手打多少：[param base] 是弓、杖自己那一下。碎石箭分几下、牵线箭轻一些都算进去（ARROW-01）
func loaded_hit(base: float) -> float:
	if not loaded.any(func(e: Dictionary) -> bool: return e.has("trick")):
		return base + loaded_damage()
	var sum := 0.0
	for e in loaded:
		sum += (base + StatMath.to_float(int(e.get("damage", 0)))) * ArrowTrick.hits_of(e) * StatMath.to_float(ArrowTrick.rate_of(e)) + StatMath.to_float(int(e.get("true", 0)))
	return sum / loaded.size()


func _to_string() -> String:
	return "CompiledItem(%s uid=%d %d 条规则 约 %.1f DPS)" % [
		def_id, source_uid, rules.size(), estimated_dps()
	]
