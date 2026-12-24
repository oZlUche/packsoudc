## 物品的静态定义：全局共享、只读。
##
## 与 [ItemInstance] 严格分开 —— 定义描述「这是什么」，实例描述「这一件现在怎么样」。
## 存档只写 [member id] 字符串，绝不写资源路径，否则挪动 .tres 会让旧存档失效。
##
## 战斗相关字段（冷却、伤害、邻接加成）属于 M2，届时直接在本类追加导出属性即可，
## Godot 对 .tres 中缺失的新属性会取默认值，不会破坏已有资产。
class_name ItemDef
extends Resource

## 全局唯一标识，同时是存档键。一经发布不得修改。
@export var id: StringName = &""

@export var display_name: String = ""
## 088：别的语言的名字，`{"en": "Knife"}`；界面用 [method Names.of] 取（当前语言没有就用 display_name）
@export var display_names: Dictionary = {}
## 088：给玩家看的一句说明（悬浮窗、图鉴）。空 = 不写
@export_multiline var description: String = ""
## 221 F1：别的语言的说明，`{"en": "…"}`；界面用 [method Names.description_of] 取
@export var descriptions: Dictionary = {}

## 占格形状。为 null 时本定义不可用。
@export var shape: ItemShape

## 稀有度档位，0 起。影响掉落权重与 UI 配色。
@export var rarity: int = 0

## 本身的价值：撤离结算、买卖、侵蚀损坏时的损失都看它（架构文档 6.4）。
## 0 = 按稀有度与尺寸算（[method ItemValue.of]），填正数则覆盖 ——
## 留给「小而贵」「大而贱」的特例。战斗力与价值是两回事，一件东西可以只占其一。
@export var value: int = 0

## 129：重量（单位「重」）。0 = 按格数与材质类算（[method ItemWeight.of]），填正数则覆盖 ——
## 留给「看着小其实沉」「占地方其实轻」的特例。负重只算作战棋盘上的（含包本身）
@export var weight: int = 0

## 大地之神【压缩】的大地结晶：同种的拖到一起叠成一摞（[ItemStack]），价值、重量按摞里几个乘
@export var stackable: bool = false

## 封存（第 8 阶段 8-4 起）：带这个标签的道具**数据保留、不再出现**（[ItemDatabase.ids] 是唯一拦它的地方）。
## 250（作者定）：现代道具已全部删除，sealed 降为内部标签、暂时没人带 —— 留作别的机制
const SEALED := &"sealed"
## 088（作者定）：**特殊道具** —— 不进背包、不能生成（搜索 / 掉落 / 商店 / 敌人都不出），拿到只是文本通知 + 图鉴点亮；
## 它代表一种能力（望远镜 → 节点浮窗），能力写在 [member keepsake_abilities]（250：不再借标签表）
const KEEPSAKE := &"keepsake"
## 175 第三批：铸牌这类**内部道具** —— 不进图鉴、掉落、商店（[method ItemDatabase.ids] 拦），能带出、能存仓库
const TOKEN := &"token"
## 256：角色的随身之物专用（马库斯的军功牌）—— 只从 [member CharacterDef.fixed_items] 来：搜索、掉落、商店、敌人、图鉴都不出（[method ItemDatabase.ids] 拦）
const SIGNATURE := &"signature"
## 244：金银（金块 / 金条）—— 只有商店出（[ShopSession] 单开一格）、不参战不进配方、不算总分，基地按面值全额回收。
## 搜索、掉落、敌人装备、头一回踩点白给这些「从全库里抽」的地方都跳过它（[method is_bullion]）。250：降为内部标签，类别是贵重品
const BULLION := &"bullion"
## 279 / 310：不进随机来源（原名 forged_only）—— 只从合成或打造来；搜索、掉落、商店、集市、敌人、事件都不出（[method ItemDatabase.ids] 拦），图鉴照列
const NO_RANDOM_SOURCE := &"no_random_source"
## 281：独一的红武 —— 全局只存在一件（[UniqueItems]），搜索、掉落、商店、敌人都不出（[method ItemDatabase.ids] 拦），图鉴照列；不可出售
const UNIQUE := &"unique"
## 281（作者 10:47）：红武的劣化版 —— 只从拿着它的 BOSS / 猎手身上掉（[RedSources]），搜索、掉落、商店、敌人都不出，图鉴照列；
## 不附魔、不赐福
const LESSER := &"lesser"
## 285：券（高级预设拿它换一套）
const TICKET := &"ticket"
## 336：委托物（任务信这类）—— 只从委托里发：不能卖、不能献祭、不受赐福、不参与合成、不进随机来源，不带回仓库（[method is_commission]）
const COMMISSION := &"commission"
## GARDENER-02：只在这一趟有用的（园丁的种子、野炊料理）—— 和委托物一样不卖、不托付、不带回，[method is_commission] 一并算
const RUN_ONLY := &"run_only"
## 244 补充一 / 250：贵重品（类别：金银、工艺摆件……）—— 值钱是它的本分，基地回收按面值全额（[method is_valuable]）
const VALUABLE := &"valuable"
## 250：魔晶石（类别）—— 244 起按面值回收，类别恰好一个后不再另带贵重品，[method is_valuable] 照算它
const CRYSTAL := &"crystal"

