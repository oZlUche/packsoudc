## AREA-02：老房子里的家当。只在板车和屋里摆，不进道具库 —— 自己的背包、商店、图鉴里都没有它们。
## [constant ALWAYS] 是纸条会点名的，每趟都有；其余从 [constant EXTRA] 里抽
class_name HouseThings
extends RefCounted

const PREFIX := "house_"
const IRON := "metal"
## 送给你时换成哪种材料、每两格换一份
const GIFT := {"wood": "oak_log", "cloth": "linen_bolt", "metal": "copper_ore", "clay": "clay_pot", "gem": "crystal_shards"}

## id → {zh, en, shape: 一行一段（# 占格）, kg, mat}。重量两两不同，「最重的两件」才说得清
const TABLE := {
	"bed": {"zh": "床", "en": "Bed", "shape": "###/###", "kg": 60, "mat": "wood"},
	"mirror": {"zh": "镜子", "en": "Mirror", "shape": "#/#", "kg": 9, "mat": "gem"},
	"pot_big": {"zh": "大铁锅", "en": "Big iron pot", "shape": "##/##", "kg": 14, "mat": "metal"},
	"pot_mid": {"zh": "带柄铁锅", "en": "Iron saucepan", "shape": "##/#.", "kg": 8, "mat": "metal"},
	"pot_small": {"zh": "小铁锅", "en": "Small iron pot", "shape": "##", "kg": 4, "mat": "metal"},
	"nest": {"zh": "猫窝", "en": "Cat bed", "shape": "##", "kg": 3, "mat": "cloth"},
	"books": {"zh": "书箱", "en": "Box of books", "shape": "##", "kg": 27, "mat": "wood"},
	"seeds": {"zh": "种子匣", "en": "Seed box", "shape": "##", "kg": 2, "mat": "wood"},
	"lamp": {"zh": "灯", "en": "Lamp", "shape": "#", "kg": 1, "mat": "clay"},
	"his_coat": {"zh": "他的大衣", "en": "His coat", "shape": "##/##", "kg": 5, "mat": "cloth"},
	"his_rod": {"zh": "他的鱼竿", "en": "His fishing rod", "shape": "####", "kg": 6, "mat": "wood"},
	"his_chest": {"zh": "他的酒箱", "en": "His wine crate", "shape": "##/##", "kg": 22, "mat": "wood"},
	"his_stool": {"zh": "他的凳子", "en": "His stool", "shape": "##/#.", "kg": 7, "mat": "wood"},
	"table": {"zh": "饭桌", "en": "Dining table", "shape": "###/#.#", "kg": 25, "mat": "wood"},
	"bench": {"zh": "长凳", "en": "Long bench", "shape": "####", "kg": 12, "mat": "wood"},
	"wardrobe": {"zh": "衣柜", "en": "Wardrobe", "shape": "##/##/##/##", "kg": 48, "mat": "wood"},
	"frame": {"zh": "空画框", "en": "Empty picture frame", "shape": "###/#.#/###", "kg": 10, "mat": "wood"},
	"ladder": {"zh": "梯子", "en": "Ladder", "shape": "#####", "kg": 11, "mat": "wood"},
	"rocker": {"zh": "摇椅", "en": "Rocking chair", "shape": ".##/##.", "kg": 13, "mat": "wood"},
	"wheel": {"zh": "纺车", "en": "Spinning wheel", "shape": "###/.#.", "kg": 15, "mat": "wood"},
	"stove": {"zh": "铁炉", "en": "Iron stove", "shape": "##/##", "kg": 55, "mat": "metal"},
	"anvil": {"zh": "铁砧", "en": "Iron anvil", "shape": "##", "kg": 50, "mat": "metal"},
	"tub": {"zh": "木盆", "en": "Wash tub", "shape": "#.#/###", "kg": 20, "mat": "wood"},
	"quilt": {"zh": "棉被", "en": "Quilt", "shape": "##/##", "kg": 16, "mat": "cloth"},
	"vat": {"zh": "水缸", "en": "Water vat", "shape": "##/##", "kg": 40, "mat": "clay"},
	"clock": {"zh": "挂钟", "en": "Wall clock", "shape": "#/#/#", "kg": 19, "mat": "wood"},
	"rack": {"zh": "铁伞架", "en": "Iron umbrella stand", "shape": "#/#/#", "kg": 17, "mat": "metal"},
	"screen": {"zh": "屏风", "en": "Folding screen", "shape": "#../##./.##", "kg": 18, "mat": "wood"},
	"basket": {"zh": "箩筐", "en": "Basket", "shape": "##/#.", "kg": 21, "mat": "cloth"},
}
const POTS := ["pot_big", "pot_mid", "pot_small"]
const HIS := ["his_coat", "his_rod", "his_chest", "his_stool"]
const ALWAYS := ["bed", "mirror", "pot_big", "pot_mid", "pot_small", "nest", "books", "seeds", "lamp", "his_coat", "his_rod", "his_chest", "his_stool"]
const EXTRA := ["table", "bench", "wardrobe", "frame", "ladder", "rocker", "wheel", "stove", "anvil", "tub", "quilt", "vat", "clock", "rack", "screen", "basket"]

static var _defs: Dictionary = {}


## 这一件的道具定义。只活在内存里，不登记进 [ItemDatabase]
static func def(key: String) -> ItemDef:
	if not TABLE.has(key):
		return null
	if not _defs.has(key):
		var row: Dictionary = TABLE[key]
		var d := ItemDef.new()
		d.id = StringName(PREFIX + key)
		d.display_name = row["zh"]
		d.display_names = {"en": row["en"]}
		d.shape = ItemShape.new()
		d.shape.cells = cells_of(row["shape"])
		d.weight = row["kg"]
		d.material = row["mat"]
		_defs[key] = d
	return _defs[key]


static func cells_of(shape: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rows := shape.split("/")
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				out.append(Vector2i(x, y))
	return out


static func key_of(inst: ItemInstance) -> String:
	return String(inst.def.id).trim_prefix(PREFIX)


static func iron(key: String) -> bool:
	return TABLE[key]["mat"] == IRON


## 屋主把这一件送你：换成哪种材料、几份
static func gift(key: String) -> Dictionary:
	return {"id": StringName(String(GIFT[TABLE[key]["mat"]])), "count": ceili(def(key).cell_count() / 2.0)}


## 这一趟整栋房子里的家当，打乱了发给每间屋
static func draw(total: int, rng: RandomNumberGenerator) -> Array[String]:
	var extra: Array[String] = []
	extra.assign(EXTRA)
	LanternRow.shuffle(extra, rng)
	var out: Array[String] = []
	out.assign(ALWAYS)
	out.append_array(extra.slice(0, maxi(0, total - out.size())))
	LanternRow.shuffle(out, rng)
	return out
