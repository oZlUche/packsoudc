## 物品的邻接标记（架构文档 4.2）。
##
## 标记格是物品[b]轮廓之外[/b]的相邻格，偏移相对物品原点书写，随物品一起旋转
## （走 [method ItemShape.transform_point]，与形状共用同一套平移量）。
##
## 两类标记按[b]语义[/b]划分，而不是按符号：
##
## [codeblock]
## 增益 grant   —— 我给站在这些格子上的邻居加成
## 受益 receive —— 站在这些格子上的邻居给我加成
## 装载 load    —— 法杖的晶石座（171）：站上来的晶石把它的「供给」交给我；一颗晶石只给一把（后放的那把）
## 供给 feed    —— 我站在谁的装载格上，就给谁（148 / 171；不画格子）
## [endcodeblock]
##
## 参照作品用星形与菱形区分两类标记，那只是两个任意符号；本作直接用语义命名，
## 省掉「标记类型」与「效果方向」两个概念的拆分。UI 上用什么图形表示是表现层的事。
##
## [b]注意：这不是宝石镶嵌。[/b] 邻接标记是「谁挨着谁」，双方各占各的格子；
## 宝石是放进宿主物品孔位、不占网格的另一套系统，尚未实现，
## socket / 镶嵌 这组词留给它。
##
## 点亮规则是[b]去重计数[/b]：一件物品最多只能填另一件的一个增益格、一个受益格，
## 所以「点亮数 = 占住标记格的不同物品数量」。这与遍历顺序无关，不需要匹配算法。
##
## [b]硬约束：同一类标记的各个格子必须同质。[/b] 若某天要让一号格管伤害、二号格管冷却，
## 就得先决定「谁分配到哪个格」，问题会退化成二分匹配 —— 越这条线之前先改架构文档 4.2。
class_name AdjacencyProfile
extends Resource

@export_group("增益：我给邻居加成")
## 增益标记格的偏移，相对物品原点
@export var grant_cells: Array[Vector2i] = []
## 受益方条件：为空表示任何物品都算，否则邻居的标签需命中其一（OR，句子里写「XX、YY」）
@export var grant_filter: Array[StringName] = []
## 171（作者定）：受益方要**全部**带上的标签（AND，句子里连写「XXYY」）。和 [member grant_filter] 都写 = 两条都要满足
@export var grant_filter_all: Array[StringName] = []
## 每个符合条件的邻居各得一份
@export var grant_mods: Array[StatModifier] = []
## 108（作者定）：给站在增益格上的邻居**挂规则**（毒箭挨着弓：弓每次出手附带一层中毒）。每个点亮的邻居各挂一份，
## 规则以**邻居**的身份跑（`item_stat` 读邻居的、伤害包来源是邻居），触发器只许 `on_item_fired`、编译时绑成只听那个邻居。
## 和 [member grant_mods] 互不排斥：两样都写就是「+20% 且附毒」
@export var grant_rules: Array[AbilityRule] = []
## HOUR-ITEM-01（棘轮扣）：最多给几件；0 = 不限（站上来几件给几件）。限了就按 [member grant_cells] 的先后挑 ——
## 格子跟着物品转，所以玩家转一下就能换给谁
@export var grant_limit: int = 0
## TRINKET-01：增益格要**凑成一对**才给 —— 每个增益格上各站一件（不是同一件），而且：
## same_tempo = 两件原本的出手间隔相差不到 [constant TEMPO_GAP] 秒（音叉）；same_name = 两件同名（双股结）。空 = 站上来就给
@export var grant_need: String = ""
const SAME_TEMPO := "same_tempo"
const SAME_NAME := "same_name"
const TEMPO_GAP := 0.3
## WEAPON-01（赶车鞭）：本件每次命中后，点亮的邻居下一次出手提前几秒
@export var grant_push: float = 0.0
## SHIELD-01（弹簧圆盾）：只记下增益格上站着谁，给本件自己的规则用（[PushNeighbors]）
@export var grant_link: bool = false

## MINE-BOSS-03（监工的灯）：点亮的邻居每场头 [constant EARLY] 秒急速加百分之几
@export var grant_early: float = 0.0
const EARLY := 8 * StatMath.ONE

@export_group("受益：邻居给我加成")
@export var receive_cells: Array[Vector2i] = []
@export var receive_filter: Array[StringName] = []
## 点亮几个格，本物品就得几份
@export var receive_mods: Array[StatModifier] = []
## 132：受益规则 —— 每点亮一个受益格，**本件**多挂一份（以本件为来源，悬浮窗写「附加：… ← 邻居」）。
## 跑在本件身上，所以时机不限；不许有 costs（同附加规则）
@export var receive_rules: Array[AbilityRule] = []

