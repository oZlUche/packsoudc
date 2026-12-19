## MOD-494：真实入口台架。独立 MetaState + 真实科技定义（data/techs/market、smithy），按 tech_levels 走 TechService.derive；
## 事件（环形图 + NodeEvents，ne.meta 挂这份局外）第 0 项要 FacilityAtLeast(facility, level)，第 1 项无条件。
## 独立账只读 tech_levels 与科技定义里的 facility 字段，自己算派生级（0 级 = 基础 1 级，k 级 = 1 + k），不调 facility_level。
class_name Mod494Bench
extends RefCounted

const BASE := 1
const EID := &"mod494_facility"

var cfg: Dictionary
var meta: MetaState = null
var defs: Array = []
var ne: NodeEvents
var cond: FacilityAtLeast


static func tech_defs() -> Array:
	return [load("res://data/techs/market.tres"), load("res://data/techs/smithy.tres")]


## with_meta = false：事件上下文没有局外
static func make(facility: StringName, level: int, raw: Variant = {}, with_meta: bool = true) -> Mod494Bench:
	var b := Mod494Bench.new()
	b.cfg = Mod494Keys.resolve(raw)
	b.defs = tech_defs()
	if with_meta:
		b.meta = MetaState.new()
		TechService.derive(b.meta, b.defs)
	var g := RingMapGenerator.new().generate(RingMapConfig.sample(5), 3)
	var entry: int = g.entry_ids[0]
	var node := g.get_node(int(g.neighbors(entry)[0]))
	var travel := MapTravel.new(g, ActionClock.new(0))
	travel.start_at(entry)
	b.ne = NodeEvents.new(g)
	b.ne.bind(travel)
	b.ne.meta = b.meta
	b.cond = FacilityAtLeast.new()
	b.cond.facility = facility
	b.cond.level = level
	var def := EventDef.new()
	def.id = EID
	def.title = String(EID)
	var o0 := EventOption.new()
	o0.label = "o"
	o0.requires.append(b.cond)
	var o1 := EventOption.new()
	o1.label = "leave"
	def.options.append(o0)
	def.options.append(o1)
	b.ne.event_defs[EID] = def
	b.ne.set_pending(node, def, &"event")
	return b


## 把某项科技设到 k 级并重建派生值（TechService.derive，与读档 / 开发区改级同一条路）
func set_tech(id: String, k: int) -> void:
	if k > 0:
		meta.tech_levels[id] = k
	else:
		meta.tech_levels.erase(id)
	TechService.derive(meta, defs)


func host() -> Dictionary:
	var st := ne.option_state(0)
	return {"ok": st.ok, "why": st.why,
		"market": meta.facility_level(&"market") if meta != null else -1,
		"smithy": meta.facility_level(&"smithy") if meta != null else -1,
		"asked": meta.facility_level(cond.facility) if meta != null else -1,
		"derived": meta.facility_levels.duplicate() if meta != null else {}}


## 独立账：每间铺子的基础级、科技级、派生级；门槛比较；明细关为空
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	var shops := {}
	if meta != null:
		for d in defs:
			var td := d as TechDef
			var shop := String(td.effect.get("facility"))
			var k := int(meta.tech_levels.get(String(td.id), 0))
			shops[shop] = {"base": BASE, "tech": k, "level": BASE + maxi(0, k)}
	var asked := String(cond.facility)
	var lv: int = int((shops.get(asked, {}) as Dictionary).get("level", BASE)) if meta != null else -1
	return {"shops": shops, "asked": lv, "ok": meta != null and lv >= cond.level}
