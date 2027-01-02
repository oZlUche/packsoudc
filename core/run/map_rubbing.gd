## RUBBING-01 旧地图册（docs/plans/2026-12-23-camp-facilities.md 第三节）：撤离后把刚走过的路拓下来，下次进同一张图时用掉它。
##
## - 形状（点、路、危险区、撤离点、首领的位置）和生成时一样；上次走过的点保留类型，随机点走出来是什么就是什么。
## - 没走过的点在**同一危险档、同一片**里重新分配类型，普通点再各抽一次，都照样过生成器自己的规则。货物、敌人、事件、首领是谁都按新种子来。
## - 图里自己的规则（根须、水位、寒意）、路上改过的路都不拓：底子是按那一局的种子重新生成的，不是局里那张。
## - 每张图留一份，规模和难度要一致；用过就没了，用拓本开的那一局不能再拓。
## 两样都记在 `commissions.perks`：[constant BOOK] = 图 → 拓本，[constant OFFER] = 刚走完、还没拓的那一份。
class_name MapRubbing
extends RefCounted

const FACTION := &"cartographers"
const EFFECT := &"map_rubbing"
const COST := 45
## 开局输入（[member RunState.module_inputs]）：这一局用的拓本
const INPUT := &"map_rubbing"
const BOOK := "rubbings"
const OFFER := "rub_offer"
## 用拓本开的那张图的记号（`layout_meta`，跟图存档）；走过的点的记号（`layout`）
const USED := "rubbed"
const WALKED := "rubbed"
## 走过的点能保留的类型；别的（路上临时变出来的）按生成时的算
const KEEPS: Array[StringName] = [&"battle", &"elite", &"event", &"search", &"shop", &"rest", &"chest", &"random", &"junction"]
## 不重新分配的点
const FIXED: Array[StringName] = [&"core", &"extract", &"junction", &"spawn"]
## 可以直接改抽的普通点
const COMMON: Array[StringName] = [&"battle", &"search", &"event", &"random"]
## 跟着类型走的内容键
const KIND_KEYS: Array[String] = ["search_kind", ResourceNodes.EXCLUDE]


static func open(meta: MetaState) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), EFFECT)


#region 拓
## 这一局走完能拓下来的那一份；不能拓 = 空
static func take(run: RunState) -> Dictionary:
	if run == null or run.map == null or run.travel == null or run.chapter == null or run.map.layout_meta.has(USED):
		return {}
	var src := run.chapter.map_source
	if src == null or src.mode != MapSource.Mode.RANDOM:
		return {}
	var base := _pristine(run, src)
	if base == null:
		return {}
	var walked: Array = []
	for id: int in base.node_ids():
		if run.travel.arrivals.has(id):
			walked.append(id)
			_keep_type(base.get_node(id), run.map.get_node(id), base.entry_ids.has(id))
	var d := base.to_dict()
	for n: Dictionary in d["nodes"]:
		n.erase("state")
		n.erase("content_seed")
		if (n["content"] as Dictionary).is_empty():
			n.erase("content")
	var rub := {"chapter": String(run.chapter.id), "scale": String(run.map_scale), "difficulty": String(run.difficulty_id), "walked": walked, "map": d}
	if run.difficulty_id == Pact.ID and run.difficulty != null:
		rub["pact"] = run.difficulty.pact.duplicate()     # 466：契约难度都叫 pact，同不同看选择
	return rub


## 那一局生成时的图：第一份、第二份底图各试一次，对得上的那张
static func _pristine(run: RunState, src: MapSource) -> MapGraph:
	for second: bool in [false, true]:
		var g := src.resolve(AtlasPerks.seed_of(run.run_seed, second), run.map_scale)
		if g != null and _same_shape(g, run.map):
			return g
	return null


static func _same_shape(a: MapGraph, b: MapGraph) -> bool:
	if a.node_ids() != b.node_ids():
		return false
	for id: int in a.node_ids():
		for k in ["ring", "slot", "order", "row", "col"]:
			if int(a.get_node(id).layout.get(k, -1)) != int(b.get_node(id).layout.get(k, -1)):
				return false
	return true


static func _keep_type(to: MapNode, seen: MapNode, entry: bool) -> void:
	var type := NodeEvents.effective_type(seen)
	if entry or to.type in [&"core", &"extract", &"spawn"] or not KEEPS.has(type) or type == to.type:
		return
	to.type = type
	to.content = {}
	for k in KIND_KEYS:
		if type == &"search" and seen.content.has(k):
			to.content[k] = seen.content[k]


## 走完一局：能拓的留着等拓，不能拓就把上一份划掉
static func settle(meta: MetaState, run: RunState, extracted: bool) -> void:
	if meta == null:
		return
	meta.commissions.perks.erase(OFFER)
	var got := take(run) if extracted and open(meta) else {}
	if not got.is_empty():
		meta.commissions.perks[OFFER] = got


static func offer(meta: MetaState) -> Dictionary:
	return meta.commissions.perks.get(OFFER, {}) if open(meta) else {}


