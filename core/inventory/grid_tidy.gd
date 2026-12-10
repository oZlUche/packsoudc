## 109（作者定）：仓库的「整理」—— 把格子里的东西重新排一遍，占用的格聚到左上、空格聚到右下。
##
## 纯逻辑，不放进 [GridInventory] 本体：整理是一种摆法策略，不是容器能力。只认**自由容器**（不要求包的格子，仓库就是）；
## 棋盘上摆的是阵，不归它管。
##
## 做法：全部取下 → **先同类**（110，作者定：[constant KIND_ORDER]）→ 同类里先大后小（占格多的先放，小件去填缝）
## → 同大小稀有度高的先 → 再按 id、uid（只为确定性：同一堆东西整理两次一样）
## → 逐件 [method GridInventory.find_first_fit] 放回。有一件放不下（异形件装箱确实可能）就整批放回原位、返回 false ——
## **整理永远不丢东西**。整个过程只发一次 changed；同容器内挪位不是置入，不盖 placed_seq、不发 placed（8-4 的约定）
class_name GridTidy
extends RefCounted

## 110（作者定）：「同类」的顺序表 —— 取道具标签里**第一个命中**的那一类；都没命中算最后一类（珍宝 / 其他）。
## 只影响摆放顺序、不影响任何数值，所以是代码常量不是内容字段；想换顺序改这一张表
## 250：按新的类别轴（每件恰好一个）排
const KIND_ORDER: Array = [
	[&"weapon"],                                       # 武器
	[&"shield", &"armor"],                             # 盾 / 防具
	[&"trinket", &"keepsake", &"ticket"],                         # 饰物（信物多在这儿）/ 特殊道具
	[&"remedy", &"food"],                              # 药剂 / 食物
	[&"ammo", &"reagent"],                             # 弹药 / 试剂
	[&"crystal", &"material", &"component", &"part"],  # 魔晶石 / 素材 / 零件（436）/ 构件
	[&"valuable"],                                     # 贵重品 / 其他
]


## 这件道具排在第几类（0 起）；都没命中 = 最后一类
static func kind_of(def: ItemDef) -> int:
	if def != null:
		for i in KIND_ORDER.size():
			for tag in KIND_ORDER[i]:
				if def.tags.has(tag):
					return i
	return KIND_ORDER.size() - 1


## 430（作者 2026-12-04）：整理的三种排法。存档记住玩家上回选的（[member MetaState.tidy_sort]），默认按类型（110 起的老排法）。
## 三种都是「先按主键分组，组内先大后小」—— 大件先放、小件填缝，棋盘照样摆得紧
const SORT_KIND := 0     # 按类型：同类 → 占格多 → 稀有度高
const SORT_SIZE := 1     # 按大小：占格多 → 同类 → 稀有度高
const SORT_RARITY := 2   # 按稀有度：稀有度高 → 同类 → 占格多
const SORT_COUNT := 3


## 整理 [param grid]。真的重排了返回 true；放不下（已回滚）、棋盘模式、空的返回 false
static func tidy(grid: GridInventory, mode: int = SORT_KIND) -> bool:
	if grid == null or grid.requires_bag or grid.item_count() == 0:
		return false
	var items: Array[ItemInstance] = []
	var homes := {}     # uid -> [origin, rot]
	for inst in grid.items():
		var item := inst as ItemInstance
		items.append(item)
		homes[item.uid] = [item.origin, item.rotation]
	items.sort_custom(sorter(mode))
	grid.begin_batch()
	for item in items:
		grid.remove(item.uid)
	var placed: Array[ItemInstance] = []
	var ok := true
	for item in items:
		var fit := grid.find_first_fit(item.def, true)
		if not fit["found"]:
			ok = false
			break
		item.container_id = grid.id     # 同容器内挪位，不算置入
		grid.place(item, fit["origin"], fit["rotation"])
		placed.append(item)
	if not ok:
		for item in placed:
			grid.remove(item.uid)
		for item in items:
			item.container_id = grid.id
			grid.place(item, homes[item.uid][0], homes[item.uid][1])
	grid.end_batch()
	return ok


## 302（作者 2026-11-11：整理要跨页）：仓库的几页当一个整体整理 —— 全部取下、同一套顺序（[method _before]），
## 每件从第一页起找第一个放得下的位置（后面的小件会回头填前面页的缝）。任何一件放不下就整批回原位、返回 false。
## 每页只发一次 changed；跨页挪也不算置入（不盖 placed_seq）。棋盘模式的页、没东西返回 false
static func tidy_all(pages: Array[GridInventory], mode: int = SORT_KIND) -> bool:
	var items: Array[ItemInstance] = []
	var homes := {}     # uid -> [页, origin, rot]
	for p in pages:
		if p == null or p.requires_bag:
			return false
		for inst in p.items():
			var item := inst as ItemInstance
			items.append(item)
			homes[item.uid] = [p, item.origin, item.rotation]
	if items.is_empty():
		return false
	items.sort_custom(sorter(mode))
	for p in pages:
		p.begin_batch()
	for item in items:
		(homes[item.uid][0] as GridInventory).remove(item.uid)
	var placed := {}     # uid -> 页
	var ok := true
	for item in items:
		var into: GridInventory = null
		var fit := {}
		for p in pages:
			fit = p.find_first_fit(item.def, true)
			if fit["found"]:
				into = p
				break
		if into == null:
			ok = false
			break
		item.container_id = into.id     # 仓库内挪位，不算置入
		into.place(item, fit["origin"], fit["rotation"])
		placed[item.uid] = into
	if not ok:
		for item in items:
			if placed.has(item.uid):
				(placed[item.uid] as GridInventory).remove(item.uid)
		for item in items:
			var home: GridInventory = homes[item.uid][0]
			item.container_id = home.id
			home.place(item, homes[item.uid][1], homes[item.uid][2])
	for p in pages:
		p.end_batch()
	return ok


## 430：这一种排法的比较函数（不认识的 mode 当按类型）
static func sorter(mode: int) -> Callable:
	match mode:
		SORT_SIZE:
			return _before_size
		SORT_RARITY:
			return _before_rarity
	return _before


## 按大小：占格多 → 同类 → 稀有度高 → id → uid
static func _before_size(a: ItemInstance, b: ItemInstance) -> bool:
	var ca := a.def.cell_count()
	var cb := b.def.cell_count()
	if ca != cb:
		return ca > cb
	return _before(a, b)


## 按稀有度：稀有度高 → 同类 → 占格多 → id → uid
static func _before_rarity(a: ItemInstance, b: ItemInstance) -> bool:
	if a.def.rarity != b.def.rarity:
		return a.def.rarity > b.def.rarity
	return _before(a, b)


## 按类型（默认）：同类 → 占格多 → 稀有度高 → def id → uid
static func _before(a: ItemInstance, b: ItemInstance) -> bool:
	var ka := kind_of(a.def)
	var kb := kind_of(b.def)
	if ka != kb:
		return ka < kb
	var ca := a.def.cell_count()
	var cb := b.def.cell_count()
	if ca != cb:
		return ca > cb
	if a.def.rarity != b.def.rarity:
		return a.def.rarity > b.def.rarity
	if a.def.id != b.def.id:
		return String(a.def.id) < String(b.def.id)
	return a.uid < b.uid