## 准入标签。容器级与包体级的准入都拿它比对。
## 250（作者定）：四个给玩家看的轴（类别恰好一个 / 属性 / 本源 / 归属）+ 内部轴，见 [TagDef.category]
@export var tags: Array[StringName] = []
## 250：材质 —— 不再是标签，十选一（[ItemMaterials.IDS]），不显示。重量（[ItemWeight]）、音效（[SfxMaterial]）、
## 铸炉的材质行（[ForgeTable]）读它；素材类必填，其余可空（空 = 按「其余」算）
@export_enum("metal", "wood", "leather", "cloth", "bone", "stone", "gem", "clay", "flesh", "herb") var material: String = ""
## NIGHT-01：打造时能当哪一类材料用（写标签，比如 `plant`）；空 = 只当自己
@export var stands_for: StringName = &""
## 250：特殊道具代表的能力 id（望远镜写 `node_tooltips`：地图上点的情报）
@export var keepsake_abilities: Array[StringName] = []


func is_sealed() -> bool:
	return tags.has(SEALED)


func is_keepsake() -> bool:
	return tags.has(KEEPSAKE)


## 250：带这个标签，或材质就是它（包的准入、铸炉的材质行、敌人配包按它比：材质不再是标签，老的「只收草药」照样认）
func has_tag(tag: StringName) -> bool:
	return tags.has(tag) or (material != "" and StringName(material) == tag)


## 带 [param wanted] 里任一标签（只看 [member tags]，不看材质）
func has_any_tag(wanted: Array[StringName]) -> bool:
	for t in tags:
		if wanted.has(t):
			return true
	return false


## 244：金银（[constant BULLION]）
func is_bullion() -> bool:
	return tags.has(BULLION)


## 244 补充一：贵重品（[constant VALUABLE]）；250：魔晶石照旧算（类别恰好一个，不再另带 valuable）
func is_valuable() -> bool:
	return tags.has(VALUABLE) or tags.has(CRYSTAL)


## 256：随身之物专用（[constant SIGNATURE]）
func is_signature() -> bool:
	return tags.has(SIGNATURE)


## 175：铸牌（[constant TOKEN]）
func is_token() -> bool:
	return tags.has(TOKEN)


func is_no_random_source() -> bool:
	return tags.has(NO_RANDOM_SOURCE)


func is_unique() -> bool:
	return tags.has(UNIQUE)


## 285：券（[constant TICKET]）—— 高级预设拿它换一套；不能卖、不进掉落池与商店，只从核心 BOSS 掉
func is_ticket() -> bool:
	return tags.has(TICKET)


## 336：委托物（[constant COMMISSION]）
func is_commission() -> bool:
	return tags.has(COMMISSION) or is_run_only()


## GARDENER-02：只在这一趟有用（[constant RUN_ONLY]）
func is_run_only() -> bool:
	return tags.has(RUN_ONLY)


func is_lesser() -> bool:
	return tags.has(LESSER)


## 归某位神（带 `faith:<神>`）—— 信物、赐福版都算
func has_faith() -> bool:
	return faith_tag() != &""


## 095：是派生出来的赐福版（手写的「赐福的长弓」不算：它有自己的文件与功能）
func is_blessed() -> bool:
	return blessed_of != &""


## 144：这件东西在局里「起作用」—— 有战斗属性或规则、增益格、跨域效果、包体加成、赐福效果，是包，或是特殊道具。
## 其余（素材、贵重品……）只有价值和重量。从定义算，不是标签：作者给材料加了 combat，它自己就算有效果
func has_effect() -> bool:
	if combat != null and (not combat.base_stats.is_empty() or not combat.rules.is_empty()):
		return true
	if adjacency != null or is_bag or not weapon_auras.is_empty():
		return true
	if not effects.is_empty() or not bag_mods.is_empty() or not faith_bonuses.is_empty() or growth != null:
		return true
	return is_keepsake()


