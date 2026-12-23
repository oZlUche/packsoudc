## MAP05-B：章节的寒意规则（[member ChapterDef.chill_rule]）。没写 = 这一章没有寒意，也没有火堆。
## 只有数与名单，局内的状态在 [ChillModule]
class_name ChillRule
extends Resource

## 每走几步升 1 级（一段路算一步；战斗、搜索、点火、传送不算）
@export var steps_per_level: int = 3
## 最高几级。满级以后再要升，改扣 [member vitality_cost] 点体力
@export var max_level: int = 5
@export var vitality_cost: int = 1
## 开战时每级给自己几层【寒冷】
@export var stacks_per_level: int = 2
## 火堆棋盘几格大
@export var fire_size: Vector2i = Vector2i(3, 2)
## 每占几格降 1 级（不够的零头也按 1 级算）
@export var cells_per_level: int = 2
## 点一次火花几点行动钟，和放了几件无关
@export var fire_cost: int = 1
## 能烧的材质：带 `material` 标签、材质在这里的都能烧
@export var fuel_materials: Array[String] = ["wood", "cloth"]
## 点名能烧的（不带 `material` 标签的贵重物）
@export var fuel_items: Array[StringName] = []
## 每件固定降几级的（道具 id → 级数），不看格数；写了就能烧
@export var fixed_fuel: Dictionary = {}


## 这种东西能不能烧（只看定义；这一件能不能放进去看 [method ChillModule.why_not]）
func burns(def: ItemDef) -> bool:
	if def == null:
		return false
	return fixed_levels(def) > 0 or def.id in fuel_items or (def.tags.has(&"material") and def.material in fuel_materials)


## 每件固定降几级；不是固定的返回 0
func fixed_levels(def: ItemDef) -> int:
	return maxi(0, int(fixed_fuel.get(String(def.id), fixed_fuel.get(def.id, 0))))


## 这一堆一共能降几级：固定的按件加，其余的格数合起来算
func levels_of(fuel: Array) -> int:
	var fixed := 0
	var cells := 0
	for f in fuel:
		var inst := f as ItemInstance
		var each := fixed_levels(inst.def)
		if each > 0:
			fixed += each * inst.stack_count()
		else:
			cells += ItemVolume.cells_of(inst.def) * inst.stack_count()
	return fixed + ceili(float(cells) / maxi(1, cells_per_level))


## 沿路走过 [param kinds] 这几个点（按顺序，每个点的类型）之后的寒意。预览与真走同一套算法。
## [param spare]：`func(nth: int) -> bool`，要升级时先问一声能不能抵掉（手炉）；没有就不问。
## 返回 {level, steps, vitality}：几级、攒了几步、扣几点体力
func walk(level: int, steps: int, kinds: Array, spare: Callable = Callable()) -> Dictionary:
	var vitality := 0
	var asked := 0
	for kind in kinds:
		if StringName(kind) == &"rest":
			level = 0
			steps = 0
			continue
		steps += 1
		if steps < maxi(1, steps_per_level):
			continue
		steps = 0
		if spare.is_valid() and bool(spare.call(asked)):
			asked += 1
		elif level < max_level:
			level += 1
		else:
			vitality += vitality_cost
	return {"level": level, "steps": steps, "vitality": vitality}
