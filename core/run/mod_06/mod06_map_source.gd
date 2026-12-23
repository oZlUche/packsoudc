## MOD-06 建图前：包住章节原来的 [MapSource]，拿到图后、任何落点之前把关掉的类型改成过路点。
##
## 过路点 = 类型改为 junction（结构点，类型分配、事件、宝箱、敌人都不碰它；踩上去只记到过），
## 原类型与原因记在 `content["mod06_off"]`。拓扑、点号、内容种子不动，原图可达性不变。
## 宝箱点在 [ChestPlacer] 之前就改掉，所以关箱不抽箱池。改不改由 [Mod06Config] 决定，自身不掷随机数。
class_name Mod06MapSource
extends MapSource

const OFF_KEY := "mod06_off"
## 改成过路点时一并清掉的内容（那项玩法写进点里的东西）
const CLEAR := ["search_kind", Mod06MapSource.RESOURCE_KEY, "chest", "event", "event_group", "shop"]
const RESOURCE_KEY := "resource_kinds"

var inner: MapSource = null
var cfg: Mod06Config = null
## 章节的节点规则（认稀有种类用；没有就不摘）
var rules: NodeRules = null
## 最近一次 [method resolve] 改了哪些点：[{id, type, key, reason}]
var edits: Array = []


static func wrap(p_inner: MapSource, p_cfg: Mod06Config) -> Mod06MapSource:
	var s := Mod06MapSource.new()
	s.inner = p_inner
	s.cfg = p_cfg
	if p_inner != null:
		s.mode = p_inner.mode
		s.generator_id = p_inner.generator_id
		s.generator_config = p_inner.generator_config
		s.preset_path = p_inner.preset_path
		s.reroll_content_seeds = p_inner.reroll_content_seeds
	return s


func resolve(run_seed: int, scale_id: StringName = &"") -> MapGraph:
	edits = []
	if inner == null:
		last_error = "no inner source"
		return null
	var g := inner.resolve(run_seed, scale_id)
	last_error = inner.last_error
	if g == null or cfg == null:
		return g
	for id in g.node_ids():
		var node := g.get_node(id)
		var key := Mod06Keys.key_of_type(node.type)
		if key != &"" and not cfg.on(key):
			pass_through(node, key, String(cfg.reasons.get(key, "disabled")))
			edits.append({"id": id, "type": String(node.content[OFF_KEY]["type"]), "key": String(key)})
	if not cfg.on(Mod06Keys.RARE):
		var rare := RareNodes.rare_kinds(rules)
		for id in g.node_ids():
			var node := g.get_node(id)
			if rare.has(String(node.content.get("search_kind", ""))):
				node.content.erase("search_kind")
				edits.append({"id": id, "type": String(node.type), "key": String(Mod06Keys.RARE)})
	return g


static func pass_through(node: MapNode, key: StringName, reason: String) -> void:
	if node == null or node.content.has(OFF_KEY):
		return
	node.content[OFF_KEY] = {"type": String(node.type), "key": String(key), "reason": reason}
	for k in CLEAR:
		node.content.erase(k)
	node.type = &"junction"


static func is_pass_through(node: MapNode) -> bool:
	return node != null and node.content.get(OFF_KEY) is Dictionary


## 这个过路点原来是什么类型（不是过路点返回空）
static func original_type(node: MapNode) -> StringName:
	return StringName(String((node.content.get(OFF_KEY, {}) as Dictionary).get("type", ""))) if is_pass_through(node) else &""