## 信仰对象标签（`faith:violence`）；没有返回空
func faith_tag() -> StringName:
	for t in tags:
		if String(t).begins_with(FaithTags.PREFIX):
			return t
	return &""


## 本物品是否是「包」。包只在棋盘模式的容器里作为包生效，
## 躺在尸体或地上时就是件普通异形物品。
@export var is_bag: bool = false

## 仅 is_bag 为真时有效：包内准入标签，为空表示不限。
## 「只收药水的药水带」这类语义用它表达 —— 本作没有装备栏。
@export var bag_accept_tags: Array[StringName] = []

## 仅 is_bag 为真时有效：施加给包内每件物品的效果。
## 「包内物品触发快 10%」这类语义放这里。
@export var bag_mods: Array[StatModifier] = []
## 410：仅 is_bag 为真时有效：包的战斗效果（[member bag_mods]、[member bag_amount_mult]、[member bag_give_mult]、[member bag_extra_uses]）只给带这些标签之一的东西（OR）。
## 为空 = 包里的所有东西。不对口的照样放得进（准入看 [member bag_accept_tags]），只是没有加成
@export var bag_target_tags: Array[StringName] = []
## 410：仅 is_bag 为真时有效：包内数值倍率 —— 对口的东西自己的资源数（基础属性里的 max_* / regen_*、规则里写死的获得量）× 它。
## 药草囊：药的回复量、食物给的耐力和生命 +25%
@export var bag_amount_mult: float = 1.0
## 410：仅 is_bag 为真时有效：对口的东西**给出去**的数值加成（增益格给邻居的、供给给宿主的）× 它。
## 箭囊：箭给弓的伤害 +50%；工具卷：晶石和配件给别的道具的加成 +30%
@export var bag_give_mult: float = 1.0
## 443：仅 is_bag 为真时有效：对口的东西里「每场限 N 次」的规则，每场多用这么多次（药水带 1）
@export var bag_extra_uses: int = 0
## P06-1 信使背囊：仅 is_bag 为真时有效。放在棋盘上生效时，这一趟能远程托付几次（一次一件，不用站在撤离点上）。
## 几只同时生效取最大、不相加；次数记在 [member SafeModule.remote_used]，换包不刷新
@export var bag_entrust_uses: int = 0
## P06-2 牺牲匣：仅 is_bag 为真时有效。放在棋盘上生效时，战败把完整装在里面的自有实物送回，匣子消耗（空着也消耗）。
## 同时几只只有编号最小的生效（[P06Protection]）
@export var bag_sacrifice: bool = false
## P06-2 旅人的旧背包：仅 is_bag 为真时有效。丢在地上或战败，结算时包体回包架（里面的东西另判）；
## 每档唯一、不能卖、分解、献祭或当材料（配 `unique` 标签：不进随机来源、不卖、不进铁匠配方）
@export var bag_homing: bool = false
## 209：仅 is_bag 为真时有效：里面的魔晶石供给一场不扣耐久（[WearModule]）
@export var bag_wear_free: bool = false
## 仅 is_bag 为真时有效：里面的魔晶石供给一场，有这个概率不扣耐久（0 = 照扣；刻符布袋 0.5）
@export var bag_wear_save_chance: float = 0.0
## 209：仅 is_bag 为真时有效：里面的东西卖价倍率（撤离结算、悬浮窗的「值」，[method ItemValue.of_in]）
@export var bag_value_mult: float = 1.0
## P04 孤王行囊：仅 is_bag 为真时有效。包里只有一件东西时，这件每有一个空格加多少（主属性 → 每格的量，
## 主属性按 [ItemAffixes] 的清单分类；清单外的只占格）。空 = 不是这种包。规则见 [BuildLayers]
@export var bag_solo: Dictionary = {}
## 209：仅 is_bag 为真时有效：里面的东西负重倍率（[method ItemWeight.total]、[method ItemWeight.of_in]）
@export var bag_weight_mult: float = 1.0
## MAP04-D 矿灯：指着的一格（[ItemSide]，没转时朝上）空着才亮，熄着不参战（[ClearAbove]）
@export var needs_clear_above: bool = false
## THROW-01：几件一组（三把小斧）—— 搜到、店里上架都是一次这么多件，每件各占各的格、各卖各的价
@export var bundle: int = 1
## MAP05-E 手炉：指着的一格（同上）放着能烧的东西才热，凉着不参战（[Fuel]）
@export var needs_fuel_above: bool = false
## MAP07-E 船歪着开战时什么不滑（[BoardSlide]）：`beside` 油缆 —— 它自己和贴边挨着的（斜对角不算）；`inside` 货网（仅 is_bag 为真时有效）——
## 里面的，外面的也滑不进来。空 = 不管
@export var slide_hold: StringName = &""
## MAP07-E 系缆棒：开战时每滑过一格，这一场伤害加多少，最多加到 [member slide_damage_max]（[HullModule]）
@export var slide_damage: float = 0.0
@export var slide_damage_max: float = 0.0
## PAGES-01 巡路员的挎包：仅 is_bag 为真时有效。带在棋盘上时，每第几次步行走到没去过的地方，那一步不花行动点（[MapTravel]）。0 = 没有
@export var bag_new_place_every: int = 0
## ROLE-COLLECTOR-01 展示柜：仅 is_bag 为真时有效。碰到这个包的东西是展品 —— 不参战、不给不受邻接、不凑套装、不定信仰（[Showcase]）
@export var bag_exhibit: bool = false
## BAG-HAUL-01 搬货器具（[HaulRelief]）。空 = 不是。`kind`：`rack` 运输架（包，3 列：两侧列材料重量差 ≤ `tolerance` 时，
## 中列 `count` 件材料各减 `cut`）、`strap` 活扣肩带（非包：同包贴边的 `count` 件材料各减 `cut`）、`return` 折返包（包：走回头路时
## 袋内重量按一半算这一步的超重）。同一件只取减得最多的那个，最低 0
@export var haul: Dictionary = {}
## ESCAPE-BAG-01 逃生者的背袋：仅 is_bag 为真时有效。能连里面的东西一起扔掉换一次脱身（[EscapeBag]）
@export var bag_escape: bool = false