@export_group("装载：晶石座（法杖）")
## 171（作者定）：装载格 —— 和受益格语义不同：站上来的东西（命中 [member load_filter]）把**它的供给**（feed_*）交给本件。
## 一颗晶石只给一把法杖（压着几把的装载格，给 `placed_seq` 最大的那把：后来者优先）；同一把的几个装载格被同一颗占住只算一份
@export var load_cells: Array[Vector2i] = []
## 能装上来的东西要命中的标签（命中其一）；空 = 魔晶石（[constant DEFAULT_LOAD]）
@export var load_filter: Array[StringName] = []
const DEFAULT_LOAD: Array[StringName] = [&"crystal"]

@export_group("供给：我站在别人的装载格上时给他")
## 148（作者定，魔晶石 → 法杖）：**本件站在别人的装载格上**（171 前是受益格）、且对方命中 [member feed_filter] 时，把这些交给对方 —— 一份，不按格数乘。
## 供给方不画格子：「谁的装载格我站上了」由宿主说了算。用坏了（耐久归零）就不再供给
@export var feed_mods: Array[StatModifier] = []
## 供给的规则：挂到宿主身上、以宿主身份跑（同 108 的附加规则：只许 `on_item_fired`、不许 costs）
@export var feed_rules: Array[AbilityRule] = []
## 宿主要命中的标签；空 = 任何宿主
@export var feed_filter: Array[StringName] = []


func has_grant() -> bool:
	return not grant_cells.is_empty() and (not grant_mods.is_empty() or not grant_rules.is_empty() or grant_push > 0.0 or grant_early > 0.0 or grant_link)


## TRINKET-01：[member grant_need] 满足没有。[param lit] = 现在站在增益格上、合条件的那几件
func grant_met(board: GridInventory, lit: Array[int]) -> bool:
	if grant_need == "":
		return true
	if lit.size() != grant_cells.size() or lit.size() < 2:
		return false
	var a := board.get_item(lit[0]).def
	for i in range(1, lit.size()):
		var b := board.get_item(lit[i]).def
		if grant_need == SAME_NAME and a.display_name != b.display_name:
			return false
		if grant_need == SAME_TEMPO:
			var gap := absf(tempo_of(a) - tempo_of(b))
			if tempo_of(a) <= 0.0 or tempo_of(b) <= 0.0 or gap > TEMPO_GAP - 0.001:
				return false
	return true


## 一件武器原本多久出手一次（秒，不算任何加成）；不自己出手的 = 0
static func tempo_of(def: ItemDef) -> float:
	if def == null or def.combat == null:
		return 0.0
	var stats := StatSet.new()
	def.combat.seed_stats(stats)
	for r in def.combat.rules:
		if r != null and r.trigger != null and r.cadence != null and r.trigger.is_self_driven():
			var hz := r.cadence.estimated_hz(stats)
			if hz > 0.0:
				return 1.0 / hz
	return 0.0


func has_receive() -> bool:
	return not receive_cells.is_empty() and (not receive_mods.is_empty() or not receive_rules.is_empty())


## 148：有没有供给（站在别人装载格上时给的东西）
func has_feed() -> bool:
	return not feed_mods.is_empty() or not feed_rules.is_empty()


## 171：有没有装载格
func has_load() -> bool:
	return not load_cells.is_empty()


## 171：装载格实际认的标签（没写 = 魔晶石）
func load_tags() -> Array[StringName]:
	return load_filter if not load_filter.is_empty() else DEFAULT_LOAD


## 171：邻居 [param def] 能不能吃到增益：[member grant_filter] 命中其一（空 = 都行）且 [member grant_filter_all] 全部带着
func grant_accepts(def: ItemDef) -> bool:
	return accepts(grant_filter, def) and accepts_all(grant_filter_all, def)


## 171：[param def] 是否带着 [param tags] 里的**每一个**标签（空 = 都行）
static func accepts_all(tags: Array[StringName], def: ItemDef) -> bool:
	if tags.is_empty():
		return true
	if def == null:
		return false
	for tag in tags:
		if not def.tags.has(tag):
			return false
	return true


## 某个定义是否满足标记的过滤条件。
static func accepts(filter: Array[StringName], def: ItemDef) -> bool:
	return filter.is_empty() or (def != null and (def.has_any_tag(filter) or (def.material != "" and filter.has(StringName(def.material)))))     # GEAR-01：材质 id 也认（雷木杖「每贴着一件金属」）
