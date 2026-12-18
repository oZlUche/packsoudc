## MOD-128：原侵蚀场的同形外壳。推进与结算的算法、效果构件、随机数全是 [ErosionField] 原样；
## 只把 [method on_action]（行动推进）与 [method settle]（落点效果）各交给 [Mod128Erosion] 先过闸、记收据。
## MapTravel 每步、原地耗时都动态调 travel.erosion，换成本壳即全部经过闸门。
class_name Mod128Field
extends ErosionField

var gate: RefCounted = null


## 用原侵蚀场的存档复制一份外壳（同一局、同一份机制；原对象不再使用）
static func adopt(p_run: RunState, p_gate: RefCounted) -> Mod128Field:
	if p_run == null or p_run.travel == null or p_run.travel.erosion == null:
		return null
	var old := p_run.travel.erosion
	if old is Mod128Field:
		(old as Mod128Field).gate = p_gate
		return old
	var f := Mod128Field.new()
	f.setup(p_run, old.mechanic)
	f.restore(old.to_dict())
	f.gate = p_gate
	p_run.travel.erosion = f
	return f


func on_action(clock: ActionClock, graph: MapGraph) -> void:
	if gate == null:
		super.on_action(clock, graph)
		return
	if not gate.call(&"act_begin", clock.total):
		return
	super.on_action(clock, graph)
	gate.call(&"act_finish")


func settle(node: MapNode, entered: bool = true) -> void:
	if gate == null:
		super.settle(node, entered)
		return
	if not gate.call(&"settle_begin", node, entered):
		return
	super.settle(node, entered)
	gate.call(&"settle_finish")
