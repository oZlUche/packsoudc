## MOD-06：按冻结的开关给出规则副本（不动共用的那份资源）。
##
## 随机点的权重表去掉关掉的类型（不占抽取权重）；事件关了不配事件、不配组；试炼不在这里（见 [Mod06Run]）；
## 搜索风险关了遭遇曲线全 0，但每搜一次的那一掷照旧（同一条随机流，翻到的东西与开着时逐次一致）；
## 精英箱关了掉落规则的精英稀有度为 -1。没有可去掉的就原样返回同一个对象。
class_name Mod06RulesView
extends RefCounted


static func node_rules(rules: NodeRules, cfg: Mod06Config) -> NodeRules:
	if rules == null or cfg == null:
		return rules
	var copy := rules.duplicate(false) as NodeRules
	var weights := rules.random_weights.duplicate()
	for t in random_exclude(cfg):
		weights.erase(String(t))
		weights.erase(StringName(t))
	copy.random_weights = weights
	if not cfg.on(Mod06Keys.EVENTS):
		copy.events_by_type = {}
		copy.event_groups = {}
		copy.event_max_per_map = {}
	if rules.search != null and not cfg.on(Mod06Keys.SEARCH_RISK):
		var sr := rules.search.duplicate(false) as SearchRules
		var curve: Array[float] = []
		for p in rules.search.encounter_curve:
			curve.append(0.0)
		sr.encounter_curve = curve
		copy.search = sr
	if not cfg.on(Mod06Keys.CHEST):
		copy.chest = null
	return copy


## 随机点揭开时不许揭成的类型
static func random_exclude(cfg: Mod06Config) -> Array[StringName]:
	var out: Array[StringName] = []
	for type in [&"search", &"event", &"chest", &"shop"]:
		var key := Mod06Keys.key_of_type(type)
		if key != &"" and not cfg.on(key):
			out.append(type)
	return out


static func drop_rule(rule: DropRule, cfg: Mod06Config) -> DropRule:
	if rule == null or cfg == null or cfg.on(Mod06Keys.ELITE_CHEST):
		return rule
	var copy := rule.duplicate(false) as DropRule
	copy.elite_rarity = -1
	return copy
