## 342 B3：地图协会的材料倾向 —— 这一局那一系的材料更容易出。
## 作者 2026-11-28：每局随机给 [constant OFFERS] 种倾向（[method offers]，按这一局的种子定），玩家在出征第三屏挑一种生效，或者都不选。
## 作者 2026-12-05：倾向改成**这张图已有的材料点种类**（矿脉 / 林地 / 遗骸 / 符文堆）里挑，挑了之后图上这种材料点多出 [constant EXTRA_NODES] 处（[method extra_nodes]）。
##
## 生效后三处变化：
## 1. 图上：这种材料点多出 [constant EXTRA_NODES] 处（[method extra_nodes]：生成器在这一章配置了这一种的环 / 段里多放）。
## 2. 普通搜索：只在材料类之内重分权重（[method apply]）：这种材料点的那几系乘 [constant MULT]，其他保持 1，
##    再按稀有度逐档缩放回原来的总权重 —— 材料总出现率、每档稀有度的份额、件数都不变。
## 3. 对口的材料点（这一类的标签和倾向有交集，见 [method matches_kind]）：每搜一次多给 [constant NODE_EXTRA] 件这一系的材料。
## 敌人、首领保底、宝箱、商店、事件奖励不走这条路。
## 初值 ×3 / +1 / +2 处（作者可再调）
class_name MaterialBias
extends RefCounted

const NONE := &""
## 倾向 = 材料点种类（节点的 `content.search_kind`）→ 认哪些标签（[method SearchSession.in_kind]；同节点规则 `search_kinds` 的标签）
const DIRECTIONS := {
	&"mine": [&"mineral"],
	&"grove": [&"plant", &"beast_part"],
	&"remains": [&"crafted"],
	&"runes": [&"crystal", &"magic"],
}
## 作者 12-05 以前的倾向是材料系，老局内存档里读到就换成对口的材料点种类
const LEGACY := {&"mineral": &"mine", &"plant": &"grove", &"beast": &"grove", &"crafted": &"remains", &"magic": &"runes"}
## 选项的先后（无倾向在最前）
const ORDER: Array[StringName] = [NONE, &"mine", &"grove", &"remains", &"runes"]
const MULT := 3.0
## 作者 12-05：挑了的那种材料点，图上多出几处
const EXTRA_NODES := 2
## 对口材料点每搜一次多给几件倾向那一系的材料
const NODE_EXTRA := 1
## 每局给几种倾向可挑
const OFFERS := 3
## 不能选的原因（字表键 `bias.why_<原因>`）
const WHY_EMPTY := "empty"
const WHY_ALL := "all"


## 认得的倾向原样返回；12-05 以前的材料系换成对口的种类；别的 = 无倾向
static func normalize(dir: StringName) -> StringName:
	if DIRECTIONS.has(dir):
		return dir
	return LEGACY.get(dir, NONE)


static func tags_of(dir: StringName) -> Array:
	return DIRECTIONS.get(dir, [])


static func is_target(d: ItemDef, dir: StringName) -> bool:
	return dir != NONE and SearchSession.in_kind(d, tags_of(dir))


## 材料点那一类（[param kind_tags]）和倾向（[param bias_tags]）对不对口：标签有交集
static func matches_kind(kind_tags: Array, bias_tags: Array) -> bool:
	for tag in bias_tags:
		if kind_tags.has(tag):
			return true
	return false


## 按方向重分权重（原地改 [param weights]）：材料类里目标系乘 [param mult]，再逐档稀有度缩放回原来的和
static func apply(cands: Array[StringName], weights: Array[float], items: ItemDatabase, tags: Array, mult: float) -> void:
	if tags.is_empty() or is_equal_approx(mult, 1.0) or items == null:
		return
	var before := {}
	var after := {}
	var scaled: Array[float] = weights.duplicate()
	for j in cands.size():
		var d := items.get_def(cands[j])
		if d == null or not SearchSession.is_material(d):
			continue
		before[d.rarity] = float(before.get(d.rarity, 0.0)) + weights[j]
		if SearchSession.in_kind(d, tags):
			scaled[j] = weights[j] * mult
		after[d.rarity] = float(after.get(d.rarity, 0.0)) + scaled[j]
	for j in cands.size():
		var d := items.get_def(cands[j])
		if d == null or not SearchSession.is_material(d):
			continue
		var a := float(after.get(d.rarity, 0.0))
		if a > 0.0:
			weights[j] = scaled[j] * float(before[d.rarity]) / a


## 这一章能不能选 [param dir]：空串 = 能；否则是原因（这一章普通搜索里没有这一系的材料、或材料全是这一系）
static func why_not(dir: StringName, rules: SearchRules, items: ItemDatabase) -> String:
	if dir == NONE:
		return ""
	if rules == null or items == null:
		return WHY_EMPTY
	var hit := 0
	var miss := 0
	for id in SearchSession.candidates(rules, items):
		var d := items.get_def(id)
		if not SearchSession.is_material(d):
			continue
		if is_target(d, dir):
			hit += 1
		else:
			miss += 1
	if hit == 0:
		return WHY_EMPTY
	return WHY_ALL if miss == 0 else ""


## 作者 11-28：这一局给哪几种倾向（[param dirs] 是这一章能选的方向，不含无倾向）：按种子随机挑 [constant OFFERS] 种、各不相同，
## 按 [constant ORDER] 的先后排；能选的不够就全给
static func offers(dirs: Array, p_seed: int) -> Array[StringName]:
	var pool: Array = dirs.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:material_offers" % p_seed)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array[StringName] = []
	for dir in ORDER:
		if pool.slice(0, OFFERS).has(dir):
			out.append(dir)
	return out



## 作者 12-05：挑了 [param kind] 这一局多出的材料点 —— 返回 `{"map": {种类: 个数}, "rare": {种类: 个数}}`：
## 都交给地图生成器（[method MapSource.resolve] 的 extra_nodes：在这一章配置了这一种的环 / 段里多放，照生成器的落点规矩）；
## 稀有类（414 符文堆，按难度掷名额）另外在掷完名额后多留这么多（[method RareNodes.roll] 的 bonus），多放的候选就是给它留的
static func extra_nodes(kind: StringName, rules: NodeRules, count: int = EXTRA_NODES) -> Dictionary:
	var out := {"map": {}, "rare": {}}
	if not DIRECTIONS.has(kind) or count <= 0:
		return out
	(out["map"] as Dictionary)[String(kind)] = count
	if rules != null and RareNodes.rare_kinds(rules).has(String(kind)):
		(out["rare"] as Dictionary)[String(kind)] = count
	return out