## BAG-PACK-01 改变摆法的包（[PackRules]）：仅 is_bag 为真时有效。空 = 不是。`kind` 见 [constant PackRules.KINDS]，其余字段见 [constant PackRules.FIELDS]
@export var pack: Dictionary = {}


## 410：这个包的战斗效果给不给 [param item]（看 [member bag_target_tags]；空 = 都给）
func bag_targets(item: ItemDef) -> bool:
	return item != null and (bag_target_tags.is_empty() or item.has_any_tag(bag_target_tags))

## 所属套装的 id，为空表示不属于任何套装。
##
## **只是归属标记**，套装效果本身写在 ItemSetDef 上。物品界面显示的套装信息
## 纯粹是 UI 提示（按激活状态暗／亮切换），不参与任何结算。
@export var set_id: StringName = &""

## 非战斗作用域的效果（战利品、地图…）。**激活即生效，不需要扳机。**
##
## 「这把刀让敌人多掉一件东西」这类道具靠它表达 ——
## 掉落效果不再是套装专有。战斗效果请写在 combat.rules 里，它们需要扳机。
@export var effects: Array[Effect] = []

## 赐福效果（作者 2026-11-30）：信仰道具奉着这位神才有的那一层（属性修饰、规则），只对带信仰标签的道具有意义。
## 不信这位神时只停这一层，道具的基础层照常（[method FaithState.keeps_base_layer]）
@export var faith_bonuses: Array[FaithBonus] = []
## 095：赐福版从哪件派生（空 = 不是派生的）
@export var blessed_of: StringName = &""
## 087（作者定）：信仰道具**休眠**（别的信仰激活着）时还保不保留自己的战斗定义（`combat`：盾的固定减伤、武器本身的攻击力……
## 这些是「通用效果」）。保留的只丢赐福效果、邻接与套装；不保留 = 彻底失效（护符这类只靠信仰起作用的东西写 false）。
## 没有 combat 的道具这个开关无意义（本来就没有通用效果）
@export var dormant_keeps_combat: bool = true
## 091（作者定）：局外解锁 id（成就给的）；没解锁就不出现在搜索 / 掉落 / 商店 / 敌人的池里（[method ItemDatabase.ids] 拦），
## 图鉴里灰着写「未解锁」。空 = 一直可得。指名给的（事件 give_item、敌人招牌）不受它管
@export var requires_unlock: StringName = &""

@export_group("战斗")
## 战斗定义。为空表示本物品不参战（纯素材、纯包体）。
@export var combat: CombatProfile

## 邻接标记（增益／受益）。为空表示本物品与邻居无互动。
@export var adjacency: AdjacencyProfile

