## 一种格阵形态的描述（第 8 阶段 8-2，报告 078）：几层、每层哪些格子能放点、哪几层是「只许直上」的平行线段、
## 终点那一层放什么（核心、撤离点……）、画的时候层是竖着叠还是横着排。
##
## 沙漏（[HourglassMapGenerator]）与塔（[TowerMapGenerator]）都是**分层的格阵**：从出生的那一层一层层走向终点那一层，
## 每层若干格。它们的差别只在形状 —— 每层有哪些格、哪几层不许横着走、终点是什么。所以形状单独描述，铺点、连边、断边、
## 定类型、校验都在 [LatticeMapGenerator] 里只写一遍。**本类不是内容**：它由配置算出来，不进管线。
class_name LatticeShape
extends RefCounted

const VERTICAL := &"vertical"
const HORIZONTAL := &"horizontal"

## 写进图的 layout_kind（= 生成器 id，编辑器靠它找校验者与布局）
var kind: StringName = &""
## 层怎么画：vertical = 出生那层在底、往上叠（塔）；horizontal = 出生那层在左、往右排（横置的沙漏）
var orientation: StringName = VERTICAL
## 总列数（最宽的那一层）。格子的 col 都是这个坐标系里的绝对列，布局按它画
var cols: int = 0
## 每层一条：{"cols": Array[int] 能放点的列, "lateral": bool 同层能不能连, "straight": bool 只许直上直下, "fill": float 填几成}
var rows: Array[Dictionary] = []
## 终点：最后一层的 列 → 类型（core / extract……）。可以有好几个（对侧一排撤离点），也可以没有核心（BOSS 不是必须）
var goals: Dictionary = {}
var entry_count: int = 1
## 层与层之间的边最多斜几列
var forward_reach: int = 1
## 同层隔几个空格还连
var lateral_span: int = 1
var forward_break_chance: float = 0.3
var lateral_break_chance: float = 0.35
## 层与层之间的路只许向前走（塔的「登上一层就不能向下」）。从第几层起单向
var one_way: bool = false
var one_way_from_row: int = 0
## 侵蚀从终点那头开始（默认从出生那头）
var erosion_reversed: bool = false
## 每层的危险等级（空 = 全 0；短了按最后一项）
var danger_by_row: Array[int] = []
var rules: LatticeTypeRules = null
## 281 §六（作者 2026-11-05 12:36）：两头都能出生 —— 第 0 层与最后一层各一个出生点；两头各一排终点（[member goals_first] 与 [member goals]），
## 挑了出生点之后同一头的那排变普通点（[method MapGraph.demote_entries]）
var two_sided: bool = false
## 第 0 层的终点：列 → 类型（[member two_sided] 用）
var goals_first: Dictionary = {}
## tier 与危险按离最近一头的层数算（两头浅、中间深）；危险表从外往里写
var mirror_tier: bool = false
## 格阵之外另加的点（中轴的核心、钟房）：{"row", "col", "type", "links": [同层要连的列], "event": 事件 id（可空）, "danger": 危险（可空 = 按层）}。
## 不进 [member rows]，铺点、断边都不碰它们；只连 links 那几格
var extras: Array[Dictionary] = []
## 283：按层段的产物表与材料节点：{"from", "to"（层号，含两头）, "produce": {标签: 倍率}, "material_nodes": {种类: 个数}}
var segments: Array[Dictionary] = []
## MAP05-A：河道这类「墙」列：同层的路不许跨过它（中间那格有点时照常连到那个点）；墙列上的格子在中间层是桥，
## 一定放点，它的横边不断。第 0 层与最后一层照旧全填
var walls: Array[int] = []


func add_row(p_cols: Array[int], lateral: bool = true, straight: bool = false, fill: float = 1.0) -> void:
	rows.append({"cols": p_cols, "lateral": lateral, "straight": straight, "fill": fill})


func row_count() -> int:
	return rows.size()


func is_straight(r: int) -> bool:
	return r >= 0 and r < rows.size() and bool(rows[r]["straight"])


func allows_lateral(r: int) -> bool:
	return r >= 0 and r < rows.size() and bool(rows[r]["lateral"])


func danger_of(r: int) -> int:
	if danger_by_row.is_empty():
		return 0
	return int(danger_by_row[mini(tier_of(r), danger_by_row.size() - 1)])


## 这一层的 tier：一般就是层号；[member mirror_tier] 时是离最近一头几层
func tier_of(r: int) -> int:
	return mini(r, rows.size() - 1 - r) if mirror_tier else r


## 终点的列，升序
func goal_cols() -> Array[int]:
	var out: Array[int] = []
	for c in goals:
		out.append(int(c))
	out.sort()
	return out


## 一句话说明形状对不对。空串 = 对
func problem() -> String:
	if kind == &"":
		return "没有 kind"
	if rows.size() < 2:
		return "至少两层"
	for r in rows.size():
		if (rows[r]["cols"] as Array).is_empty():
			return "第 %d 层一个格子都没有" % r
	if goals.is_empty():
		return "终点那一层得放至少一个东西（核心或撤离点）"
	for c in goals:
		if not (rows[rows.size() - 1]["cols"] as Array).has(int(c)):
			return "终点的列 %d 不在最后一层的格子里" % int(c)
		if not MapNodeTypes.has(StringName(String(goals[c]))):
			return "终点的类型 '%s' 认不得" % goals[c]
	for c in goals_first:
		if not (rows[0]["cols"] as Array).has(int(c)):
			return "第 0 层终点的列 %d 不在第 0 层的格子里" % int(c)
	for x in extras:
		var xr := int(x.get("row", -1))
		if xr < 0 or xr >= rows.size() or not MapNodeTypes.has(StringName(String(x.get("type", "")))):
			return "另加的点 %s 不对：层号越界或类型认不得" % str(x)
	if two_sided and (rows[0]["cols"] as Array).size() <= goals_first.size():
		return "两头出生：第 0 层除了终点没地方放出生点"
	if entry_count < 1 or entry_count > (rows[0]["cols"] as Array).size():
		return "出生点数 %d 放不进第 0 层的 %d 个格子" % [entry_count, (rows[0]["cols"] as Array).size()]
	if forward_reach < 0 or lateral_span < 0:
		return "reach / span 不能是负的"
	if orientation != VERTICAL and orientation != HORIZONTAL:
		return "orientation 只能是 vertical / horizontal"
	return ""
