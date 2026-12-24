## AREA-02：屋主纸条上的十条，和「怎么算做到」。[param car] 一律是 [method car_of] 给的 {家当 → 占的格}
class_name HouseNotes
extends RefCounted

## id → 纸条上的话、要怎么做（悬浮窗）
const TABLE := {
	"bed": {"zh": "床一定要带走。", "en": "The bed is coming with me.",
		"how": {"zh": "床在车上", "en": "Load the bed"}},
	"mirror": {"zh": "镜子别挨着铁的。", "en": "Keep the mirror away from iron.",
		"how": {"zh": "镜子在车上，上下左右都没有铁器", "en": "Load the mirror with no iron on any side of it"}},
	"pots": {"zh": "锅都摞一起。", "en": "Stack the pots together.",
		"how": {"zh": "三口锅都在车上，连成一片", "en": "Load all three pots, each touching another"}},
	"heavy": {"zh": "重的放下边。", "en": "Heavy things at the bottom.",
		"how": {"zh": "车上最重的两件都碰到最下一排", "en": "The two heaviest items on the cart both reach the bottom row"}},
	"nest": {"zh": "猫窝靠边，它要看外头。", "en": "Cat bed by the edge. She likes to look out.",
		"how": {"zh": "猫窝在车上，贴着板车的边", "en": "Load the cat bed against any edge of the cart"}},
	"books": {"zh": "书别压在底下。", "en": "Nothing on top of the books.",
		"how": {"zh": "书箱在车上，紧挨着的上方没有东西", "en": "Load the box of books with nothing directly above it"}},
	"seat": {"zh": "给我留个坐的地方。", "en": "Leave me somewhere to sit.",
		"how": {"zh": "车上留一块 2×2 的空位", "en": "Leave a 2×2 gap on the cart"}},
	"his": {"zh": "他的东西，都不要了。", "en": "Leave everything of his.",
		"how": {"zh": "写着「他的」的四件都没上车", "en": "Load none of the four items marked \"His\""}},
	"seeds": {"zh": "种子要晒着。", "en": "The seeds need sun.",
		"how": {"zh": "种子匣在车上，碰到最上一排", "en": "Load the seed box in the top row"}},
	"lamp": {"zh": "灯给我拿着。", "en": "I'll hold the lamp.",
		"how": {"zh": "灯在车上，挨着一块 2×2 的空位，或者在右下角", "en": "Load the lamp beside a 2×2 gap, or in the bottom right corner"}},
}
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


static func ids() -> Array:
	return TABLE.keys()


static func text(id: String) -> String:
	return UiText.pick(TABLE[id])


static func how(id: String) -> String:
	return UiText.pick(TABLE[id]["how"])


## 板车上的家当 → 各占哪几格
static func car_of(cart: GridInventory) -> Dictionary:
	var out := {}
	for inst: ItemInstance in cart.items():
		out[HouseThings.key_of(inst)] = inst.cells().map(func(c: Vector2i) -> Vector2i: return c + inst.origin)
	return out


static func done(id: String, car: Dictionary, size: Vector2i) -> bool:
	match id:
		"bed":
			return car.has("bed")
		"mirror":
			return car.has("mirror") and not car.keys().any(func(k: String) -> bool: return HouseThings.iron(k) and touching(car["mirror"], car[k]))
		"pots":
			return _pots(car)
		"heavy":
			var two := heaviest(car)
			return two.size() == 2 and two.all(func(k: String) -> bool: return car[k].any(func(c: Vector2i) -> bool: return c.y == size.y - 1))
		"nest":
			return car.has("nest") and car["nest"].any(func(c: Vector2i) -> bool: return c.x == 0 or c.y == 0 or c.x == size.x - 1 or c.y == size.y - 1)
		"books":
			var full := taken(car)
			return car.has("books") and not car["books"].any(func(c: Vector2i) -> bool: return full.has(c + Vector2i.UP) and full[c + Vector2i.UP] != "books")
		"seat":
			return not gaps(car, size).is_empty()
		"his":
			return not HouseThings.HIS.any(func(k: String) -> bool: return car.has(k))
		"seeds":
			return car.has("seeds") and car["seeds"].any(func(c: Vector2i) -> bool: return c.y == 0)
		"lamp":
			return car.has("lamp") and (car["lamp"].has(size - Vector2i.ONE) \
				or gaps(car, size).any(func(g: Array) -> bool: return touching(car["lamp"], g)))
	return false


static func taken(car: Dictionary) -> Dictionary:
	var out := {}
	for k: String in car:
		for c: Vector2i in car[k]:
			out[c] = k
	return out


static func touching(a: Array, b: Array) -> bool:
	return a.any(func(c: Vector2i) -> bool: return SIDES.any(func(d: Vector2i) -> bool: return b.has(c + d)))


## 每一块 2×2 的空位
static func gaps(car: Dictionary, size: Vector2i) -> Array:
	var full := taken(car)
	var out := []
	for y in size.y - 1:
		for x in size.x - 1:
			var four := [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]
			if not four.any(func(c: Vector2i) -> bool: return full.has(c)):
				out.append(four)
	return out


## 车上最重的两件
static func heaviest(car: Dictionary) -> Array:
	var keys := car.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return HouseThings.TABLE[a]["kg"] > HouseThings.TABLE[b]["kg"])
	return keys.slice(0, 2)


static func _pots(car: Dictionary) -> bool:
	var pots := HouseThings.POTS
	if not pots.all(func(k: String) -> bool: return car.has(k)):
		return false
	var links := 0
	for i in 3:
		if touching(car[pots[i]], car[pots[(i + 1) % 3]]):
			links += 1
	return links >= 2     # 三件里有两对挨着，就连成了一片