## GEAR-01：摆法条件 —— 在整块棋盘上摆成某个样子才有的加成（右边空着、占着最上一行），见 [PlacementBonus]
@export var placement_bonuses: Array[PlacementBonus] = []
## ARMOR-01：给自己这一边每一把合条件的武器的加成，见 [WeaponAura]
@export var weapon_auras: Array[WeaponAura] = []

## 175 补充五：「造成伤害后施加」的简写 —— `[{"buff": "scorch", "stacks": 1}]`：这件道具每打中一下，给对手叠这几层。
## 编译时拼成一条 on_damage 规则挂上（[method ElementApply.rule_of]，来源 `applies`）。【造成伤害】和【施加元素】是两件事，
## 道具带哪种元素只看它施加什么（[method ReactionResolver.elements_of_item]）
@export var applies: Array[ElementApply] = []

## 395：器官进食给的特性（拿了蛮神【啖肉吮血】才能吃）—— 不加生命上限，改给这几条整局有效的数，每吃一件叠一次、不设上限。
## 键：damage（造成的伤害 %）/ haste（急速 %）/ taken（受到的伤害 %）/ max_hp（生命上限）/ regen_hp（战斗中每秒回复生命）。空 = 不是器官（吃了加生命上限）
@export var eat_trait: Dictionary = {}
## 458：食物能【吃】—— 吃下去这件就没了，它 [member combat] 的基础属性变成一份持续这么多步（地图步数，±1 随机）的饱食，
## 带在包里不再给战斗属性（[FoodModule]）。0 = 不能这样吃（敌人带着的照旧按基础属性参战）
@export var eat_steps: int = 0
## 458 补充（作者 12-06，酒水等）：吃下后每场开战带的标准轴层数 {轴: 层}（[StatAxes]，可正可负：酒是加攻也易伤）
@export var eat_axes: Dictionary = {}
## DISH-01：饱腹期间只在走图时有用的效果 {键: 数}，键见 [DishRoad]。空 = 没有
@export var eat_road: Dictionary = {}

@export_group("魔兽持有")
## 212：**一件道具两套逻辑** —— 魔兽（[member EnemyDef.species] 不是 human）自己持有这件时用它代替 [member combat]；
## 那时 [member adjacency]、[member applies]、[member faith_bonuses] 都不生效（魔兽没有邻接、没有信仰）。
## null = 魔兽持有时和玩家一样。掉下来就是玩家版（同一件，不换 id）
@export var wild: CombatProfile
## 212：魔兽持有时的「打中后施加」（写法同 [member applies]）
@export var wild_applies: Array[ElementApply] = []

@export_group("附魔")
## 175 第三批（作者定：所有附魔都视为铸牌附魔）：预置附魔 —— 实例的 `state.enchant`（铸牌附上的）覆盖它，见 [Forge]
@export var enchant: EnchantDef

@export_group("耐久")
## 148：耐久（次数制，魔晶石）。为空 = 不会用坏。剩几次记在实例上（[method ItemInstance.charges]）
@export var wear: WearProfile
## 246 补充二：魔晶石的元素家族（`fire` / `frost` / `lightning`）—— 掉落里滚到它就在同家族的三品里等概率换一件（[CrystalRoll]）。
## 空 = 不换品（清明、琥珀这样的通用供给）
@export var crystal_family: StringName = &""

@export_group("生长")
## 207：自然系专属的生长（种子 → 茎叶 → 绽放）。为空 = 不会长。走到哪一阶记在实例上（[GrowthProfile]）
@export var growth: GrowthProfile

@export_group("主属性")
## MARCUS-03：这件的【主属性】（授勋与军械保养读它）。空 = 按类型取：武器是直接伤害 `damage`，盾是格挡 `block`，其余没有；
## 写 `none` = 明确不可授勋（纯材料、没有可调强度的规则物）；写一项属性键 = 指定这一项（[MarcusAward.primary_of]）
@export var primary_stat: StringName = &""


## 定义是否完整可用。资产批量校验与单元测试用。
func is_valid() -> bool:
	return id != &"" and shape != null and shape.is_valid()


## 该定义在指定旋转下的占格。
func cells_rotated(rot: int) -> Array[Vector2i]:
	if shape == null:
		return [] as Array[Vector2i]
	return shape.cells_rotated(rot)


## 占格数；形状为空算 0（那是非法定义，导入器拦着，库里没有）
func cell_count() -> int:
	return shape.cell_count() if shape != null else 0
