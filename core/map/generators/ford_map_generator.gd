## MAP05-A 两岸图（冰封渡口）的生成器：形状由 [FordMapConfig] 算出来，其余在 [LatticeMapGenerator]。
## 河那一列是「墙」：同层的路跨不过去，只有桥（中间层河上的点）连着两岸；桥落在哪几层由本局随机数挑
class_name FordMapGenerator
extends LatticeMapGenerator

const ID := &"ford"

var _bridge_rng: RandomNumberGenerator = null


func default_config() -> Resource:
	return FordMapConfig.sample()


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	_bridge_rng = rng
	return super.build(cfg, rng)


func shape(cfg: Resource) -> LatticeShape:
	var c := cfg as FordMapConfig
	if c == null:
		build_note = "两岸图要的是 FordMapConfig"
		return null
	if c.rows < 3 or c.bank_width < 1:
		build_note = "两岸图至少三层、每岸至少一列：现在 %d 层、每岸 %d 列" % [c.rows, c.bank_width]
		return null
	var middle := c.rows - 2
	if c.bridges < 1 or c.bridges > middle:
		build_note = "冰桥 %d 座放不进中间的 %d 层" % [c.bridges, middle]
		return null
	var bridge_rows := pick_bridge_rows(middle, c.bridges, _bridge_rng)
	var s := LatticeShape.new()
	s.kind = ID
	s.cols = c.cols()
	var river := c.river_col()
	var banks: Array[int] = []
	banks.assign(c.left_cols() + c.right_cols())
	banks.sort()
	for r in c.rows:
		var cols: Array[int] = []
		if r == 0 or r == c.rows - 1 or bridge_rows.has(r):
			for x in c.cols():
				cols.append(x)
		else:
			cols = banks.duplicate()
		s.add_row(cols, true, false, c.fill)
	s.walls = [river] as Array[int]
	s.goals[river] = &"core"
	s.entry_count = c.entry_count
	s.forward_reach = c.forward_reach
	s.lateral_span = c.lateral_span
	s.forward_break_chance = c.forward_break_chance
	s.lateral_break_chance = c.lateral_break_chance
	s.erosion_reversed = c.erosion_reversed
	s.danger_by_row = c.danger_by_row.duplicate()
	s.rules = c.shaped_rules()
	s.segments = c.segments()
	return s


## 中间层（1 ～ [param middle]）里挑 [param n] 层放桥：先把中间层切成 n 段，每段里随机一层，桥不会全挤在一头；
## 段里还有别的层时，不和上一座桥贴着
static func pick_bridge_rows(middle: int, n: int, rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		@warning_ignore("integer_division")
		var lo := 1 + i * middle / n
		@warning_ignore("integer_division")
		var hi := (i + 1) * middle / n
		if not out.is_empty():
			lo = clampi(out[-1] + 2, lo, maxi(lo, hi))
		out.append(rng.randi_range(lo, maxi(lo, hi)) if rng != null else lo)
	return out
