## MOD-480：真实入口台架。环形图 + ActionClock + MapTravel + 真 ErosionField（不接机制，只设已侵蚀圈数）+ NodeEvents，
## 段位从 RunHooks 的 bracket 钩子来（事实表里没有 bracket 就不接）。一个事件两项：第 0 项带条件 + PassTime 2，第 1 项无条件。
## 每次 choose 都在按同一事实表新建的副本上做，原台架不动。
class_name Mod480Bench
extends RefCounted

const A := preload("res://core/run/mod_480/mod480_axes.gd")
const EID := &"mod480_ranges"

var facts: Dictionary
var specs: Array
var graph: MapGraph
var clock: ActionClock
var travel: MapTravel
var field: ErosionField
var ne: NodeEvents
var node: MapNode
var conds: Array = []
var cfg: Dictionary = {}


static func _cond(spec: Dictionary) -> EventCondition:
	var lo := int(spec.get("min", 0))
	var hi := int(spec.get("max", -1))
	match String(spec.kind):
		"steps":
			var s := StepsWithin.new()
			s.min_steps = lo
			s.max_steps = hi
			return s
		"bracket":
			var b := BracketWithin.new()
			b.min_bracket = lo
			b.max_bracket = hi
			return b
	var e := ErosionDepthWithin.new()
	e.min_depth = lo
	e.max_depth = hi
	return e


## facts.node：0 = 出生点的第一个邻点，1 = 第二个（换节点后重取用）
static func make(p_facts: Dictionary, p_specs: Array, raw: Variant = {}) -> Mod480Bench:
	var b := Mod480Bench.new()
	b.cfg = Mod480Keys.resolve(raw)
	b.facts = p_facts.duplicate(true)
	b.specs = p_specs.duplicate(true)
	b.graph = RingMapGenerator.new().generate(RingMapConfig.sample(5), 3)
	var entry: int = b.graph.entry_ids[0]
	var nbs: Array = b.graph.neighbors(entry)
	b.node = b.graph.get_node(int(nbs[int(p_facts.get("node", 0)) % nbs.size()]))
	b.node.erosion_band = int(p_facts.get("band", 0))
	b.clock = ActionClock.new(int(p_facts.get("steps", 0)))
	b.travel = MapTravel.new(b.graph, b.clock)
	b.field = ErosionField.new()
	b.field.eroded_bands = int(p_facts.get("eroded", -1))
	b.travel.erosion = b.field
	b.travel.start_at(entry)
	b.ne = NodeEvents.new(b.graph)
	b.ne.bind(b.travel)
	if p_facts.has("bracket"):
		var v := int(p_facts.bracket)
		b.ne.hooks.register(&"bracket", func() -> int: return v)
	var def := EventDef.new()
	def.id = EID
	def.title = String(EID)
	var o0 := EventOption.new()
	o0.label = "go"
	for s in p_specs:
		var c := _cond(s)
		b.conds.append(c)
		o0.requires.append(c)
	var wait := PassTime.new()
	wait.actions = 2
	o0.outcomes.append(wait)
	var o1 := EventOption.new()
	o1.label = "leave"
	def.options.append(o0)
	def.options.append(o1)
	b.ne.event_defs[EID] = def
	b.ne.set_pending(b.node, def, &"event")
	return b


## 宿主：每条 check、option_state(0)
func host() -> Dictionary:
	var ctx: EventContext = ne.call("_event_ctx", node)
	var checks: Array = conds.map(func(c: EventCondition) -> bool: return c.check(ctx))
	var st := ne.option_state(0)
	return {"steps": ctx.steps, "bracket": ctx.hooks.bracket(), "depth": ctx.depth_at(ctx.node), "checks": checks, "ok": st.ok, "why": st.why}


## 独立账：现值、合法范围、每条、首条失败原因；明细关时为空
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	var checks: Array = specs.map(func(s: Dictionary) -> bool: return A.passes(s, facts))
	var i := A.first_fail(specs, facts)
	return {"steps": A.value("steps", facts), "bracket": A.value("bracket", facts), "depth": A.depth(facts),
		"ranges": specs.map(func(s: Dictionary) -> String: return A.range_of(s)), "checks": checks,
		"ok": i < 0, "why": "" if i < 0 else (conds[i] as EventCondition).describe()}


## 在副本上选第 i 项：{ret, before, after, pending}
func choose_copy(i: int) -> Dictionary:
	var c := Mod480Bench.make(facts, specs, {Mod480Keys.KEY: bool(cfg.on)})
	var before := c.clock.total
	var ret := c.ne.choose(i)
	return {"ret": ret, "before": before, "after": c.clock.total, "pending": not c.ne.pending.is_empty()}
