## MOD-487：真实入口台架。环形图 + ActionClock + MapTravel + NodeEvents；一个事件第 0 项按规格装可记录的条件与后果，第 1 项无条件。
## 对照 locked_reason、option_state 与副本 choose（每次 choose 在按同一规格新建的副本上做）。明细关时不出独立判定。
class_name Mod487Bench
extends RefCounted

const P := preload("res://core/run/mod_487/mod487_probe.gd")
const EID := &"mod487_lock"

var cfg: Dictionary
var spec: Dictionary
var trail: Array = []
var ne: NodeEvents
var node: MapNode
var clock: ActionClock
var opt: EventOption


static func make(p_spec: Dictionary, raw: Variant = {}) -> Mod487Bench:
	var b := Mod487Bench.new()
	b.cfg = Mod487Keys.resolve(raw)
	b.spec = p_spec.duplicate(true)
	var g := RingMapGenerator.new().generate(RingMapConfig.sample(5), 3)
	var entry: int = g.entry_ids[0]
	b.node = g.get_node(int(g.neighbors(entry)[0]))
	b.clock = ActionClock.new(0)
	var travel := MapTravel.new(g, b.clock)
	travel.start_at(entry)
	b.ne = NodeEvents.new(g)
	b.ne.bind(travel)
	var def := EventDef.new()
	def.id = EID
	def.title = String(EID)
	b.opt = P.option(p_spec, b.trail)
	if p_spec.has("labels"):
		b.opt.label = String(p_spec.label)
		b.opt.labels = p_spec.labels
		b.opt.hint_when_hidden = String(p_spec.hint)
		b.opt.hints_when_hidden = p_spec.hints
	var free := EventOption.new()
	free.label = "leave"
	def.options.append(b.opt)
	def.options.append(free)
	b.ne.event_defs[EID] = def
	b.ne.set_pending(b.node, def, &"event")
	b.trail.clear()     # set_pending 冻结奖励时不查条件；清掉以防万一
	return b


## 宿主：option_state(i) 与这一问的查询先后
func state(i: int) -> Dictionary:
	trail.clear()
	var st := ne.option_state(i)
	return {"ok": st.ok, "why": st.why, "order": trail.duplicate()}


## 独立判定；明细关为空
func own() -> Dictionary:
	return P.expect(spec) if bool(cfg.on) else {}


## 副本上选第 i 项：返回值、查询与执行先后、事件是否还挂着
func choose_copy(i: int) -> Dictionary:
	var c := Mod487Bench.make(spec, {Mod487Keys.KEY: bool(cfg.on)})
	c.trail.clear()
	var ret := c.ne.choose(i)
	return {"ret": ret, "order": c.trail.duplicate(), "pending": not c.ne.pending.is_empty(), "steps": c.clock.total}