## 花钱拓下来，同一张图的旧拓本盖掉。返回拓没拓成
static func buy(meta: MetaState) -> bool:
	var got := offer(meta)
	if got.is_empty() or not meta.spend_funds(COST):
		return false
	var book: Dictionary = meta.commissions.perks.get_or_add(BOOK, {})
	book[String(got["chapter"])] = got
	meta.commissions.perks.erase(OFFER)
	return true
#endregion


#region 用
static func of(meta: MetaState, chapter: ChapterDef) -> Dictionary:
	return (meta.commissions.perks.get(BOOK, {}) as Dictionary).get(String(chapter.id), {}) if meta != null and chapter != null else {}


## 这一趟用不了的原因（空 = 能用）
static func why(rub: Dictionary, scale: StringName, difficulty: DifficultyDef, hired: Array[StringName]) -> String:
	if rub.is_empty():
		return UiText.t("rub.none")
	if String(rub["scale"]) != String(scale):
		return UiText.t("rub.scale")
	if not _same_difficulty(rub, difficulty):
		return UiText.t("rub.difficulty")
	if hired.has(FACTION):
		return UiText.t("rub.surveyor")
	return ""


## 466：契约难度要铜板选择一样才算同一难度；老拓本记的进阶 N 按对应的选择比
static func _same_difficulty(rub: Dictionary, difficulty: DifficultyDef) -> bool:
	var was := String(rub["difficulty"])
	if difficulty == null or difficulty.id != Pact.ID:
		return was == (String(difficulty.id) if difficulty != null else "")
	var sel := Pact.clean(rub.get("pact", {}))
	if was.begins_with("ascension_"):
		sel = Pact.legacy(int(was.trim_prefix("ascension_")))
	return sel == Pact.clean(difficulty.pact)


## 用掉：从册子里撕下来
static func spend(meta: MetaState, chapter: ChapterDef) -> void:
	var book: Dictionary = meta.commissions.perks.get(BOOK, {})
	book.erase(String(chapter.id))
	if book.is_empty():
		meta.commissions.perks.erase(BOOK)


## 按拓本铺出这一局的图。同一个种子铺几次都一样
static func build(rub: Dictionary, src: MapSource, p_seed: int) -> MapGraph:
	var g := MapGraph.from_dict(rub["map"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rubbing:%d" % p_seed)
	var walked := {}
	for id in rub["walked"]:
		walked[int(id)] = true
	_retype(g, src, walked, rng)
	for id: int in g.node_ids():
		var n := g.get_node(id)
		n.content_seed = hash("rubbing:%d:%d" % [p_seed, id])
		if walked.has(id):
			n.layout[WALKED] = true
	g.layout_meta[USED] = true
	return g


## 没走过的点两两换类型：同一危险档、同一片里才换，换完没多犯规则才算数
static func _retype(g: MapGraph, src: MapSource, walked: Dictionary, rng: RandomNumberGenerator) -> void:
	var gen := MapGeneratorRegistry.create(src.generator_id)
	var groups := {}
	for id: int in g.node_ids():
		var n := g.get_node(id)
		if walked.has(id) or g.entry_ids.has(id) or g.goal_ids.has(id) or FIXED.has(n.type) or n.layout.has("fixed"):
			continue
		var key := [n.danger, n.zone, n.produce]     # 产物不同 = 不是同一片（各环、两岸、颈部、各块空地）
		(groups.get_or_add(key, []) as Array).append(id)
	var broken := _broken(gen, g)
	for key in groups:
		var ids: Array = groups[key]
		for i in ids.size() * 2:     # 小图规则紧，一遍常换不动
			var a := g.get_node(ids[i % ids.size()])
			var b := g.get_node(ids[rng.randi_range(0, ids.size() - 1)])
			if a == b or (a.type == b.type and a.content == b.content):
				continue
			_swap(a, b)
			var now := _broken(gen, g)
			if now > broken:
				_swap(a, b)
			else:
				broken = now
	# 普通点再各抽一次：照这张图上普通点原来的多少来抽，整体的比例不跑偏
	var common: Array[int] = []
	var pool: Array[StringName] = []
	for id: int in g.node_ids():
		var n := g.get_node(id)
		if COMMON.has(n.type) and n.content.is_empty() and not g.entry_ids.has(id):
			pool.append(n.type)
			if not walked.has(id) and not n.layout.has("fixed"):
				common.append(id)
	for id in common:
		var n := g.get_node(id)
		var was := n.type
		n.type = pool[rng.randi_range(0, pool.size() - 1)]
		var now := _broken(gen, g)
		if now > broken:
			n.type = was
		else:
			broken = now


static func _broken(gen: MapGenerator, g: MapGraph) -> int:
	var v := MapValidation.new()
	gen.validate(g, v)
	var n := 0
	for k in v.tally():
		n += int(v.tally()[k])
	return n


static func _swap(a: MapNode, b: MapNode) -> void:
	var type := a.type
	var content := a.content
	a.type = b.type
	a.content = b.content
	b.type = type
	b.content = content
#endregion
