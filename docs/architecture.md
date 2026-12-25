# 背包搜打撤 — 架构设计文档

> 引擎：Godot 4.7 (Forward+ / Jolt) ｜ 状态：M1～M6、069 进阶难度与猎手、第 7 阶段侵蚀都已落地，第 8 阶段内容扩充进行中（现状见 [status.md](status.md)，版本与变更记录见 [changelog.md](changelog.md)）

## 0. 游戏概述

一款 **roguelite + 背包构筑 + 自动战斗 + 搜刮撤离** 的混合玩法游戏。

核心循环：

```
进入地图 → 选择路线深入 → 遭遇战（自动战斗）→ 搜刮敌人掉落
   → 受背包格子限制做取舍 → 继续深入（更高风险/更高收益）或撤离
   → 撤离成功则战利品进入仓库；死亡则全部丢失
```

四大机制：

1. **异形格子背包**：物品占据不同形状/尺寸的格子，可旋转，跨容器拖拽。
   空间模型以《背包乱斗》为准：**棋盘 + 玩家自己放包体拼出可用区，没有装备栏**（见 3.2）
2. **自动战斗**：背包内物品编译成战斗能力，双方自动对轰，邻接关系影响数值
3. **肉鸽地图**：程序化生成的点线图，可插拔多种生成形态
4. **搜刮系统**：战后搜索敌人尸体，渐进式揭示掉落物（三角洲行动风格）

**世界观**（第 8 阶段 8-4 起，报告 079）：剑与魔法；作者的小说只是参考背景，**神话背景才是重点**（作者定的主线：概念 → 神 → 物质与生物；诸神合造人类让其选信仰；信力反噬让神堕落获人性；四元素融合成元素之神、被诸神分裂击杀 → 魔法王国灭亡），**帝国是必要的背景**，角色可以有各种身份（身份定立场与开局，种族定赐福），见 [worldview/worldview.md](worldview/worldview.md)（世界观文件夹 `docs/worldview/`，概念与神明的提议见同夹 concepts-and-gods.md；一 神话、二 帝国与诅咒之地、三 怎么撑起游戏、四 参考背景、五 等作者拍板）。
开发期的现代道具（枪械等）**保留数据、封存不用**：`ItemDef.SEALED` 标签，`ItemDatabase.ids()` 一处拦（3.1），导入器拦开局装备 / 初始包 / 招牌 / 事件引用它。

---

## 1. 架构总原则

### 1.1 逻辑与表现彻底分离

**所有游戏逻辑写成不继承 `Node` 的纯类**（`RefCounted` / `Resource`），场景树只负责渲染和输入。

`res://core/` 目录下任何文件 `grep "extends Node"` 都应该搜不到 —— 这是架构没跑偏的自检指标。

这一条决定了后续能否实现：

- 存档（状态可直接序列化，不依赖场景树）
- 战斗回放与倍速
- 批量模拟（一秒跑一万场战斗做数值平衡）
- 单元测试（不需要启动场景）

如果一开始把格子做成 `Control` 子节点、把战斗状态存在节点上，后面全部要重写。

### 1.2 命令进、信号出

UI 调用服务方法（`InventoryService.move(...)`），服务改完状态后发信号，UI 收到信号后**从状态完整重建视图**，不做增量猜测。

增量渲染是背包类游戏 bug 的主要来源（拖拽中断、跨容器失败回滚、旋转撤销等场景下增量状态极易与真实状态脱节）。

### 1.3 信号只传 UI 通知，没有全局 EventBus

逻辑层之间用直接引用（`RunState.board`、`flow.run`），**不要**让战斗结算、掉落生成靠全局信号串起来 —— 那样既没法单步调试，也没法脱离场景批量模拟。

信号的唯一职责是：逻辑层 → 表现层的单向广播。**项目里没有全局 `EventBus`**（设计稿里有，M6 落地时去掉了，见 2 节与 v1.52）：
每个逻辑类发自己的信号（`GridInventory.changed`、`RunState.phase_changed`、`GameFlow.screen_changed`……），每一屏只订阅自己要的。

### 1.3.1 依赖方向：底下的层不认识上面的层（101 第 5 刀）

`core/` 不认识 `ui/`，`core/battle`、`core/inventory`、`core/sets` 不认识 `core/run`。这不是洁癖 —— 反向依赖一旦长出来，
逻辑层就再也不能单独跑（沙盒、无头批量模拟、将来换一套界面都得连着拖上一堆控件），而且**编译不红、测试也不红**，
所以由 `tests/test_layering.gd` 按源码查：`core/` 里出现 `ui/` 的类名或 `res://ui/` 的路径就红，底下三棵树里出现 `core/run` 的也红；
确有理由的写进那个套件的白名单并写原因。

几条反向依赖原来长在哪、现在怎么走（101 第 5 刀）：

| 原来 | 现在 |
|---|---|
| `GameFlow` 给 `ItemTooltip.faith_probe` 设探针 | `GameFlow` 发 `run_changed(state)` 并提供 `faith_status()`；`GameDirector` 收到信号才去设探针 |
| `TextTemplate.COLORS` 直接引调色板 | 文本层只产出带颜色**名**的样式码（`[color=@hp]`），`UiPalette.STYLE_COLORS` + `UiPalette.resolve_styles()` 在画之前查表换成十六进制 |
| 事件文本与神罚日志问 `MapNodeStyle` 要点的名字 | 名字是文字，住在 `core/text/node_text.gd`（`NodeText.LABELS`）；`MapNodeStyle` 只留长相，它的 `label` 从 `NodeText` 取 |
| `GameSettings.bg_theme` 用 `UiPalette.has_bg_theme` 校验 | 设置层只存字符串；认不认得这个 id 由 `UiPalette.apply` 兜底成默认那档 |
| 屏幕脚本逐个控件 `add_theme_*_override` 贴颜色字体（121 前约 300 处） | **样式走 `UiTheme` 的变体，画布色走 `UiPalette`**（121）：`UiTheme.build(settings)` 按设置生成一份 `Theme`（默认 CJK 字体与 14 号字、`ButtonPrimary / ButtonSecondary / ButtonDim`、`LabelTitle / LabelDim / LabelWarn`、`PanelDark / PanelLine`、`RichTextBody / RichTextSmall`），`install` 并进引擎默认主题、换底色 `refresh`；屏幕脚本设 `theme_type_variation` 或用 `UiTheme.label / panel / rich / mark`，剩下的覆写只有布局常量和注了「121 特例」的；`tests/ui/test_theme.gd` 的棘轮挡回潮。整套换皮只换 `UiTheme._fill` |
| 编译器与套装经 `FaithState`（`core/run`）看休眠 | `FaithState` 与标签词汇 `FaithTags` 搬进 `core/inventory` —— 这条规则只看容器与标签，本来就不认识具体的神 |
| `CombatantSpec.flags["undying_sec"]` 字符串键 | 带类型的字段 `CombatantSpec.undying_sec`（结算规则留在内核，但拼错键名不会再默默失效） |
| 一张 `EffectRegistry` 里装着一局的全部构件 | 按层拆三张：`EffectRegistry`（战斗）、`LootRegistry`（战利品）、`RunRegistry`（一局）；内容管线要的全表由 `core/authoring/content_registries.gd` 合起来 |
| 信仰的 8 条 perk 拿着编译好的 `CombatantSpec` 再改一遍（101 第 5 刀停下的那条） | `FaithPerk.compile_into(input)`：perk 只往 `CompileInput`（`core/battle`）里放东西，编译器自己并（105，见 4.2）。`CompileInput` / `ScopedMod` 都在 `core/battle`，不认识 `core/run` |

### 1.4 随机数分流

`RunRNG` 按用途开独立随机流：`map` / `loot` / `battle` / `shop` / `event`。

每个流的种子 = `hash(run_seed, stream_name, context_index)`。

否则改动战斗中的一次随机调用，整张地图都会变化，bug 无法复现。

---

## 2. 模块依赖与连接方式

```
                      ┌──────────────────────────────┐
                      │  GameDirector (ui/game 场景根) │  持有 GameFlow —— 场景流状态机（纯逻辑，8 节）
                      │  RunState / MetaState (纯逻辑)│  一局 / 跨局的全部数据，flow 持有，不是 autoload
                      │  信号：逻辑 → UI 单向         │  没有 EventBus：每一屏订阅自己要的信号
                      └───────────────┬──────────────┘
                                      │ 持有
      ┌──────────────┬────────────────┼──────────────┬──────────────┐
      ▼              ▼                ▼              ▼              ▼
 GridInventory   MapGraph         BattleSim      LootRoller      RunRNG
  (纯逻辑)    + MapNavigator       (纯逻辑)       (纯逻辑)     (分流随机源)
      │         + MapGenerator*        │              │
      │           (可插拔)             │              │
      │              ▲                 │              │
      │        ActionClock ──► ErosionField           │
      │        (行动计数)      (侵蚀推进/惩罚)        │
      │              │                 │              │
      │ 快照 ──► CombatantSpec ────────┘  EventLog[]  │ 填充
      │                                        │      ▼
      │                                        │  GridInventory(尸体容器)
 ═════╪════════════════════════════════════════╪══════════╪════════════
      ▲              ▲                         ▲          ▲   只读 + 发命令
 InventoryView   MapView                  BattleView   SearchView
                (+ LayoutStrategy*)
 (Control 场景层：订阅信号，不持有游戏状态)
```

带 `*` 的是**策略接口**，存在多个实现，可在运行时按章节/配置切换。

---

## 3. M1 · 网格背包系统（地基，最先实现）

### 3.1 数据结构

> 封存（079）：带 `sealed` 标签的 `ItemDef` 按 id 取得到（`get_def`，旧存档与仓库照认），但不在 `ItemDatabase.ids()` 里 —— 搜索、掉落、商店、敌人装备、图鉴、编辑器的候选都从它拿，所以封存只拦这一处；全部用 `all_ids()`。

```gdscript
# core/inventory/item_shape.gd —— 静态形状定义
class_name ItemShape extends Resource
@export var cells: Array[Vector2i] = [Vector2i(0,0)]   # 相对原点的占格
# 运行时预计算 4 个旋转：(x, y) -> (-y, x)，平移到 min = (0, 0) 后排序，
# 得到与书写方式无关的规范形式

# core/inventory/item_def.gd —— 静态定义，全局共享只读
class_name ItemDef extends Resource
@export var id: StringName
@export var shape: ItemShape
@export var rarity: int
@export var tags: Array[StringName]

# —— 包体 ——
@export var is_bag: bool = false               # 本物品是否是「包」
@export var bag_accept_tags: Array[StringName] # 包内准入标签，空 = 不限

@export var bag_mods: Array[StatModifier]      # 仅 is_bag 时生效，作用于内容物

# —— 战斗 ——
@export var combat: CombatProfile              # 冷却、基础属性、是否主动；空 = 不参战
@export var adjacency: AdjacencyProfile        # 邻接标记（增益／受益）；空 = 与邻居无互动

# core/inventory/item_instance.gd —— 运行时实例，可变
class_name ItemInstance extends RefCounted
var uid: int             # 全局自增唯一 id
var def: ItemDef
var rotation: int        # 0..3
var origin: Vector2i     # 在所属容器中的锚点
var container_id: int
var state: Dictionary    # 耐久 / 充能 / 随机词条 / locked
```

**`ItemDef`（共享只读）与 `ItemInstance`（运行时可变）必须分开。**
存档只写 `def.id` 字符串 + `state`，不写 Resource 路径 —— 否则改动资源路径会导致存档失效。

### 3.2 空间模型：棋盘 + 包体，不是固定网格

这是整个背包系统的核心规则，**照《背包乱斗》的结构来**，不要凭「背包构筑大概长这样」的印象设计。

#### 两种容器模式

| 模式 | `requires_bag` | 用途 | 规则 |
|---|---|---|---|
| **棋盘** | `true` | 玩家的作战背包 | 盘面固定（如 7x9），**开局全部不可用**；可用格来自玩家放上去的「包」 |
| **自由容器** | `false` | 地上、敌人尸体、商店货架 | 整片可用，物品直接摆放 |

两种模式共用同一个 `GridInventory` 实现，只差一个开关。

#### 棋盘上的两层占用

棋盘有两张互相独立的占用表：

```gdscript
var _bag_owner: PackedInt32Array   # 该格被哪个包覆盖，0 = 未覆盖
var _occ: PackedInt32Array         # 该格被哪件非包物品占据，0 = 空
```

一个格子可以「被包 B 覆盖」同时「被物品 I 占据」。放置规则由此分成两套：

- **放包**：每格须在盘内、未被其他包覆盖。包之间不能重叠，但包不需要被覆盖。
- **放普通物品**：每格须被**某个**包覆盖，它碰到的**每一个**包的 `bag_accept_tags` 都须接受此物品，且这些格上没有其他物品。

#### 可以跨包，跨着的算压得最多的那只

一件东西可以横跨几个相邻的包，只要每一格都有包覆盖。归属永远只有一处（作者 2026-12-24，早先是谁的都不算）：

- **`bag_of` 先认整件落在里面的；跨着的算压着格子最多的那只**，一样多算上面的，再一样算左边的（`BagStrap.home_of`）。
  吃它的加成、算它的件数和重量，别的包只是被压住几格。镜面背囊、裂隙双袋、梭匣、护送夹袋、井口袋、寄存和献祭类这些自有规矩的包不收跨着的。
- **拿起包只带走整件在里面的。** 跨包的那件带不走（另一半在别的包里）、也留不下
  （少了一半依托）—— 它被一并摘下，记着原来的全局位置：包原样放回它就回去，放到别处它就**脱落**到地上。

#### 包在自由容器里只是普通物品

一个包被当作战利品搜到时，它躺在尸体容器里就是件普通异形物品，不提供任何格子。**包只有放到棋盘上才作为包生效。** 这条规则省掉了「容器套容器」的递归，实现和心智负担都大幅下降。

#### 包自己的效果（209）

包除了格子还能带效果，都只对**装在这个包里**的东西生效（按 `GridInventory.bag_of` 认归属，跨包的只算一只）：

- `bag_mods`：对包里的道具加属性；
- `bag_target_tags`（410）：包的战斗效果（`bag_mods`、下面两个倍率）只给带这些标签之一的东西，空 = 都给。不对口的放得进，只是没有加成。规则是「包里的某类道具：它本来做的事更强」，不按件数白给属性；
- `bag_amount_mult`（410）：包内数值倍率，对口的东西自己的资源数（基础属性里正的 `max_*` / `regen_*`、规则里写死的 `ChangeResource` 获得量）乘它，取整（药草囊 ×1.25）；
- `bag_give_mult`（410）：对口的东西给出去的加成（增益格的 `grant_mods`、供给的 `feed_mods`，含弓和法杖轮读的那一下）乘它（箭囊 ×1.5、工具卷 ×1.3）；
- `bag_extra_uses`（443）：对口的东西里「每场限 N 次」的规则（`UsesCost`）改成 N + 它，编译时改副本（药水带 +1：伤药 1 → 2、治愈药剂 3 → 4）；
- `bag_wear_free`：包里的魔晶石不耗耐久（`WearModule` 跳过）；
- `bag_value_mult`：包里的东西撤离时的价值乘它（`ItemValue.of_in(inst, board)`，结算 `RunResult` 用它）。商店卖出走卖货箱、没有包，不吃这一项；
- `bag_weight_mult`：包里的东西负重乘它（`ItemWeight.of_in` / `total`）。

悬浮窗：战斗效果合成一行「包里的武器：耗耐力 -20%」（`ItemTooltip.bag_effect_line`），三个局内字段各出一句（`ItemTooltip.bag_field_lines`），底栏的价值与重量也按所在的包算。非包道具写这三个字段导入器提醒，倍率为负报错。

#### 没有装备栏

武器、护甲、药水与其他一切物品一样占棋盘格子。**空间是唯一的约束** —— 一把 1x3 的步枪值不值得带，取决于它挤掉的三格能换来什么。任何品类的免费槽位都会把这个取舍取消掉，因此不设装备栏。

需要「只收某类物品」的语义时，用**包体**表达（比如只收药水的药水带），而不是用独立槽位。

### 3.3 GridInventory：一个类服务所有容器

```gdscript
class_name GridInventory extends RefCounted
signal changed

var id: int
var size: Vector2i
var requires_bag: bool = false      # true = 棋盘模式
var accept_filter: Callable          # 容器级准入回调，无效 = 不限（仓库接 MetaState.keeps；140 删了准入标签）
var _occ: PackedInt32Array
var _bag_owner: PackedInt32Array
var _items: Dictionary              # uid -> ItemInstance
var _blocked: PackedByteArray       # 自由容器的非矩形支持

# 放置与移除
func can_place_item(inst, origin, rot) -> bool
func place(inst, origin, rot) -> bool
func remove(uid) -> ItemInstance          # 非空的包拒绝直接移除
func find_first_fit(def, allow_rotate) -> Dictionary
func try_add(inst, allow_rotate) -> bool

# 顶替式放置（3.3.1）
func terrain_allows(def, origin, rot) -> bool       # 只看地形，不看谁占着
func displaced_by(def, origin, rot, ignore) -> Array[int]
func place_displacing(inst, origin, rot)            # 成功返回被顶出的实例，失败 null

# 包与容纳关系
func is_covered(c: Vector2i) -> bool
func bag_at(c: Vector2i) -> int           # 覆盖该格的包 uid
func bag_of(uid: int) -> int              # 整件装着它的包；跨包的返回 EMPTY_UID
func bags_touching(uid: int) -> Array[int]  # 碰到的所有包
func straddlers_of(bag_uid: int) -> Array[int]  # 压在该包上但没整件落进来的
func contents_of(bag_uid: int) -> Array[int]
func detach_bag(bag_uid) -> Dictionary    # 连内容物一起摘下，记录相对偏移
func attach_bag(payload, origin, rot) -> bool   # 严格版：一件不能少，给「原样放回」用
func bag_fit_report(payload, origin, rot) -> Dictionary        # {ok, fallen}，不改状态
func attach_bag_shedding(payload, origin, rot) -> Dictionary   # 依附不上的脱落并交还
```

玩家棋盘、敌人尸体、商店货架、仓库全部复用这一个类。不要为它们另写实现 —— 掉落系统几乎零成本，正是因为这里没有分叉。

**地上不在此列**，它是个列表容器（3.4）。两者的共同部分抽在 `ItemContainer` 里：

```gdscript
@abstract class_name ItemContainer extends RefCounted
signal changed
func begin_batch() / end_batch()                  # 变更合批
@abstract func get_item(uid) -> ItemInstance
@abstract func has_item(uid) -> bool
@abstract func items() -> Array
@abstract func item_count() -> int
@abstract func remove(uid) -> ItemInstance
@abstract func admit(inst) -> bool                # 「随便找个地方放下」
@abstract func can_admit(def) -> bool             # admit 会不会成功，不改状态
```

基类只收**变更通知**与**按 uid 取放**，空间语义一个字都不进来。
`can_admit` 是搬运的前置：先 remove 再发现目标收不下，就得把东西塞回源容器，
而「塞回原位」在空间容器里未必还办得到。先问后动，收不下时源容器连碰都不用碰。

**一切道具都能转，没有「不可旋转」这个设定。** 曾经有过一个 `can_rotate` 开关，
用来钉死某些装备的朝向 —— 删了。一件占两格的东西横着还是竖着，是玩家在棋盘上的
空间取舍，不是内容作者该替他做的决定；而一个永远为 true 的字段，
只会让每一处旋转路径都多一层没有意义的分支。

**包也能转，连同里面的东西。** 内容物记的是**本地坐标** —— 相对包原点、折回包 rot 0
坐标系的位置与朝向；包换个朝向，内容物按同一个变换跟着转。包怎么转它们就怎么转，
竖着的步枪跟着变横、左上角的方块转到右上角，整件在包里的东西**永远还在包里**，
一件不掉。这就是本地坐标与全局坐标的区别（`GridInventory.to_local` / `to_global`，
逆变换在 `ItemShape.untransform_point`）。

会脱落的只有**跨包的**那些（3.2）：它们不属于这个包，带不走；包一走又少了半边依托。
它们连同原来的全局位置一起被摘下 —— 包原样放回，它们就回到原处；放到别处或换了朝向，
原处的依托没了，它们**脱落**到地上。拖拽残影上把它们压暗描橙，放手前就看得见。

> 第一版曾让内容物**不**跟着转、留在原处、出了轮廓就脱落。实际一试，一个明明整件在包里
> 的东西转一下就掉出来 —— 那不是脱落，是旋转出错。改成本地坐标之后，脱落只剩跨包这一种，
> 语义正好对上「依附不上才脱落」。

实现上只有一条路径：`bag_fit_report` 回答「包放不放得下、哪几件会脱落」，
`attach_bag_shedding` 照报告执行；拖拽中按 R 转包走的就是这一段。没有单独的「原地转」API（140 删了 `rotate_item` / `rotate_bag`，
生产没人调）：将来要原地转 = `detach_bag` 之后 `attach_bag_shedding(payload, origin, 新朝向)` 一行，不会和拖拽给出不同的脱落结果。
`attach_bag` 保留为**一件不能少**的严格版，只给「原样放回」用。

脱落的东西没地方去（没有地上、或地上满了）时，整件事不成立，包连同内容物退回原处。
预览提前判红 —— 不给做不到的承诺。

#### 3.3.1 顶替式放置

压在别人身上放手，挡路的被**挤出来**交还给调用方。没有它，换装就得先把旧的拖走、
再把新的拖进来 —— 每一次微调都是两次操作，而微调正是这类游戏里做得最频繁的事。

关键是把两种「放不进去」分开：

| 情况 | 判据 | 表现 |
|---|---|---|
| 地形不允许 | 出界、禁用格、没被包覆盖、跨了两个包、标签不收 | 红，只能拒绝 |
| 地形允许但压着别人 | `terrain_allows` 为真而 `can_place_def` 为假 | 黄，会顶掉 |
| 干净落点 | `can_place_def` 为真 | 绿 |

两条路径**共用同一套地形判断**（`_terrain_ok`）。各写一份的话，顶替迟早绕过某条校验，
出现「直接拖进去不行、顶着别人反而进得去」这种玩家看不懂的事。

**包不参与顶替。** 包是棋盘的地基：往包上丢东西该落进包里，而不是把包连同一整袋内容物掀掉；
反过来拖一个包去顶掉另一个包，内容物也没有着落。两个方向都拒绝，
被顶的只可能是普通物品。

被顶出来的物品处于**游离态**，谁也不持有，调用方必须给它们找地方。表现层的规则是：

- **一件** → 直接拿在手上。那几乎总是接下来要挪的东西，顶掉它再去地上翻出来纯属多余。
- **多于一件** → 全部到地上。手只有一只。
- **地上不存在或塞不下** → 整件事作废，容器原样不动，预览提前判红。

最后一条是硬要求：只塞进去一半、另一半留在手上，玩家根本追不过来。
所有失败路径都必须让容器毫发无损 —— 顶替这类操作，成功时一眼看得出对错，
出问题的永远是中途放弃的那条路，而界面上只表现为「这一下好像没反应」。

### 3.4 地上与作战区

#### 地上是个列表，位置只是样子

它由 `ItemStash` 实现，**没有格坐标、没有占格**。128（作者定）起它改名「地上」（原「暂存区」），界面上不再画框：
格子外的整块屏幕就是地上，拖出背包放手在哪就落在哪（`GroundLayer` 按道具形状画在落点上；不重叠，相遇弹开（180））。
每件记一个落点 `ItemStash.spots`（uid → 归一化 0～1 的屏幕坐标，存档带着；旧档没有就自动从左下角铺开），
**地上的位置只是样子**：不占格、不参与任何规则，下面这条理由原样成立。核心层不碰撞，画面层保证不重叠（180 §2.2）。
198：画面层的碰撞、找支撑、推开面板、落稳朝向都按**轮廓**（`ItemSilhouette`：有道具图按透明通道，没图按格子外形；凸块 ≤ 6 块，两两用分离轴），不按格子的包围盒 —— 落点仍是包围盒左上角、仍只是样子，存档格式不变。
198 补充一（作者选「自由角度」）：地上的东西可以**斜着躺** —— 四向 `rotation` 之外每件一个斜度 `ItemStash.tilts`（绕轮廓重心，顺时针为正，(−45°, 45°]，捡起即丢；存档落点斜着的多一项 `[x, y, 斜度°]`，斜着的落点记斜着的包围盒左上角）。
`GroundLayer` 的小解算有转动、重力（与落地动画同一个 g）、摩擦（物件 0.6、地面 / 面板 / 屏边 0.8）、质量 = √重量、接触点（`ItemSilhouette.contact`，平底边两个点、块解法）、睡眠（静 0.1 s 且重心在接触点区间上方；卡着的静 0.5 s），重叠只挪位置不留速度；
落稳时站不住（`is_stable`）的进解算 —— 堆上的会翻、会斜靠、会滑到停；每件醒着总共 1.5 s（被邻居碰醒不重新计时，醒够的当推不动；还在倒的多给一段），一整轮从最后一次新落稳起 6 s 兜底；
收尾 `normalize_pose` 斜过 45° 换相邻四向（画面不跳），还在倒的从当前姿态再落一次（不连带上面的件），压着 4 像素以内的就地推开，同一件收尾时落两次后不再按站不住解算。点选、描边、`item_bounds` 都按斜着的；夹进屏里按轮廓（透明的一圈可出屏）。
134：东西落到地上有个**落地动画**，同样只是样子 —— `GroundLayer` 记着见过的 uid，多出来的从起点落到落点（缓出 + 小弹跳，0.28 秒）；
起点 `ItemStash.landing_from` 是界面层写的运行时字典（不存档）：拖拽放手 = 松手时残影的左上角、顶出 / 全部拾取从原来那一格、地上单击放回原处就地（`true`）、没写的从落点上方竖直落下；读档 / 回到存过东西的点不播。
162 补充二（作者定「固定朝下方掉落，且有重心系统……模拟重力加速度」）：给了起点像素的**竖直往下掉** —— `GroundLayer.spot_below` 让重心 x 不变，落到 `floor_under`（这一列往下第一个登记面板的上沿，没有就是屏幕底）上，
朝向转到 `ItemSilhouette.rest_rotation`（198：重心落在支撑面上方的先选；再取重心离底边最近；并列取更宽、再并列不转），落点与朝向**立刻写成终态**（`set_spot`、`inst.rotation`），动画只是样子：
重力 `g = LAND_G（2）× 屏高 / 秒²`，密度 ≥ 2 的「沉」不封顶、触地按速度弹 2～6 像素，其余「飘」末速度 0.5 屏高 / 秒（包 0.35）、弹 6、左右摆 ±3（包 ±5）；途中画起手朝向的格子、绕重心转（转角 = 总角 × 落了几成²），触地正好转到位。
托在面板上沿的记在 `_support`，面板 `unreserve` 时从现在的位置再掉一次。地上的件之间不堆叠；落稳后压着别人就按半弹性碰撞弹开（180 §2.2，见下）。半空中照样能抓（按此刻的位置、缩放、转角反推格子）。
**双击地上的东西**：有面板接地上就是面板的事（放得下进棋盘、放不下提示）；没有面板时导演转给最上面那一屏的 `GameScreen.ground_double_clicked` ——
地图 / 事件屏「进包 + 打开背包」，放不下就只开背包、面板里提示；没有背包按钮的屏不接。

把它做成网格容器，等于凭空发明一套「地上也要会整理」的玩法 ——
而那正是这个区域存在的目的所反对的：它是让玩家腾手的地方，不是第二个要动脑子的棋盘。
真正的空间取舍只该发生在棋盘上，那里才是 build。

`capacity` 为 0 表示不限，是留给数值设计的口子。该放几件现在没定，
所以默认不限 —— 不在代码里替设计拍板。

一条限制：**带内容物的包收不进列表**。列表装不下「包 + 各内容物的相对位置」，
放进去就等于把摆好的一袋东西打散。要收起来先掏空，
与「带东西的包不能旋转」（3.3）是同一条简化。

#### 地上的道具 = 不存在

它是**一个点上**的一块临时摆放区（搜出道具、战后搜刮战利品时用来腾挪位置），
**走出这个发生过事的点时连同里面的道具一起留在那里**（作者定案，058 第 3 条；实现见下）。它不是第二个背包，也不是仓库。
界面上它**没有框**（084 / 128，作者定）：棋盘外的一切空间都是地上 —— 拖出棋盘放手就落在放手点，不限大小（理论上限 = 棋盘 + 敌人棋盘的件数）。

**一个节点一层地**（128）：`GameDirector` 持有唯一一份 `GroundLayer`（`GroundLayer.current()`），盖在整个屏栈上面，只有道具本身接鼠标；
在点上的各屏（地图、背包、战利品、搜索、战前准备、商店、休息、神坛、保险箱、事件）看到的都是同一片地，战斗回放、结算与局外不画。
各屏的面板向它登记（`reserve`，`GameScreen._panel` 自动登记，关了自动撤销）：地上的东西被面板盖住就推到最近的空处，面板关了也不挪回；
放到面板上同样算地上，落点推到面板外。离开一个点时落点跟着东西留在那个点上（`NodeStorageModule.spots`），回来还在原处。

因此凡是「棋盘之外」的东西，对任何系统都不可见：

| 系统 | 只看 |
|---|---|
| 战斗编译（4.2） | 棋盘上的非包物品 |
| 套装计数（9.1） | 棋盘上的非包物品 |
| 道具自带的跨域效果（9.2） | 棋盘上的物品 |

实现上没有特殊处理 —— 各系统一律只遍历棋盘容器，「地上不算数」是这条规则的**结果**，
不需要任何一处写 `if in_staging`。

唯一的例外在 UI：离开前若地上还有值得提的道具，应当提示玩家可能遗落。这是提示，不是挽留。

#### 何时清空：一移动就清（离开一次、进入一次）

作者 2026-09-24 改的规则（报告 080，覆盖 060 的「只有走出发生过事的点才清」）：**地上只是节点内的临时区**。任何时候都能开背包把东西挪进去 ——
换信仰道具的置入顺序就靠它 —— 但一旦移动就没了。双重检查：`RunState.step_to` / `relocate` 走之前清一次（`_drop_storage_if_leaving`，发 `storage_dropped`），
头一回踩上一个点时 `_on_arrive` 再清一次，**在那个点的事发生之前**（不然事件给的东西刚到地上就被自己清掉）。空的不发信号；走不成（不相邻）不清。
`NodeEvents.last_handled_id` 仍记着最近发生过事的点（事件层要用），只是不再决定清不清。

离开点时**不弹提示**（109，作者定）：087 起地上按点保留、回来能拿，提示只是在复述一件没有损失的事。原来的提醒档位
（`GameSettings.storage_warn_*`）与地图屏的确认面板一起删了；只留地图日志里那一行「地上的 N 件留在了那里」（`StorageWarning.describe`）。

作者 2026-11-19 改：离开时地上还有东西，**点地图走之前先问一句**（「地上还有东西」：几件、值多少、回来还能拿；「走」/「先收拾」，可勾「不再提醒」）。开关是设置里的 `GameSettings.leave_ground_warn`（默认开）。只拦玩家点地图（`MapScreen.open_ground_warn`），`step` 本身和连走途中经过的点照旧直接走。

> 曾经的另一案是「整局保留、结算才清」（15 节第 7 项）。作者定的是按点清：地上是在一个点上腾出来的空间，节奏是每个点收拾一次。
> 两案对代码的要求相同 —— 各系统坚持「只看棋盘」，所以之前推迟决定没有阻塞任何模块。

### 3.5 跨容器移动必须原子化

```gdscript
# core/inventory/inventory_service.gd
func move(from: GridInventory, uid: int, to: GridInventory,
          origin: Vector2i, rot: int) -> bool:
    var inst := from.remove(uid)
    if inst == null:
        return false
    if not to.place(inst, origin, rot):
        from.place(inst, inst.origin, inst.rotation)   # 回滚，必须有
        return false
    return true          # 两个容器各自发 changed 信号（1.3），不经全局总线
```

漏掉回滚分支会导致"拖到非法位置物品消失"，这是此类系统最常见的严重 bug。

### 3.6 实现要点与 Godot 特定坑

1. **不要用 `GridContainer`** —— 它做不了跨格布局。用一个 `Control`（`InventoryView`）自己 `_draw()` 画网格线，物品作为子 `Control`，位置 = `cell_coord * CELL_PX`。

2. **不要用 Godot 内置的 `_get_drag_data` / `_can_drop_data`** —— 拖拽过程中无法响应旋转键，也无法做多格高亮预览。自己实现拖拽状态机：
   - 按下：记录 `dragging_uid`，从源容器 `remove`，创建 ghost
   - `_input`：更新 ghost 位置；R 键旋转；实时对目标容器 `can_place_def` 并高亮（合法绿 / 非法红）
   - 松开：调用 `InventoryService.move`，失败则放回原位
   - ghost 挂在独立 `CanvasLayer` 上，避免被父容器裁剪

3. **鼠标 → 格子的映射基于物品左上角，不是鼠标位置**：
   `origin = floor((mouse_pos - grab_offset) / CELL_PX)`
   否则大件物品手感极差。

4. **碰撞检测先用朴素双重循环**。10×8 网格不足 80 次判断，完全够用。等到实现"自动整理"的暴力搜索时再考虑位掩码优化，不要过早优化。

### 3.7 验收标准

能拖、能转、能跨容器、非法位置红色高亮、序列化成 JSON 再读回来状态完全一致。
此时它已经是一个可玩的"整理背包"沙盒，可以验证核心手感。

---

### 3.8 信仰：显式选择、三态（信仰重构 A，报告 329；取代 8-4 的「最后置入的信物决定激活」）

作者定的道具一级分类。**靠标签**：信仰道具带 `faith`，再带恰好一个信仰对象标签 `faith:<id>`（`FaithTags.PREFIX`；新教也是 `faith` + 专属标签）；
无信仰之物人人能用，而且**现实里也能存在的东西（皮甲、短刀、弓箭……）一律不归信仰**（作者定），带信仰标签的只有赐福之物、符号、神的遗物。信仰的名字、阵营（诸神 / 新教）、说明是内容种类 `faiths`（`FaithDef`，加一位神 = 加一份 JSON）；
**机制只看标签，不认具体的神**（`FaithState`，纯静态）。

- **选择**：`RunState.selected_faith`（神 id，空 = 不奉神）是唯一可写处，只由 `select_faith`（信物说明窗「奉为主信仰」/「不再奉神」）、
  `choose_starting_faith`（开局屏选的，`GameFlow.begin` 交过来）和读档改。拾取、挪动、旋转、整理、整包挪、交易、合成、从地上拿回来都不改。
  选择镜像到棋盘元数据 `FaithState.SELECTED_META`（`GridInventory.select_faith`），给只拿着棋盘的读者（套装、画灰、悬浮窗）。
- **有效信仰** = 选了、且棋盘上有这位神的**有效信物**（`ItemDef.is_anchor()`、没标不参战）—— 纯查询 `FaithState.connection` → `none / ok / benched / missing`。
  选了但没有有效信物 = **联系中断**：有效信仰为空、神赐停用、不记信力，**不自动换神**；同神信物回到棋盘就恢复。同神几件只维持一份联系。
  一次查询的快照是 `FaithContext`（`RunState.faith_context()`）。
- **编译器不扫棋盘**：`CompileInput.faith` 显式给有效信仰（玩家：`compile_player`；敌人、台架：`FaithState.assembled_tag`，信物都是一位神就是祂），
  编译结果记 `CombatantSpec.faith`（这一场的快照，进 `BattleInputCodec`）；战后信力按它记（`FaithPower.credit` 的快照参数）。
  `FaithState.board_tag`：记了选择的棋盘按选择，没记的（组装出来的）按 `assembled_tag`。
- **休眠** = 有信仰、不是有效的那个（不奉神时所有信仰道具都休眠）：**通常情况下完全不起作用** —— `BattleCompiler.compile` 第一步跳过它（不参战、不给也不吃邻接），`SetTracker` 不计它；占格照占、价值照算（087 的 `dormant_keeps_combat` 例外照旧）。
  **基础层与赐福层**（信仰重构 B，报告 330）：普通道具派生的赐福版（`ItemDef.is_blessed()`）休眠时只停神力层（`faith_bonuses`），基础层照常 —— 属性、规则、邻接、套装、生长、不压灰（`FaithState.keeps_base_layer` / `is_inert`；`dormant_uids` 只列整件休眠的）。手写信仰道具照上一条。
- **置入序号**（`ItemInstance.placed_seq`）不再决定信仰，只剩晶石装载归属（171「后来者优先」）读它；`FaithState.legacy_last_placed_tag` 只给旧档迁移（一局档 v4 → v5 读档时推一次选择）。
- **改信锁**：还没站上出生点、这一局结束、商店桌上有没成交的东西时不能改（`RunState.faith_switch_refusal`）；其余时间免费、不加冷却。
- **敌人只信一个神**（`EnemyLoadout.single_faith`）：信仰 = 组装偏好标签里的 `faith:xxx`，没有就是招牌 / 第一件信仰道具的，别的信仰的换掉；
  `min_weapons` / `weapon_tag` 保证至少一件会打的 —— 流派池按信仰分之后里面有护甲与零件。都是数据。
- **不写流派**：作者不提倡除套装以外的明确流派，道具的联动让玩家自然组成流派。信仰不是流派，`EnemyDef.schools` 只是组装偏好，不给玩家看。

界面：棋盘视图把休眠的画灰标「休眠」；背包面板、地图 HUD、开局屏各一句「信仰：…」。

**信力**（082，作者定）：激活了一个信仰之后，完成它指定的行为攒点数；点数过了几道阈值，信仰道具多出额外的功能。
- 行为是构件 `FaithDeed`（注册表 `FAITH_DEEDS`）：置入一定价值的道具、打仗、走路、进账、花钱、搜索、事件里选带标签的选项；信仰文件里列 `deeds`（各给几点）与 `thresholds`（非递减）。
- `FaithPower`（`run.faith_power`）每个信仰一个池子，只给此刻激活的信仰记；`RunState` 接线把一局里的事喂进去（`GridInventory.placed`、`Wallet.changed`、`battle_finished`、`travel.moved`、搜索会话的 `searched`、`NodeEvents.option_chosen`）。跟着存档走。
- 道具的额外功能写在道具上：`ItemDef.faith_bonuses`（`FaithBonus`：`tier`、`mods`、`rules`），只许信仰道具有；`BattleCompiler.compile` 多两个参数 `faith_tiers`（标签 → 阶）与 `faith_points`（标签 → 点数，095 的 scaled 模式用），tier ≤ 现在的并进那件道具 —— 仍是纯函数。
  编译之后 `RunState.compile_player` 还会套一次 `FaithPerk`（093，编译期钩子改 spec），所以战斗单位 = 编译器输出 + perk；这一层在 097 里列为待收口。
- **经验值与等级**（报告 372 第一批，379）：信力改名经验值，一局一池，存在 `LevelModule`（`modules.level`，`core/run/modules/level_module.gd`），规则在 `LevelRules`（`base_rules/level`：8 + n 的等级表、上限 30、各来源点数、难度系数、15 张牌的牌池）。来源：`battle_finished` 打赢按类别、`travel.moved` 第一次到更深一环、神坛献祭（`offer_at` 每座封顶）、神坛祷告（`AltarPray` 后果 + `PrayersLeft` 条件，钩子 `level_pray` / `level_prayers_left`）、事件 `GainXp`、各神行为（`FaithPower._add` 转进来）。`FaithPower.points_of` 有等级模块时读这一池（哪位神都读它），阶与神的阈值照旧比。每级三选一：`offer / pick / reroll / remove`，抽牌种子 `run_seed:level_cards:draws`；拿到的牌由 `defs()` 交给 `RunState.active_buff_defs()`，元素回响拼成一条代码造的战斗规则（`EchoStatus`）。重选次数只来自万神院（`RunState.faith_rerolls`，40 / 70 / 90 声望；434 删了科技【重选】，点过的退洞察），禁用次数来自科技【禁用】（`RunContext.level_removals`）；次数为 0 的键不摆。地图屏的选牌是叠层（`LevelPickPanel`），经验值管是读数组件 `level`（浮在地图上，不算进 `top_inset`）。
- ~~信力与祈愿分开~~（信仰重构 B，报告 330；372 起祈愿整个删掉，一局档 v7 → v8 把选的那位神的信力 × 2 记成经验值）：`FaithPower.points` 只在没有等级模块时用。
- **单位级信仰机制**（信仰重构 C，报告 331）：一位神的整套战斗机制是一条规则 —— 扳机 `FaithMechanicTrigger`（订阅几条事件、全部放行），效果按事件名分流（`SkillMomentum` / `HuntDismantle` / `EarthSupport`，`core/battle/faith/`），状态在 `RuleContext.state()`。perk 按 `part` 一阶一行，只有 part 0 编译。大地承托编译期按摆放算（`EarthSupport.layers`，纯函数），修饰按 uid 放 `CompileInput.item_mods`，编译器按 uid 升序并入。战记 `EFFECT_RESOLVED{effect: faith_mechanic}`，战斗账 `battle_summary.mechanic` 喂 `MechanicDeed`；`RunState.last_mechanic` 交给紧接着的掉落（`LootContext.battle_notes`）。
  信仰重构 D（报告 332）：扳机多了 `pulse`，频率层用 `FaithPulseCadence`（事件总放行，另按战斗时间轴整格自发一次，`event` 为空），日神窗口与自然周期治疗靠它；效果 `BruteRage` / `SunCycle` / `NatureRegrowth`。`MechanicDeed.per_count / cap` 按次给并封顶；`battle_summary.mechanic.low_hp_won`；秒杀不记战斗信力。
  信仰重构 E（报告 333）：六神对照台架 `tools/faith_bench.gd`（同一批流派木桩只差奉哪位神、几阶，对敌人池每档固定种子打，记胜率、时长、机制首触发与次数、每场信力）；各 perk 有按阶直接编的入口（`rule_at` / `compile_at`），台架与测试不必造一局。
  372 起没有祈愿：祈求赐福不花东西（神坛二选一，每座最多一次），秒杀只花体力。存档键 `faith_power`（一局档 v8；v7 的 `faith_progress` 迁进 `modules.level.xp`）。
- 切换信仰不清别的池子；继承（作者说可以）还没做。不信者、新教留空（作者定）。
- **信物里必然有一枚 1 格护符**（104，作者定）：每位诸神至少一件 1 格、带 `faith_anchor` 的道具（新教是占位，不查）；导入器批量导入完了守（`ContentImporter.validate_faith_charms`）。
- 104：「首次」「获得」这类判断**不放在行为构件里**（构件是共享的 Resource，不能记状态）：`RunState` 记 `owned_uids`（对过账的实例）/ `acquired_ids` / `placed_ids`（种类），
  离开一个点时对账一次（`reconcile_owned`），新出现在棋盘 / 地上 / 保险箱里的发 `item_acquired`；`place_item` 载荷带 `first_in_run`；战斗账带 `node_type` 与出手道具的 `id`。
- **信力节奏的量尺**（104）：`FaithPower.history` 每次加点（含献祭）记一条 `{step, node_type, faith, event, gained, total, tier}`，跟着存档、进 `RunResult.faith_history`；
  结算屏一行「信力节奏：第 N 步到 1 阶……」，开发版能导 `user://faith_history_<seed>.csv`。所有数都是占位，按测试重新规划。
- **神明总表是核心配置**（104）：`docs/gods.xlsx` 机器读的列（阈值、行为、献祭、等级效果、神名与神话定位、转化概率）由 `tools/gods_xlsx_to_json.gd` 写进信仰 JSON（其余字段原样保留），
  `GodsTable.check` 在 `tools/check_content.gd` 里对照，表与 JSON 对不上就红。读 xlsx 是 `XlsxReader`（zip + XML，只读值）。
- **科技树配置表是科技的唯一来源**（119）：`docs/techs.xlsx` 的「节点」「等级」两张表由 `tools/techs_xlsx_to_json.gd` **全量**生成 `techs/*.json` 与 `run_buffs/tech_*.json`（`tech_run_buff` 每级一条，`effect.buffs` 工具填；表里没有的删掉）和只读镜像 `docs/techs.md`，全有或全无；`TechsTable.check` 在 `tools/check_content.gd` 里对照（含镜像）。
  **改科技先改表**，别手改那些 JSON。是否点亮不进表：读存档的 `tech_levels`；开发区（基地仓库页右列，非导出包）每个科技一个数字框直接改它（`GameFlow.dev_set_tech_level`，效果走 `TechService.derive` 重算）。

### 3.9 生长与扎根（207，作者定）

自然之神的道具才会长（导入器拦：`growth` 只许写在带 `faith` + `faith:nature` 的道具上）。阶段不是几件道具，是**同一件的状态**，和魔晶石耐久一条路：

- **数据**：`ItemDef.growth: GrowthProfile`（`stages: Array[GrowthStage]`、`stage0_name`、`reset_on_leave`）。每阶：`name` / `prefix`（中英）、`after`（从上一阶起再走几步）、
  `lock`（`none` / `item` / `bag`）、`mods` + `rules`（**这一阶的终值，不累加**）、`bonus_pool: Array[GrowthBonus]` + `bonus_count`（到阶随机抽几条，`hash(局种子, uid, 阶)`）。
- **实例**：`state.growth_ticks` / `growth_stage` / `growth_bonus`（抽中的下标），读写都走 `GrowthProfile` 的静态函数；存档原样带走，读回来整数化（`normalize_state`）。
- **什么时候长**：`GrowthModule`（一局的模块，`RunModules.standard` 里）订 `travel.clock.advanced` —— 全局倒计时每走一步（走路、原地耗时）长一步，战斗不算；
  只数作战棋盘上**整件在包里**、**不休眠**的。一次最多升一阶，剩下的不结转。升阶发 `grown(uid, stage)`。
- **休眠**（自然不是当前信仰）：不长、不退，阶段加成不算（编译器 `dormant` 跳过），**锁保留**。
- **加成**：编译器第 4b 步旁（信仰加成之后）：当前阶的 `mods` 施加、`rules` 与抽中的额外效果并进 `bonus_rules[uid]`。
- **锁（扎根）**：`GridInventory.is_locked(uid)` —— 这件到了 `item` / `bag` 锁，或它是包、包里有一件到了 `bag` 锁（`bag_locked`）。只有 `growth_locks` 开着的棋盘才锁
  （`GrowthModule` 装的时候给一局的作战棋盘开，不进存档）；基地带回来的棋盘、仓库、容器都不锁。兑现在玩家能动东西的口上：
  `DragLayer` 按下（不拿起，发 `grab_refused` → 面板提示 `notice.rooted`）、换包（`_replaceable_bag`）、顶替（`_displaceable`、`GridInventory.place_displacing`）、
  `InventoryService.move` / `transfer_auto`（双击、全部拾取都走它）/ `_take_bag_apart`。**核心层 `remove` / `detach_bag` 不看锁**（结算、行动失败、死亡清棋盘照旧）。
  `GridTidy` 本来就不碰棋盘模式的格子，不用改。锁住的包里**别的东西照旧能动**。
- **清零**（`reset_on_leave`，默认真）：`GrowthModule` 记着棋盘上每件会长的道具的置入序号 —— 到了别的容器就清零，从别处回来（序号变了）也清零；
  拿在手上（`container_id == 0`）、包里挪位置（序号不变）不算。带回基地那一下 `MetaState._adopt` 清（`GrowthProfile.on_leave`）。
- **名字 / 悬浮窗**：`Names.of_item` 最前面加阶段前缀（`盛放的荆棘种子`）；悬浮窗一行「生长：茎叶（再 6 步绽放）　已扎根」+ 每阶一行（到了的亮、没到的灰）+ 抽中的额外效果。
- 首批三件：荆棘种子（反伤）、铁木苗（护甲）、月光草籽（回血 + 定时拔减益）。阶段变体图（`<id>@s1.png`）走 208 的实例变体图规则，没有图就画本图。

## 4. M2 · 自动战斗

### 4.1 核心决策：模拟与表现彻底分离

```
背包快照 ──compile()──► CombatantSpec ──BattleSim.run()──► EventLog[]
                                                              │
                                             BattleView 按时间轴回放
```

`BattleSim` 在**一帧内跑完整场战斗**，输出事件日志；`BattleView` 只是个播放器。

收益：

- 可瞬间模拟上万场战斗做数值平衡（做数值时会极大受益）
- 快进 / 倍速 / 暂停 / 回看零成本
- 结果确定性可复现，一个 seed 即可重现任何 bug
- 战斗逻辑完全可单元测试

#### 战斗中没有任何玩家操作

**玩家的操作只发生在战斗之外。战斗中除了观看与跳过，没有任何操作余地。**

这条把上面的分离从「一个划算的设计选择」变成了**唯一可能的实现**，并直接给出几个硬约束：

| 约束 | 后果 |
|---|---|
| 胜负在开战瞬间即完全确定 | 「跳过」就是把播放游标推到日志末尾，不需要「加速模拟」这种东西 |
| `BattleView` 只有播放控制 | 倍速、暂停、跳过；**不接收任何指向战场的输入** |
| 战斗期间背包 UI 一律禁用 | 不是「改了不生效」，而是根本改不了（见 4.5） |
| **`Effect.apply()` 必须同步完成** | 不得等待玩家输入，不存在「待玩家选择」的中间状态 |

最后一条是对**内容设计**的硬约束，需要在做道具编辑器时守住：任何效果都不能要求玩家做选择。
想表达「三选一」，只能用随机（走 `battle` 随机流）或确定性规则（如「选当前血量最低的目标」），
不能弹窗。

这也让效果系统省掉了一整套异步／挂起机制 —— 如果哪天要加玩家干预，那不是加一个效果，
而是推翻本节。

### 4.2 编译阶段（背包 → 战斗单位）

这是背包构筑类游戏的灵魂，必须独立成一个 pass：

```gdscript
# core/battle/compiler.gd
static func compile(board: GridInventory, input: CompileInput) -> CombatantSpec:
    # 1  只遍历棋盘容器（地上的物品不参战，见 3.4）
    # 2  各物品写入基础值（base 只在这里写，和第 7 步的 base_scale）
    # 3  包体效果：按 bag_of(uid) 聚合，把各包的效果施加给其内容物
    # 4  整单位的修饰：input.mods → 每一件参战道具（套装、一局 buff）
    # 4b 信力按阶解锁的功能（082）
    # 5  邻接标记点亮：数每件物品的增益/受益格被几个【不同的】物品占住（见下）
    # 6  打包 CompiledItem（先不算 max_hp）
    # 7  按件：input.scoped 逐条筛一批件，加修饰 / 缩放基础值 / 挂规则
    # 8  整单位：input.baseline_mods → 基线；input.rules → 单位级规则；轴初值；结算旗子
    # 9  max_hp = 基线生命 + Σ 每件生命（最后算，所以改基线的不用再手工补账）
```

**战斗单位只有这一个来源（105）。** 一场战斗的全部外来加成 —— 套装、一局 buff、信力、
信仰级效果、标准轴的开战层数、结算旗子 —— 都装进一个 `CompileInput` 再交给 `compile`。
在 105 之前，信仰的 8 条效果是编译完再拿着 `CombatantSpec` 改一遍，于是同一个单位有两个来源，
预估（拖动时重编译）与真打也就有了两套路径。现在 `core/run` 只负责翻译成 `CompileInput`，谁都不碰编译结果。

**按件的活交给 `ScopedMod`**（`core/battle/scoped_mod.gd`）：筛标签 / 只要有规则的 / 按种子挑几件，
然后给命中件加修饰、按因子缩放基础值（食物翻倍）、挂规则（规则里的「有道具出手」编译时绑成只听自己）。
四条按件的信仰效果（附魔、食物翻倍、按标签的属性修饰、献祭换急速）都是它的一个实例。
随机挑选的种子由调用方算好填进 `CompileInput.seed`（`hash(run_seed, "compile", 步数)`），
所以 `compile` **仍是纯函数** —— 同样的棋盘 + 同样的入参永远同样的结果，拖动预估挑的和真打挑的是同一批。

> **为什么搬家不改数值。** 乘算与加算可交换（`StatValue` 乘算相加后乘一次、加算最后加；133 之前是四个乘区按枚举顺序连乘），
> 所以第 7 步放在第 5 步之后还是之前，`total()` 一样；`base` 只有第 2 步写、第 7 步缩放，别处不碰；
> 规则是 append 到同一条尾巴上，次序不变。落地时录了四份金样（`tests/fixtures/compile_golden/`）逐件逐字段对过。

**一件道具两套逻辑（212）。** `ItemDef` 除了玩家用的 `combat` / `adjacency` / `applies`，还可以写 `wild: CombatProfile` + `wild_applies`
（`@export_group("魔兽持有")`）：魔兽 / 机关持有时用的那一面。开关是 `CompileInput.wild`（`EnemyKit.spec_of` 按 `EnemyDef.is_wild()` 填）：
为真时第 2 / 6 步按 `BattleCompiler.profile_of(def, true)` 取（没写 `wild` 的道具退回 `combat`），打中施加取 `wild_applies`，
信仰（`active_faith` 空、不判休眠、4b 不跑）与邻接（第 5 步）都不算。同一件道具只有一个定义 —— 图鉴、掉落、快照、IdAliases 都只认一件，
魔兽死了掉下来的就是玩家那一面。

#### 邻接标记：增益与受益

物品**轮廓之外的相邻格**上会标出记号，这些标记格被别的物品占住即被点亮。

参照作品用星形与菱形区分两类标记，那只是两个任意符号。**本作直接按语义命名**，
省掉「标记类型」与「效果方向」两个概念的拆分：

| 类别 | 含义 | 例子 |
|---|---|---|
| **增益** `grant` | 我给站在这些格子上的邻居加成 | 「磨刀石让相邻的武器增伤」 |
| **受益** `receive` | 站在这些格子上的邻居给我加成 | 「旁边每有一份食物，我就触发更快」 |

UI 上用什么图形表示这两类，是表现层的事，数据层不关心。

**受益格也能挂规则**（132）：`AdjacencyProfile.receive_rules` —— 每点亮一个受益格，**本件**多挂一份规则（同样走 `_attach`，来源记点亮它的邻居）；它跑在本件身上，所以时机不限，只是不许 costs。格子的点亮仍是编译期静态的摆放条件，不是事件条件。

**增益格除了加成还能挂规则**（108，作者定）：`AdjacencyProfile.grant_rules` 给每个点亮的邻居各挂一份规则（毒箭挨着弓：弓每次出手对手 +1 层中毒）。
挂上去的规则是**附加规则** —— 编译器唯一的入口 `BattleCompiler._attach`：深拷贝、把 `OnItemFired` 绑成只听宿主、在
`CompiledItem.attached` 记来源（道具 id 或 `faith:<id>`）。它以**宿主**身份跑（`item_stat` 读宿主、伤害来源是宿主 → 直接伤害），
日神附魔（`ScopedMod.rules`，第 7 步）走的是同一个入口。附加规则只许 `on_item_fired`、不许 costs、不许直接打毒 / 流血（导入 error）；
**它执行时不算宿主再出手一次**（`RuleEngine.evaluate` 听自己出手的规则不再发 `ITEM_FIRED`，否则会自己触发自己）。v5.48（报告 292）推广到多件：一次出手带起来的连带出手串里每件最多出手一次，已经出过手的件再被这一串触发只放效果、不再发 `ITEM_FIRED`（`RuleEngine._claim`）。
「配件自己的反应」仍用 `OnItemFired.LINKED`（规则以配件身份跑）；「武器出手时附带 X」统一走附加。反向的 `receive_rules` 等内容需要再加。

**附魔**（175 第三批，作者定：**所有附魔都视为铸牌附魔**）：道具的附魔是一份「三张铸炉映射表里各落到哪一行」的字典（`EnchantDef` 同构：`trigger / direction / rate / effect / target / tier / magnitude / element`），
实例的 `state.enchant`（铸牌附上的）覆盖定义预置的 `ItemDef.enchant`（`Forge.enchant_of`）。编译第 6 步由 `Forge.rule_of` 现拼成一条规则，经 `_attach` 挂到宿主上（来源 `enchant`，一把只挂一条）；
时机不限（表里有的那几种），不许 costs；「每次都触发」只许给「宿主出手时」「开战时」，别的时机落到每次都触发时换成 1 秒冷却（否则会自己点燃自己）。表里查不到了 → 拼不出、不挂，存档对账摘掉并报告（7.x 173）。
**命名**：`Names.of_item` = 耐久前缀 + 附魔前缀 + 定义名（悬浮窗、棋盘名牌、日志、结算同一个函数）；以后不再为「火焰长剑」造新定义，用前缀。日神附魔是整局赐福（`ScopedMod`），不是道具附魔，不并进来。
**三张表的形状**（195，作者定）：每件道具恰好一个材质标签（十种：金属、骨、皮革、石材、木、宝石、血肉、织物、草药、陶瓷；来源标签 `nature / crafted / magic` 三行镜像木 / 金属 / 宝石兜底，再后是 `default`）。时机表用途行乘**节奏系数**（`ForgeEntry.cadence_mult`：武器 ×0.75、盾 ×1、防具 ×1.25，固定节奏与每次都触发不乘，乘完不低于 `MIN_COOLDOWN`）。效果表材质行攻守两套三句（`effect / upgraded / bonus` 与 `guard_effect / guard_upgraded / guard_bonus`，各有 `*_amount_field`、`*_base`、前缀），用途行的 `stance` 选攻式或守式（盾、防具守式，其它攻式），**升阶、附带追加在基础句后面**，不再替换；用途不再改「给谁」，元素施加只在攻式。稀有度 0–5 六档：时机冷却逐档缩短、4 / 5 每次都触发；效果 2 起加升阶、3 起加附带，4 / 5 基础句再乘 `main_mult`；数值六档。

**第三面：装载与供给**（148，作者定，魔晶石 → 法杖；171 起晶石座是**装载格**，和受益格分开）：宿主写 `AdjacencyProfile.load_cells`（`load_filter` 空 = 魔晶石 `crystal`），
晶石写 `feed_mods / feed_rules / feed_filter` —— **晶石站在宿主的装载格上**、宿主命中 `feed_filter` 时，把这些交给宿主（一份，不按格数乘；规则走 `_attach`、以宿主身份跑，时机不限、不许 costs，同受益规则）。
**一颗晶石只给一把**（171，作者定「后来者优先」）：压着几把法杖的装载格，`BattleCompiler.load_assignments` 只给 `placed_seq` 最大的那把（一样大按 uid），被抢走的那把装载格按空算；
结果记进 `CombatantSpec.loads`（晶石 uid → 法杖 uid），悬浮窗与棋盘的装载格点亮都查它。编译器把真的供给了的晶石记进 `CombatantSpec.fed_uids`（耐久按它扣，7.4）；
用坏了的（`ItemInstance.is_broken()`）不再供给。
于是邻接三件事：我给邻居（grant，171 加 `grant_filter_all`：全部带上才算，句子里连写）、邻居给我（receive）、装上来的晶石给我（load / feed）。
「只改这件自己打出的伤害」靠伤害扳机的 `own_only`（来源 uid = 规则主人），魔晶石的「改成火焰」用它。

> **这不是宝石镶嵌。** 邻接标记是「谁挨着谁」，双方各占各的格子；宝石是放进宿主物品
> 孔位、不占网格、按宿主类型给不同效果的另一套系统，尚未实现。
> **`socket` / 「镶嵌」这组词留给宝石**，不要用在邻接标记上。

**关键约束：一件物品最多只能填另一件的一个增益格、一个受益格。**
一个大件压住目标的 3 个标记格，也只算 1 个。

#### 这一步是去重计数，不是匹配

由上述约束可直接得出：

```
点亮数 = 占住标记格的【不同物品】数量，上限为标记格总数
```

这是个去重计数，**天然与遍历顺序无关**，不需要任何匹配算法，也不存在确定性隐患。

只有当同一类标记的各个格子**含义各不相同**（一号格管伤害、二号格管冷却）时，才需要决定
「谁分配到哪个格」，那时才退化成真正的二分匹配。**本作不采用这种设计** —— 同一类标记的
各格同质。这条是硬约束，内容设计时不要越线；真要越线，先回来改这一节。

#### 数据形态

```gdscript
# core/battle/adjacency_profile.gd
class_name AdjacencyProfile extends Resource

## 标记格相对本物品原点的偏移。【随物品一起旋转】，
## 且必须与形状共用同一套规范化平移量（见 ItemShape.transform_point）——
## 否则转一下物品，标记位置就和实际生效的格子错开。
@export var grant_cells: Array[Vector2i] = []
@export var grant_filter: Array[StringName] = []   # 为空 = 不限
@export var grant_mods: Array[StatModifier] = []   # 每个符合条件的邻居各得一份

@export var receive_cells: Array[Vector2i] = []
@export var receive_filter: Array[StringName] = []
@export var receive_mods: Array[StatModifier] = [] # 点亮几格就得几份
```

编译期三步，全部与顺序无关：

```
对每件物品 A：
  1. 把 A 的标记偏移按 A 的朝向变换，得到绝对格坐标
  2. 收集这些格上的物品 uid，去重，按 filter 过滤 → 点亮列表
  3. 增益 → 列表里每个邻居各得一份
     受益 → A 自己得「点亮数」份
全部记完后，再按 4.3 的数值约定统一结算。
```

`compile` **必须是纯函数**：同样的背包永远编译出同样的 spec。
这样 UI 可以在玩家拖动物品时实时显示预计 DPS / 有效血量 —— 这是此类游戏的核心爽点。

#### 角色自带的基线属性

编译结果 = **角色基线 + 道具**。基线是一张属性表（`CombatantBaseline`），不是一个数字：

```gdscript
const DEFAULT_STATS := {"max_hp": 25.0, "max_stamina": 50.0}
```

**为什么不是一个 `base_hp` 参数**：那样只表达得了生命。玩家开局捡到一把枪，
却因为身上没有任何 `max_stamina` 道具而一发都打不出 —— 界面上还看不出为什么。
资源种类本来就是可扩展的（配一个 `max_xxx` 就多一种），基线必须同样可扩展。

**这是角色系统的占位。** 现在全局只有一份默认值；将来不同角色有不同的初始生命、
耐力与其他资源上限，届时由角色定义提供一份 `CombatantBaseline` 即可，
编译器与战斗一行不改。

#### 连结关系

编译期顺带记下**谁和谁通过增益／受益格连在一起**，写进 `CompiledItem.linked_uids`。

本作**没有「主武器」的设定**，所以「跟着某件特定道具一起触发」只能靠摆放上的连结
来表达：把配件贴在武器的增益格旁边，它就听得见那把武器出手
（`OnItemFired` 的 `LINKED` 来源）。这与参照作品的菱形槽是同一个意思 ——
连结关系由玩家摆出来，不是在 .tres 里配出来的。

**连结是对称的。** 「我给你加成」和「你给我加成」都算连着；非对称会让内容作者踩坑：
把配件贴上去，却只有一边听得见对方。

在编译期算好而不是运行时查棋盘，是因为战斗中背包本就冻结（4.1），
这样战斗层完全不需要认识 `GridInventory`。

### 4.3 数值约定（写编译器之前必须冻结）

这一节的每一条都会被**所有物品的数值标定所依赖**。事后改动任何一条，全部已配好的
内容都要重新平衡。因此在写 `compiler.gd` 的第一行之前就要定死。

#### 结算公式

```
终值 = 基础值 × max(0, 1 + 乘算之和) + 加算之和
```

- **只有一个乘区**（133，作者定）：所有乘算（百分比）先相加，再乘一次；两条 +20% 和 +15% 是 ×1.35，不是 ×1.2×1.15
- **加算在乘法之后相加**，不参与任何百分比放大
- 基础值写在物品定义上

一条属性修饰 `StatModifier` 只有三个字段：`stat`、`mode`（`ADD` 加算 / `MULT` 乘算，默认加算）、`amount`
（乘算是百分数，25 = +25%、−10 = −10%；加算是固定值）。正数扩大、负数缩小，同一个变量表达百分比和固定值。
编辑器在每条修饰下画一行灰字（`StatModifier.editor_hint()`）告诉作者这条是乘算还是加算、是扩大还是缩小、怎么和别的叠。

加算不吃百分比放大是一个有意的取舍：它让固定来源成为前期战力，并随着乘算堆叠自然
贬值，从而压住「百分比 × 固定值」双向叠乘造成的数值爆炸。内容设计时要清楚这一点 ——
后期想加强一件物品，加乘算比加固定值有效得多。

> **133 取消了四个乘区**（`EMPOWER / SHARP / ELEMENT / HASTE`）。它们混了两件事：增益怎么生效（乘还是加）和增益是什么（锋利、元素、急速）。
> 后者本该是独立的 `BuffDef` / 属性（「给护甲加急速乘区」根本不成立）。属性修饰只写 `mode + amount`；
> 旧键 `mult_category / mult_percent / flat` 导入器不再认（按未知字段报错）。

#### 定点数与取整

全流程使用定点整数，`ONE = 10_000` 代表 1.0（四位小数），与时间、冷却同一套标度。

**刻意用十进制而不是 2 的幂。** `2^16` 那种写法来自 C／嵌入式，图的是乘除能编译成移位；
GDScript 里这个好处根本不存在，代价却是设计师写的每个十进制数都被舍入 ——
`0.1` 在 `2^16` 下是 `6554/65536`，三次累加不等于 `0.3`。换成十进制后这类误差整个消失。

**为什么是一万而不是一百万。** `mul(a, b)` 要算 `a * b`，两者都是「值 × ONE」，
所以约束是「两个值之积 < 2^63 / ONE²」：`ONE = 1e4` 时余量 `9.2e10`，
`ONE = 1e6` 时只剩 `9.2e6` —— 百万血乘十倍就溢出。
四位小数对冷却是 0.1 毫秒、对百分比是 0.01%，远够用。

- 乘法取整为**四舍五入**：`(a * b + ONE / 2) / ONE`，无偏且确定
- **只在最终应用伤害或显示给玩家时才转成整数**。中途反复取整会让「两个 +5%」不等于
  「一个 +10%」，玩家能算出来，会当成 bug
- 乘算之和若低于 −100%，因子**钳到 0**，不允许出现负数因子

#### 上下限

冷却存在下限（快到一定程度不再变快）。这些阈值写在
配置资源里，不硬编码。

#### 标准轴：单位级的带符号层数（作者定，报告 103；待实现）

上面的乘区公式是**道具级**的：每件道具各算各的终值。战斗里最常见的一类增减益却是**单位级**的 ——
「所有武器加速」「造成的伤害 +N%」「受到的伤害 +N%」「每秒回血」—— 它们作用于角色本身，而且**增益与减益是同一件事的正负**。
为此每个战斗单位（玩家 / 敌人）有一组**标准轴**（`StatAxes`，代码里的静态表，和乘区枚举一样属于架构而不是内容）：

| 轴 | 作用于 | 模式 | 每层步长（推荐起点，可调） | 正名 / 负名 |
|---|---|---|---|---|
| `attack_speed` | `haste`（冷却周期 ÷ 它，已有） | 百分比 | 3% | 加速 / 减速 |
| `damage_dealt` | `damage` | 百分比 | 3% | 强攻 / 虚弱 |
| `damage_taken` | 受到的最终伤害（4.6 第 4 步末尾） | 百分比 | 5% | 易伤 / 坚韧 |
| `regen_hp` | `regen_hp`（每秒） | 固定值 | 1 | 回春 / 失血 |
| `regen_hp_pct` | 每秒按生命上限的百分比回血（新属性，`settle_regen` 把它折成速率加进 `regen_hp`） | 百分比 | 1% | 再生 / 腐蚀 |
| `regen_stamina` | `regen_stamina`（每秒） | 固定值 | 1 | 耐力回复 / 疲乏 |
| `crit_chance`（104） | `crit_chance`（单位与每件道具） | 固定值 | 0.01（1%） | 锐目 / 失准 |
| `crit_damage`（104） | `crit_damage`（单位与每件道具） | 固定值 | 0.05（5%） | 致命 / 钝击 |
| `fire_damage`（105） | 造成的火焰伤害（4.6 第 1 步，防御之前乘攻方的因子） | 百分比 | 3% | 炽烈 / 熄火 |
| `stamina_cost`（105 第十节） | `stamina_cost`（单位与每件道具） | **连乘** | ×97%／层 | 灵巧 / 笨拙 |
| `block`（106，153 改名） | `block`（单位，加在生效的那层之上） | 固定值 | 1 | 加固 / 破绽 |
| `max_hp`（106） | `max_hp`（单位，`hp` 的上限跟着变） | 固定值 | 1 | 生长 / 衰颓 |
| `max_mana`（106） | `max_mana`（单位，`mana` 的上限跟着变） | 固定值 | 1 | 充盈 / 枯竭 |

**暴击**（104，作者定）：`crit_chance` 默认 0.10、`crit_damage` 默认 1.5（`BattleStats.DEFAULT_BASE`，不跨道具累加），**所有加成一律加算**（只收加算 `mode: ADD`，导入器拦乘算）。
`DealDamage` 造包时对「从属性取伤害」的那一包掷一次（战斗 RNG，定点万分比；0 与 1 两头不消耗随机数），命中则 `raw × crit_damage`、`DamagePacket.crit = true`——
在管线之前，护甲 / 减伤 / 格挡 / 加时看到的都是暴击后的原始值；固定值伤害（灼烧这类）不暴击；双方对称。预估伤害乘期望 `1 + 暴击率 × (暴击伤害 − 1)`。

规则：

- **一条轴就是一个带符号的 int 层数，默认 0。** 增益 +n、减益 −n，二者直接相抵：吃了 3 层加速再中 1 层减速就是 +2。不再为「加速」「减速」各开一个 buff。
- **结算是公式的最后一步**，在道具级终值之上：百分比轴 `终值 × (1 + 层数 × 步长)`，固定值轴 `终值 + 层数 × 步长`，连乘轴 `终值 × (步长/100)^层数`（105 第十节，作者给耐力消耗定的曲线：每层省掉当前的 3%，层数之间相乘而不是相加；负层反过来除，相抵照旧）。连乘用 |层数| 次定点乘法而不是 `pow`，跨平台逐位一致；连乘轴的步长必须在 (0, 100) 开区间，表自检拦着（`tests/battle/test_stat_axes.gd`）。百分比因子低于 0 钳到 0（和乘区同一条规矩）。攻速轴作用于 `haste` 的终值，所以 `CooldownCadence` 一行不改。
- **上限轴（生长 / 衰颓、充盈 / 枯竭）不另定规矩**：上限涨多少当前值涨多少（生长 3 层立刻多 3 点血可用），上限降则把当前值夹到新上限（衰颓压下来会直接掉血），归零那条资源就不可用、面板不画 —— 这都是 `ResourcePool.set_max` 既有的行为。
- **格挡层：盾牌各一层，只取最高**（153，作者定）：`block`（格挡，原名 `armor` 防护）是**盾牌专属**的固定减伤。`CombatantRuntime.from_spec` 不把它跨件相加，而是每件 `stats.block > 0` 的道具出一层（`block_layers: [{uid, id, value}]`，从高到低），基线里的格挡（敌人天生的）算一层「天生」（uid 0）；`_rebuild` 把单位级 `block` 定成最高那层，加固 / 破绽轴再加在它上面。其余层保留，最高那层没了次高顶上。几面盾不相加。buff 不许在 mods 里直接改格挡（导入 error，写 `axes`：弹开 = 每层 8 层加固、标记 = 3 层破绽）；非盾道具的基础属性、信力加成给格挡也是 error；赐福给格挡的那一条只能认 `shield` 标签（自然 / 大地拆成盾 +1 格挡、防具 +4 护甲上限两条）。旧键 `base_stats.armor` 导入时报错（补充一把 `armor` 给了护甲，改名前后意思不同，不猜）；只有旧存档里的节点内容（`EnemyKit.baseline_of`）仍把 `armor` 当 `block` 读。回放面板一格「格 N」，悬浮窗列各层（生效 / 备用）与修正。
- **独立伤害加成**（报告 478）：不走轴、自己单独乘一次的加成（困兽之力、压舱、连胜、逆秤……）都是一条 `DamageAmp`，放在 `CombatantSpec.amps`；同编号相加、异编号相乘。`DamageResolver`、`DealDamage` 只在固定时刻调 `DamageAmp.apply / swing`，不认识任何一张牌。角色专属的战斗规则写进继承 `RoleBattle` 的文件，局内规则写进继承 `RoleRun` 的文件。
- **格挡（加固 / 破绽）为负时倒贴**（106，作者定）：`DamageResolver` 第 4 步直接减 `block`，正值减到 0 为止、负值反而加伤（破绽 3 层 = 直接伤害 +3）。它**只减直接伤害** —— 见下面那条定义。
- **直接伤害看来源，不看类型**（106 第八节，作者定）：**武器（道具的规则）造成的一定是直接伤害**；buff 造成的（灼烧、中毒、流血、到期爆发）是非直接；套装 / 单位级规则也算非直接；以血为代价的自伤不算。除非另行说明（效果上的 `direct_override`），直接伤害一定吃格挡。`DamagePacket.direct` 记它，`DamageTypes` 原来那列「吃不吃护甲」已删 —— 它按类型判，和这条按来源的规矩重复。
- **层数永续、无上限（除非轴表写了上下限）**，这是 4.5「可叠层即永续」在单位级的同一条规矩；战斗结束清空。
- **系统层单独记**：每条轴记 `stacks`（内容施加的）与 `system_stacks`（加时 / 衰竭这类系统规则施加的），结算相加，**净化 / 驱散只动 `stacks`**。这就是「不可解除」的实现，不需要 `BuffDef.system` 旗。
- **buff 栏显示轴，不显示来源**：层数 ≠ 0 的轴画一格，正用正名、负用负名，`×|层数|`；系统层另画一格「鏖战 ×n」说明来源。`BuffDef` 仍然存在，留给带规则的复合 buff（灼烧每秒掉血、标记降护甲、攒层爆发）；**能用轴表达的简单增减一律走轴**，导入器对「只有一条作用于标准轴属性的 mod、没有规则」的 `BuffDef` 告警，提示改成轴。
- **buff 可以包含轴**（152，作者定）：`BuffDef.axes` 写「每层带几层哪条轴」（`BuffAxis {axis, stacks}`，层数带符号）——「每层血怒 = 一层【强攻】+ 一层【加速】」，不再在 buff 的 mods 里直接写 +3% 伤害、+3% 攻速。这些层**跟着 buff 走**：不记进内容层 / 系统层，`CombatantRuntime.axis_carried(axis)` 每次按身上 buff 的层数现算，合计 = 内容层 + 系统层 + buff 带的；叠层就多、掉层 / 到期 / 净化就少，不用另管。改 buff 层数不发 `axis_shifted`（buff 栏画的是那个 buff 自己，不另画轴格；`on_axis_at_least` 等下一次轴变动才看见）。导入器认轴（没有的轴报错），对 buff 的 mods 里落在轴上的那几条提醒改写成 `axes`（153 起格挡不是提醒而是 error：buff 只能用 axes 改格挡）。
- 内容怎么写：效果 `shift_axis(axis, delta, target)`（新的 `CombatEffect`，和 `apply_status` 并列），`delta` 带符号；扳机 `on_axis_at_least(axis, n)` 与 `on_stacks_at_least` 同构。
- **编译期的属性修饰不走轴，编译期的单位级增益走轴**（105 改了 103 原来那句「编译期修饰不走轴」）：包体、邻接、套装、信力阶梯作用于某件 / 某几件道具，它们仍是乘区里的 `StatModifier`；
  作用于**角色本身**的常驻加成（祈祷攒的火焰加成，将来的局内 / 局外 / 套装 / 技能）填 `CompileInput.axes`，由编译器写进 `CombatantSpec.axes`，运行时种进**系统层**（`[0, stacks]`）——
  它们是这一场的常驻加成，对手的净化不该把它洗掉。分界和 buff 栏的准则是同一条：作用于某件 / 某几件 → 乘区；作用于角色本身 → 轴。
  系统层不发 `AXIS_SHIFTED`，所以来源写在 buff 栏的常驻格里（`BattlePassives`）。
- 新加一条轴 = 轴表加一行（id、作用属性、模式、步长、两个名字），结算、面板、词条、导入器校验全部自动跟上；**不改公式代码**。

#### 实现

`core/battle/stat_math.gd`（定点数）与 `core/battle/stat_value.gd`
（一项属性的累积器）。**这套约定是可执行的，不是文字描述** —— 改公式必须先改测试。

### 4.4 效果系统：时机、频率、消耗、内容四者分离

**硬性要求：效果不得写死。** 触发时机、触发频率、消耗、连带触发、具体效果，各自可扩展，
新增任何一种都不应改动 `BattleSim` 或导入程序。

这条约束必须在写 `BattleSim` 之前落实。一旦模拟循环按「冷却到了就打一下」写出来，
「受击时触发」「连带触发」就没有接入点了。

#### GDScript 里的「接口」

GDScript 没有 Java／C# 意义上的接口与泛型，但 Godot 4.5+ 的 `@abstract` 足够表达这套结构，
已在 4.7.1 上实测：

| 能力 | 结论 |
|---|---|
| `@abstract class` 不可实例化 | 可用，且是**解析期**报错，不是运行时 |
| `@abstract func` 强制子类覆写 | 可用 |
| `Array[基类]` 装子类、多态派发 | 可用 |
| 运行时按脚本路径动态构造子类 | 可用 |

还有一个额外好处：`@export var xs: Array[基类]` 在检视器里会自动列出**所有非抽象子类**
供选择。内容制作因此不需要手写类型名。

#### 四层结构

```gdscript
## 一条完整规则：什么时候 · 多久一次 · 付什么代价 · 做什么
class_name AbilityRule extends Resource
@export var trigger: Trigger        ## 时机
@export var cadence: Cadence        ## 频率
@export var costs: Array[Cost]            ## 消耗（可为空）
@export var effects: Array[CombatEffect]  ## 内容
```

物品的 `CombatProfile` 持有 `Array[AbilityRule]`，而不是「冷却 + 伤害」两个字段。
一件物品可以有多条规则（平时按冷却出手、受击时额外反击、开局给自己加护甲）。

#### 一切皆事件

`BattleSim` 只负责推进时间、维护状态并广播事件，不知道任何具体效果。
**战斗中每一个可观测的步骤都是一个事件**，而不只是「出手」和「受伤」：

| 分组 | 事件 | 载荷要点 |
|---|---|---|
| 时间 | `battle_start` / `battle_end` / `tick` | tick 带帧号 |
| 出手 | `item_fired` | 来源 uid、命中的规则序号 |
| 效果 | `effect_resolved` | 效果类型、来源、目标、结果摘要 |
| 层数 | `status_stacked` / `status_unstacked` | 状态键、变化量、变化后层数 |
| 层数 | `status_applied`（130） | 某方施加让层数**增加**了：状态键、变化量、变化后层数、`source_side` 施加方。只给规则听、不进回放；叠满后只刷新时长、系统 buff 不发 |
| 资源 | `resource_changed` | 资源键、增量、原因（见下） |
| 伤害 | `before_damage` | 结算前。**同步派发**，效果在此改写这一下，见 4.6 |
| 伤害 | `damage` | 结算后。伤害类型、原始值、护甲吸收量、格挡挡掉的量、实际扣除量、施加方 |
| 存亡 | `died` | 阵亡方 |

**生命与耐力不各开一套事件**，统一走 `resource_changed(key, delta, reason)`。
`key` 是资源键（`hp` / `stamina` / `mana` / …），`delta` 正负表示恢复与扣除，
`reason` 说明来由（`damage` / `heal` / `cost` / `regen` / …）。

这样「生命扣除」「耐力恢复」都是同一个事件的不同取值，新增一种资源不需要新增事件类型，
也不需要改 `BattleSim`。想只听生命下降的触发器，在 `matches()` 里判断
`key == hp and delta < 0` 即可。

**`damage` 是 `resource_changed` 之外的一条独立事件**，不是冗余：
`resource_changed` 不带伤害类型，也分不清「我打了人」与「我挨了打」
（两者都表现为某一方的 hp 下降）。事件里 `side` 是**承受方**、`source_side` 是**施加方**，
`OnDamage` 靠这两个字段区分方向。

**连带触发不是一种特殊机制**，而是一个订阅 `item_fired` 并判断来源是否落在自己
增益／受益格上的普通 `Trigger` 子类。这是把时机做成可扩展接口后自然得到的结果 ——
如果把「连带触发」单列成字段，就又写死了一种。

```gdscript
@abstract
class_name Trigger extends Resource
## 关心哪些事件
@abstract func subscribed_events() -> Array[StringName]
## 事件到来时是否算命中。【只读】
@abstract func matches(ctx: RuleContext, event: BattleEvent) -> bool
## 本时机隐含的消耗，由规则在求值时并入（见「消耗型与激活型」）
func implied_costs() -> Array[Cost]: return []
```

现有子类：

| 子类 | 命中条件 |
|---|---|
| `OnSchedule` | 自发型，不订阅事件，由频率层排出时刻 |
| `OnBattleStart` | 开场一次 |
| `OnItemFired` | 别的物品出手时（连带触发）；132：`source_tags` 只听带某标签的件（编译结果带上 `CompiledItem.tags`） |
| `OnResourceBelow` | 资源降到上限的 N%（或绝对值 N）以下时；132：`direction = ABOVE` 反过来（涨到以上），`full` = 回满 |
| `OnStacksAtLeast` | 自己／对手身上有 N 层某增益减益时 |
| `OnDamage` | 受到／造成某类伤害【之后】，且不低于 N 点时；132：`crit_only` 只在暴击时 |
| `OnBeforeDamage` | 受到／造成某类伤害【之前】。减伤、免疫、反转唯一的接入点，见 4.6 |
| `OnStatusApplied`（130） | 自己／对手身上刚被施加了某状态（层数增加那一瞬）；默认只认本方施加的。施加了几层进 `source_stacks()` 供 `per_stack` |
| `OnStatusRemoved`（132） | 某状态**掉光**时（最后一层被移除或到期；听剩余为 0 的 `status_unstacked`） |
| `OnOvertime`（132） | 加时开始那一瞬（`overtime_stacked` 的第一次），整场一次 |

**没有 `OnTick`。** 「每帧检查一下冷却好没好」是固定步长模拟才需要的东西，
事件驱动直接算出下一次出手的精确时刻（见 4.7）。

#### 消耗型与激活型

「拥有 3 层蓄力时」这类状态扳机有两种用法：**激活型**只要求条件成立，
**消耗型**触发后要把那 3 层扣掉。二者只差一个勾选框，不该是两个类。

实现上，消耗型由扳机向规则**隐式追加**一条 `StatusStackCost`：

```gdscript
func implied_costs() -> Array[Cost]:        # OnStacksAtLeast
    if not consume: return []
    ...返回一条 StatusStackCost(buff_id, stacks, on_self)   # 130：对手身上的也能吃（放血刀）

func effective_costs() -> Array[Cost]:      # AbilityRule
    return costs + trigger.implied_costs()
```

**为什么不让扳机自己扣层数**：`matches()` 必须只读，而消耗必须发生在频率与
其他消耗都通过之后 —— 否则「攒够 3 层但耐力不够」会把 3 层白吃掉。
脱糖成一条普通 `Cost` 后，它自动享有消耗层「全部付得起才付」的原子性，
四层结构也没有被破坏。

#### 只广播有人听的事件

把每个步骤都做成事件，代价是绝大多数事件没有任何监听者。**进入战斗时先算出订阅并集，
只开启被订阅的事件**；未被订阅的事件连对象都不构造。

> v1.3 起这层已升级为**事件 → 规则索引**（`BattleContext._by_event`）：
> 既做开关，又直接给出订阅者列表，派发从 O(全部规则) 降为 O(订阅者)。
> 下面三条约束对索引同样成立，`refresh_event_mask()` 现名 `refresh_event_index()`。

```gdscript
# 编译期／开战前
var active: Dictionary = {}          # StringName -> true
for rule in all_rules_on_both_sides:
    for name in rule.trigger.subscribed_events():
        active[name] = true

# BattleSim 内部，发事件前先查
func _emit(name: StringName, payload_builder: Callable) -> void:
    if not _active.has(name):
        return                        # 连 payload 都不构造
    ...
```

三条约束，缺一不可：

1. **掩码取双方并集。** A 方发出的事件可能被 B 方的物品监听（「敌人回血时我获得强化」）。
   按单侧算掩码会漏事件。
2. **规则集变化时必须重算掩码。** 若某个效果能在战斗中授予新规则，新规则订阅的事件可能
   尚未开启，那条规则就会静默失效 —— 这是最难查的一类 bug。
   重建由 `CombatantRuntime` 在规则集变动时自动触发，不指望效果作者记得调
   —— 施加时漏调只是少触发，**移除时漏调会让已删除的规则继续派发**，后者是真 bug。
3. **掩码是纯优化，必须不可见。** 测试里同时跑「全开」与「掩码」两条路径，
   断言两者产出的事件日志与最终状态**逐条相同**。一旦掩码影响结果，说明它被误用成了
   游戏逻辑，必须立即修掉，而不是接受现状。

第 3 条尤其重要：性能优化混进语义是这类系统最常见的腐坏方式。

#### 频率与时机分开

命中不等于执行。`Cadence` 决定「这次命中要不要真的做」，采用**两阶段**：

```gdscript
@abstract
class_name Cadence extends Resource
## 这次命中能不能执行。只读，不得改状态
@abstract func can_fire(ctx: RuleContext, now: int) -> bool
## 确认执行，在此重置冷却／计数
@abstract func commit(ctx: RuleContext, now: int) -> void
```

注意：**消耗与条件都不属于这一层**，且刻意不与冷却原子，理由见下一小节。

初期子类：

| 子类 | 语义 |
|---|---|
| `CooldownCadence` | 距上次出手满一个周期（出手时按当时的急速算死，快照语义）后可执行；配 `OnSchedule` 即自发出手，配事件触发器则是内置冷却 |
| `CycleCadence` | 175：法杖轮读 —— 继承 `CooldownCadence`。一轮 n 下（n = 编译器按装载归属写进法杖的 `load_steps`，没装 = 1），颗与颗之间走单次冷却（`step_seconds` / 属性 `step_cooldown`），一轮读完走总冷却（`seconds` / 属性 `cooldown`）；只有一颗时每下都是总冷却。两种都吃急速、快照语义。`commit` 记下这一下读第几颗（`cycle_fired`），`FireLoaded` 按它取晶石 |
| `Always` | 每次命中都执行 |

频率层**只管调度，不设卡**。「攒够 3 次才放」「每场限一次」「按概率」全在消耗层，
理由见下。

把频率独立出来、再配上组合子，收益是**组合数为乘积而非加和**：
「每 3 次攻击附带一次爆发」= `OnItemFired` + `Always` + `ChargeCost(3)`；
「开局一次性爆发」= `OnBattleStart` + `Always`。
两者都不需要新写任何类。资源消耗不在这一层，见下。

#### 资源池

生命、耐力、法力不各写一套，统一为可扩展的资源池：

```gdscript
class_name ResourcePool extends RefCounted
## 键名 → {current, max}，全部定点
func change(key: StringName, delta: int, reason: StringName) -> int  ## 返回实际变化量
func current(key: StringName) -> int
func can_afford(key: StringName, amount: int) -> bool
```

每次变动发一条 `resource_changed`。**实际变化量可能小于请求量**（打到 0 封顶、
超过上限截断），事件里记的是实际值 —— 「受到 50 伤害」和「实际掉了 12 点血」是两回事，
监听者关心的通常是后者。

资源键与上限来自编译期的 `StatSet`（`max_hp`、`max_stamina` …），因此「装备增加耐力上限」
不需要特殊处理，就是一条普通的 `StatModifier`。

#### 消耗：第四层，且故意不与频率原子

四层，顺序固定：

```
时机 Trigger  →  频率 Cadence  →  消耗 Cost  →  内容 Effect
```

以武器为例：冷却到点后，检查当前耐力是否 ≥ **实际消耗**（面板消耗经 4.3 公式结算后的值）。
**不通过则跳过本次效果，但冷却照常清零。**

这与「先全体 `can_fire` 再 `commit`」的原子语义相反，是**有意为之**：

- 若消耗与冷却原子，耐力不足时冷却不走，武器会在耐力回满的那一瞬间立刻打出 ——
  等于耐力不足毫无代价，耐力管理不构成决策
- 现在的语义下，耐力不足实打实损失一次出手机会，玩家必须为「带几把耗耐力的武器」付出代价

**这条不是疏忽，不要「修」它。** Cadence 的两阶段仍然保留，用于多个频率条件之间的组合
—— 不原子的是**频率与消耗之间**这一道。

关于等待队列：考虑过「攒着，耐力够了再补打」，**否决**。多把武器排队时的优先级、
队列长度上限、队列里的武器要不要吃后来才生效的增益，每一条都得新立规则，
而收益只是让耐力不足不那么难受。真要保留可能性，把失败策略做成一个字段即可：

```gdscript
enum OnCostFailed { SKIP }   ## 目前只实现 SKIP，留位不留实现
```

不为一个尚未确定要不要的机制先建队列。

#### 消耗是列表，且不止是资源

非武器道具通常没有消耗，但**检查环节一律保留** —— 后期必然出现「消耗 N 层某增益才能触发」
的效果，而且可能同时消耗多种。

```gdscript
@abstract
class_name Cost extends Resource
@abstract func can_pay(ctx: BattleContext, source: int) -> bool
@abstract func pay(ctx: BattleContext, source: int) -> void
```

初期子类：`ResourceCost`（耐力／法力）、`StatusStackCost`（消耗 N 层某 buff）、
`ChargeCost`（攒够 N 次）、`UsesCost`（全场限 N 次）、`ChanceCondition`（按概率）、
`StatusCondition`（130：目标身上至少 N 层某 buff 才放行，**不扣层**；和概率一样是条件型）。
`StatusStackCost` 带 `on_self`（默认 true），130 起可以扣对手身上的层。
132：`ResourceCondition`（资源在某范围才放行，不扣）、`AxisCondition`（标准轴至少几层，可负、同号比，不扣）、`AxisCost`（扣自己的轴层数，可透支到负）；三个条件型（状态 / 资源 / 轴）都有 `negate` 取反。
四个条件型（概率 / 状态 / 资源 / 轴）继承抽象的 `Condition`（`core/battle/costs/condition.gd`）：`pay` 什么都不做、`is_condition()` 为真写在那一处。

**「耐力够不够」与「次数攒够没有」在失败行为上完全一致** —— 都是跳过效果但不退还冷却，
所以归在同一层。把后者放进频率层会出真问题：它挡住执行却不推进冷却，
调度器于是在同一时刻反复重试，时间再也推不动。

`costs` 本身就是列表且 AND 语义，因此**不需要 `AllOf` 之类的组合子**。
计数类用 `on_attempt` 钩子记账（`can_pay` 必须只读，而没放出去的那几次也得数）。

`AbilityRule.costs: Array[Cost]` 是 AND 语义：**全部 `can_pay` 通过，才逐个 `pay`**。
这一层内部仍然原子 —— 不允许出现「扣了耐力但层数不够」的半付款。

**耐力是武器专属资源**（103，作者定）：只有带 `weapon` 标签的道具才可以消耗耐力；
带 `weapon` 标签的道具必须至少有一条直接 `DealDamage` 的规则（施加会掉血的 buff 不算）。
这两条是**内容规矩**，由导入器（`ContentImporter._validate_item_combat`）守着，运行时仍只认规则上的 `costs`。
反过来不限：武器可以不耗耐力 —— 「不耗耐力的武器」只是一件 `costs` 为空的武器，不需要任何特例；
不带武器标签的道具也可以造成伤害（陷阱、毒药瓶）。法力归法术书类，仍按物品定义给。

实际消耗走 4.3 公式结算，所以「减少耐力消耗 20%」就是一条作用于 `stamina_cost` 的
普通 `StatModifier`，与增伤减伤同一套机制。

#### 多规则、多效果都是列表

两层都是列表，任何道具与武器都可以有多条：

```gdscript
ItemDef.combat.rules: Array[AbilityRule]   ## 一件物品多条规则
AbilityRule.effects:  Array[Effect]        ## 一条规则多个效果
```

一条规则内的多个效果按声明顺序依次执行，共用同一次消耗 —— 「付一次耐力，
同时造成伤害并施加灼烧」是一条规则两个效果，不是两条规则。

#### 效果

战斗效果是效果树的一支（完整的三支见 9.2）：

```gdscript
@abstract
class_name CombatEffect extends Effect
enum Target { OPPONENT, SELF, BOTH }
func scope() -> StringName: return EffectScope.COMBAT
@abstract func apply(ctx: RuleContext) -> void
```

现有子类：`DealDamage`、`ChangeResource`（增减资源，正负同一条）、
`ApplyStatus`、`RemoveStatus`、`ConvertStatus`（130：把目标身上一种状态的全部层数换成另一种 × 比例，四舍五入至少 1，可保留原状态，系统 buff 不转）、
`ModifyDamage` 与 `ReflectDamage`（后两者只在受伤前阶段有效，见 4.6）。
导入器拦两条死路（130）：转化成自己；「某状态被施加时」的规则又施加（或转化成）同一个状态。
132：`ConvertDamageType`（受伤前把这一包换成另一种类型，直接旗不变，不许换成毒 / 血）；`DealDamage` 加 `percent_of`（max_hp / current_hp / missing_hp）+ `percent`（与固定 / 属性相加）与 `per_target_stack`（乘目标身上某状态的层数，0 层不打）；`ChangeResource.percent_of_damage`（受伤后按这一包实际扣除量的百分比，吸血）；`RemoveStatus.all_debuffs / all_buffs`（清光，系统 buff 不清）。
导入器的「配了也没用」警告（132）：改写伤害包的效果不在受伤前、道具自己的规则写 `per_stack`（「施加时」除外）、自发配 always、按伤害比例回复不在受伤后、「只在暴击时」配受到。
计划中：`FireItem`（让另一件物品出手）、`GrantRule`（战斗中授予新规则，注意上文约束 2）。

`RuleContext` 是效果访问战场的唯一入口：读写双方状态与资源池、取随机数、写事件日志、
按来源物品取属性。效果不持有 `BattleSim` 的引用，也不知道模拟循环怎么跑 ——
这样模拟循环重构时效果无需改动。

#### 确定性

规则的求值顺序必须稳定：**按 `source_uid` 升序遍历物品，同一物品内按 `rules` 声明顺序**。
`ChanceCondition` 等一切随机走 `RunRNG` 的 `battle` 流（见 1.4），不得使用全局 `randf`。

事件在同一逻辑帧内**按发生顺序排队、逐条派发**，不允许递归立即派发 ——
否则「A 触发 B、B 又触发 A」会变成栈溢出而不是可控的连锁。派发深度设上限，
超限则丢弃并记一条警告事件，便于内容出问题时定位而不是直接崩。

### 4.5 战斗内增益系统

**战斗中一切属性变化都由 buff 承载，包括资源上限。**
「强壮」提供额外生命上限，「病弱」降低生命上限 —— 不为上限另开一套机制。

**如无说明，buff 永续、可叠层**（103，作者定）：`BuffDef` 的默认值就是 `stackable = true`（可叠层，**没有层数上限**，137）、
`duration_sec = 0`（永续）。不可叠或会过期是**例外**，必须在定义里显式写 `stackable: false`（固定一层，和可选的 `duration_sec`），
导入器守着（085：可叠层的不许填时长）；词条里这两种用例外色标出来。设计数值时按「永续 + 叠层」来算。
137（作者定）取消了叠层上限：可叠层就是不限层，旧字段 `max_stacks` 导入器不再认（按未知字段报错）。

**buff 是内容**（146）：`data/authoring/buffs/<id>.json` 一份一个（`ContentPaths.KINDS` 里，`ORDER` 排在 `items` 前面），
道具 / 角色 / 套装里写 `"buff": "bleed"` 按 id 引用；只被一处用到的仍可内联。buff 制作器存的就是它们，
`apply_status.buff`、`convert_status.to` 在编辑器里是「内联 / 库里的 buff」下拉，`buff_id` 一类字段是 id 下拉。
同理，**规则的四个部件也可存可选**：`rule_parts` 种类（`RulePartDef`，扳机 / 节奏 / 消耗与检查 / 效果四个槽只填一个），
规则里写 `"@id"`，导入时**复制**进规则并记 meta `part_ref`；导出时带 `part_ref` 的回写成 `"@id"`。buff 自己的规则不许引用构件，构件里也不许再套构件。

buff 仅在本场战斗内存在，**战斗结束全部清空**。因此**参战属性在进入战斗时只读取一次**，
这也正是 4.1「编译期快照，战斗中不回头读背包」的直接后果。

#### 两套修饰，边界必须清楚

|  | 编译期修饰 | 战斗内 buff |
|---|---|---|
| 来源 | 包体效果、邻接标记、套装 | 战斗中由效果施加 |
| 结算时机 | 开战前编译一次 | 战斗中动态增减 |
| 生命周期 | 随背包布局变化 | 随本场战斗，结束清空 |
| 载体 | `StatModifier` | `BuffDef.mods`，同样是 `StatModifier` |

两者复用同一种 `StatModifier`，但**不是同一个系统**：编译期修饰决定「初始属性」，
buff 在其之上叠加。

由此产生的后果不需要向玩家解释，因为**战斗中根本不开放操作**（见 4.1）：
背包 UI 在战斗期间一律禁用，而不是「允许改但不生效」。
让一个会造成困惑的操作直接做不到，好过做得到却要解释。

#### 运行时属性 = 编译快照 + 活跃 buff

```gdscript
class_name CombatantRuntime extends RefCounted
var base: StatSet                     ## 编译产物，全程不可变
var buffs: Array[BuffInstance]        ## 本场战斗内的增益，结束即弃
var resources: ResourcePool

## 按 4.3 公式把 base 与所有 buff 的 mods 合并
func stat(key: StringName) -> int
```

按属性键设脏标记，只在 buff 增减时失效，不每次访问都重算。

#### 上限变动时当前值同量增加（已定）

- **上限增加时，当前值同量增加**。吃到「强壮」立刻多出一截血，反馈即时。
- **上限降低时，当前值按新上限截断**。

反过来（加上限不加当前值）会让「强壮」在满血时毫无即时反馈，玩家会怀疑没生效。

实现落在 `ResourcePool` 内部：上限变化本身是一次 `resource_changed`，
由此连带产生的当前值变化再发一条，`reason` 记为 `max_changed`，
这样监听「生命恢复」的效果不会把上限变动误当成治疗。

#### BuffDef

```gdscript
class_name BuffDef extends Resource
@export var id: StringName
@export var display_name: String
@export var is_debuff: bool = false        ## 仅影响 UI 配色与「净化」类效果的筛选
@export var stackable: bool = true         ## 137：可叠层 = 不限层；false = 固定一层
@export var duration_ticks: int = 0        ## 0 = 持续到本场战斗结束
@export var on_restack: RestackMode        ## 叠层时是否刷新时长
@export var mods: Array[StatModifier]      ## 每层一份，走 4.3 公式
@export var rules: Array[AbilityRule]      ## 复合效果的关键，见下
@export var on_apply: Array[Effect]
@export var on_expire: Array[Effect]
```

`rules` 是「复合效果 buff」成立的关键：**buff 自己也能带触发规则**。

「灼烧：每层每秒造成 2 点伤害」＝ 一条挂在 buff 上的
`OnSchedule` + `Cooldown(1s)` + `DealDamage(SELF, 2 × 层数)`。
目标是 `SELF`：debuff 挂在受害者身上，规则就在受害者的运行时上跑。
`BattleSim` 里**不需要为灼烧写任何特例**，它和物品的规则走完全相同的四层流程。

buff 带的规则同样参与事件掩码的订阅并集计算（见上文约束 2：施加 buff 会改变规则集，
必须重算掩码）。

#### buff 也走内容管线

与道具同一条路径（第 10 节）：

```
data/authoring/buffs/*.json  →  tools/import_buffs.gd  →  data/buffs/*.tres
```

导入器复用同一套注册表解析 `mods` / `rules` / `effects`，因此 buff 编辑器几乎不额外
增加代码。新增一种 buff 不写代码；新增一种**效果**才需要加脚本并登记一行。

#### 资源回复：按时间懒结算

资源按 `regen_xxx` 属性自动回复，**没有定时器，也没有每秒一次的事件** ——
事件驱动的模拟里没有「每秒」这回事，硬造一个每秒事件等于把帧又请回来了。

做法是**懒结算**：推进器每到一个时刻，按「距上次结算过了多久 × 当刻速率」一次性补上。

```gdscript
func settle_regen(now: int) -> void:      # CombatantRuntime
    for key in resources.keys():
        var rate := stat(BattleStats.regen_of_resource(key), 0)
        if rate > 0:
            resources.settle_regen(key, rate, now)
```

三条性质：

- **线性，所以勤结算不会算多。** `settle(t1)` 之后再 `settle(t2)` 与直接 `settle(t2)` 等价。
- **勤结算反而更准。** 速率被 buff 改变的那一刻正好是一个时刻点，
  在那里结算，前后两段就各按各的速率算。
- **结算要排在 buff 到期之前。** 到期之前的那一段时间里 buff 还在，
  速率就该按它算；反过来会让最后一段用上 buff 消失后的速率。

`regen_xxx` 就是一条普通属性，和 `max_xxx` 对称。所以
**「某某 buff 让耐力回得更快」不需要任何新机制** —— 一条作用于 `regen_stamina` 的
`StatModifier` 就够了，走的是和增伤同一条 4.3 公式（乘算相加后乘一次，加算最后加）。

### 4.6 伤害结算管线

**一切血量的减少都走同一条管线** —— 武器命中、持续伤害、以血为代价的自伤，
区别只在伤害类型。这样减伤、护甲、免疫、反转只需要实现一次。

六步，顺序不可调换（305，作者 2026-11-11：护甲是血量的延伸，放在扣血之前）：

```
1. 确认类型      要不要通知；攻方的火焰加成
2. 受伤前效果    【同步派发】效果在这里改写伤害包：减伤、反转、免疫（看到的 pending() = 这一下原本多重）
3. 计算受伤量    百分比 → 固定增减 → 反转 → 格挡（106：只减直接伤害，为负则倒贴；153：最高那面盾 + 加固 / 破绽）→ × 受伤倍率 damage_taken（103，只放大伤害不放大治疗）→ 按类型易伤
4. 护甲吸收      从第 3 步的最终伤害里扣；不吃护甲的类型（中毒、流失）、真实伤害、穿透（305 penetration）绕过；治疗不碰
5. 落血          剩下的扣血
6. 受伤后效果    发 damage 事件；流失类不通知默认监听
```

格挡只许整数加减（305）：品质每档 +1，导入拒绝对格挡的乘算与小数。

#### 为什么要有第 2 步

格挡那种**无条件**减伤写成一个属性就够了。但这些写不进任何固定字段：

- 消耗 2 层格挡，减免 10 点
- 喝了解毒剂时，中毒伤害反转成治疗
- 全场一次，完全免疫一击

它们都有**前置条件**，而前置条件在本作里只有一种表达方式：消耗层。
所以受伤前效果必须是一条**带扳机、带消耗的普通规则**，只不过它作用的对象
是「正在结算的这一包伤害」：

```
消耗 2 层格挡减免 10 点
  on_before_damage(受到) · always · status_stack(格挡,2) · modify_damage(flat = -10)
解毒剂
  on_before_damage(受到, poison) · always · uses(1) · modify_damage(invert)
```

它因此白拿了消耗层的原子性：**层数不够就不减伤，也不会白吃掉那几层。**

#### 伤害包

```gdscript
class_name DamagePacket extends RefCounted
var type: StringName        ## 伤害类型
var raw: int                ## 原始值
var absorbed: int           ## 被护甲吸收（305：从最终伤害里扣）
var penetration: bool       ## 305：穿透，只跳过护甲
var flat: int               ## 受伤前效果的固定增减
var percent: int            ## 受伤前效果的百分比增减（多条【相加】）
var inverted: bool          ## 反转：伤害变治疗
var cancelled: bool
var block: int              ## 实际被格挡挡掉的（106：为负表示破绽倒贴的量；153 前叫 armor）
var direct: bool            ## 106：是不是直接伤害（武器造成的）。格挡只减它
var final: int              ## 最终结算量（护甲之前），正为伤害、负为回血；扣血 = final - absorbed
```

它是一本**可变账本**，在管线里被逐步改写。受伤前效果通过
`RuleContext.damage()` 拿到它 —— 放在上下文上而不是事件载荷里，
因为效果拿到的只有上下文，事件在时机层就被消费掉了。

#### 受伤前是同步派发的

普通事件一律入队，靠 `drain()` 逐条处理，连锁才不会变成栈溢出。
`before_damage` 是唯一的例外：**它必须在伤害算出来之前改到包，排队就晚了。**

代价是允许有限重入（受伤前效果自己也可能造成伤害，比如荆棘反弹），
因此有 `MAX_DAMAGE_DEPTH = 4` 兜底。两件互相反伤的道具会无限对轰，
截断并记一条 `dispatch_overflow` 比栈溢出可控。

`before_damage` **不进回放日志**：它没有可观测的结果，结果体现在随后那条 `damage` 上。

#### 伤害类型

类型只是一个标签，**它的行为全写在 `DamageTypeDef` 里**，不写在结算代码的 if 里：

| 字段 | 含义 |
|---|---|
| `armor_absorbable` | 能否被护甲吸收（153 补充一前叫 `armor_absorbable`） |
| `provokes` | 这一下会不会**招致反应** —— 反伤、吸血、格挡这类由挨打／打人触发的规则 |

内置六种：

| 类型 | 护甲吸收 | 格挡（106 起按来源，不看类型） | 招致反应 | 用途 |
|---|---|---|---|---|
| `physical` | ✓ | ✓ | ✓ | 常规 |
| `fire` | ✓ | ✓ | ✓ | 元素线的起点 |
| `poison` | ✗ | ✗ | **✗** | 中毒：持续伤害，绕过防御 |
| `bleed` | ✗ | ✗ | **✗** | 流血：持续伤害，伤在内里，甲挡不住 |
| `reflect` | ✓ | ✓ | **✗** | 反伤：反弹专用 |
| `drain` | ✗ | ✗ | **✗** | 流失：代价、超频、献祭 |

新增一种（腐蚀、真实、精神…）＝ 加一份 `DamageTypeDef` 并登记，结算管线一行不改。

**伤害类型与乘区正交，刻意不做映射。** 绑在一起就写不出「强化影响全部伤害」——
那是一个乘区作用于所有类型；反过来「火焰抗性」是按类型减伤，与乘区无关。

#### 只有直接攻击招致反应

`provokes` 这一列是**无限反伤的真正解药**。间接伤害一律不招致反应：

| 为什么 | |
|---|---|
| `poison` / `bleed` | 持续伤害每秒跳一次。若能招致反伤，一个中毒 buff 就把反伤刷成了主要输出，而玩家根本没在攻击 |
| `reflect` | A 反 B、B 再反 A —— 两件反伤道具会互相引燃 |
| `drain` | 能招致吸血的话，割自己一刀就成了正收益 |

**这不是靠递归上限挡住的。** `MAX_DAMAGE_DEPTH = 4` 是兜底，
用来在内容把会招致反应的类型配进反弹效果时给出可定位的告警；
靠它截断意味着对轰仍然发生了四轮，只是没打穿栈而已。
「反伤不该引发反伤」是**语义**，必须写在类型上，这样对轰在第一层就终止。

反弹请用 `ReflectDamage` 而不是手写 `DealDamage`：它按伤害包的待结算量计算反弹量
（`DealDamage` 读不到那个数），并且**默认就用对了 `reflect` 类型**。

逃生口照旧：扳机里**显式**填下类型名就听得见。「中毒时净化」「流失时回一口气」
靠的就是这个 —— 作者写下类型名，就表示他知道自己在监听什么。

#### 流失：走管线，但不招致反应

`ChangeResource` 扣**血量**时不直接改资源，而是造一包 `drain` 伤害走管线。
这样「以血换速」的超频模块同样吃得到减伤与免疫 —— 而那正是玩家最想用减伤
去抵消的一类代价。

但流失**不该点亮反伤与吸血**，否则割自己一刀就成了正收益。
做法不是「不发事件」，而是在扳机那一侧过滤：

> `DamageTrigger` 的 `damage_type` 留空时，只认 `provokes` 为真的类型；
> **显式填成 `drain` 就照样听得见。**

不发事件的话，「流失时触发」这类联动就永远没有接入点，而那正是要留的口子。

#### 护甲

`armor`（护甲，153 补充一前叫护甲 `shield`）是防具给的一种普通资源，由 `max_armor`（护甲上限）属性自动派生 —— 和其他资源一样，
配一个属性就有了，不需要改代码。它只是在管线第 2 步被优先扣除。

#### 元素印与反应（175 第一批，作者定；补充四定稿）

五种元素：火、冰、雷、毒、血，和伤害类型同名。**印就是状态**：`BuffDef.element` 指明一个状态是哪种元素的印。
补充四（作者定稿）：五种基础状态【灼伤】`scorch`、【寒冷】`chill`、【麻痹】`numb`、【中毒】`poison`、【流血】`bleed` 各是一种元素的印，
**都可叠、不封顶、永续，只按自己的规矩结算 / 衰减**：

```
灼伤   每秒层数点火焰伤害（吃护甲、吃施加方的火焰加成轴，不吃格挡），不衰减
流血   每秒层数点真实伤害（DamageTypeDef.pure），每跳之后减半（decay_halve_on: tick）
中毒   每秒层数点毒素伤害，不衰减
寒冷   挂着它的单位的武器出手时，这一次排定的冷却 × (1 + 层数 × per_stack_percent%)（CooldownCadence.chilled），之后减半（weapon_fired）
麻痹   付耐力时消耗 × (1 + 层数 × per_stack_percent%)（ResourceCost，和灵巧 / 笨拙轴并列），之后减半（stamina_paid）
```

减半向下取整（1 → 0 移除），不低于保底（下面的 `guard`）。

**【造成伤害】和【施加元素】是两件事**（175 补充五，作者定）：两者通常结伴（火焰法杖一下既打火伤又叠一层灼伤），但各自独立成立 ——
可以只打火伤不叠灼伤（燃血的每秒火伤、爆燃那一下），也可以只叠灼伤不打伤害。伤害类型（`DamageTypeDef`）只管结算性质（护甲、招致反应、真实），**不盖印**；
**印只有一条路来**：`ApplyStatus.give` 加层之前、那个状态本身是印（`BuffDef.element`），问 `ReactionResolver.before_status`。
一件道具「带哪种元素」（悬浮窗「可引发」、对阵屏图标）只看它**施加**什么（`ReactionResolver.elements_of_item` 只读 `apply_status` / `convert_status` 的元素状态），不看它打什么类型的伤害。

「结伴」仍是一行数据：

- **道具简写** `ItemDef.applies`：`[{"buff": "scorch", "stacks": 1}]`（`ElementApply`），编译成一条 `on_damage {DEALT, own_only, landed_only} → apply_status OPPONENT buff × stacks`，经 108 的 `_attach` 挂上（来源 `applies`，直接来源，130 的「施加时」听得到）。只在这件道具**打中之后**施加：被受伤前效果整个取消的包，damage 事件带 `cancelled`，`DamageTrigger.landed_only` 不认它。要别的时机写普通规则。
- **晶石**：`feed_rules` 两条 —— 原来的 `convert_damage_type` + `on_damage DEALT own_only landed_only → apply_status scorch / chill / numb`。轮读的法杖把第二条记进装载表那颗的 `applies`（不常驻），轮到它那一下打中了才施加。
- **铸炉效果表**的元素行（`by_element.<元素>.applies`）：攻式另加一个施加效果（195 起守式不加），一阶 1 层、每高一阶多 1 层（最多 5，`Forge.MAX_ELEMENT_STACKS`）。
- **日神附火**（`EnchantWeaponsPerk`）：附火规则里火伤之后再施加一层灼伤（`applies_buff` / `applies_stacks`）。

**悬浮窗的写法与颜色**（补 5.4，作者定）：一句两段「造成 X 点火焰伤害，并施加 N 层灼伤」（`Glossary.effects_text` 在伤害后紧跟施加时用「，并」）；
「火焰伤害」整段染伤害类型色、不是关键词，「灼伤」染元素状态色、是关键词（下划线、弹词条）。十个样式名在 `TextTemplate.STYLE_NAMES`
（`fire frost thunder toxin true` / `scorch chill shock poison bleed`），对应关系在 `Glossary.DAMAGE_STYLES` / `ELEMENT_STYLES`，色值在字色模板；
`Glossary.mark_rich` 先挡住「X伤害」再标关键词（流血伤害与流血状态同名）。伤害类型「中毒」改名「毒素」，和状态「中毒」分开。

**真实伤害只有流血**（补充五）：`DamageTypeDef.pure` 只许流血打开（导入器报错别的类型写它）；`DamageTypeDef.family`（空 = 自己的 id）给出大类，流血 `family: physical` ——
「真实 · 物理」（`DamageTypes.nature`），将来按大类读的加成 / 减免把流血算进物理。

给目标加 n 层乙元素的印时（175 补充一 / 三，作者伪代码，N 更正为 min）：`ReactionResolver` 在目标身上找**元素不同、层数 > 0** 的印里**层数最多的那种**
（一种元素的层数 = 这种元素的印加起来，含保底的层，并列按「火、冰、雷、毒、血」）。没有 → 新印照常叠上去（同元素再碰就是加层）。
有（甲元素）→ 查反应表（`ReactionDef`，`data/authoring/reactions/<甲>_<乙>.json`，id 按元素顺序拼）：量 **N = min(甲的层数, n)**，
甲的印扣 N 层（扣不到保底以下），新印扣 N 层、**余量照常叠上**（这一次加印只结算一次，余量不再反应），发 `effect_resolved {effect: reaction}`（回放弹字、百科点亮），
以挨打那一方的对手为主人跑效果（普通的规则内容）。效果里的数字写成随 N 变（`ReactionDef.scaling`，系数 M 在 json 里，作者会调）：
json 在数字的位置写 `{"per_stack": X}`（N × X）、`{"stacks": "n"}`（= N）、`{"stacks": "n/2"}`（N / 2 向下取整，0 = 这条效果不跑）、
`{"seconds": "n", "max": 10}`（写在 `apply_status` 的 `duration_sec` 上 = 这次施加的不可叠状态持续 N 秒），都可加 `max` 封顶；
导入器抽成 `scaling` 行、导出器写回内联，结算时 `ReactionDef.effects_for(N)` 复制一份改数。**反应不连锁**：结算中 `BattleContext.reacting > 0`，
这期间施加的状态照常上身但不再引发反应（反应里的伤害本来就不盖印）。十对反应（补充四）：

```
爆燃 火毒   N × M 火伤，再叠 N / 2 层灼伤                     凝毒 冰毒   对手的中毒保底 + N（guard_status）
淬裂 火冰   对手护甲 − N × M，没有伤害                        冻疮 冰血   对手的流血保底 + N
过载 火雷   自己 + N 层加速（轴，永续）                        电解 雷毒   对手 N 层剧毒（受到的毒素伤害每层 +M%，不是印）
燃血 火血   对手 N 层燃血：治疗无效、每秒层数点火伤、每层 1 秒  激荡 雷血   自己 + N 层锐目，武器里最高暴击率到 100% 后溢出到致命（shift_axis.overflow_to）
超导 冰雷   对手 + N 层易伤（轴，永续）                        菌血 毒血   对手 N 层菌血：恢复减半、按到手的量叠中毒、每层 1 秒
```

为反应加的通用口子（数据字段与一个效果类型，不是特判）：

- **治疗入口** `CombatantRuntime.heal`：治疗效果、反转成治疗的伤害都走它。身上 buff 的 `heal_cut`（百分比）截走一部分（燃血 100 = 治疗无效、菌血 50）；补完按 `heal_echo` / `heal_echo_per_point` 叠状态，施加方是对手（菌血：实际回了几点就叠几层中毒）。每秒回血按 `heal_kept()` 打折，不算「一次恢复」、不叠层。
- **保底** `BuffInstance.guard`（效果 `guard_status`）：移除效果、清除全部减益、转化、反应消耗、减半都压不到它以下；算 N 时照常数全部层数。身上没有或层数低于保底就补到保底。回放靠 `status_stacked` 的 `guard` 键在悬浮窗写「其中 N 层不可解除」。
- **按层计时** `BuffDef.seconds_per_stack`：可叠层的例外 —— 每叠一层剩余时间加这么多秒（`BuffInstance.seconds_left`），每秒倒数一次（代码造的一条自发规则 `BuffDef.decay_rule`，排在 buff 自己的规则后面，到点那一跳照样跳），到 0 整个移除。燃血 / 菌血：N 层 = 持续 N 秒，再反应加层也加时间。
- **减半时机** `BuffDef.decay_halve_on`（`tick` / `weapon_fired` / `stamina_paid`）+ `per_stack_percent`；**按类型易伤** `BuffDef.damage_taken_by_type`（第 4 步「受到伤害」轴之后乘一次）；**真实伤害** `DamageTypeDef.pure`（跳过 1b–4）。
- **规则只听出生之后的事件**：`BattleContext.event_seq` 每发一条事件（含同步派发的受伤前）加一，事件带 `seq`；战斗中施加的 buff 带来的规则记 `RuleRuntime.born`，`RuleEngine.dispatch` 跳过更早的事件。于是 buff 带来的「下一次……」类规则不会被施加它的那一下自己排在队里的出手 / 伤害事件当场用掉。

### 4.7 模拟循环：事件驱动，没有帧

**帧是渲染概念，模拟里不该有。** 模拟直接算出每次出手与每个 buff 到期的精确时刻，
在时刻之间跳跃。

```gdscript
while 双方存活 and now < 安全上限:
    next = min(所有自发规则的下次出手时刻, 所有 buff 的到期时刻, 下一个系统时刻)
    now = next
    结算这一刻：系统时刻 → 到期 → 出手   # 正好此刻到期的增益不该再为这一刻加成
```

**加时与衰竭（103，作者定）**：第 30 秒起每 5 秒一次「鏖战」—— 双方「受到伤害」标准轴（4.3）的**系统层**各 +4 层（每层 5%，即受到的最终伤害 +20%），
净化只动内容层，所以不可解除；第 60 秒起每秒叠一层「衰竭」（`BuffDef.system = true` 的系统 buff，生命上限 −5），上限把当前血压到 0 就倒下
（走 `mark_dead`，蛮神的不死照常生效）。数值在 `OvertimeRules`（`NodeRules.overtime`，没填用默认）。
因此**没有平局**：同一刻双双倒下按「倒下前血量 → 本场总伤害 → 判玩家胜」裁决；`battle_time_limit` 只是防配置坏掉的安全上限（默认 600 秒）。

三个好处：

- **零累积误差。** 固定步长要把 `dt` 反复相加，而任何除不尽的步长都会稳定跑偏
  （`1.0 / 20` 在定点下就除不尽）。事件驱动只在离散时刻改写状态，
  冷却 0.37 秒就是精确的 0.37 秒。
- **快。** 60 秒的战斗只处理几百个时刻，而不是 1200 帧 × 全部规则。批量刷平衡才跑得动。
- **分辨率不受步长限制。** 出手间隔可以是任意小数，不再被 20Hz 网格吸附。

#### 法杖轮读（175 第二批，作者定）

- **没有晶石 = 木棍**：法杖按自己的属性与类型出手（物理），只有总冷却。
- **有晶石**：编译器（`BattleCompiler.cycle_order`）把归属给这把杖的晶石（171 的归属表，一颗只给后放的那把）按**顺时针**排进 `CompiledItem.loaded`：以法杖占格中心为原点、晶石压在装载格上那几格的中心为方位，从 12 点起顺时针，同角按 `placed_seq`、再按 uid。每颗 `{uid, id, type, damage, applies}`：`type` 取自晶石 `feed_rules` 里的 `convert_damage_type.to`，`damage` 是它 `feed_mods` 里伤害那几条的和，`applies`（补充五）是它「造成伤害后施加」那条供给规则的 `{buff, stacks}`（`BattleCompiler.applies_of`）。
- 只有规则里有 `FireLoaded` 的宿主（`BattleCompiler.is_cycler`）这样装：晶石的伤害修饰、换型规则与施加规则**不再常驻**挂在法杖上，轮到它那一下才用；别的供给（非伤害的修饰、别的规则）照旧常驻。
- `FireLoaded`（继承 `DealDamage`）：按 `CycleCadence` 记下的第几颗取那颗，这一包的类型 = 它换成的类型、原值 = 法杖属性的伤害 + 它的伤害（再掷暴击），火焰吃火焰加成轴；打中了（`DealDamage.deal` 返回没被取消）再给对手施加那颗的 `applies`（补充五）。没装晶石照 `DealDamage` 原样打，只打伤害、不施加。
- 晶石供给次数仍按场扣（148），战斗中不会碎，所以一场内轮读序列不变。
- 回放：出手 / 跳过事件对轮读法杖多带 `step / steps / next`，`CooldownOverlay` 在法杖第一格左上角标下一颗的罗马数字（Ⅰ Ⅱ …，和倍速同一套字形）；冷却扇形走当前这一段（单次或总）。
- 悬浮窗：「没放晶石：每 Z 秒造成 Y 点物理伤害」/「装载一颗：每 Z 秒造成 Y 点火焰伤害，并施加 1 层灼伤」/「装载 N 颗，顺时针：Y 点冰霜伤害并施加 1 层寒冷 → Y 点火焰伤害并施加 1 层灼伤；颗间 X 秒，一轮后歇 Z 秒」（补 5.4：伤害与施加一句两段，不合写成「火焰攻击」；武器句同理「每 X 秒造成 Y 点火焰伤害，并施加 N 层灼伤」），下面每颗一行「Ⅰ 晶石名　剩 N 次」。估算：一秒 n / ((n−1) × 单次 + 总) 下，每下加轮读表的平均伤害。

#### 冷却按「快照」排定（125 改口，与 `CooldownCadence` 一致）

出手那一刻按**当时**的速率（`haste`）算死下一次的就绪时刻，此后不再重算：
后来施加的急速只影响再下一次，不会加速正在走的这一轮。

换来的是排定时刻永不失效，可以放进最小堆（`ScheduleHeap`），推进器 O(log n) 取下一个事件，
不必每跳一步把全部规则重问一遍。代价是喝下急速药时当前这一轮不变快 —— 有意的取舍。
（早先这里写的「按工作量累积、变速不丢进度」与代码不符，已改。）

#### 同刻并列的顺序必须固定

一刻之内可能有多件事。顺序：**先处理 buff 到期，再处理出手**；
出手之间按 `(side, source_uid, 规则序号)` 取最小。

**每条规则在同一时刻只尝试一次。** 就绪却拒绝执行（蓄力没攒够、耐力不足）的规则不会
重置冷却，下一轮还会被选中 —— 不记账就会原地空转，时间再也推不动。

#### 数值仍用定点整数

浮点累积会漂移，导致回放与原始模拟不一致；纯整数又表达不了 Heat / Cold 的 ±2% 比例叠乘。
因此时间与数值全程使用定点整数（1.0 = 10_000，十进制四位小数），详见 4.3。

标度取十进制的直接收益：设计师写的 `0.1`、`0.37`、`2%` 全部精确可表示，
`0.1 × 3` 恰好等于 `0.3`。只有 `1/3` 这类本就无法用有限小数表示的值才会舍入。

### 4.8 表现层

`BattleView` 持有 `log` 与播放游标，`_process(delta)` 推进播放时间、消费到期事件、
更新血条、抛跳字、往事件条写一行。

**它只认事件，不认识 [BattleSim]、[CombatantRuntime] 或棋盘。** 因此：

- 快进、倍速、跳过、跳转都只是**移动游标**，不可能改变任何结果；
- `seek(t)` 就是「从头再快放一遍到那一刻」—— 没有内部状态要倒推，
  所以它不可能和正常播放不一致；
- 同一套面板将来也能放录像、放别人的战斗。

回放起点取自 `BattleResult.initial`（开战瞬间的快照），而不是让表现层自己去编译一遍棋盘 ——
那等于让它认识编译器，1.1 的分离就破了。

**护甲画在生命条上**（106，作者定）：护甲不占一条资源条，而是生命条外侧的一圈粗白框，
长度 = `护甲 / 生命上限`（护甲 ≥ 上限时整条框满），只盖一部分时右端一道竖边收口 ——
一眼看出「护甲顶得住几成血」。护甲的数写在生命条的文字里（`hp 60 / 100　甲 40`）。

#### 道具悬浮窗的版式与固定式悬浮窗（170，作者定）

- **深底白字**（v3.00 定稿，作者 2026-10-14「样式就这样吧」）：`PanelTooltip` 是两层的 `SlabStyle`（`UiTheme.layered_box`，石板也走它）：深皮革板身 `tip/tooltip_body` 平铺铺满整窗、黄铜边框九宫格 `tip/tooltip_frame`（中心透明，json `tone: dark`）叠在上面；宽 360。字色走字色模板的三档：正文 `@tip_fg`（白）、标签与脚注 `@tip_meta`、说明 `@tip_desc`。**只有名字和稀有度名描边**（`UiTheme.outline`：`[outline_size=2][outline_color=#000000bf]`，常量 `OUTLINE_SIZE / OUTLINE_COLOR`）；正文里带色的属性字不描（作者对比后定）。
- **版式 A**（`ItemTooltip.describe_full` 分块返回 `head / body / foot / set / text / terms`）：头 = 名字（粗体 19、稀有度色）、副行（稀有度名 · 标签，按 171 的大类排、来源类不列）、说明（`[i]` 斜体：正文字体斜切 0.2，`UiTheme.slanted`，主题的 `italics_font`）；分隔线；正文一行一条，行首图标（`UiTheme.tip_icon`，还没有图的附魔写「【附魔】」，图标链到「增益槽 / 受益槽 / 装载槽」词条）；虚线；脚注金币与秤砣图标 + 右边套装名。不写格数、冷却、DPS。
- **武器句**（`ItemTooltip.weapon_sentence`）：「每 X 秒造成 Y 点伤害，消耗 Z 耐力」，X / Y 用编译后（含开战 buff）的实值；规则施加 buff 就接「，附带【中毒】」（有专属解说写解说）。
- **生成句**（171 §3，`AdjacencyText`）：条件 = 标签（`grant_filter` OR「XX、YY」，`grant_filter_all` AND 连写「XXYY」，都空「邻居」）+ 效果名（`Glossary.SENTENCE_NAMES`：伤害乘算「增伤」、加速、护甲……；`mod_text(m, true)`：乘算「10%」、加算「+5」）+ 附加规则（提到的 buff 走 `BuffDef.sentence_text`）。受益句「挨着盾时 护甲 +5」；晶石「装进法杖：…」+「装在：魔法杖 / 闲置」；法杖每颗装上的晶石一行「火焰魔晶石　每 X 秒 Y 火焰伤害　剩 N 次」。
- **固定式悬浮窗**（`HoverTip`，十字军之王式）：离开道具后 `GRACE_SEC` 0.15 秒宽限（这期间进窗就留下）；窗里先停 `PIN_DELAY_SEC` 0.5 秒（193：路过不起圈），再停满 `PIN_SEC` 0.6 秒钉住（`pin_progress(dwell)`；2 px 黄铜线从左上角沿外框顺时针走一圈，`ring_points`；钉住画钉子 `pin.png`）；钉住后停在 `[url=term:<id>]` 关键词上 `TERM_SEC` 0.25 秒开子窗（`TipWindow`，同样可钉、可再开，`MAX_DEPTH` 3 层），位置跟主窗同一边（主窗往右出就挨在右边、往左就挨在左边，往下顶对齐、往上底对齐）、夹回屏内；**主窗、小提示都按鼠标所在半屏定方向**（作者 11-28，`TipAnchor.by_half` / `spot`）：左半屏出在右边、右半屏出在左边，上半屏往下、下半屏往上（贴物件的窗贴物件外框，小提示贴那一行的上 / 下沿、从鼠标起往左 / 右伸）；离开整串 `AWAY_SEC` 0.4 秒、Esc、点窗外（含开始拖拽）收掉。计时都在 `tick(delta, 鼠标)`；193 起 `tick` 每帧先查源（`_source_alive`：文字窗看来源控件还在不在树里、可不可见，道具窗看那一格下面还是不是那件），源没了立刻收，换屏 / 叠层打开时地图屏也主动 `hide_tip()`。道具窗没有正文时不画分隔线与正文。087 的词条侧窗取消，`terms` 是 `{id: {name, text}}`；`Glossary.mark` 输出关键词链接，`wrap_terms` 不替 BBCode 标签里面的字。
- 字号：名字 19、副行 13、说明 14、正文 15、脚注 13（`ItemTooltip.NAME_SIZE` 等）。字体常量 `UiPalette.FONT_BODY / FONT_BOLD`（原 `FONT_REGULAR / FONT_MEDIUM`）指思源宋体 Regular / Bold（见 8.10）。

#### 关键词弹不弹：一个 `tip` 字段（107，作者定）

悬浮窗的词条（170 起是钉住后的关键词子窗）有三个来源：固定词条（`Glossary.TERMS`）、标签词条（`TagDef.description`）、
buff 词条（`Glossary.describe_buff` 按定义生成）。原来「有说明 = 一定弹」，于是一把赐福长弓能挂出十三个侧窗，
其中七个对玩家没有信息增量。

规矩：**能直观理解的词不弹，弹窗留给带玩家猜不到的规则的词**。

- 开关是一个字段：`TagDef.tip`（内容数据，走反射，编辑器与往返测试自动覆盖）与 `TERMS` 里每条的 `tip`
  （没写按 true；取文字一律走 `Glossary.term_text`，取开关走 `Glossary.term_tip`）。
- `tip = false` 的词**不进侧窗、主文字里也不标色** —— 标了色玩家就会去找解释，找不到比没有更糟。
- **说明文字一字不动**：编辑器的词典、文档、将来的帮助页照用；标签行照样列出名字（内部标签除外，见下）。
- **标签图标**（193 §6）：`TagDef.icon` 是 `res://assets/ui/tags/` 下的文件名，空 = 用 id；取路径只走 `TagRegistry.icon_path(id)`（文件不在给空串）；写了但文件不在导入报错；标签制作器有「图标」一栏带预览。信仰窗的献祭段、将来的标签行都从这里取图。
- **内部标签**（`TagDef.internal`，作者定 2026-10-03）：只给内容逻辑用、玩家哪儿都看不到 —— 标签行不列、不进侧窗。
  快攻 / 重击 / 重型是武器的特色不是标签，但敌人的流派与身份标签靠它们圈武器，所以留着、藏起来。判断只走 `TagRegistry.is_internal / shown`。
- buff 词条不受这个字段管：它们的说明就是按数据生成的效果（「标记：防护 −3，持续 8 秒」），正是玩家要看的。
- 同名不同物按 106 §八那条判：标签 `火焰` 指**伤害类型**（武器造成、直接伤害、吃防护）不弹；
  【灼烧】是 `BuffDef`（每秒掉血、非直接、防护挡不住）照弹。毒与流血**没有直接伤害形态** ——
  它们天生就是 buff，武器顶多给对手加【中毒】/【流血】，导入器拦着道具规则里直接打毒伤 / 流血伤。

**信仰的状态就是颜色**（107，作者定）：道具悬浮窗不再写「信仰道具：别的信仰激活时休眠」那一行，
也不写「—— 现在休眠 / 还没激活」的尾巴；这件道具的信仰激活着 → 信仰相关行亮色，休眠或还没激活 → 全灰。
「休眠」整条从玩家词条里删掉，机制说明留在信仰自己的悬浮窗与本文档里。

#### 日志要自足

表现层需要什么，日志就得带什么：

| 载荷 | 为什么非带不可 |
|---|---|
| `resource_changed` 的 `current` / `max` | 只给增量的话，表现层得自己累加；漏掉一次上限变动（强壮之类）血条的分母就永久失真 |
| `damage` 的 `absorbed` / `block` / `direct` | 「这一下为什么只掉 5 点」是看回放时最想知道的事；`direct` 说明格挡为什么没减它（106） |
| `BattleResult.initial` | 回放的起点 |

反过来，**不进日志**的也有讲究：`before_damage` 不进（它没有可观测结果，
结果体现在随后那条 `damage` 上），物品名不进（名字是表现层的事，
塞进日志只会让每条事件都背着一串用不上的字符串 —— 表现层拿 uid 自己查表）。

#### 单位换算集中在一层

日志载荷是**定点**，而 `ResourcePool.snapshot()` 已经取过整。
两边混着往面板送，血条会显示 `0 / 0` 却画成满格，而且只在其中一条路径上出错。
换算一律在 `BattleView` 做完，面板只收显示值。

#### buff 栏（103，作者定：只放作用于角色本身的通用 buff）

准则：**作用对象必须是这个角色本身**。使所有武器加速 → 显示，使某一件武器加速 → 不显示；角色造成的伤害 +N → 显示，
某类型 / 某件武器的伤害 +N → 不显示；每隔几秒发作、让角色掉血 / 掉耐力 / 得到什么 → 显示，某件道具发动时让角色掉血 → 不显示
（那是道具的规则）。以后新加一种来源，照「作用对象是不是角色本身」判。


- **定义表由日志给**：`CombatantRuntime.apply_buff` 每次上身登记进 `BattleContext.seen_buffs`，`BattleResult.buffs` 带出去，
  `BattleView.play` 直接用。凡是上过身的 buff 都认得，不管来自自己、对手、信仰、局外 buff 还是系统。
- **标准轴先于一切**（4.3）：内容层 ≠ 0 的轴各画一格，正名 / 负名 `×|层数|`（`axis_shifted` 事件驱动）；加时另画一格「鏖战 ×n」（`overtime_stacked` 驱动）说明系统层的来源。
- 战斗内的 `BuffDef` 全部符合（`StatModifier` 没有按道具筛选的字段，buff 的 mods 施加到单位与每一件道具）。
- **常驻格**：编译期的单位级加成 —— 已激活的套装档位（施加到全部参战道具）、局外 / 一局 buff 的战斗加成、技能 / 难度 / 神坛改的基础属性、
  作用于角色本身的信仰级效果（`FaithPerk.battle_note`）—— 不是 buff，但符合准则，也进栏：`CombatantSpec.passives: Array[PassiveNote]`
  （`BattlePassives.of(run)` 在 `compile_player` 里填），`BattleResult.passives` 带出去，灰底、不随事件变。
  信物自己的按阶加成（`faith_bonuses`）、包体加成、邻接增益、只给某类道具的信仰效果只作用于某几件，不进栏。
- 顺序：系统（琥珀）→ 减益（红，含负向的轴）→ 增益（蓝，含正向的轴）→ 常驻（灰），组内按上身先后；不可叠层的不画 `×1`。

#### 沙盒

`ui/battle/battle_sandbox.tscn` 曾是 M2 的验收场景（v5.61 与 M1 的 `inventory_sandbox` 一起退役）：左边摆背包、右边看回放。
拖动一件装备就重新编译，**预估 DPS 与套装进度实时跟着变** ——
这个实时预览之所以成立，是因为编译是纯函数（4.2）。

战斗中的物品图标直接复用 `InventoryView` 的渲染组件，视觉一致性免费获得。

#### 邻接标记必须画在棋盘上

170 起画美术的格位图标（`assets/ui/tip/grant|receive|load_on|off.png`，32 px，点亮 / 没点亮两态），替换原来的半透明方框；一格上只有一种居中，好几种沿对角线错开；
装载格「点亮」= 这颗晶石真的给了这把（`load_assignments`）。

**点亮状态一并画出来** —— 这一格确实站着一个符合过滤条件的邻居时画点亮那张，
否则画没点亮那张。只画位置不画点亮，等于让玩家对着说明书心算，
而摆位正是这类游戏的全部乐趣所在。

点亮判据与编译器的 `_lit_neighbors` 一致，标记格的绝对坐标由
`ItemInstance.absolute_cells()` 统一算 —— 两边各写一遍的话，迟早出现
「界面画在这一格、实际生效在那一格」这种最难查的错。

不参战的容器（地上、战利品、货架）**不画**：那里的「点亮」什么也不代表，只会误导。

#### 内部日志与回放存档（报告 117，作者定）

作者要的两件：给自己查数值的**内部日志**（逐条、全量、带时间，不给玩家看），和把已有回放从「只在当场」变成「随时翻」的**回放存档**。

- `BattleTrace`（`core/battle/battle_trace.gd`）挂在 `BattleContext.trace`，**默认 null**：每个记录点一行 `if trace != null`，关着零开销。记录不碰战斗状态、不取额外随机数 —— 开不开同一场逐条一样，掩码不变式照旧（测试守着）。每条 `{seq, t（定点秒）, side, kind, data}`：
  `event`（`emit` 的每一条，不看 VIEW_EVENTS、不看有没有人听；同步派发的 `before_damage` 也记）、`rule_fire` / `rule_skip`（`RuleEngine`：道具 uid、buff、时机类、下次就绪；跳过写原因 —— 频率没放行，或哪条消耗 / 条件不过，资源消耗写要多少有多少，`Cost.trace_info`）、`damage_pipeline`（`DamageResolver`：原始值 → 火焰加成 → 护甲 → 受伤前增减 / 反转 / 取消 → 格挡 → 受到伤害轴 → 最终与扣血前后）、`rng`（战斗里的掷骰都走 `BattleContext.roll(用途, lo, hi, need)`：取数和直接 `randi_range` 一模一样，记用途与值）、`buff`（叠层 / 移除 / 到期，带层数与到期时刻）、`schedule`（一刻结算了几条自发规则）、`snapshot`（开战、每 5 秒、结束）。
  方案写的 `TracedRng`（包一层随机数生成器）改成了 `roll`：GDScript 覆盖不了原生类的非虚方法，包一层拦不住原生调用。
- `BattleSim.run(…, trace)` 多一个可选参数；`NodeEvents._fight`（猎手也走它）在 `trace_info` 非空时建 trace，跑完由 `BattleTraceWriter` 写进 `user://battle_logs/`：`<时间>_<种子>_n<点>_<章节>_<对手>` 三份 —— `.jsonl`（首行文件头，程序读）、`.txt`（人读）、`.replay.json`（`BattleResult.to_dict` + 名字表 + 双方棋盘，`JSON.from_native` 保住 int 键与定点整数）。文件头写现实时间、种子、章节、点、敌人内容、道具名表、开战快照、时限。只留最近 200 场（`BattleArchive.prune`，242 起；原 50）。基准与校准不写（战斗沙盒原来也写、章节记 `sandbox`，v5.61 随沙盒退役）。
- 回放存档**不存双方编译结果**（作者定）；buff 只存 id，读回来按道具能施加的 buff + 系统衰竭查定义。
- 开关：`GameSettings.battle_trace`，默认开（`BattleArchive.default_on`；242 补充二起玩家包也记，开关仍只在开发区），生效看 `GameSettings.trace_on()`（玩家包恒开、旧设置里的「关」不算数）；`GameFlow.apply_battle_trace` 按它给这一局填 `NodeEvents.trace_info`。设置屏「开发」区（只在非导出包里画）一行开关 + 「打开日志文件夹」。测试入口开跑前 `BattleArchive.enabled = false`，几百场测试战斗不写文件。
- 看：开发工具（启动选择器）的「战斗回放」（`ui/battle/replay_browser.tscn`）列存档、点一场交给 `BattleView` 重演；游戏里**没有入口**（作者定）。命令行 `tools/replay_log.gd -- <file.jsonl | --latest> [--summary]` 把日志排成人读格式打到标准输出（给无窗口环境的线程读），`--summary` 只打双方伤害、出手 / 跳过次数、暴击率、buff 层数。

---

#### 对手的中招短句（423，作者 2026-11-30 定，报告 422 第三条 A 档）

猎手和首领在回放里会说话：开场、第一次吃到某种减益、身上炸了反应、护甲打空、血过半、血见底、玩家快倒了、打赢、打输。
谁说话由这一场的类型定（`BarkDef.speaker_of`）：猎手战是猎手（`HunterDef.id`），别的战斗（普通、精英、核心）是那个敌人（`EnemyDef.id`），它没有短句文件就没人说话。
425（作者 11-30）起所有人型敌人（`species` = `human`）都有短句文件；427 起野兽和机关也有，写的是叫声和部件活动音的拟声字；测试守着「每个敌人都有」。
短句是内容（`data/authoring/barks/<说话的人>.json` → `data/barks/*.tres`，`BarkDef` / `BarkLine`）：键、可选的血量状态（`strong` 过半 / `weak` 半血及以下）、中英两句。
`status:<buff>`、`reaction:<反应>`、`open_lost:<输在什么上>` 是收窄的键，没写就落回不带冒号的那一句。

**只动表现层。** `BarkScript.plan(日志, 短句, buff 定义, 记忆, 种子)` 从算完的回放日志推出「几秒说哪一句」，是纯函数，不进模拟、不改结果；
回放屏每帧按回放时钟取「到这一刻该说的最后一句」，所以拖时间轴、跳过都不用另外记状态。同一个键每场只说一次，两句之间至少隔 `GAP` = 4 秒战斗时间，
中间最多 `MAX_MID` = 5 句（猎手和首领；精英 3、普通 2，`BarkDef.mid_lines`），开场和收尾不受这两条限制；多句候选按这一场的种子挑。

**记仇。** 打完一场 `BarkScript.remember` 记下谁赢了、玩家主要靠什么打的（先看反应，再看叠得最多的减益，再看伤害最多的类型），
存进 `MetaState.bark_memory`（说话的人 → `{won, by}`，跨局；只有猎手和首领记，`BarkDef.remembers`，普通和精英敌人每次都是新面孔）；下一次开场按它换成 `open_won` / `open_lost`。记是在 `battle_finished` 那一刻记的，跳过回放也算。

气泡 `BarkBubble` 压在对手名牌上名字右边的空处，沿用 NPC 纸条的底图（不出裸字）；一句停 2.6 秒真实时间（不随倍速缩短），回放停着就一直在，最后一句留到玩家按继续。


## 5. M3 · 地图系统（可插拔生成器）

> **施工顺序见 [报告 027](reports/archive/027-m3-plan.md)**：本节是设计正本，
> 那份文档只把它拆成六个可验收的步骤，两边不一致时以本节为准。

### 5.1 设计前提

**地图形态会随章节变化。** 第一章使用同心环形地图，后续章节将使用完全不同的拓扑（分层 DAG、网格区域、开放六边形等）。

因此地图系统必须从第一天就做成可替换结构，**任何一处都不能把"环形"写死**：

| 层 | 职责 | 是否随地图形态变化 |
|---|---|---|
| `MapGraph` | 拓扑无关的点线数据容器 | **否**，所有形态共用 |
| `MapGenerator`（抽象） | 生成拓扑 + 布局元数据 + 分档标记 | **是**，每种形态一个实现 |
| `MapNavigator` | 移动合法性判定、路径查找、行动消耗 | **否** |
| `ActionClock` | 行动计数 | **否**，run 级通用设施 |
| `ErosionField` | 侵蚀推进与惩罚结算 | **否**，只认节点的 `erosion_band` |
| `MapLayoutStrategy` | 布局元数据 → 屏幕坐标与画线方式 | **是**，每种形态一个实现 |

判定标准：新增一种地图形态时，**只需新增一个 `MapGenerator` 子类和一个 `MapLayoutStrategy` 子类**，`MapGraph`、`MapNavigator`、`ActionClock`、`ErosionField`、`MapView` 主体、存档逻辑均不改动。**8-2 兑现**（报告 078）：沙漏与塔两个格阵模板就是这么加进来的，见 5.11。

### 5.2 拓扑无关的数据层

```gdscript
# core/map/map_node.gd
class_name MapNode extends RefCounted

enum State { UNVISITED, VISITED }   # 仅表示内容是否已消耗，与可否通行无关

var id: int
var type: StringName        # 节点的事件类型，见 5.4「节点类型」。中途撤离点是其中一种
var danger: int             # 危险等级：0 常规 / 1 中危 / 2 高危。敌人更难、奖励更高（见 5.5）
var zone: int               # 所属危险区域的编号，0 = 常规区（见 5.4）
var tier: int               # 难度/奖励档位，数值越高越难越肥
var erosion_band: int       # 侵蚀分档，数值越小越早被侵蚀（见 5.7）
var content_seed: int       # 该节点内容生成用的独立种子（不叫 seed：会遮住 GDScript 的全局函数）
var content: Dictionary     # 节点里有什么，**生成地图时就定好**，不是踩上去才掷骰（5.10）
                            #   battle / elite / core: {enemy_id, ...}  玩家在地图上就能看敌人
                            #   random: {}  —— 唯一踩上去才知道的类型，这正是它叫「随机」的意思
var state: int              # State.UNVISITED / State.VISITED
var layout: Dictionary      # 布局载荷，由生成器写入、由布局策略解读。**只记次序，不记坐标**
                            #   环形图: {ring:int, order:int}   环序 + 环内的循环次序
                            #   分层图: {floor:int, col:int}
                            #   角度、半径、像素位置一律由布局策略算（5.9），数据层不知道

# core/map/map_edge.gd
class_name MapEdge extends RefCounted
var from_id: int
var to_id: int
var directed: bool          # 环形图全部为 false；保留字段供未来的单向形态使用
var kind: StringName        # "radial"/"tangential"/...，供布局策略决定画法
var action_cost: int = 1    # 通过该边消耗的行动点，默认 1
var layout: Dictionary      # 边的布局载荷（例：一条跨过中间几层的路记下跨了几层），数据层不解读
func other(id) -> int                  # 从这一头看过去对面是谁
func passable_from(id) -> bool         # 单向路只能顺着走

# core/map/map_graph.gd —— 拓扑无关
class_name MapGraph extends RefCounted
var layout_kind: StringName     # "ring"/"layered"/...，决定用哪个布局策略
var layout_meta: Dictionary     # 全局布局参数（环数、半径步长等）
var nodes: Dictionary           # id -> MapNode
var edges: Array[MapEdge]
var entry_ids: Array[int]
var goal_ids: Array[int]
var zones: Dictionary           # zone_id -> {"node_ids": Array[int], "gate_id": int}
                                #   高危区：与外界只有一条边相连的一片节点
var routes: Array[Dictionary]   # 每个出生点一条：{entry_id, style, node_ids, ends_at, risk, reward}
                                #   开局让玩家挑出生点时，展示的就是这一份（5.4.2）。
                                #   拓扑无关 —— 路线只是一串节点 id 加几个标签
func add_node(node) -> bool / add_edge(edge) -> bool   # id 重复、两端不存在、自环一律拒绝
func node_ids() -> Array[int]             # 升序。一切遍历走它，与加入顺序无关
func edges_of(id: int) -> Array[MapEdge]  # 挨着的全部路，不论方向
func neighbors(id: int) -> Array[int]     # 一步能到的点，单向路只算顺着的一头
func edge_between(a, b) -> MapEdge
func to_dict() -> Dictionary              # 确定性：节点按 id 升序，同一张图永远同样的字节
static func from_dict(d: Dictionary) -> MapGraph
static func normalize(v) -> Variant       # JSON 读回来的 3.0 还原成 3，否则存一次读一次字节就变
```

两条硬约束：

1. `MapGraph` 里**不允许出现任何 `ring` / `angle` / `floor` 字段**，这些只能存在于 `layout` 字典中。
2. `erosion_band` 与 `tier` **是两个独立字段，即使第一章里它们数值相等也不要合并**。侵蚀方向不必永远等于难度方向 —— 未来完全可能出现"核心苏醒、侵蚀由内向外扩散"的章节，那时两者正好相反。合并字段会把这种可能性堵死。

### 5.3 生成器抽象

```gdscript
# core/map/map_generator.gd
@abstract class_name MapGenerator extends RefCounted

const MAX_ATTEMPTS := 32

var attempts_used: int        # 上一次 generate 用了几次。批量调参时看它的分布
var failure_tally: Dictionary # 规则 → 失败次数。「30 次里 28 次是不连通」直接指出该调哪个参数

## 子类只实现这一个：造一张图，造不出来返回 null。
## 【子类有义务为每个节点写入 tier 与 erosion_band】
@abstract func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph

## 校验 + 换种子重试都由基类包办。base_seed 相同则结果相同
func generate(cfg: Resource, base_seed: int, attempts := MAX_ATTEMPTS) -> MapGraph

## 通用校验。子类重写时【必须先调 super】
func validate(graph: MapGraph, v: MapValidation) -> void

static func reachable_from(graph, from_ids) -> Dictionary   # BFS，单向边只顺着走
static func derive_seed(base: int, attempt: int) -> int     # 第 i 次尝试的种子

# core/map/map_validation.gd
class_name MapValidation extends RefCounted
func fail(rule: StringName, message: String) -> void   # rule 是聚合用的键
func ok() -> bool / rules() -> Array / tally() -> Dictionary / to_text() -> String
```

**子类只实现「造一张图」，校验与重试由基类包办** —— 每种形态不必各写一遍
「失败了换个种子再来」。

通用校验（与形态无关的那几条）：至少一个节点、每条边两端都在、每个节点有类型、
出生点与终点非空且存在、没有一条边都不挨着的孤立节点、**全图连通**（每个节点从某个
出生点走得到）、终点可达。**死胡同是合法的** —— 玩家可以走回头路，死路不是问题，
这条最容易被顺手加进校验。环形图的配额、覆盖、路线那些是 `RingMapGenerator` 自己的规矩。

生成失败时的统一策略：**换种子重新生成（最多 32 次）**，而不是写复杂的保证性算法。
后者的实现与维护成本远高于前者，且更容易出现难以察觉的分布偏差 ——
「总能生成出合法图」的算法，往往是靠悄悄偏袒某几种形状做到的。
用尽则 `push_error` 并返回 null，**绝不降级产出一张坏图**。

失败原因按 `rule` 键**跨尝试聚合**：重试几十次之后，「30 次里 28 次是全图不连通」
远比最后一次的细节有用，它直接指出该调哪个参数。每次尝试的种子由
`derive_seed(base, i)` 单独算得出来，所以「种子 12345 的第 7 次尝试」可以直接复现，
不必把前六次重放一遍。

章节通过 Resource 声明自己用哪个生成器：

```gdscript
# core/run/chapter_def.gd → data/chapters/chapter_01.tres
class_name ChapterDef extends Resource
@export var id: StringName
@export var display_name: String
@export var map_source: MapSource           # 随机生成（generator_id + config）或载入预设，见 5.3.1
@export var enemy_pool: StringName          # 敌人池的 id（6.0，M4-1）。按 id 引用：几章共用一个池、只改难度是常态
@export var difficulty: int                 # 章节难度，0 起。敌人池按它抬档位，掉落规则按它加掉落率；侵蚀将来也看它
@export var drop_rule: StringName           # 掉落规则的 id（6.1，M4-2）
@export var node_rules: StringName          # 节点规则的 id（6.2 / 6.5，M4-3 / M4-4）
@export var economy_rules: StringName       # 经济规则的 id（6.6，M4-5）
# 之后各加一个字段，导入器、导出器、编辑器一行不改（敌人池、掉落 / 节点 / 经济规则就是这么加进来的）：
# @export var erosion: ErosionSchedule      # 第 7 阶段；可为 null = 该难度不启用侵蚀
```

章节是**作者数据，走内容管线**（10 节）：`data/authoring/chapters/*.json` → `data/chapters/*.tres`。
导入器不认识它，反射填字段。管线为此补了三样通用的东西：`Vector2`；字典里整数值的浮点两头都写成整数
（JSON 没有整数，不这样「导出→导入→再导出」的文本就变了）；字段声明成引擎基类（`generator_config: Resource`）
时 JSON 里带 `type` 说造哪个 `class_name` 过的类，导出器反过来在类型不等于声明时写上它。
章节的校验比引擎严格：生成器得登记过、配置得是那个生成器要的类、预设文件得在。
地图编辑器里能把当前的生成器 + 配置存回一章（作者数据与资产一起写），也能从一章载入。

`MapGeneratorRegistry` 负责 `generator_id -> MapGenerator` 的映射，新增形态只需注册一行。

#### 5.3.1 地图来源：随机生成还是载入预设

一局游戏的地图不一定是现场算出来的。对局 / 章节配置里放一个 `MapSource`，
开局调 `resolve(run_seed)` 拿图 —— **调用方不必知道这张图是算的还是读的**。

```gdscript
# core/map/map_source.gd
class_name MapSource extends Resource
enum Mode { RANDOM, PRESET }
@export var mode: Mode = Mode.RANDOM
# —— RANDOM ——
@export var generator_id: StringName = &"ring"
@export var generator_config: Resource
# —— PRESET ——
@export_file("*.json") var preset_path: String
## 预设定死的是【地形】（点、路、类型）；节点里刷出什么由 content_seed 决定。
## true = 每局按对局种子重掷（同一张图每次打法不同）；false = 连内容也原样照搬
@export var reroll_content_seeds: bool = true

func resolve(run_seed: int) -> MapGraph      # 失败返回 null，原因在 last_error
```

**预设文件就是 `MapGraph.to_dict()` 的 JSON**（`data/maps/*.json`，`MapPreset.save / load_graph`），
不另发明格式：生成出来的图与手改过的图在这里没有区别。

载入预设时**只问通用校验**（连得上、有出生点、到得了终点；`MapGenerator.validate_common`，
静态的，因为那时手上没有生成器）。形态自己的规矩 —— 环形图的高危区单入口、换乘点、
出生点间隔 —— 是**给生成器的约束，不是给作者的**：手绘的图有权不守。

**地图制作器**（`ui/map_editor/`，476 起；以前叫地图编辑器）打开是一张空棋盘，手动放点、拖点、连路，
点里的敌人、搜索所得、事件都能点名，存成预设。棋盘图就是教程那种 `layout_kind = line`，大小记在 `layout_meta.board`。
用法见 [476](reports/476-map-maker.md)。「先按参数随机生成 → 手动改」仍在，收在左栏最下面：

- 它**不认识任何具体的生成器**。左侧参数表单是把 `MapGenerator.default_config()` 给的配置
  用 `PropertyForm` 反射出来的（和道具编辑器同一个表单）；画法问 `MapLayout`
  （`layout_kind → 布局`，和生成器注册表同一个套路）。新增一种形态 = 登记一行生成器 + 一行布局，
  编辑器一行不改。
- 改图动作：选点、改类型 / 危险等级 / 所属高危区、设为出生点 / 终点、连边 / 断边、
  在布局给出的空位上加点、删点。`graph.zones` 每次从节点的 `zone` 字段重建，两处不会对不上。
- 校验分两档显示：**通用规矩**（红）不过就不能当预设用；**形态规矩**（黄）只是提醒。
- 删点**不动路线标注** —— 删掉中间一个之后怎么接是作者的决定；校验会说「路线断了」，
  作者要么修图，要么点「清空路线标注」。
- **点里写明的优先**：`content.enemy` 点了名，`EnemyPlacer` 就不从敌池抽；没写明的照旧按局的种子随机。
- **测试要特定局面时用固定地图**：画好存到 `tests/fixtures/maps/`（存放位置选「只给测试」），
  用 `TestSupport.on_map(章节, 图名)` 开局，不要一个个种子去碰。
- **只试一个点用试用台**（477，`core/run/node_trial.gd`）：开三个点的小地图，人直接站到要试的点上。界面 `ui/trial/`、
  命令行 `tools/trial.gd`、测试代码共用这一份。
- `MapLayout` 的环形实现是最朴素的一版（角度 = 槽位 / 槽位数）。「径向边永远垂直于切线」
  要靠求解每个点的角度（5.9），仍是 M3-6 的事。

### 5.4 第一章：同心环形地图（RingMapGenerator）

#### 形态描述

- 以一个**核心点**为圆心，向外排布多层**同心环**，环数与每个环的类型由配置决定
- 每个环上分布若干**节点**（可访问地点），节点之间由**线**连接：
  - **切向边（tangential）**：同环相邻节点之间的弧线
  - **径向边（radial）**：相邻两环之间的连线
- **越靠近中心，难度越高、奖励越高**
- **移动是自由的，可以走回头路。** 所有边双向可通行；节点内容一次性消耗，已访问节点仅可穿行
- 约束玩家的不是拓扑，而是**时间**：每次移动消耗行动点；高难度下地图会从外向内逐层被侵蚀

**因为可以走回头路，死路不是问题。** 生成器不需要保证「每个节点都有向内的边」
或「入口到核心的最短路够长」之类的东西 —— 走进一条死胡同再走出来，
代价是行动点，而行动点正是这一章的压力所在。生成器只需保证**整张图连通**。

#### 节点类型

| 类型 | 符号 | 含义 | 性质 |
|---|---|---|---|
| `battle` | `A` | 普通战斗 | 普通 |
| `elite` | `E` | 精英战斗 | **必须型** |
| `event` | `Q` | 常规事件：奖励道具、恢复，或剧情。目前占位 | 普通 |
| `random` | `?` | 随机：进入时在 A / S / R / V / Q 里按概率挑一种。**不会**变成精英或 BOSS | 普通 |
| `search` | `V` | 搜索点：可以搜索至多 N 次找战利品，每搜一次遭遇敌人的概率上升；随时可以离开。第三种选项占位 | 普通 |
| `shop` | `S` | 商店 | **必须型** |
| `rest` | `R` | 休息区（196 起整屏是夜晚营地：`rest_default` 的 `scene: rest_camp`，选项画成篝火 / 帐篷 / 祭坛 / 铁炉 / 路标，歇完不跳屏、从神坛 / 铸炉回来还是营地）。175 补充二（作者定）：里面有一座**铸炉** —— 194 起是休息点事件的「铸炉」选项（排在神坛后、继续赶路前；后果 `open_forge` → `NodeEvents.forge_opened` → `Screen.FORGE`，条件 `forge_unused` 铸过就藏，不算用掉休息那一份；`GameFlow.open_forge` 留给测试 / 调试台）开铸炉屏（三件道具放进【时机】【效果】【数值】三槽，各按材质 / 用途 / 稀有度查 `data/authoring/forge/<槽>.json`（`ForgeTable`），熔铸成一枚 1×1 的铸牌 `forge_token`：标签 `token`，不进 `ItemDatabase.ids()`、不进图鉴，能带出、存仓库，价值固定 3；铸牌压到武器上放手 = 附魔，后来者覆盖）。每座铸一次就熄（`content.used_forge`），不影响休息点灰不灰；没铸过站在上面「重新打开」：休息点还没用完先回事件（选项里有铸炉），用完了直接是铸炉屏。铸炉屏每槽下面三行小字（`Forge.slot_summary(slot, def)`：时机「什么时候 / 方向 / 多久一次」、效果「做什么 / 攻守 / 阶」、数值「档 / 材质 × 用途 / 合计」），放进一件立刻写；两槽满时灰字按空槽的 default 行试算一枚（`Forge.forge(…, preview = true)`）。199（美术定稿「乙 炉台版」）：铸炉屏是整屏画（`assets/ui/forge/`，没铸过 `bg_lit`、铸过 `bg_cold`），三槽 / 出牌槽 / 槽下小字 / 背包 / 说明的位置来自 `layout.json`（底图像素，按宽铺满、竖直居中），「铸牌」是台面右端的铜盾牌键 `forge_btn`（ready / idle / off 三张图，2026-10-27 作者从左上风箱把手挪来，可点区域只认盾牌本身），「返回」是左下路标。老存档里的独立铸炉点按休息点读（`IdAliases.NODE_TYPES`，`SaveReconcile.node_types`） | **必须型** |
| `extract` | `X`（暂定） | 中途撤离点 | 覆盖型，见下。符号是解析器先占的位，等作者在表里定 |
| `chest` | `C` | 宝箱（154）：生成时定好稀有度与皮肤（`content.chest`，`ChestPlacer`）；踩上去是开锁画面，长按开锁、开了搜一次（不遭遇、能出珍宝、每件不低于下限）。没开锁走开不算用过 | 普通（随机点也能揭出） |
| `junction` | — | 岔路口：路上的一个拐点，没有事件 | 手绘地图才有，见 5.4.1 |
| `core` | `B` | 章节 BOSS，最终撤离点，固定一个 | — |
| `spawn` | `P`（暂定） | 出生点，图上写「生」。是一种节点，不只是一个标记：不参与 mix、配额与校准，风险收益都是 0 | 结构性 |

符号来自作者的地图配置表 v0.1。`1` 是 v0 遗留的「缺省事件点」，解析时按 `?` 处理。

**宝箱的皮肤**（154，`chest_skins/<id>.json`，`ChestSkinDef`）：**背景和宝箱是分开的两张图、两个元素**（作者定，154 补充一）—— 背景是 `background` 一张整屏图，宝箱是 `closed[] / open[]` 按稀有度各六张，锁孔坐标、三段序列帧另给；美术不要交背景和箱子合成的一张图。开了的箱子里面一片漆黑，不显示里面的东西（作者定）。鼠标按着移出宝箱不算松手；键盘按住确认键（动作 `confirm`）等同按住鼠标。

**必须型**指配置里要求「每 N 环至少一个」的类型。它们不能只靠权重抽取碰运气 ——
连续五环没有休息区，玩家撑不到核心；但也不能每环都有，那就没有取舍了。

**中途撤离点是覆盖上去的**：挑一个**非必须型**节点，把它的类型**改成** `extract`。
那个位置原本的事件没了，换成一个出口 —— 不是「打完这场就能走」，是「这里就是出口」。
不覆盖必须型，否则休息区或商店会被出口吃掉；不开在高危区里。

**只落在撤离环间**（`RingMapConfig.middle_rings`：正中间的那一两环 —— 4 环是第 2、3 环，5 环第 3 环，
6 环第 3、4 环，7 环第 4 环，8 环第 4、5 环；大型的两道还没定，占位）。以前是「每 N 环一个」，
结果外侧那个窗口挑离已有撤离点最远的候选，总落在最外环、出生点旁边，开局一步就能撤。
放的时候先让**相邻的两条路线共用一个**：合流后共用的点、换乘点、换乘弧上的点，三条路线两两共享；
一对都放不下时环间里至少放两个（`extract_min_count`：一个付费、一个免费）。去撤离点的路线也在环间收尾，它的尽头就是它和一条相邻路线共用的撤离点（053），没有例外。

> 第一版写成了「叠加属性」（一个战斗点同时是撤离点）。用户纠正：是覆盖，不是重叠。

#### 配置

```gdscript
# core/map/generators/ring_map_config.gd
class_name RingMapConfig extends Resource
## 由外向内，下标 0 = 最外环。环数 = rings.size()
@export var rings: Array[RingSpec]

## —— 路线（5.4.2）——
## 每条入口→核心的路线各有一种风格；入口数 = entry_count，风格按本列表轮流分配
@export var routes: Array[RouteStyle]
@export var entry_count: int = 3
## 出生点之间在最外环上至少隔几个槽位（环形距离）。放不下是配置错误，生成器会直说
@export var entry_min_gap: int = 2
## 向内走时，下一环的候选槽位在当前次序比例的 ± 多少个槽位之内
@export var route_drift: int = 1
## 单条路径的长度上限：一条边两端最多差几环 / 几个槽位。
## 槽位偏移：同环 = 相邻槽位；跨环 = 把里面那个点按比例投到外面那环上
## （外环的槽位更细，拿它当尺子），正对着的那个 ± 这么多。
## 两个值写进 graph.layout_meta，校验与编辑器从图上读
@export var edge_max_ring_offset: int = 1
@export var edge_max_slot_offset: int = 1
## 几环之后才允许路线合流。太早合流，风格就没意义了
@export var converge_after_ring: int = 2
## 类型 → 风险分：走这一步期望损失多少体力（7.1）。
## 搜索点填的是**基准搜索次数**（reference_searches）下的值 —— 它的风险与收益都随搜索次数上升，
## 搜几次是玩家的事，生成器只按基准次数给路线定档
@export var type_risk: Dictionary = {
	"battle": 0.3, "elite": 0.8, "search": 0.15, "random": 0.3,
	"event": 0.05, "shop": 0.0, "rest": 0.0, "extract": 0.0, "junction": 0.0,
}
## 类型 → 收益分：走这一步期望拿到多少价值（6.4 的道具价值，或等值的金钱/恢复）
@export var type_reward: Dictionary = {
	"battle": 1.0, "elite": 3.0, "search": 1.6, "random": 1.0,
	"event": 0.6, "shop": 0.0, "rest": 0.2, "extract": 0.0, "junction": 0.0,
}
## 给路线定档时假设玩家在每个搜索点搜几次。实际搜几次由玩家决定，见 5.4.2
@export var reference_searches: int = 1
## danger 0 / 1 / 2 对风险与收益的倍率（分开给：高危区可以「险得多、肥得更多」）
@export var danger_risk_multiplier: Array[float] = [1.0, 1.3, 1.7]
@export var danger_reward_multiplier: Array[float] = [1.0, 1.4, 2.0]
## 各路线「收益 / 风险」之比的允许差。见 5.4.2：风格不同，性价比相当，谁也不白占便宜
@export var ev_tolerance: float = 0.2
## 换乘几次由规模模板定（MapScaleProfile.pivots，5.4.3），均分在路线上。这里只管窗口：
## 离安排的那一环几环之内，两条路线的点恰好相邻就直接连起来当换乘。见 5.4.2「取舍」
@export var pivot_window: int = 1

## 路线有多长：步数 = 环数 × 它。多出来的步数是同环横着走，随机撒在各环上（一环可以走好几步）
@export var route_length_factor: float = 1.5
## 中环（= 撤离环间）比按半径算的多几个槽位：规模模板要的节点数按六到七成填充定，多出来的落在这里
@export var mid_ring_extra_slots: int = 3

## —— 覆盖（5.4.2）——
## 类型 → 每个节点到最近该类型节点的步数上限。例：{"rest": 4, "shop": 6}
## 喘气处先按路线上的步数放（MapScaleProfile.haven_at：中型 1/3 与 2/3，小型都在一半），这里是之后的补漏
@export var coverage: Dictionary = {"rest": 4, "shop": 6}
## danger 高于此值的区域里不放休息区与商店 —— 高危区是岔出去的诱惑，不该能在里面喘气
@export var no_haven_in_danger_above: int = 1

## —— 类型规则 ——
## 不许相邻的类型对。例：[["shop", "shop"], ["rest", "rest"]]
@export var no_adjacent: Array = []
## 撤离点两两之间的最短路至少几步。-1 = 用规模模板的值（MapScaleProfile.extract_gap）
## 中途撤离点落在哪几环不是配置，是环数的函数：middle_rings() / extract_band()
@export var extract_min_distance: int = -1

## —— 高危区、边、槽位（同前）——
@export var zone_spec: DangerZoneSpec        # 高危区怎么长出来；null = 不要高危区
@export var zone_count: int = -1            # 要几片；-1 = 在规模允许的范围里随机
@export var zone_soft_cap: int = -1         # 每片长到几个点就停；-1 = 用规模允许的最大值
@export var scales: Array[MapScaleProfile]  # 规模模板，见 5.4.3
@export var tangential_break_chance: float = 0.35
@export var radial_links: Vector2i = Vector2i(1, 2)
## 与 radius_step【只有比值有意义】—— 两个都不是渲染尺寸，合起来只回答「第 r 环几个槽位」
@export var arc_per_slot: float = 60.0
@export var min_slots: int = 6
## 只用来算每环槽位数，**不是渲染距离**（5.9）。
## 默认值配 arc_per_slot 得到「最内环 6 个槽位、第五环 16 个」这样的密度
@export var radius_step: float = 30.0

# core/map/generators/ring_spec.gd —— 一个环
class_name RingSpec extends Resource
## 环的类型，内容层用它选敌人池、掉落表与美术。拓扑层不解读，只写进 layout
@export var kind: StringName
## 角度槽位数。0 = 按半径算（5.4 步骤 3）
@export var slots: int = 0
## 真有节点的槽位数。少于 slots 时点匀着散在一圈上，隔得超过 tangential_span_max 的地方就是空白区。
## 规模模板要的节点数落在这里（5.4.3）。0 = 全部
@export var node_count: int = 0
## 类型 → [min, max]：这一环每种类型至少几个、至多几个。没列的类型不限
@export var quota: Dictionary = {}
## 类型 → 权重：配额之外的节点按它抽
@export var type_weights: Dictionary

# core/map/generators/route_style.gd —— 一种路线风格
class_name RouteStyle extends Resource
@export var id: StringName                    # "combat" / "search" / "mixed"
## 该路线独占的节点里各类型的份额（比例，不必加到 1）
## 偏战斗：{"battle": 5, "elite": 1, "event": 1}
## 偏搜索：{"search": 4, "event": 2, "battle": 1}
@export var mix: Dictionary
## 这条路线的风险分总和该落在哪个区间（相对全图平均：偏搜索 [0.4, 0.7]，偏战斗 [1.2, 1.6]）
@export var risk_band: Vector2 = Vector2(0.8, 1.2)
## 同上，收益分。低风险配低收益、高风险配高收益 —— 两个区间一起决定风格
@export var reward_band: Vector2 = Vector2(0.8, 1.2)
## 路线的尽头："core" 打 BOSS，"extract" 在核心之前的一个撤离点结束 ——
## 偏搜索的路线可以不打最终敌人，搜够了就走。
## 中途撤离点不按路线配（以前的 bailout_every_rings 在 6 环图上只开出「第 2 环」一个窗口，
## 而那里离偏搜索路线的收尾撤离点不到间距，一个都放不出来）：它们在撤离环间，两条路线共用
@export var ends_at: StringName = &"core"

# core/map/generators/danger_zone_spec.gd —— 一片高危区怎么【长出来】（生成规则）
class_name DangerZoneSpec extends Resource
## （一张图上有几片、每片多大，不在这里 —— 那随地图规模变，见 5.4.3 的 MapScaleProfile）
## 路线走过几成之后才开始检索周围空间、可能岔出高危区。0.5 = 半程
@export var start_after_progress: float = 0.5
## 过了半程每走一环岔出来的概率；到最后一个能岔的环还没岔就直接岔
@export var spawn_chance: float = 0.5
@export var min_elites: int = 1      # M3-3c
@export var min_search: int = 2      # M3-3c

# core/map/zone_rules.gd —— 一片高危区长成什么样才【算数】（图自身的性质，进校验）
# 写进 graph.layout_meta.zone_rules：校验与编辑器从图上读，手绘的图一样要守
class_name ZoneRules extends Resource
@export var min_size: int = 3        # 至少三个相连的点，可以跨环
@export var max_size: int = 9
## 出入口上限随规模放宽：3~4 个点至多 2 个，5~6 至多 3 个，7~9 至多 4 个。
## 出入口是【区内连着区外的那个点】，不是边：一个点身上通向区外的路再多也只算一个口 ——
## 玩家站在那个点上，出去就是出去了。至少 1 个（吸收了路线节点的小区可能 2 个）
@export var max_gates_by_size: Dictionary = {"4": 2, "6": 3, "9": 4}
```

#### 生成步骤：骨架先行

路线不是从生成好的图里事后找出来的，是**先铺路线，再往路线周围长出地图**。
否则「偏战斗的路线」只能靠事后给一条碰巧存在的路径贴标签，贴不贴得上看运气。

```
1. 读配置：环数 = rings.size()，每环的 kind / slots / node_count / quota / type_weights

2. 核心节点：ring = 0，type = "core"，tier = 环数，erosion_band = 环数

3. 逐环生成节点（r = 1..环数，r = 1 为最内环，对应 rings[环数 - r]）：
   槽位数：spec.slots > 0 就用它；否则按半径算 ——
       slots = max(min_slots, round(TAU * r * radius_step / arc_per_slot))
   同心环越靠里周长越短，槽位数随之减少，每个槽位的弧长大致相等。
   在 slots 个槽位里挑出 node_count 个（由内向外挑）：按 slots / node_count 的步长匀着放、随机转一个角度，
   每个位置再在一步之内挪到「内环有点正对着」的槽位上（边长上限之内），这样它才有向内的边可连。
   空槽散在点与点之间；隔得超过 tangential_span_max 的地方弧断开，那就是空白区 ——
   空白区是稀疏的结果，不是先挖再填（v1.21～v1.39 是「空槽连成 1～2 段弧」，规模模板把节点数压下来之后
   那样会把点挤成一团）
     tier = 环数 - r      erosion_band = 环数 - r      layout = {ring, order, kind}
   每环的槽位数记进 graph.layout_meta.ring_slots ——【从节点上推不出来】：
   末尾几个槽位空着时，max(order) + 1 比真实槽位数小
   不算角度、不算半径 —— 点画在哪儿是渲染的事（5.9）

4. 路线骨架：
   a. 最外环挑 entry_count 个**出生点**，两两环形距离 ≥ entry_min_gap 个槽位：
      大致均分、在余量内抖动、避开空白区；一个起点排不下就换下一个起点。
      出生点数 × 间隔 > 槽位数 → 配置错误，build_note 直说。
      第 i 条路线的风格 = routes[i % routes.size()]（i 按槽位升序，下标相邻即角度相邻）。
      出生点与路线一一对应，开局由玩家挑一个（5.4.2「出生点」）
   b. **全部路线同步向内生长**：一环一环地推，每一环上所有路线一起落子 ——
      不是一条走到底再走下一条。落子之前各条路线的位置都在手上，剩余空间当场算得出：
        每条的候选 = 向内一环里【边长上限之内】且偏移 ≤ route_drift 的点；
        正对空白区一个都够不着时，**先沿当前这环横着挪**到最近的、能向内走的点
        （挪过的点与弧也进骨架）—— 不拉一条长边跳过空白区
        **候选最少的路线先挑**（先让选择多的挑，可能正好占掉别人唯一的落点）
        converge_after_ring 之前，与这一环上已落的子保持间距 ≥ entry_min_gap × 本环槽位 / 最外环槽位
        （至少 1）；挤不开先退到「不重合」，再退到合流 —— 总好过整张图作废
        选中的节点与连接它们的径向边进骨架，标 protected
      ends_at = "extract" 的路线走到撤离环间（偶数环取内侧那环）为止，沿那一环朝空间大的那边走一段弧，
      弧尾是尽头（定为 extract，与相邻路线共用），尽头到相邻路线之间剩下的点是换乘区（`exit_ids`，商店放第一个）。
      没有撤离环间的规模仍走到核心前一环（053）
   c. 换乘：次数来自规模模板（小型 1 次，中型 1~2 次，大型 2 次以上），沿路线均分出「安排的环」。
      **相邻直连优先**：每推进一环，相邻两条路线刚落的子如果恰好是相邻槽位，而此刻在某次换乘的
      窗口里（安排的那一环 ± pivot_window，不必严格踩在那一环上）、这一次又还没换乘过 ——
      直接把这两个点连起来，记为已换乘（落在同一个点上也算）。记在 layout_meta.pivot_links。
      **换乘弧兜底**：窗口里始终没碰上相邻的，才在安排的那一环上把两条路线之间较短的那段弧
      整条保护起来；短的那段被空白区或高危区挡住就走长的那段。
      没有换乘，「搜到好东西转去打」「打不动了转去撤」都做不到，风格就成了开局定终身
   c'. **路不许交叉**（见下「不交叉」）：骨架落子、高危区每长一步、候选边、补边，全都走同一个 _link
   d. **路线是生成规则，不是合格条件。** 它们决定地图怎么长出来，留在 graph.routes 里
      只是标注（开局给玩家挑出生点时看的）；校验一条都不查 —— 手改过的图、手绘的图
      可以没有路线，或者对不上

5. 节点类型（`RingTypeAssigner`，拓扑齐了之后单独一步；优先级从高到低，后面的修正不许破坏前面的）：
   0. 出生点固定为 spawn；高危区先凑够 min_elites / min_search：精英只放非路线的成员上、优先放出入口，
      **被吸收的路线节点不当必须型**（036）；去撤离点的路线，末端定为 extract（末端就是出生点自己时不改；
      生成器不让高危区从路线尽头岔出、也不吸收它，所以末端不会先被区占走）。
      然后**喘气处按路线上的步数放**：每条路线出生点与尽头之间的那些点，走到 haven_at 里说的几分之几处
      放休息区、几分之几处放商店（中型 1/3 与 2/3，小型两个都在一半，撞上就挨着放）；
      落点放不了就往两边挪一格。不看环 —— 以前按环深算门槛，路线一环一步时才等价。
      这些都是固定节点
   a. 路线风格：只被一条路线经过的骨架节点，先把 RouteStyle.min_share 保底的份额留出来
      （偏搜索 `{"search": 0.8}`：搜索点至少占八成，分母不算出生点、撤离点、喘气处这些固定点），
      剩下的按 mix 比例分配（最大余数法，再打乱）；后面每一步要把这类节点换走时都先问份额守不守得住；
      被多条路线共用的节点算 mixed，走所在环的权重
   b. 其余节点按所在环的 type_weights 抽。高危区里去掉喘气型（coverage 里列的那几种），
      被吸收的路线节点去掉必须型
   c. 环配额：每环每类落进 quota 的 [min, max]。超了改成权重次高的可替换类型，
      缺了从本环的非固定节点里改
   d. 覆盖修正：对 coverage 里每一种类型（rest / shop），BFS 算每个节点到最近该类型节点
      的步数；有超过上限的，就在「能覆盖最多超标节点」的候选里挑一个改成该类型，
      直到全部达标。候选 = 非固定、danger ≤ no_haven_in_danger_above、**不是已经是必须型的**节点 ——
      放商店时把休息区盖掉，覆盖就白做了。**高危区里的点不算超标**：那里本来就不放喘气的地方，
      进去就是知道没得歇
   e. 邻接规则：no_adjacent 里的类型对不相邻，违反的换成权重次高的
   f. 撤离点覆盖：只在**撤离环间**（正中间的一两环）。先让相邻的两条路线共用一个 ——
      候选是两条路都经过的点、它们之间相邻直连的换乘点、换乘弧上的点（生成器把换乘记在
      layout_meta.pivot_links / pivot_arcs 里，带着是哪两条路线的）；每对挑离已有撤离点最远的；
      一对都放不下时环间里至少放一个。挑非必须型、非喘气型、不在高危区里的节点改成 extract。
      两个撤离点之间的最短路至少 extract_gap 步（5.4.3）
   g. 路线风险/收益校准（5.4.2）—— **尽力而为，不进校验**：算每条路线的风险分与收益分
      （type_risk / type_reward × danger 倍率，沿路线求和；搜索点 × reference_searches）；
      总违规量 = 各路线偏出自己 risk_band / reward_band 多少 + 性价比离散超出 ev_tolerance 多少
      + 一点点偏离 mix 的惩罚；每轮在独占节点里挑「改一个类型能降得最多」的那一处改，
      直到没有违规、没有改善、或 40 轮用尽。换出去的只能是非必须型、非喘气型；换进来的可以是精英，
      但只限 mix 里列了它的路线 —— 不然偏战斗的路线抬不上去，校准只能把别的路线往下压，压出一堆事件点
   最后把每条路线的分数记进 routes[i].risk_x100 / reward_x100（百分之一为单位的整数：
   自由字典过 JSON 时整数值的浮点会被还原成整数，11.0 存一次读一次就变了 11）；
   类型规则写进 layout_meta.type_rules，校验从图上读。
   固定节点 = core、extract、高危区里为满足 min_elites / min_search 改出来的

6. 高危区**在路线与换乘都铺完之后**才长（053；以前和路线同步长，一半的失败是占走了路线自己的下一步）。
   只从 `RouteStyle.spawns_zones` 为 true 的路线上岔（搜索路线不岔）。从过半程那一环起逐环向内 →
   （a）已经岔出来的高危区各长一个点；
   （b）过了半程（start_after_progress）的，按 spawn_chance 从这一环上的路线节点岔出一片新的：
   挑一个挨着它的空点当第一个点，要求那个点旁边还有空点（「周围空间充足」），
   **视作新起点并立刻再长一步** —— 一片高危区生下来就至少两个点。
   路线走完后高危区接着长，直到软上限或周围没地方。
   高危区不占路线节点、换乘弧与出生点 —— 它们这时都已经铺好、受保护了。
   收尾：只长到两个点的，把它岔出来的那个路线节点也划进去凑成三个 —— 那个点原本的路线边
   就成了出入口，哪怕这让一片三个点的小区有两个口也没关系。
   「岔出点不能是必须存在点（唯一的休息区 / 精英）」这一步节点还没有类型，查不了；
   约束实际落在 M3-3c：被吸收的路线节点不许分配成必须型

7. 候选边：同环挨着的两个点 → tangential，中间可以隔至多 tangential_span_max 个空槽（5.4.1 的 `1----1`），
   隔得更远就是空白区、弧断开；向内一环里【边长上限之内】最近的 radial_links 个 → radial。
   正对着空白区的点因此可以**没有**向内的边，它靠同环的弧连到别处

7b. 高危区生长树：区是沿「空间相邻」长的，候选边却是另一套规则建的，
    两者对不上时区内根本没边相连。所以生长时走过的每一步都记下来，在这里补成真的边并保护 ——
    区内别的边照样可断，但生长树断了区就散成几片。岔出来的那条边同样补上并保护：
    它是天然的第一个出入口

8. 高危区隔离：跨区边界的边只留几条当出入口，其余删掉。留几条 = 1 到「这个规模允许的上限」
   之间随机；已受保护的跨界边（岔出来的那条、被吸收的路线节点原本的路线边）必须留；
   再添的话**挑区内那一头离已有出入口最远的**（只沿区内的路数步数）——
   多个口挤在一起和一个口没区别；剩下的候选都和已有的口在同一个点上就不添了

8b. 补向内的边：区外的点如果向内的边全通进了高危区，隔离时就一并删光了。
    在边长上限之内给它重连一条通向【区外】内环点的边；够不着就算了，交给同环的弧

8c. 救孤点：隔离之后一条边都不剩的点（邻居全在高危区里）。旁边有区外的点就连过去；
    真被围死了就划进那片区（没超 max_size 的话）—— 只能穿过高危区才到得了的点，本来就是它的一部分

9. 断边：每条 tangential 候选边以 tangential_break_chance 断开。**骨架边不可断，也不许断出孤岛**：
   边有了长度上限之后，连通性不能再指望「每个点都有向内的径向边」兜底，
   所以每断一条之前先看两头还连不连得上，连不上就留着。
   区内的边也可断 —— 区内断成死胡同没关系，走回头路就是

10. 校验（失败换种子重生成，上限 32 次；用尽则报错返回 null，不降级产出坏图）：
    - 全图连通：每个节点都从至少一个入口可达
    - 【槽位数】随环单调不增。看的是槽位不是节点数 —— 外环挖了一段空白之后，
      它的节点可以比内环还少，那是合法的
    - 单条路径的长度上限：每条边的环位偏移 ≤ edge_max_ring_offset、槽位偏移 ≤ edge_max_slot_offset
    - （**路线不查**：骨架完整、换乘点、路线风险收益都是生成规则，生成器自己保证或尽力，
      不是一张图合不合格的条件）
    - 【必须有】的高危区（required 且环数够 min_rings）得岔出来。没岔出来算这一次尝试失败，
      不是悄悄少一片；【可选】的就跳过，记进 layout_meta.zones_skipped
    - 出生点两两间隔 ≥ entry_min_gap
    - 覆盖：高危区外的每个节点距最近 rest ≤ coverage.rest、距最近 shop ≤ coverage.shop
    - 环配额成立；喘气型不在 danger > no_haven_in_danger_above 的区域里；no_adjacent 成立；
      高危区里 elite ≥ min_elites、search ≥ min_search
      （以上规则从 layout_meta.type_rules 读，手绘图没有这一项就一条不查）
    - 每个高危区（ZoneRules，从图上读）：点数在 [min_size, max_size]、区内连通、
      出入口【节点】数在 1 ～ max_gates_for(点数) 之间
    - 撤离环间里至少 `extract_min_count`（2）个 extract，环间之外没有（`extract_band`）；撤离点两两之间最短路 ≥ extract_gap
    - 节点总数落在规模模板给这个环数的范围里；**每环 节点/槽位 ≤ fill_cap（< 1），内环也不填满**
    - 出生点都是 spawn、spawn 都是出生点
```

一个环生成出来**可以断成两段、三段，甚至有一整段空白**：切向边按概率断、空白区本来就没节点，
再加上高危区隔离，一环之内的几段各自靠径向边连到别的环。这是参照示意图想要的样子 ——
「每环都可以互通」指的是**每一段都从别处到得了**，不是环自己首尾相连。

**校验里没有「每个 erosion_band 内部连通」。** 侵蚀绝不封路（5.7），
被侵蚀的节点照样能走，只是有代价 —— 所以幸存区被切成几片不会困住玩家，
只是从一片到另一片要穿过侵蚀区多付一点。那正是侵蚀该有的压力，不是要避免的坏图。

**高危区的意义**是把「诱惑」做成拓扑：一片只靠少数几个出入口与外界相连的区域，
里面有精英守着、有好几个搜索点。玩家看得见入口，看得见里面有什么类型的点，
然后自己决定值不值。定义与生长方式见 5.5「高危区」。

#### 5.4.1 手绘地图：网格脚本格式

除了随机生成，一张图也可以**手写**。格式来自作者在电子表格里画的 `地图配置v0.xlsx`，
正式形态是纯文本（`data/authoring/maps/*.txt`），分两段、行列逐格对齐：
`[map]` 是符号层，`[danger]` 是危险层。一行一个表格行，一格一个字符，空格写 `.`。
电子表格只是顺手的编辑器，仓库里存的是文本；`tools/map_xlsx_to_text.py` 负责转。

```
1-1-1.1-1-1-1.1-1---1-1-1.1--1-1-10
.|.....|..........|............|
.1-1-1-1-1...1-1-1-1..2-2-2-2..|0
...|.........|....|.....|......|
...1-1----1--1....1-1---1.1-1--1-0
....|.....|........|.......|
....1-1-1-------1--1-1..1-1-1-0
        ⋮
...............E
```

| 符号 | 意义 |
|---|---|
| 偶数行 | 一个环，自上而下 = 自外向内；行内一格一个槽位 |
| 奇数行 | 环与环之间的连接层 |
| `A` `E` `S` `R` `V` `Q` `?` | 节点，字母就是类型（见「节点类型」表） |
| `B` | 章节 BOSS，最终撤离点，地图终点 |
| `1` | v0 遗留的缺省点，按 `?` 处理 |
| `-` | 同环通路，连左右两格。连着的 `-` 只是延长：`1----1` 是**一条**跨过四个空槽的弧，中间没有节点 |
| `\|` | 异环通路，连同列的上一行与下一行。落在 `-` 上就是**岔路口**：一条径向边接在一段弧的中间；上下连着多个 `\|` 就是**跨环路径**，一步跨过一个环 |
| `0` | 行末占位。左边是 `1` → 这一环首尾**不**相连；左边是 `-` → 首尾相连成闭环 |
| `.` | 什么都没有 |

翻成图（`MapGridText.parse`）：

- 每个字母是一个节点，字母就是类型。`-` 连成的段是一条切向边，两端是段两头的节点。
- **危险区域用底色标**，转成文本时落到 `[danger]` 层：`.` 常规、`1` 中危、`2` 高危。
  底色刷在 `-` 上也没关系，只有节点那一格算数。同一等级、相连的一片节点是一个区域（`zone`）。
  表格里刷个底色比记数字容易 —— 这就是为什么不用数字标区域。
- `\|` 落在节点上：径向边。落在 `-` 上：在那个位置插一个 `junction` 节点，
  把那段弧一分为二，径向边接在 junction 上。junction 没有事件，只是路上的一个拐点 ——
  走过它照样花行动点。
- 连续的 `\|`：一条径向边，跨过中间那些环，`layout` 里记跨了几环，布局按长度画。
- **列位置与空格数不代表距离。** 同一行里两个点隔着几个 `.` 或几个 `-`，
  只说明它们之间是否相连、中间有没有别的点，不说明画出来隔多远。
  解析只记每个点的环序（行）与环内次序（列的先后），角度由布局解（5.9）。
  `|` 说的「同列」也只是「这两个点相连」—— 画的时候会把它们对到同一个角度上，
  而不是反过来靠画得对齐来表示相连。

**实现落地后补的几条**（报告 037）：

- 岔路口自己就是一格 `-`，所以它和**紧挨着**的点之间不需要再隔一格 `-`：`A-V` 的 `-` 上落了 `|`，
  就是 A—岔—V 三个点连成一串。作者两张图的第一行第二格就是这样，漏了这条整张图是散的。
- 文本必须以 `[map]` 段头开头，符号一律按节点类型表来；没有段头的 v0 老格式（`E` 是终点、
  `2` 是「高危的缺省点」）已不再支持，解析直接报错。
  同一种类型的另一种写法记在 `layout.symbol` 里，导出时原样写回。
- `|` 出现在环行里（不是连接层）= 这条径向边从这一环**穿过去**。
- 底色刷在 `-` 上没有意义，但原稿存进 `layout_meta.danger_rows`，导出时节点那一格以节点为准、
  其余照原稿 —— 否则往返对不上。
- 出生点的符号暂定 `P`（解析成 `spawn`）。一个都没画时按占位规则：最外环上每一段弧的第一个点。
- 解析出来的图 `layout_kind = "grid_script"`，与生成器 id 同名 —— 编辑器靠它找到校验者与布局。
- **`[links]` 段**：随机生成的图导出时，两端不同列的径向边画不成 `|`，逐条列在这里
  （`行,列~行,列`），解析时照样连上。手绘的图用不到它。所以导出是**不丢信息的**，
  但同心环图的文本读起来没有手绘图直观 —— 大半的径向边都在 `[links]` 里。

**反过来也要能写**（`MapGridText.render`）：随机生成出来的图导成同一种文本。
这给了三样东西 —— 生成结果人眼可读、可以手改一张生成图再喂回去、
测试里用文本做金样比对而不是比对一堆坐标。

手绘图走的是同一套 `MapGenerator` 接口（`generator_id = "grid_script"`），
`MapGraph` / `MapNavigator` / 布局 / 存档一个字不改 —— 5.1 说的可插拔在这里第一次兑现，
而且是在第一章就兑现，不用等第二章。

**v0.1 比 v0 多的**：节点类型用字母细分了；高危 / 中危用底色标，数字不再身兼两职；
终点从 `E` 改叫 `B`，`E` 让给精英。**还没有的**：中途撤离点的符号；环的长度仍是手画的
（随机生成器负责按半径算，手绘图不需要）。

#### 5.4.2 路线、配额与覆盖

三条设计，对应作者提的三点。

**一、每环各类点按规则分布，不只靠权重。**

权重只能说「大概是这个比例」，说不了「这一环至少一个休息区、至多一个商店」。
`RingSpec.quota` 给每种类型一个 `[min, max]`，权重只负责填配额之外的空位。
再加一张全局的 `no_adjacent`（哪些类型不许挨着）。三样东西都是数据，
「同环 shop 不超过一个」这种规则写进配置，不写进生成器。

**二、休息区与商店按「步数覆盖」放，不按环放。**

早先的规则是「每 N 环至少一个」。作者指出问题所在：**玩家走的不是整个环，是一段路径和一片区域。**
一环上有休息区，但它在环的另一头，对走这一段的玩家等于没有。

改成覆盖约束：`coverage = {"rest": 4, "shop": 6}` 意思是**任何节点距最近的休息区不超过 4 步、
距最近的商店不超过 6 步**。步数是图上的最短路，不管环。这是玩家真正体验到的那个量 ——
「我还要走几步才能歇」。

修正是贪心的集合覆盖：找出所有超标节点，在候选里挑一个能覆盖最多超标节点的改成休息区，
重复到没有超标。死胡同也在覆盖范围内 —— 一条五步长的死胡同末端离休息区超过 4 步，
就得在这条胡同里放一个。高危区里不放（`no_haven_in_danger_above`）：那是岔出去的诱惑，
能在里面喘气就不是诱惑了。

**三、路线在生成之初就有，风格不同，取舍不同。**

`routes` 列出几种风格，入口按风格轮流分配。路线先铺、地图后长（步骤 4）。
风格通过 `mix` 落到该路线**独占**的节点上；几条路线合流之后的共用节点算混合。

作者给的两种基本风格，连同各自的**退路**：

| 风格 | 风险 | 收益 | 尽头 | 中途的选择 |
|---|---|---|---|---|
| 偏搜索 | 低 | 低 | 核心前的一个**撤离点**，可以不打最终敌人 | 搜到强力道具 → 换乘到战斗路线，去打 |
| 偏战斗 | 高 | 高 | 核心，打 BOSS | 战损过高（体力见底，7.1）→ 在路上的**中途撤离点**走人 |

所以路线之间不是「难度相同」，而是**风险与收益各在自己的档位上，且性价比相当**。
每种风格有 `risk_band` 与 `reward_band`；步骤 5g 把每条路线的风险分、收益分各自拉进区间，
再让各路线的「收益 / 风险」之比差不超过 `ev_tolerance` —— 低风险低收益与高风险高收益
都不白占便宜，选哪条取决于玩家想赌多大，不取决于哪条数学上更划算。

> 第一版写的是「难度相同」，因为作者早先说「保证整体难度不变」。作者随后补了取舍：
> 整体不变的是**性价比**，不是风险本身 —— 一条低风险的路线如果也低收益，
> 整体就没变松。改成两个分数、一个比值。

两个分数怎么算：`type_risk` 是「走这一步期望损失多少体力」，`type_reward` 是「期望拿到多少价值」
（6.4 的道具价值，或等值的金钱与恢复），沿路线求和，各乘 danger 的倍率。
**搜索点是玩家手里的旋钮。** 它的风险和收益都随搜索次数上升：多搜一次，多一份战利品，
遭遇敌人的概率也高一截。所以一个搜索点没有固定的风险分 —— 搜一次就走和搜到底，是两个点。
生成器给路线定档时只能取一个基准（`reference_searches`，默认搜一次），
**实际的风险收益由玩家每到一个搜索点时自己拧**。

这正是偏搜索路线「低风险低收益」的准确含义：**基准档低，上限由玩家决定。**
同一条搜索路线，谨慎的玩家每处搜一次安全走完，贪心的玩家每处搜到底、
收益逼近战斗路线而风险也一样 —— 路线给的是起点，不是结果。
生成器不该、也没法替玩家把这个变量定死。

**退路是拓扑，不是提示。** 「搜到好东西转去打」「打不动了转去撤」要真的做得到：

- 相邻路线之间有**换乘**（次数随规模，5.4.3）：两条路线的点相邻就直接连一条边，碰不上才拉换乘弧。
  没有换乘点，风格就成了开局定终身，那不是取舍，是抽签。
- 偏搜索路线 `ends_at = "extract"`：走到撤离环间、横着走一段弧，在和相邻路线共用的撤离点结束；出口之后是换乘区，第一个点是商店。想打 BOSS 就换乘（053）。
- 中途撤离点在**撤离环间**（正中间的一两环），放在两条路线共用的地方 —— 换乘点、换乘弧、合流点 ——
  偏战斗的路线走到半程，出口就在换乘的地方。撤离点仍然覆盖非必须型节点（不吃掉休息区与商店）。
- 路线的长度 = 环数 × `route_length_factor`（1.5）：多出来的步数是同环横着走，随机撒在各环上。
  路线长一点，沿路才放得下休息区、商店与撤离点。

tier 不进公式 —— 各路线各环各过一次，对称。高危区不在路线上，它的风险与收益都不计入：
那是玩家自己选的加码。

**出生点。** 每个出生点对应一条路线，开局由玩家挑。挑的依据就是 `graph.routes` 里那一份：
风格、尽头（打 BOSS 还是撤离点）、风险与收益的档位 —— 以及沿途的敌人（5.10，
敌人的属性与背包在地图上看得见）。所以「偏战斗还是偏搜索」不是生成器抽签替玩家定的，
是玩家看过地图之后自己选的；选了也不锁死，换乘点还在。

**手绘地图怎么办。** 手绘图没有显式路线，解析后按「入口到核心的最短路」推几条出来，
只用于 HUD 与校验告警（覆盖不达标、路线分差太大都告警不拒绝）。作者画的图作者负责。

#### 不交叉

两条路在图上交叉，玩家看到的是一个十字，分不清那是路口还是两条互不相干的路叠在一起。
所以**生成时不许交叉**，校验也查（`edge_crossing`，环形图自己的规矩）。
只有一种交叉说得清：**四个点两两相连** —— 那是一个四岔路口（渲染见 5.9）。

斜着走一步（环偏移与槽位偏移都不为 0）时，拦在中间的只可能是另一条对角线 q–u：
q 是出发点同环、朝目的点那一侧的邻居，u 是目的点同环、朝出发点那一侧的邻居。
q、u 都在且相连，就按顺序试（`RingMapGenerator._link`）：

1. q、u 各自的路都不到 3 条 → 把四个点连满，成一个四岔路口（六条边全部受保护，少一条就又成了交叉）；
2. 否则轮流看 q、u 谁的路不到 4 条 → **借道**：出发点–x、x–目的点两条路代替那条斜路；
3. 都不行 → 连不上，调用方换别的落点。

高危区的路不许借道也不许凑四岔（借来的点不在区里，区就断了），所以高危区**每长一步当场建路**，
会交叉的那一步不走、换个方向 —— 区是沿着真的路长出来的，不是先圈地再补路。

交叉按几何算（第 r 环半径 r，角度 = 槽位 / 槽位数，线段相交）。第一版只比「外环上的先后与内环上的先后
是否相反」，环上正对面的两条路先后本身是含糊的，被大量误判成交叉。
收尾有一步 `_fix_crossings`：隔离高危区、断边可能拆掉四岔的某条边，剩下两条对角线成了真交叉，拆掉一条。
另有 `_reconnect_islands`：候选边因为让路少连了几条，偶尔让一小撮点脱离主图，从主图一轮一轮接回去。

#### 5.4.3 规模模板

出发点数量、高危区数量、高危区规模都**可以挑，但各有上限，上限随地图规模变**。
这些上限是数据（`MapScaleProfile`），加一种规模是加一条记录，不是改生成器。

```gdscript
# core/map/generators/map_scale_profile.gd
class_name MapScaleProfile extends Resource
@export var id: StringName
@export var display_name: String
@export var rings: Vector2i           # 这种规模覆盖的环数 [min, max]
@export var entries: Vector2i         # 出发点数量 [min, max]
@export var zones: Vector2i           # 高危区数量 [min, max]；min 必须有，多出来的长不成就算了
@export var zones_per_route: int = 1  # 每条路线身上最多岔出几片
@export var zone_size: Vector2i       # 高危区软上限的可选范围；不指定时用 max
@export var pivots: Vector2i          # 相邻路线之间换乘几次 [min, max]；图越大机会越多
@export var placeholder: bool         # true = 数值还没定，只是占位；界面上会标出来
```

| 规模 | 环数 | 节点数 | 出发点 | 高危区 | 每条路线 | 高危区规模 | 换乘 | 撤离点间距 | |
|---|---|---|---|---|---|---|---|---|---|
| 小型 | 4~5 | 4 环 25~30、5 环 35~40 | 2~3 | **有且只有 1 片** | ≤ 1 | 3~4 | 1 次 | 3 步 | 高危区、换乘、节点数是作者给的。间距 3：撤离环间离收尾撤离点只有一两环，4 会把整条环间排除 |
| 中型 | 6~8 | 6 环 45~50、7 环 58~66、8 环 74~84 | 3~4 | 1~3 片 | ≤ 1 | 3~6 | 1~2 次 | 4 步 | 6 环的节点数、片数、换乘是作者给的，其余是我填的 |
| 大型 | 9~12 | 9 环 86~100 … 12 环 149~174 | 3~4 | 1~4 片 | ≤ 1 | 3~9 | 2~3 次 | 5 步 | **占位**。按六成填充推的 |

**节点数由规模决定，是范围不是定数；槽位数不动。** 槽位是几何（环的长度按半径算，5.4 步骤 3；
**中环 = 撤离环间再加 `mid_ring_extra_slots`（3）个**，内环只有 `min_slots` 个槽位放不下，多出来的落在中环），
节点数是内容：模板按环数给范围（`nodes_by_rings`），**每一局在范围里抽一个总数**，各环按配置里的基准比例分
（`counts_for_total`：作者把某一环写密一点，缩放之后它还是密的）。配置里写的 `node_count` 是范围中点：
二分一个填充系数，让各环 `fill_count(slots, 系数)` 的总和正好是中点；
`fill_count` 把每环夹在 `[min_slots - 1, floor(slots × fill_cap)]` 里 —— **`fill_cap` 严格小于 1，
内环也不填满，环上总有空位**。范围对着槽位数定，填充率六到七成：4 环 40 个槽位放 25~30、6 环 75 个放 45~50、
8 环 122 个放 74~84。太满没有空白区，太空路线找不到落点。
图上的点数写进 `type_rules.node_range`、填充率写进 `layout_meta.fill_cap`，都进校验。

新建的环（换规模、换环数）从 `RingMapConfig.ring_template` 抄 `quota` 与 `type_weights`。
没有它，换一次规模之后每环的权重表是空的，非路线的节点就只剩战斗 —— 编辑器里正是这样暴露的。

> 第一版做成了缩槽位（6 环 14/11/9/6/6/6），作者指正：不是降低槽位，是降低最后生成的节点数。
> 槽位少了环就「变短」，那是改几何；节点少了是环上稀疏，两者画出来不一样。

**撤离点之间的最短路至少 `extract_gap` 步**（`RingMapConfig.extract_min_distance` 可以覆盖，-1 = 用模板的）。
挨得太近的两个出口等于一个。放撤离点时挑离已有撤离点最远的候选。
间距得对着撤离环间的位置定：小型图环间窄，间距 4 放不下两个撤离点。

**喘气处放在路线的几分之几处**（`haven_at`）：中型休息区 1/3、商店 2/3；小型两个都在一半，位置撞上就挨着放。
按路线上的步数算，不看环。

`RingMapConfig.scale()` 按环数匹配；一档都不匹配（三环的测试图）= 不设上限、没有高危区。
`entry_count` / `zone_count` / `zone_soft_cap` 是作者或玩家挑的值，用之前都会被夹进这一档的范围
（`effective_entry_count()` 等）；后两个填 -1 表示「交给生成器」。

必须有的那几片（`zones.x`）没凑齐 → 这一次尝试作废；想多要但没长成的 → 记进
`layout_meta.zones_skipped`。每条路线身上岔出了哪几片记在路线标注的 `zone_ids` 里 ——
开局挑出生点时，这是玩家想知道的事。两片高危区之间不直接开口（那条边两边各算一个出入口）。

**编辑器从规模选起**：左栏最上面是规模下拉 + 环数 / 出发点 / 高危区数量 / 高危区规模四个旋钮，
范围来自当前这一档模板；换规模时几个值自动夹进新范围。编辑器靠鸭子类型认这件事
（配置有 `apply_scale` 就有这块面板），不支持规模的生成器（手绘地图）这块就是空的。
下面照旧是反射出来的全部参数。这一版只做到「灵活、兼容」：规模模板本身也在全部参数里，可以直接改。

### 5.5 难度与奖励的径向递进

`tier = ring_count - ring`，核心 tier 最高。tier 驱动三件事：

| 受影响系统 | 规则 |
|---|---|
| 敌人强度 | `EnemyDef` 按 tier 段位筛选 + 属性按 tier 缩放 |
| 掉落质量 | `LootTable` 的稀有度曲线与掉落件数随 tier 上移 |
| 节点类型分布 | 低 tier（外环）多普通战斗与撤离点；高 tier（内环）多精英、宝藏，撤离点稀少 |

**`danger` 叠在 tier 之上**：同一环里，中危区（1）的敌人略难、奖励略高，高危区（2）更难、更高。
两者是独立的输入 —— tier 由环决定，danger 由区域决定，内容层选敌人池与掉落表时两个都看。
一个外环的高危区，可能比一个内环的常规点更难，这正是它存在的意义：
危险不只随深度递增，也会横着摆在你面前让你绕或者闯。

随机生成器只造高危区；中危区目前只在手绘图里出现，
要不要随机生成、按什么规则，等有了第一版手感再说。

#### 高危区

**长成什么样才算数**（`ZoneRules`，图自身的性质，进校验，手绘的图也要守）：

1. 至少 3 个相连的点，可以跨越多层环；上限 9 个。
2. 出入口的上限随规模放宽：3~4 个点至多 2 个，5~6 至多 3 个，7~9 至多 4 个。
   出入口 = 跨越区域边界的一条路；`graph.zones[id].gate_ids` 记的是它们在区内的那一头。
3. 有多个出入口时，尽可能让它们在区内相距最远（这条是生成时尽力，不进校验）。

**怎么长出来**（`DangerZoneSpec`，生成规则，不进校验）：高危区的生成同样视为一个起点的生长。
路线与换乘铺完之后，非搜索路线过半程的节点旁边空间充足时，从那个路线节点上岔出一个新起点并立刻推算一次（于是至少两个点），
之后逐环生长，直到软上限（由地图规模决定，见 5.4.3；小型 4~5 环地图是 4 个点）
或周围没有空间。若此时只有两个点，就把原本连接它的那个路线节点也变成高危区 ——
即使这让 3 个点的小区有两个出入口。

早先的定义（v1.21 起）是「单入口、避开骨架、落在指定环范围内」。单入口让大一点的区变成
纯粹的死胡同，进出都走同一条路、行动点花两遍，规模一大就没人愿意进；
事后圈地则要和换乘弧抢位置，四环图上平均要重试五次。现在这两件事都没了：
640 张图（4~8 环各 128 个种子）全部第一次尝试就成。

节点类型的硬约束（5.4 步骤 5 与校验）：

- 核心节点固定为 `core`（章节 Boss）
- 休息区与商店满足**步数覆盖**（`coverage`），不是「每 N 环一个」
- 每环每类落在 `quota` 的 `[min, max]` 内
- 高危区内满足 `min_elites` / `min_search`
- 撤离环间里至少两个撤离点，环间之外没有

各路线的风险分与收益分落在其风格区间内、收益/风险之比差不超过 `ev_tolerance` ——
这些是**路线**的事，生成时尽力（5.4 步骤 5g），不进校验（035）。

「同一环 shop 不超过一个」「不出现连续两个 elite」这类规则**不写进生成器**：
前者是 `quota`，后者是 `no_adjacent` —— 都在配置里。后者要不要加还两说，
它与高危区的意图（精英扎堆守着一片区域）正好相反。

### 5.6 移动规则与行动计数

#### 移动规则

| 规则 | 说明 |
|---|---|
| 边双向通行 | 径向边与切向边均 `directed = false`，可自由折返 |
| 节点内容一次性消耗 | 首次进入触发事件（战斗 / 商店 / 休息 …），结束后 `state = VISITED`。**战斗输了也一样** —— 节点变空白，没有战利品，扣体力（7.1） |
| 已访问节点仅可穿行 | 可以再次经过、可以停留，但**不再产生任何事件或掉落** |
| 移动消耗行动点 | 每通过一条边消耗 `edge.action_cost`（默认 1） |
| 玩家面前只说「步」（179） | 「行动点」是内部词：倒计时 = `step_limit − clock.total`，界面、帮助、技能说明一律说「走了 N 步」「计 N 步」「耗 N 步」「不计入倒计时」；`ActionClock / action_cost / portal_cost / action_cost_mult` 等标识符不改名；HUD 的「行动点」读数删了 |
| 节点事件可额外消耗 | 由节点类型决定：搜刮 +1、休息 +2、商店 +0 等 |

`MapNavigator` 相应简化，只负责单步合法性判定与只读图查询：

```gdscript
# core/map/map_navigator.gd —— 拓扑无关
## 当前节点可移动到的目标：仅限相邻节点
func available_moves(graph: MapGraph, current_id: int) -> Array[int]:
    var out: Array[int] = []
    for e in graph.edges_of(current_id):
        if e.directed and e.from_id != current_id:
            continue                      # 保留给未来的单向地图形态
        out.append(e.to_id if e.from_id == current_id else e.from_id)
    return out

## 只读图查询：BFS 步数表。不驱动移动，仅供 HUD 显示与生成期校验使用
func distance_map(graph: MapGraph, from_id: int) -> Dictionary   # id -> 步数
```

#### 不做自动寻路

**玩家只能一步一步移动到相邻节点，不提供"点击远处节点自动走过去"。**

这是有意的设计取舍，不是实现上的简化：

- **每一步都必须是一次独立决策。** 自动寻路会把"要不要再多走这一步"打包进一次点击，而这个问题正是侵蚀机制施压的着力点。取消自动寻路，压力才落在每一步上。
- 顺带消除了一整类漏洞 —— 自动寻路必须逐步结算行动点与侵蚀判定，否则玩家能用一次长移动免费穿越危险区。不做自动寻路，这个坑根本不存在。

`distance_map` 予以保留，但**只用于只读查询**：HUD 显示"距最近撤离点还有 N 步"、生成期校验最短路径长度。任何情况下都不得用它驱动移动。

#### 行动计数

行动计数是 **run 级通用设施**，不属于地图模块 —— 未来的事件、战斗、商店都可能消耗行动点。因此放在 `core/run/` 而不是 `core/map/`。

```gdscript
# core/run/action_clock.gd
class_name ActionClock extends RefCounted
signal advanced(total: int, delta: int)

var total: int = 0

func spend(n: int) -> void:
    total += n
    advanced.emit(total, n)
```

**关键实现约束：一次移动 = 一次原子结算，且顺序不可调换。**

```
玩家点击相邻节点
  → MapNavigator 校验合法性
  → ActionClock.spend(intent.action_cost)
  → ErosionField.on_action()          ← 侵蚀可能恰在此刻推进一层
  → 结算目的地所在区域的侵蚀惩罚
  → 若目的地 UNVISITED 则触发其事件（事件自身可能再次 spend）
```

这五步落在 **`core/run/map_travel.gd`（`MapTravel`）** 一处：`step_to(to_id)` 造一个 step 意图交给
`apply(intent)`，`apply` 是唯一会改地图状态的入口 —— 将来传送、定点移动造好自己的意图之后也走它，
顺序、计数、惩罚、事件一处都不用改。两个钩子：

- `erosion: ErosionField`（140 起明确类型，不再是鸭子接口）：每步先 `on_action(clock, graph)` 推进，再 `settle(node)` 结算途经点与目的地，
  惩罚由侵蚀场自己的效果构件做（`MapTravel` 不再持有体力）。null = 没有侵蚀；**顺序定死**，测试用 `ErosionField` 的子类记调用次序守着。
- `on_node_event: Callable(node)`：设了它，节点什么时候算「用过」由它说（战斗打完才 `mark_visited`）；
  没设，到点即标 `VISITED` —— M4 之前的占位。
- 出生点开局就算踩过了（`start_at`），它不该再触发一次事件。走不了的一律发 `refused(intent, why)`，
  原因说得出：不相邻、意图过期（它以为人在别处）、还不认识的移动方式（`teleport` 不是当 `step` 走）。
- 存档：`{current, history, clock}`；图另存。

**侵蚀推进必须早于目的地惩罚结算。** 顺序反了，玩家走进一个刚好在这一步被侵蚀的节点却不受任何惩罚，预警倒计时的最后一步就失去意义。

#### 为未来的移动机制预留接口

传送、定点移动等属于**扩展机制**，底层不能把"一次移动 = 走一条边"这个假设写死。**传送点在 8-1 落地**（报告 076）：`MapEdge.kind == "portal"` 的边解析成 `MoveIntent.TELEPORT`，花边上说的行动点、不经过途中；生成器按 `RingMapConfig.portal_count / portal_cost / portal_min_steps` 连，校验 / 求解 / 路口都先禁用它（它不是路），编辑器能手连。因此所有移动统一经过一个意图对象：

```gdscript
# core/run/move_intent.gd
class_name MoveIntent extends RefCounted
var kind: StringName                   # "step"（底层唯一实现）
                                       # 未来："teleport" / "waypoint" / ...
var to_id: int
var action_cost: int                   # 由解析器给出，不假定等于 1
var passes_through: Array[int] = []    # 途经节点，供沿途惩罚结算；"step" 为空
```

底层只实现 `kind == "step"`。关键在于 **`ActionClock` 与 `ErosionField` 挂在 `MoveIntent` 的结算结果上，而不是挂在"走过一条边"这个动作上**。将来加入传送或定点移动时，只需新增一种意图的解析方式，行动计数、侵蚀结算、存档与 HUD 全都不用改。

### 5.7 侵蚀系统（ErosionField）

#### 机制

**落地于 075（第 7 阶段）：是某档进阶难度开的机制（8.4），普通难度没有。** 在高难度下，地图从**最外环开始逐层向内被侵蚀**。被侵蚀区域仍可通行，但在其中移动会受到损失。这把"可以走回头路"从一个无代价的自由，变成一个持续加压的风险决策。

#### 拓扑无关的实现

`ErosionField`（`core/run/erosion/erosion_field.gd`）**只认 `MapNode.erosion_band`，完全不知道"环"的存在**。任何未来的地图形态只要给节点标好 band，就能直接复用整套侵蚀系统。

**落地的形状（075）**：时间表在难度清单里的 `ErosionMechanic`（第几个行动点开始、每隔几个推进一层、预警提前量、效果清单），一局里的状态在 `ErosionField`
（侵蚀了几档、下一次在第几个行动点，跟存档）。**效果是构件** `ErosionEffect`（登记表 `EROSION_EFFECTS`：扣体力、损坏一件、丢钱……），
作者要求每种效果都能开关、能调，所以基类自带四道门：`enabled`、`from_depth`（被侵蚀至少几层才生效）、`only_total`（仅终局）、`chance`（每次结算的概率），
`applies(ctx)` 一处判，子类只写 `apply`。下面的代码是当初的设想，字段名与落地的一一对应：

```gdscript
# data/chapters/erosion/*.tres
class_name ErosionSchedule extends Resource
@export var enabled: bool = false                # 低难度直接关闭
@export var first_at_action: int = 18            # 第一次侵蚀发生在第几个行动点
@export var interval_actions: int = 12           # 之后每隔多少行动推进一层
@export var warn_lead_actions: int = 4           # 预警提前量，必须 > 0
@export var damage_per_move: int = 8             # 在侵蚀区每次移动的基础损失
@export var damage_growth_per_band: float = 1.5  # 侵蚀越深，惩罚越重
@export var item_risk_after_bands: int = 2       # 深度侵蚀后开始损坏背包物品
@export var item_risk_chance: float = 0.25

# core/run/erosion_field.gd
class_name ErosionField extends RefCounted
signal warned(next_band: int, actions_left: int)
signal advanced(eroded_bands: int)

var schedule: ErosionSchedule
var eroded_bands: int = -1        # -1 = 尚未开始；0 = 最外一档已侵蚀
var next_at_action: int

func on_action(clock: ActionClock, graph: MapGraph) -> void
func is_eroded(node: MapNode) -> bool:
    return node.erosion_band <= eroded_bands
func settle(node: MapNode) -> void              # 被侵蚀的点：效果构件挨个过门（075）
```

#### 三条硬性设计约束

1. **必须预警。** 侵蚀推进前 `warn_lead_actions` 步，UI 要给出明确倒计时并高亮即将被侵蚀的区域。没有预警的时间压力是随机惩罚，不是策略难度。
2. **侵蚀绝不封路。** 被侵蚀节点永远保持可通行，只是有代价。一旦封路就会出现玩家被困、局面无解的情况。这是不可妥协的约束 —— 任何"侵蚀区不可进入"的提案都要拒绝。
3. **惩罚随停留深度递增，而非固定值。** 用 `damage_growth_per_band` 让早已侵蚀的区域比刚侵蚀的更痛。否则玩家会发现"冲进去再冲出来"代价恒定且低廉，压迫感消失。

#### 损失的形式（已落地：效果构件，作者按门配）

推荐分层设计（占位数据 `ascension_1` 就是这么配的）：

- **浅层侵蚀**：在侵蚀区内每次移动扣**体力**（7.1），扣多少由 `ErosionSchedule` 给 —— 和别处一样，`Vitality` 不知道数
- **深层侵蚀**（该节点所在 band 被侵蚀超过 `item_risk_after_bands` 层之后）：额外以 `item_risk_chance` 概率随机损坏或摧毁背包中一件物品

第二条与背包核心机制强绑定 —— **你刚抢到的战利品正在你手里烂掉**，这是逼玩家尽早撤离的最有力压力，也让"多搜一个点"的贪心有了具体代价。

> run 级的持久资源已经定了：**体力**（7.1），跨战斗保留、休息区恢复。侵蚀的浅层惩罚扣它。
> 具体扣法（累计还是直接）是参数，`ErosionField` 的接口与调用方不受影响。

#### 终局

当最内层 band（核心所在）也被侵蚀后，全图进入侵蚀状态，此时触发**强制结算**：持续高额损失直到玩家撤离或死亡。这让侵蚀成为本局的硬时限，而不是一个可以无限拖延的软惩罚。

### 5.8 撤离点的放置

早先版本中"不可走回头路"与"搜打撤"存在冲突（不能向外走，如何撤离）。
**新的移动与侵蚀规则彻底解决了这个矛盾**，撤离点因此回到最符合玩法直觉的位置：

- **中途撤离点每 N 环一个**，覆盖掉一个非必须型节点（类型改成 `extract`）
- 核心（章节 Boss）击破后直接结算离场，视为一种特殊撤离

这形成第一章的核心张力：

```
奖励方向：外 ───────────────► 内   （越深越肥）
撤离方向：内 ◄─────────────── 外   （出口在外面）
侵蚀方向：外 ───────────────► 内   （出口正在腐烂）
折返成本：行动点                    （回头要花时间，而时间就是侵蚀）
```

玩家的每一步都在回答同一个问题：**再深入一个节点，值不值得？** 这正是"搜打撤"的题眼。

### 5.9 渲染层

**画布与视口分开。** 布局按**固定环距**（`RING_STEP` = 110 像素）算出画布大小，不随视口缩放 ——
六环的图就是比四环大一圈，而不是六环挤在四环的地方。看不全靠 `MapView` 的拖动（中键）与缩放
（滚轮，围着鼠标缩；`fit()` 缩到刚好放下、只缩不放；`1` 回原比例）。坐标分两套：布局给的是画布坐标，
所有命中测试与信号都用它；屏幕坐标只在输入处理里出现一次。

**岔路口**（`core/map/map_junctions.gd`，纯拓扑）：四个点两两相连画成**四岔路口**，三个点两两相连画成
**三岔路口** —— 中心一个小点，向每个成员伸一条腿，被路口占用的边不再单独画线。
数据层照旧只记「谁和谁相连」，这只是画法。顺序：**先四岔后三岔**（一条边只归一个路口，四岔占过的边三岔不再用），
同一档里**由内向外**（tier 高的先）。路口在所有单条的边之后画。
编辑器里有开关可以关掉，核对数据时每条边一条线。

**节点用图标**（155，作者定）：每种节点一张 `res://assets/nodes/<type>.png`（64 px、透明底、白色单色线稿，美术交付；生成脚本与 128 px 版在
`/mnt/project-files/art/nodes/`）。`MapView` 画同色压暗的深色圆底 + 节点色描边，图标按节点色着色（`modulate`）画在圆里，边长 = 半径 × 1.6；
用过的点连图标一起变灰。缺图的类型退回在圆里写 `MapNodeStyle.STYLES[type].glyph` 那个字。节点半径 `NODE_RADIUS` = 16（原 13），
命中、外圈（侵蚀、猎手、当前点、可走）都跟着它。宝箱的图标是一只闭合的宝箱，和保险箱（带转盘的方箱）不撞形。


```gdscript
# ui/map/map_layout.gd —— 布局策略的根，按 graph.layout_kind 从 LAYOUTS 表取
class_name MapLayout extends RefCounted
func canvas_size(graph) -> Vector2                  # 固定间距算出来的画布，不随视口缩
func positions(graph, rect) -> Dictionary           # id → 画布坐标
func draw_edge(canvas, graph, edge, a, b, color, width)   # 默认直线
func warnings(graph) -> Array[String]

# ui/map/ring_layout_base.gd —— 同心环这一族（随机生成的、手绘的）共用：
#   子类只回答 levels_of / fractions_of / level_count（层 = 0 圆心，圈上的位置 0～1），
#   角度交给 RingAngleSolver，按 graph.version 缓存 —— 图没变就不重解
#   draw_edge：同层 → 沿圆弧采样用 draw_polyline 画弧（画直线会破坏同心环的视觉语言）；
#              跨层 → 直线，求解之后它本来就是径向的
# ui/map/ring_angle_solver.gd —— 见下
# ui/map/ring_map_layout.gd / grid_map_layout.gd —— 只翻译 ring/order、row/col
```

#### 环形布局：角度是解出来的，不是配出来的

数据层只有「第几环、环上第几个、和谁相连」。角度由布局策略求解，目标只有一条：

**异环通路永远垂直于切线** —— 一条径向边的两端在同一个角度上，画出来是一根笔直的、
指向圆心的线。切向弧之间隔多远则是自由的，按需要拉开或挤紧。

求解：

```
1. 径向连通分量：把所有径向边（含跨环的）做并查集，同一分量的节点必须共用一个角度
2. 从最外环开始：最外环按环内次序均匀铺满 TAU
3. 逐环向内：
   - 有径向分量已经定了角度的节点 → 直接取该角度
   - 其余节点 → 在环内次序上前后两个已定节点之间均匀插值
   - 一个节点接着多个不同角度的外环节点（岔路在这里合流）→ 取圆周均值，并告警：
     这种图没法让每条径向边都垂直，作者该知道
4. 校验：每一环按次序看角度是否单调递增（循环意义下）。不单调说明作者画的 `|`
   在次序上交叉了，告警并按插值结果画 —— 不拒绝，画出来让人看见哪里拧了
```

**为什么不让生成器写角度**：手绘图的列位置本来就不是距离（5.4.1），随机生成器也没理由
替渲染做决定。两个生成器只产出次序，同一个求解器画它们 —— 布局只写一次。
抖动（让图不那么规整）是求解器的参数，不是生成器的。

> 已落地（报告 044），**解法换成了松弛**而不是上面写的逐层贪心：最外层按位置钉死，里面每个有径向边的点
> 反复取径向邻居角度的圆周均值（四百轮），每轮之后按圈上的次序整理一遍（同层的点不许越过彼此、
> 不许挤到一起，挤到一起的两个各让一半）。一条链就整条垂直；一个点接着两个外层点就落在它们中间并告警。
> 逐层贪心在随机生成的图上会把整层的点顺着推到一边（每个点向内连一两条，「一点接着两个外层点」是常态，
> 均值一层层叠下去，图就歪了）。求解器的输入是形态无关的「层 + 圈上的位置」，同心环图与手绘图各自翻译。
> **两种图的目标不一样**：手绘图的 `|` 就该竖直，`anchor` = 0，简单的链解得精确；随机生成的图每个点向内
> 连一两条 ±1 槽位的斜边是本意（5.4「不交叉」），硬拉直会把点挤成一团，所以每个点留三成半的力往名义位置拉
> （`anchor` = 0.35），只把径向边往竖直方向带一带 —— 十二个种子平均总偏差降到名义的七成，从不更歪。
> 没有随机，解两次逐位相同。抖动还没加。

`MapView` 根据 `graph.layout_kind` 从注册表取对应策略，其余逻辑（节点按钮、路径预览、点击导航、镜头平移缩放）完全共享。

必须呈现的视觉状态：

| 状态 | 表现 |
|---|---|
| `UNVISITED` | 正常亮度，按类型显示图标 |
| `VISITED` | 图标去饱和变灰，但**保持可点击、连线保持清晰** —— 必须与"不可通行"有明显区分（已做） |
| 当前节点 | 高亮描边 + 呼吸动画（已做）；这一步能走到的点画一圈提示 |
| 已侵蚀区域 | 红紫色 overlay + 噪点 shader，band 边界做渐变过渡 |
| 预警中的区域 | 边界闪烁 + 倒计时标签 |
| 核心点 | 红色，始终可见，作为玩家的方向锚点（已做，永远不灰） |
| 有内容可看 | 节点左上一个小点，`random` 与结构性节点（出生点 / 撤离点 / 核心）没有 —— `random` 是地图上唯一看不透的点（标记位，内容归 M4） |

常驻 HUD：**当前行动数 ／ 距下次侵蚀还有 N 步 ／ 已侵蚀层数 ／ 距最近撤离点还有 N 步**。

最后一项用 `distance_map` 计算，是纯只读查询。它是玩家判断"再深入一个节点值不值"的唯一依据，**不能省** —— 没有它，折返决策会退化成盲赌。

**单步预览**：因为不做自动寻路，预览只需覆盖相邻节点。悬停相邻节点时显示这一步的**行动点消耗**、**进入后的侵蚀损失**，以及这一步是否会跨过侵蚀预警线。

### 5.10 敌人在地图上看得见

**玩家在地图上就能查看每个战斗点的敌人：属性与背包。** 规划路线靠的就是这个 ——
「这条路上第三个点是个带反伤甲的精英，我这套流血 build 打不动，绕」。
没有它，路线选择退化成看图标猜。

由此得出两条结构上的要求：

**一、节点内容在生成地图时就定好**（`MapNode.content`），不是踩上去才掷骰。
战斗点、精英点、BOSS 的敌人是谁，地图一生成就确定；存档里跟着图走。
`random`（`?`）是唯一的例外 —— 踩上去才知道是什么，这正是它叫「随机」的意思，
也是地图上唯一看不透的点。搜索点里搜着搜着遭遇的敌人同样看不见，那是搜索的风险所在。

**二、敌人就是一个背包。** 敌人的定义 = 一块摆好道具的棋盘 + 一份基线属性，
和玩家走**同一个** `BattleCompiler`。于是：

- 预览的属性（生命、预估 DPS、参战件数）与真打出来的一致 —— 编译是纯函数（4.2），
  战斗沙盒（v5.61 退役）里玩家自己那一栏读数就是这么来的，给敌人用不用多写一行
- 预览的背包就是敌人真正的背包，玩家看得见每件道具、每个邻接标记，
  能像读自己的 build 一样读敌人的 build
- 敌人的道具就是掉落的来源：打赢了搜的就是这个背包（6.1 的尸体容器）。
  地图上看到敌人背着一件传说品，就知道这一仗值不值得打

M4-1 落地的形态（6.0）：`EnemyDef` **不带固定棋盘** —— 棋盘按「通用道具 + 流派道具」的规则在生成地图时组装，
件数由强度档位定，结果写进 `MapNode.content`（敌人 id、档位、棋盘尺寸、每件道具的位置与朝向）。
`EnemyKit.spec_of(content)` 把它重建成棋盘再编译，沙盒悬停看到的生命 / DPS / 件数就是这么来的；
`EnemyKit.board_of(content)` 重建出来的棋盘直接是 6.1 的尸体容器。
`battle_sandbox.gd` 里手搓 `CombatantSpec` 的训练假人是 M2 的权宜，v5.61 随沙盒一起退役。

**能看多远**：底层规则是全图可见。战争迷雾、侦察范围之类属于扩展机制，不实现，
接缝留在 `MapView` 的「这个节点的内容给不给看」一处判断上（沙盒里是 `enemy_preview(id)` 这一个方法）。

### 5.11 格阵形态：沙漏与塔（8-2，报告 078）

> **正式主图入口（P01）**　新档完成或跳过两段序章后开放魔法废墟。废墟的 `main_role` 为 `entry`，`main_successor` 指向机关沙漏 `clockwork_hourglass`（`stage`）。沙漏沿用格阵、`clockwork` 敌人池和小中大三档规模。未设置 `main_role` 的章节沿用原入口。批量导入从唯一首图校验可达性、环和悬空引用，`next_chapter` 仅用于教程。
>
> 任意难度核心首胜在战斗后先写局内档，再将分章记录、永久入口和未读提示一起写入局外档。读档按 `boss_cleared` 补提交。最后一图只标记完成。进阶、券与累计击杀仍由整局结算处理。[v9 兼容与中断用例](reports/testing/2026-12-13-p01.md)

第二章的两个底层模板，作者定的：**横置的沙漏**（`hourglass`，像蝴蝶结：左右两块对称的长方形、中间收紧成两条平行线段；出生在左，**撤离点在对侧**，核心不是必须的，中途没有撤离点）与**等腰三角形的塔**（`tower`：横向的层，**登上一层就不能向下**，同层自由横走、纵向单向）。
两者都是**分层格阵**：从出生那一层一层层走向终点那一层，每层若干格；差别只在形状（每层有哪些格、哪几层不许横着走）。
所以形状单独描述（`LatticeShape`：每层的格、直上层、终点那一层放什么 `goals`（格 → 类型，核心不是必须）、横着画还是竖着画 `orientation`；由配置算出、不进管线），铺点 / 连边 / 断边 / 定类型 / 校验只在 `LatticeMapGenerator` 里写一遍，
两个模板各自只回答「形状长什么样」（`HourglassMapConfig` / `TowerMapConfig` → `shape()`）。这是 5.1「可插拔」的第二次兑现、第一次真的换形状：
数据层、导航、旅程、侵蚀、`MapView` 主体、存档一个字没改；注册表（`MapGeneratorRegistry`、`MapLayout.LAYOUTS`）各加两行，编辑器的下拉就有了。

- **收窄（215）**：`HourglassMapConfig.taper` = 每半边从外层往颈部每层收几格（`half_cols(k)`：宽 `max(线段跨度, width − taper × k)`，居中偏移 `(width − 宽) / 2`，偶差偏左，同塔）；出口半边对称取，紧挨颈部那层盖不住线段列就 `build_note`。0 = 每层满宽。第二章 `taper 1` → 5 / 4 / 3 / 3 / 2 / 2 / 3 / 3 / 4 / 5，画布与底图不动；层线（预览、局内衬底）按 `cells` 自己变短。
- **铺点**：每层按填充率挑格子；第 0 层、最后一层、直上层、直上层两头的层全填（两头那层不对着线段的点靠横边走到线段口）。
- **连边 / 断边**：层间列差 ≤ `forward_reach` 的先连上（直上层进出只许列差 0），同层邻格连横边；按概率断，守住「每个点向上至少一条、向下至少一条」，
  受保护的横边不断 —— 全图连通与「单向也到得了终点」都由这条不变式给出。
- **分档**：`tier` = 层号；侵蚀分档默认也是层号，`erosion_reversed` 从终点那头侵蚀；`danger_by_row` 按层给危险等级（没有片状高危区的生长）。
- **类型**（`LatticeTypeAssigner` / `LatticeTypeRules`）：spawn / core 固定 → 中途撤离点落在 `extract_rows`、两两够远 → 权重 → 每层配额 → 覆盖 → 不许相邻。
  规则写进 `layout_meta.type_rules`，校验从图上读。**没有路线**（格阵的路线是玩家走出来的），所以没有风格与校准。
- **校验**：点在格子里、边只连相邻层或同层邻格、直上层不横连、分档 = 层号、方向和「不回头」对得上；**单向的图每个点都走得到终点**（`goal_from_all`）是合格条件。
- **不回头**（塔的定义，作者定的）：`one_way` 默认开着，层间的路单向（`MapEdge.directed`，从 `one_way_from_floor` 起），同层照旧；导航与旅程早就认单向边。
  回不去的楼层怎么侵蚀、撤离点怎么放，还没有作者的话，先按通用的。
- **布局** `LatticeMapLayout`：按 `orientation` 竖着叠（塔：出生在底、终点在顶）或横着排（沙漏：出生在左、对侧在右）；格是绝对列；空格子画淡点可加点；单向的路带箭头；层距和环距一样宽（猎手的绝对距离一把尺）。

---

## 6. M4 · 节点内容：敌人、搜刮与掉落

M4 分四步（报告 045）：敌人池（6.0）→ 掉落与尸体容器（6.1）→ 随机点与搜索点（6.2 / 6.3）→ 节点事件接线（7.1）。

**敌人也背包（084，作者定）。** 敌人的道具和玩家一样依托背包：档位表 `StrengthTier.bags`（敌人 `EnemyDef.bags` 可覆盖）说这一档背哪几个包，组装先摆包、棋盘 `requires_bag`，
招牌与流派道具先摆（包里地方有限，不然一件甲先占了包，剑就塞不进），补件时流派不够先补流派；包本身计入身上的东西（会掉）、不计入件数。
`EnemyKit.board_of` 看内容里有没有包：有就 `requires_bag`、包先摆；没包的老内容照旧直接摆。掉落**只掉身上有的**（`guaranteed_drops` 也只认身上的；标准规则珍宝概率置 0）。

### 6.0 敌人池

作者的要求：敌人类型要丰富（高伤低频、低伤高频、混伤、流血……），有强度档位（受道具数量影响），
敌人池持有一张配置表（名称、强度、流派标签可多个），按地图类型 / 难度 / 规模配置，道具按「通用 + 流派」组装。

```gdscript
# core/enemies/ —— 作者数据，走内容管线（10 节）
class_name EnemyDef extends Resource            # data/authoring/enemies/*.json
@export var id: StringName
@export var display_name: String
@export var strength: int                         # 本色档位：池按「想要的档位」在容差内挑本色接近的
@export var schools: Array[StringName]            # 流派标签，可多个。混伤 = 同时带两个流派，不是第四种流派
@export var base_stats: Dictionary                # 基线覆盖（max_hp、block…），没写的用 CombatantBaseline 默认
@export var signature: Array[StringName]          # 招牌道具，一定背着（屠夫总带着刀）
@export var loadout: EnemyLoadout                 # 覆盖池的默认组装规则；null = 用池的
@export var board: Vector2i                       # 覆盖档位表的棋盘；零 = 用档位表的
@export var species: StringName                   # 212：human（默认）/ beast 魔兽 / construct 机关；不是人 = 编译用道具的 wild 面（4.2）
@export var bagless: bool                         # 212：没有包，器官直接摆（棋盘不要求包）；不掷携带品（126）
@export var immune_buffs: Array[StringName]       # 210：免疫的状态 → CompileInput → CombatantSpec → CombatantRuntime.apply_buff 直接不叠（不发事件、不引发反应）
@export var loot_filler: Array[StringName]        # 210：不是人的不掷携带品，改带 1～2 件这里头的（机关的齿轮），标 carried 必掉

class_name EnemyPool extends Resource             # data/authoring/enemy_pools/*.json，章节按 id 引用
@export var entries: Array[EnemyPoolEntry]        # {enemy, weight, kinds, node_types, min_danger}
@export var tiers: Array[StrengthTier]            # 档位表：{strength, item_count, board, stat_scale, rarity_cap}
@export var strength_rule: StrengthRule           # 节点 → 想要几档
@export var loadout: EnemyLoadout                 # 默认组装规则：{common_tags, school_share, min_school, rarity_cap, allow_repeat, min_weapons, weapon_tag, single_faith}
@export var combat_types: Array[StringName]       # 哪些节点类型放敌人：battle / elite / core（random 不在：踩上去才知道）
```

**流派是标签。** 道具按 `ItemDef.tags` 里带没带流派名归到流派里（`burst` 狙击枪 / 撬棍 / 霰弹枪，
`rapid` 手枪 / 步枪 / 冲锋枪 / 匕首，`bleed` 匕首 / 剁刀，`poison` 涂毒匕首 / 毒药瓶 / 毒箭等（130，药师））。新增一种流派 = 给几件道具打标签 + 写一个带这个标签的敌人。
导入器要求每个流派至少有一件道具带它。

**强度 = 档位 = 道具数量。** 档位表每行：背几件、棋盘多大、基线乘多少、稀有度上限（外环小兵不背传说品）。
敌人定义只写本色档位；实际用哪档组装记在节点内容里 —— 同一个拾荒者在外环背两件、在高危区里背五件。

**哪个点该多强，全是加法**（`StrengthRule.wanted`）：
`by_depth`（最外 → 最内，按 tier 在全图里的位置插值，形态无关）+ `danger × danger_bonus`（5.5）
+ `type_bonus[类型]`（精英、核心）+ `difficulty × difficulty_bonus`（`ChapterDef.difficulty`）+ `by_scale[规模 id]`，
夹进档位表的范围。地图类型的过滤在条目的 `kinds`：环的种类（`RingSpec.kind`，生成器写进节点 `layout.kind`）。

**探索度**（作者：随机点与搜索点造出来的敌人要跟当前位置、总步数、搜索次数挂钩）：`StrengthRule` 多一组
`steps_per_tier` / `steps_max_bonus` / `searches_per_tier` / `searches_max_bonus` —— 总步数每 N 步加一档、本局累计搜索次数
（含正在搜的这一次）每 N 次加一档，各有上限。**只对踩上去才造的敌人生效**（`NodeEvents.exploration()` 传进去）：
地图上看得见的敌人生成时就定了，不随探索变 —— 看到的就是打到的。当前位置本来就在深度与危险里。

**放敌人是生成之后的第二遍**（`EnemyPlacer.fill`），生成器不认识敌人。对每个 `combat_types` 里的点：
算档位 → `fits(node)` 过滤 + 容差内取（没有就取最近）→ 按权重抽 → 组装：招牌先占位，`school_share` 的份额从流派池抽
（至少 `min_school` 件），其余从通用池抽（带 `common_tags` 且不带本敌人流派标签），再按 3.8 收成一个信仰、补足武器；摆不下的换成更小的（见下）。
随机数只用节点的 `content_seed`：同图同点永远同一个敌人。

内容字典跟着图存：`{"enemy", "strength", "board": [w, h], "items": [{"id", "at": [x, y], "rot"}]}`。

**位置只写死相邻组合**（报告 165，作者定）：除了靠相邻生效的组合（箭挨着弓、魔晶石挨着法杖），敌人身上的道具位置不写死，按「整理」的办法随机摆。
组合从挑出的道具里推（`EnemyPlacer.auto_groups`：增益格收得下对方、或站在对方受益格上有供给的，配成一对，连着的并成一组；`EnemyDef.combos` 可钉死身份固定的组合），
一组就是一个**核心区**（作者 2026-12-23，`CoreBlock`）：按形状和增益、受益、装载格预先拼好几十种紧凑拼法（每件都和组里某件真的挨着生效，同样的形状组合只算一次），整块随机放进包里某处。
散件只随机放一遍、不回头修正，武器和防具先放、同类里大件先放；放不下的换成更小的随机一件（武器换武器、防具换防具优先），塞满还差件就重抽一套包。
只有招牌、套路骨架、唯一的武器没放下，或武器、防具被挤掉时，才再试一次贴左上的紧凑摆法。预设图的道具是写死的、不能换，仍按老办法多试几盘保底。
预设图的内容里 `at` 可省、可写 `groups`（组内位置相对锚点，整组当刚体转），开局 `EnemyPlacer.arrange_map` 用节点的 `content_seed` 摆一次、写回 `at` ——
之后存档、战前、战斗、尸体、掉落都照这份内容重建，下游不认「没摆过」这回事。
`EnemyKit` 把它重建成棋盘、走 `BattleCompiler` 编译（预览 = 编译，5.10）、给一行摘要。

**套路**（报告 211，作者定）：`EnemyDef.builds` 是几套写死的道具组合（`EnemyBuild`：`id` / `weight` / `strength [min, max]` / `quality good|bad` / `items` / `loose` / `note`）。
组装时招牌之后按 `EnemyLoadout.build_chance`（默认 0.6）掷一次：掷中就从本档可用的套路里按权重挑一套（坏套路权重 × `bad_build_mult` 0.5，档位 ≥ 2 再 ×0.5），
骨架进 picks（不受稀有度上限约束，导入器提醒）、余数照旧抽；骨架与招牌一样不被信仰统一 / 保底武器换掉，**坏套路不补保底武器**（「根本不成套」：两把 12 耐力的锤、弓没箭、一身纱布）。
`loose` 的套路整盘不自动成组（晶石摆不到杖上）。掷套路用另一条派生随机数：没写套路、没掷中的敌人和以前一模一样。
内容记 `"build": id`（回放 / 测试看，不进玩家摘要）。`EnemyDef.carry_mult` 乘 126 携带品件数区间（走私贩 2.0）。

导入顺序：items → enemies（招牌道具、流派标签对着道具查）→ enemy_pools（条目对着敌人查）→ chapters（池按 id 查）。
「对着别的东西查」的校验只在批量导入时生效 —— 单独导一个敌人时上下文是空的，无从判断。

### 6.1 掉落规则（M4-2）

作者的设想：敌人的每件道具都有一定概率掉落，稀有度越高基础掉落率越低，受难度（正面）、幸运值（增益 / 减益）、
局外 buff（占位）、地图 buff（占位）修正；每个敌人都有概率掉一件自身未持有的高稀有度「珍宝」（红、金两档，珍宝类型未细定）。

```gdscript
# core/loot/drop_rule.gd —— data/authoring/drop_rules/*.json，章节按 id 引用（ChapterDef.drop_rule）
class_name DropRule extends Resource
@export var base_chance: Array[float]        # 稀有度 → 基础掉落率，非递增（导入器校验：越稀有越难掉）
@export var difficulty_bonus: float          # 难度每 +1 加多少（只做正面加成）
@export var luck_bonus: float                # 幸运每一点加多少，幸运可负
@export var treasure_chance: float           # 每次尝试掉一件珍宝的概率；尝试次数 = LootContext.rolls
@export var treasure_weights: Dictionary     # 珍宝稀有度 → 权重，{"3": 3, "4": 1}：金、红
@export var treasure_tag: StringName         # 哪些道具算珍宝（占位：`treasure`）
@export var treasure_modified: bool          # 珍宝概率也吃修正
```

**每件各掷一次**（`DropResolver.owned_chance`）：`base_chance[稀有度] + difficulty × difficulty_bonus + luck × luck_bonus
+ drop_owned_chance（道具 / 套装的战利品效果）`，夹进 0～1。修正全是加法、同一个单位，调一个数看得清另一个。

**珍宝**：`rolls` 次尝试，每次按 `treasure_chance` 掷；中了按权重（+ `rarity_bias`）抽稀有度，在「带珍宝标签、这个稀有度、
敌人**没有**」的道具里抽一件（`category_bias` 加权）。哪一档都没有（珍宝还没定义）就记一笔，不掉、不报错。

**局外 / 地图 buff 不另开接缝**（062 起）：buff 的 `LootEffect` 直接施加到掉落上下文上、幸运从 buff 的 `RunEffect` 来（`RunState._loot_context`，
道具与套装的战利品效果也在那里施加）。原来留的 `DropBonusSource` 接口与两个恒加 0 的占位实现已清理（140）。
难度与幸运是 `LootContext` 自带的两个数，谁填是 run 层的事。

M2 定下的四个量各有归宿：`rolls` = 珍宝尝试次数，`rarity_bias` = 珍宝稀有度权重偏移，`category_bias` = 珍宝候选加权，
`drop_owned_chance` = 自身道具概率加成。

**尸体容器就是一个 `GridInventory`**（`DropResolver.corpse_of`）：大小照敌人的棋盘（6.0 档位表给的），
掉下来的 + 珍宝 `try_add` 进去，塞不下就加高。这里完全复用 M1 的代码，零额外成本 —— 这正是 3.2 节强调容器复用的原因。

**两段掉落：东西与包分开掷**（209）：第一段照上面掷敌人的东西，身上的包**不再必掉**（`DropRule.bags_always_drop` 默认关，序章三张图用的 `drop_rules/prologue` 开着）。
第二段 `DropResolver.bags_for` 按章节的包池（`ChapterDef.bag_pool` → `BagPool`，内容种类 `bag_pools/*.json`，默认 `standard`）掷「用哪些包装」：
要装的格数 = 掉下的东西总格数 / `fill_target`；已经掉下的包够装、或什么都没掉就不抽。否则至少抽一个，之后还不够装、不到 `max_bags`、
再掷中 `extra_bag_chance` 才继续抽。敌人自己身上的包权重 × `own_bag_weight_mult`；稀有度不超过档位的 `rarity_cap`（核心点不限）。
`bagless` 的敌人（魔兽、机关）和空包池都不掷。
尸体容器（`_corpse_on_bags`）把包摆回原位或 `try_add`，东西放进包里；**有一件放不下就整个退回老路**，用 `LootPacker.board_of` 摆成自由容器。

**敌人开战用的包也从包池抽**：档位不再列 `bags`，改 `bag_count`；`EnemyPlacer.roll_enemy_bags` 抽完后保证有一个包装得下最大的那件（按包围盒长边），
再按格数补包（最多补 `BAG_TOPUP` = 2 个），只抽「至少收得下一件已抽道具」的包。摆完招牌或唯一的武器没摆上就整套重抽（最多 `BAG_ROLLS` = 6 次，取差得最少的）。写死 `bags` 的敌人（神射手）照旧。种子 `hash([rng.state, def.id, strength, "bags"])`，与东西的抽法互不影响。

**商店包架**（12-25，原来的商店包槽取消）：`ShopSession.rack` 一格一块小棋盘挂一只包，不占商人的棋盘。开张挂两只，`EconomyRules.shop_bag_slot_chance` 决定有没有第三只（0 = 这套规则不卖包）；头一只最高优良，同一种包的几个档次不一起挂，权重 = 条目权重 × 商店稀有度权重，种子流 `shop_bag`。存在 `node.content["shop"]["rack"]`，换货不动。设计稿 [包架](plans/2026-12-25-bag-rack.md)。

### 6.2 搜索点与随机点（M4-3）

规则在 `NodeRules`（章节按 id 引用，`ChapterDef.node_rules`）里，导入器把作者的规矩写成校验：

```gdscript
# core/run/node_rules.gd —— data/authoring/node_rules/*.json
class_name NodeRules extends Resource
@export var random_weights: Dictionary      # 随机点变什么：只认 battle / search / shop / rest / event，不会变成精英或 BOSS（5.4）
@export var search: SearchRules             # 见下
@export var loss_cost: Dictionary           # 战斗输了扣多少体力：类型 → 数。core 不在这里：BOSS 输了直接战败（7.1）
@export var rest_restore: int               # 休息区回多少
@export var event_weights: Dictionary       # 常规事件的结果：item / restore / story（占位）
@export var battle_time_limit: float        # 安全上限（103）：加时与衰竭保证必分胜负，到这里才判平局（按输算）
@export var overtime: OvertimeRules         # 加时与衰竭的数值，没填用默认

class_name SearchRules extends Resource
@export var max_searches: int               # 至多搜几次
@export var encounter_curve: Array[float]   # 第 k 次的遭遇概率，非递减：每搜一次该更险
@export var items_per_search: Vector2i      # 每次找几件
@export var rarity_weights: Array[float]    # 稀有度权重，× (1 + depth_gain × 深度 × 稀有度) × (1 + danger_gain × 危险 × 稀有度)
@export var exclude_tags: Array[StringName] # 搜不出来的（珍宝只从敌人身上掉）
@export var haul_board: Vector2i            # 收获摆进多大的容器
```

**随机点**（`?`）生成时内容是空的，踩上去 `NodeEvents.reveal` 按权重抽一种类型记进 `content.resolved_type`，
再当那种类型处理；是战斗就用 `EnemyPlacer.place_one` 现造敌人。随机数由节点 `content_seed` 派生：同一局同一个点揭开的一样，只是事先看不见。

**搜索点**是 `SearchSession`：搜几次是玩家的旋钮（5.4.2）。每搜一次先找几件（稀有度随深度与危险上偏），
再按曲线掷遭遇 —— 中了才由敌人池按 `search` 类型出人（搜索点的敌人**看不见**，5.10：不预先造，存档里也没有），
搜索到此为止。**搜索的循环**（084，作者定，所有搜索点通用）：事件屏选「搜索」= 开会话 + **自动搜一次** → 搜索屏把这一次的收获亮出来拖走 → 「关闭」回到事件屏
（`SearchRules.again_event`：再搜一次 / 离开；搜满了是 `done_event`）→ 再选就再搜。**先掷遭遇再翻东西**：掷中的那一次空手，直接过 `encounter_event`（迎战 = `start_battle` 打会话里的遭遇）
→ 战前准备 → 回放 → **打赢了会话接着开、回到「再搜 / 走」那一屏（091 作者定，`SearchSession.resume`）；打输了会话收掉、点用过、过 `destroyed_event`（搜索点被余波摧毁，不能再搜），这一场**无代价**（`loss_cost 0`，体力不掉、一局不结束）** → 敌人的战利品与之前没拿的收获并成一份。四个事件 id 节点内容可覆盖（`search_again_events[k]` 等），
`encounter.guaranteed_drops` 必掉；都没配就是老路（关闭即离开、遭遇直接开打）。搜满了只是不能再搜（`is_exhausted()`），会话不自动结束，`leave()` 才结束（`exhausted` / `left`）。
搜过几次记进 `node.content["searches"]`，读档接着搜。
遭遇的敌人与随机点揭成的战斗一样按**探索度**抬档（6.0：总步数、累计搜索次数）：走得越远、搜得越多，撞上的越强。
收获摆进 `LootPacker` 的容器，与尸体容器同一套（6.1）。

#### 渐进揭示的搜刮界面（表现层，M6-2）

三角洲行动式搜刮的手感核心是**"看得见轮廓、看不清是什么"**。落地在 `LootView`（`ui/game/loot_view.gd`，一个 `InventoryView` 的子类）：

- **揭没揭示是表现层的事**：容器里的东西一开始就在那儿（`GridInventory`），揭不揭示都一样，所以 `revealed` 不在 core 里，是视图自己的一张表（uid → 已揭示）
- 未揭示：灰色剪影 + 噪点（噪点按 uid 定死，不闪）+ 一个「?」
- **一件一件来**（058 第 5 条，报告 068）：`start_reveal()` 后视图只有「当前」和「进度」两个量，当前这件按它的稀有度耗时
  （`SearchRules.reveal_seconds`，每档几秒，占位 [0.3, 0.5, 0.8, 1.2, 2.0]，导入器要求非递减；**和体积无关，没有角色倍率**），
  到点亮出来，再按栏位顺序（先上后下、先左后右）挑下一件；「下一件」每次问的时候现算 —— 作者说的「长度为 2 的搜索列表」。
  时间由 `advance(delta)` 推进（`_process` 每帧调，测试直接调）
- **没亮的能拖，但只能在容器里挪**：视图照发 `grab_requested`（除了正在搜的那件 —— 它锁住），拖拽层的第二道门 `DragLayer.drop_filter`
  由容器屏给「亮了随便放，没亮的只许放回这个容器」；挪一挪就换了「下一件」是谁。没有按光标距离的规则
- 当前那件画进度环、下一件画小标（占位画法）；「快速搜索」`skip()` 把没亮的全亮；「全部拾取」先全亮再搬（162：先搬包、大的先，带东西的包拆开先放空包再放内容物，其余按格数从大到小；放不下的落地动画从它在战利品格子上那一格起飞，手动拖出同理，飞的途中能抓）

**战利品屏与搜索屏共用它。** 战利品屏（尸体容器 / 搜索收获）左边是 `LootView`，右边是自己的棋盘与地上，同一层 `DragLayer` 盖着三个容器 ——
亮出来的直接拖到棋盘或地上，剩下的离开时落到这个点的地上（159）；都拖走了屏自己关。搜索屏每搜一次把找到的摆进 `SearchSession.haul_box`
（`LootPacker.add`：放不下就换一个高一格的容器、东西原位搬过去、uid 不变，`haul_changed` 让视图重绑），只对新来的走时间线；
搜索屏里已经亮过的，到了战利品屏不再重新揭示（`GameFlow.seen_loot` 记着 uid，拾取完清空）。

### 6.3 真正的张力来源

紧张感不来自揭示动画本身，而来自**约束**：

- 搜索有时间压力（倒计时 / 会刷新的增援）
- 背包装不下所有东西，且异形格子让"能不能装下"本身成为谜题

玩家被迫做"丢掉这个占 6 格的大件，换那个占 2 格的稀有品"的决策。
**这个取舍就是异形格子系统存在的意义，必须设计进搜刮环节**，否则背包系统退化为纯装饰。

### 6.4 道具的价值

道具有两种用处：**提供战斗力**，以及**本身值钱**。两者独立 —— 一件东西可以只占其一。

`ItemDef.value` 为 0 时按 `ItemValue.of()` 算：**稀有度 × 尺寸**，越稀有每格越贵，越大总价越高。
填正数则覆盖，留给「小而贵」（一枚戒指）与「大而贱」（一卷破布）的特例。
`ItemValue.BASE_PER_CELL` 是占位表，经济系统定数时改它，形状（越稀有越贵）不变。

价值用在三处：

- **撤离结算**：背出去的东西按价值计分，进 meta 成长（15 节第 4 项）
- **买卖**：商店的买价卖价以它为基
- **侵蚀损坏**（5.7 深层惩罚）：损失的是价值，所以「背着一件占 6 格的传说品在侵蚀区里绕路」才真的疼

它也是 5.4.2 里 `type_reward` 的单位：一步的收益分 = 期望拿到的价值。

#### 6.4.1 战斗力估算（151）

编辑器里武器的「当前战斗力」和推荐稀有度 / 推荐价值来自 `PowerEstimate.estimate(def)`（`core/authoring/power_estimate.gd`）：

> P = (B + Σ V × T × C × K × L) × W

- **B**：自己按冷却出手（`OnSchedule`）、打对手的 `DealDamage` 的每秒伤害，含暴击期望，乘**耐力可持续系数**（155 补，作者定：`min(1, (耐力上限 + 回复 × 一场时长) ÷ (自发规则每秒耗的耐力 × 一场时长))`，`PowerWeights.stamina_sustain`，上限 50、回复 4、一场 12 秒；规则的耐力消耗折扣 C 用同一个式子）。
- **V**：每条其余规则里各效果的估值，站在道具主人这边看，有正负（伤自己、给自己上 debuff 为负）。各效果自己实现 `CombatEffect.estimated_value(ctx: PowerContext)`，没实现的记零并标「未估」。
- **T / C / K / L**：扳机率（`Trigger.estimated_rate`，被规则的冷却夹住）、消耗折扣（`Cost.estimated_factor`）、条件折扣（`is_condition()` 的那些）、上限（不可叠的 buff 重复上身不加值）。都在 0..1 或是频率，**只缩放、不翻符号**。
- **W**：负重折扣 `max(下限, 1 − 重量 / 基准)`。
- buff 的值 = 每秒值 × 期望持续（155：可叠层的永续 buff 一层按 `fight_sec ÷ 2` 算 —— 每击一层、层数线性涨，平均待一场的一半）+ 上身 / 离身一次性值，在挂着它的那一边算（`PowerContext.for_carrier`），嵌套超过三层记零。

所有系数在 `data/authoring/balance/power_weights.json`（`PowerWeights`，缺项回代码默认、多写或写错类型给提示）。`PowerWeights` / `PowerContext` 放在 `core/battle`，因为各效果、扳机、消耗的估值方法要用到它们。

道具自带的护甲上限与格挡折成 D 加进括号里（作者定：非武器的护甲、减伤也算价值）。推荐给武器和护具（`armor` / `shield` 标签）：预算比 r = P ÷ (每格基准 DPS × (格数 + 把手格))（155：武器加 `handle_cells` = 1 格把手，护具不加），按 `tiers` 阈值定档（神话不推荐）；推荐价值 = `ItemValue.BASE_PER_CELL[档] × 格数 × 档内位置系数`，取整到 5。编辑器的「战斗力」面板（`PowerPanel`）逐行列出 B 和每条规则，「采用」写回稀有度与价值；「新建武器」画完形状即按格数预填伤害、冷却、耐力消耗，出生约等于默认战斗力。导入器对稀有度和推荐差两档以上的武器给提醒（不拦）。`tools/bench_battle.gd -- power` 输出「估算 vs 实测」单件表和流派组合贡献表，用来校系数。

### 6.5 节点事件（M4-4）

`NodeEvents` 是 5.6 那个 `MapTravel.on_node_event` 钩子的真正接收方（`bind(travel)`）。
它只接「节点类型 → 发生什么」的逻辑，每种结果一个信号，界面与转场（M6）只管接；数值全从 `NodeRules` 来（7.1）。

| 踩到 | 发生 |
|---|---|
| battle / elite / core | `BattleSim` 打一场，玩家单位由 `player_spec` 在开战那一刻编译（4.2 是纯函数）。赢：`DropResolver` 掷、装尸体容器、`loot_ready`；输：扣 `loss_cost[类型]`，归零 `defeated(vitality_depleted)`；core 输了直接 `defeated(boss_lost)`，不扣。**不论输赢点都用过** |
| search | 配了事件（默认 `search_default`：搜索 / 离开）先过事件屏；选「搜索」开 `SearchSession` 并搜一次，关闭搜索屏回 again / done 事件（084 的循环）；玩家离开或遭遇时 `search_closed(haul)`；遭遇先过遇敌事件、战前准备再打，打完过余波事件；结束才算用过 |
| random | 先 `reveal`，再按揭开的类型走（揭成什么就按什么类型配事件） |
| rest | `vitality.restore(rest_restore)` |
| event | 配了事件先过事件屏，选项的后果决定发生什么（下面）；没配的按 `event_weights` 出 item / restore / story（占位老路） |
| shop / extract | 只发信号：买卖、撤离是 M6 的事 |
| junction / spawn | 只标用过 |

平局（只在打到安全上限时出现）按输算。没有玩家单位、或点里没有敌人：点只是走过。随机数从节点 `content_seed` 派生，每种用途一个标签
（reveal / enemy / battle / loot / search / ambush:k / event），改一种用途的抽法不影响别的。

#### 事件层（063）：每个点先过事件屏

作者定的（059）：所有节点打开后都先跳转事件界面；没有前置剧情的战斗点事件被略过，变成转场；搜索点和标准事件点配有文字、图像、选项，选项决定后续；
事件在生成地图时定好但可以被覆盖或替换；战斗事件暂无「绕开」的选项但结构开放。

**事件是内容。** `EventDef`（内容种类 `events`）：标题、正文、图像路径（占位）、选项；每个选项若干**条件**（`EventCondition`，只读：`has_buff_tag` / `has_map_buff` /
`can_afford` / `vitality_at_least` / `steps_within` / `bracket_within` / `erosion_depth_within` / `has_item` / `node_type_is`（8-3）/ `character_is`（认得你的人：只有这名角色看得见，选项必须勾 `hide_when_locked`，内容检查会拦））与若干**后果**（`EventOutcome`：`give_item` / `give_random_item` / `restore_vitality` / `spend_vitality` / `change_money` /
`grant_map_buff` / `remove_map_buff` / `start_battle` / `open_search` / `open_shop` / `next_event` / `say` / `hunter_fight` / `hunter_flee`（071）/ `teleport` / `change_node_type` / `proceed` / `pass_time` / `lose_item`（8-3）/ `revisit_later`（先回地图：不标用过、回来再弹，2026-10-12））。两种都是构件、走注册表（`EffectRegistry` 的两张新表），
加一种不改导入器。条件没过的选项灰掉并写原因（或按 `hide_when_locked` 不显示）。

**节点怎么拿到事件。** `NodeRules.events_by_type`：类型 → {事件 id: 权重}。生成地图时 `EventPlacer.fill` 按节点 `content_seed` 抽一个写进 `node.content["event"]`，
已经有的不覆盖（作者数据、别的系统替换过的都算数）；随机点揭开时按揭成的类型再抽。取的时候先看内容里的，没有再按表抽 —— 旧存档没这个键也照样走。
没列的类型（多数是战斗）没有事件 = 转场。**没有事件定义（持有方没给 `event_defs`）= 老路**，每个点踩上去直接发生；沙盒与老测试就在老路上。

**踩上去分两段。** `NodeEvents.handle`：取事件，有就记进 `pending`、发 `event_pending`、停下等；`choose(i)` 条件过了依次执行后果，发 `event_resolved(node, 选项, detail)`，
然后按后果立的旗子走：接下一个事件（再发 `event_pending`）/ 开搜索 / 开店 / 开战（点自己有敌人就打它，没有就现造）/ 点用过。`pending` 跟着存档，读档回来还在这一屏。
`GameFlow` 把 `event_pending` 排进队（事件屏），`event_resolved` 有内容时把结果页插到队首（先看「你翻出了什么」，再看接下来打的那一场）；
队列空了还有等着选的事件就显示它。搜索屏与战利品屏合成一个**容器屏**（`ui/game/container_screen.gd`）：装的是待拾取还是搜索会话由 payload 决定。
棋盘美术（2026-10-19 定稿）：左边容器按种类换外框（`frame_kind_of`：搜索 藤编 / 宝箱 稀有及以上金角、以下铁角 / 敌人战利品 生皮 / BOSS 黑铁 + 纹章），右边背包细皮带框，都是 `NinePatchRect`（平铺），浅灰内垫在图里，格缝由 `InventoryView.seams` 画；摆位按 `assets/ui/board/layout.json` 的设计像素（外框到面板边 26、标题分隔行下 14、两块外框之间 200，面板宽高按格子算，8 列背包 + 6 列容器 = 1188 × 526）。标题不写字；搜索屏右上角最小化（原「回到地图」）+ 关闭（原「关闭」）两颗圆钮，战利品屏只有一颗最小化（原「收起」，行为不变：回地图、BOSS 撤离结算），放在最右那个位置（作者 21:16）；「全部拾取」是火漆签；快速搜索、状态行、耐力行去掉（`InventoryPanel.hide_stamina`），面板回话（放不下、合成了）也不显示（`hint_sink` 不接，作者 21:16 删了火漆签旁那一行）。作者 2026-12-25：有【再搜】【离开】（先全部拿走再走）时不摆【全部拾取】，【离开】是火漆大键，【再搜】花时间，火漆换成大沙漏（`search_again`）；背包那一侧和按 B 的背包窗都垫着 232 的整套皮囊（`Satchel`，图在 `assets/ui/bag/`），金币不在这一屏写。

**构件按内容需要加（8-3，报告 077）。** 条件看得见的一局状态进了 `EventContext`：地图、步数、棋盘与地上、段位与侵蚀深度（两个回调，持有方接；没接 = -1，条件永远不满足）。
后果里**传送**只挑目的地（最近 / 最远 / 随机 / 内容里指定的 id，按类型与步数区间筛）、立旗，挪人在 `choose` 的最后：这个点的事都完了才造一个 `MoveIntent.teleport` 交给持有方的 `relocate`
（`RunState.relocate`：关会话、清地上、`travel.apply`（134：猎手回合在它的进点闸门里）—— 和走一步一样的壳），落地那个点头一回踩上就触发它的事；`MapTravel` 对 teleport 不再查边（信任解析方）。
**原地耗时**走 `MapTravel.wait`（计数 → 侵蚀推进 → 脚下结算，不挪人），在判战败之前。**改类型**写 `resolved_type`（和随机点揭开同一个记号），同一选项里后面的「照常发生」「开战」按新类型走。
**照常发生**（`proceed`）让休息 / 商店点也能先过事件屏而数值还在 `NodeRules`；`rest_default` / `shop_default` 挂在 `events_by_type`。导入器拦撞车的组合：传送 + 搜索 / 开店 / 接下一个（会话断了）、传送 + 给道具（离开时地上清空）。

**主题奖励池（报告 303，事件方案 2026-11-11 §8.4）。** 事件的物品奖励从**主题池**（内容种类 `reward_pools`，`RewardPool` + `RewardPoolEntry`：道具、基础权重、`deep_mult` 深度 1 时的倍率（深度 0 为 1，线性过渡）、`hard_mult` 难度每高一档再乘一次、`min_depth`、`chapters`）里抽，
后果 `give_pool_item`（`pool`、`key`、`count`）。池**有放回、永不抽空**：抽一次不删候选、不减权重、不记库存。**结果按事件实例冻结**：事件挂起（`NodeEvents.set_pending`）时 `EventRewards.freeze_all` 把每份 key 抽好，
写进 `node.content["rewards"][key] = {items, pool, depth, level}`，随机数只由节点 `content_seed` 与 key 派生；预览（选项文字的 `{reward_name}` `{reward_names}` `{reward_price}`）、结算、读档、重进都读这一份。
同一 key 的几个选项（钱买 / 材料换、付钱 / 打赢）发的是同一份。`change_money` / `can_afford` 给了 `reward_key` 就按那份奖励的定价（`ItemValue`）× `reward_price_mult` 收钱。
池在这里没有合格候选时冻结的是空的，选项灰掉（`EventOutcome.blocked_reason`，「这里没有能拿的东西」），不先扣代价。
**事件拿得走的**（§2.6）：`EventContext.takeable` —— 玩家锁定的、独一的、包（除非 `include_bags`）不拿；`lose_item` 只从这一批里挑，`has_item` 开 `takeable` 后只数这一批，
导入器要求每个 `lose_item` 前有一条 takeable 的 `has_item` 挡着（条件过了却扣不掉、奖励照发的事就不会有）。抽样统计：`tools/reward_pool_stats.gd`（`RewardPoolStats`）。

**地图专属事件与每张图上限（报告 303 第 4 步）。** 两图共用 standard 节点规则；章节字段 `chapter_events`（`{"类型": {"事件 id": 权重}}`）开局时并进规则的**副本**（`NodeRules.with_chapter_events`）。
节点规则 `event_max_per_map`（`{"事件 id": 次数}`）：生成、随机点揭开、踩上去现配都数图上已配的（`EventPlacer.used_counts`），满了的从同一张表里换别的抽，全满了不配。
选项文字还有 `{lose_name}`（`LoseItem.preview`：会被拿走的那一件）；传送挑不到落点时选项灰掉。分布统计：`tools/event_distribution.gd`。

### 6.6 经济（M4-5）

作者的设想：打赢战斗获得货币，数量按敌人强度、所在深度与难度；商店售卖随机稀有度道具且可以刷新，都花货币；
一个中途撤离点是付费的，费用暂用 50 占位。

```gdscript
# core/run/economy_rules.gd —— data/authoring/economy_rules/*.json，章节按 id 引用（ChapterDef.economy_rules）
class_name EconomyRules extends Resource
@export var starting_balance: int
@export var reward_base: int                  # 打赢 = (base + per_strength × 档位) × (1 + depth_gain × 深度) × (1 + difficulty_gain × 难度)
@export var reward_per_strength: int
@export var reward_depth_gain: float
@export var reward_difficulty_gain: float
@export var shop_stock: int                   # 290：开张一次摆几件（10，再按概率加一个包、一件金银）
@export var shop_purse_base: int              # 290：商人钱袋 = base + depth × 深度（100 + 200 × 深度），一局不回填
@export var shop_purse_depth: int
@export var shop_rarity_weights: Array[float] # 上架的稀有度权重，× (1 + shop_depth_gain × 深度 × 稀有度)
@export var shop_price_mult: float            # 售价 = 道具价值（6.4）× 倍数
@export var paid_extracts: int                # 几个中途撤离点收费（最深的那几个）
@export var extract_fee: int                  # 收多少（50 占位）
```

- **`Wallet`**（`core/run/wallet.gd`）和 `Vitality` 一个做法：不知道任何数值，只管进账、花钱、够不够、发信号；不够就一分不动。
  它就是 7 节 `RunState` 里那个 `gold`。
- **打赢进账**在 `NodeEvents._fight` 里：档位来自节点内容的 `strength`（6.0），深度按 tier 归一化，难度是章节的。输了、平了不给。
- **商店**是 `ShopSession`（290 重做，作者 11-07「类似博德之门3」）：商人一块 8 × 6 棋盘（`board`），开张按节点 `content_seed` 一次摆满（`shop_stock` 件不重复，候选不含包与珍宝，按稀有度 × 深度权重抽，再按概率加一个包、一件金银，大件先放、放不下的丢），**不刷新**，卖掉就空着。
  棋盘整块、商人钱袋、卖掉的随身格存进 `content.shop = {v: 2, board, purse, belt_sold}`；老档（v1 只记刷新次数）读到就按种子重摆一次。商店可以回头再逛（091）：`NodeEvents.reopen_shop` 重开会话、读回同一块棋盘。
  **桌上的买卖**：拖过去就是上桌 —— 他的货拖进自己的包 / 地上，自己的东西拖进他的棋盘，东西真的挪过去；`sync()` 按「谁原来是谁的（`_owned`）、现在在哪」算 `taken`（售价）/ `given`（收购价 = 售价 × `shop_sell_ratio`，碎了打折）。
  天秤左盘 = Σ taken + 上桌的随身格 + 他放的钱，右盘 = Σ given + 你放的钱；`toggle_my_coins` 补差、`toggle_his_coins` 他找钱（不超过钱袋），**不自动找零**；右 ≥ 左 `deal()`：随身格先进腰带（满了那格退回、不收它的钱），钱换手，东西归新主人。
  不能上桌：独一、券、锁住 / 随身之物、装着东西的包（`refuse_reason`）。`cancel_table` / `leave`：桌上的各回各家（你的先回、腾出他的原位）。回购 = 这次进店卖给他的挂你拿到的价（`resale`，不进存档）。
  屏（`ui/game/shop_screen.gd`）：左头像 + 随身格 + 他的棋盘，右自己的背包，底部他的钱袋 | `ShopScale`（秤座就是「成交」）| 离开 + 自己的钱袋；待成交的东西描金（22% 金底 + `#e0b040` 虚线）。
- **付费撤离点**由 `PaidExtracts.mark(graph, rules)` 在生成之后标（生成器不认识钱）：挑最深的 `paid_extracts` 个撤离点，
  费用记进 `content.fee` 跟着图存；核心不是中途撤离点，不收。`NodeEvents.extract_reached(node, fee)` 报费用，
  撤离动作（M6）先调 `pay_extract_fee(node)`：免费直接过，付不起 false、一分不动。
偏搜索路线「低收益」的意思，是期望价值低、方差大 —— 搜到一件传说品能把整局翻过来，
所以才有「搜到强力道具一转战斗」这条退路。

**战斗力与价值的张力**：一件大而贵的东西占着棋盘却不出力，背它出去还是换成两把刀，
就是搜刮路线上每一次整理背包时要答的题。

---

## 7. M5 · 运行状态与存档

M4 结束时地图、旅程、体力、钱、节点事件各自都能跑，只差一个装它们的壳。`RunState`（`core/run/run_state.gd`）就是那个壳，
**纯 `RefCounted`，不是 autoload**（1 节：核心逻辑层没有全局状态）；M6 的 `GameDirector` 持有它、给界面看。

```gdscript
class_name RunState extends RefCounted
const SAVE_VERSION := 1
enum Phase { PICK_SPAWN, ON_MAP, DEFEATED, EXTRACTED }
signal phase_changed(phase, reason) / loot_pending(container) / countdown_notice / safe_closed / altar_changed / item_blessed / craft_done …

# —— 内容库（只按 id 进存档）——
var chapter: ChapterDef; var items: ItemDatabase; var enemies: EnemyDatabase; var sets: SetDatabase
var buff_defs / event_defs / hunter_defs / faith_defs: Dictionary; var recipes: Array[RecipeDef]
var pool: EnemyPool; var drop_rule: DropRule; var node_rules: NodeRules; var economy: EconomyRules
# —— 一局的骨架 ——
var run_seed: int; var rng: RunRNG          # 分流随机源（1.4）
var map: MapGraph                           # 节点内容（敌人、搜索进度、货架、付费撤离点、保险箱点、神坛）都在图里
var travel: MapTravel                       # 人在哪、走过哪、行动计数（倒计时 = step_limit − total，092）
var vitality: Vitality; var wallet: Wallet
var phase: int; var end_reason: StringName; var boss_cleared: bool; var tally: Dictionary
# —— 容器 ——
var board: GridInventory                    # 作战棋盘，requires_bag = true
var storage: ItemStash                      # 地上（3.4）；node_storages 按点保留（088）
var safe: GridInventory; var safe_locked    # 保险箱（092）
var pending_loot: GridInventory             # 等着拾取的容器
var tracker: SetTracker                     # 套装激活（9 节）
# —— 角色与难度 ——
var character: CharacterDef; var character_id; var player_baseline: CombatantBaseline; var map_scale
var difficulty: DifficultyDef; var difficulty_id   # 069 / 070
var carry_in_value: int                     # 带入预算（094）
# —— 子系统 ——
var events: NodeEvents                      # 踩到点发生什么（6.5）；靠注入的 Callable 回调本类
var hunters: HunterSystem                   # 猎手（071）；hunters_saved 读档中转
var skills: RunSkills                       # 局内技能（072 / 082）；skills_saved 读档中转
var faith_power: FaithPower                 # 信力（082）
var altar_node / altar_used / faith_rituals / faith_stat_bonus   # 神坛与献祭（093）
var meta: MetaState; var meta_buffs; var map_buffs             # 局外 buff 与本图 buff（062）
# erosion_saved                             # 侵蚀（075）读档中转
```

> 这张表按 `run_state.gd:49-147` 抄的，是现状；字段太多、`start()` 已有 15 个参数，拆分计划见报告 097（P2）。

**开局**（`RunState.start(chapter, seed, items, enemies, sets, kit, buff_defs, meta_buffs, character, layout, difficulty, hunter_defs, scale, safe_size, carry_value)`）：生成地图 → 放敌人 → 标付费撤离点 → 造棋盘
（包放棋盘，其余先进包、放不下到地上）→ 把节点事件接到旅程上。`pick_spawn` 进 `ON_MAP`，`step_to` 先关掉开着的
店 / 搜索再走（随时可以离开），`try_extract` 在撤离点上付费撤离进 `EXTRACTED`，`defeated` 进 `DEFEATED`。

**接线**：打赢的尸体容器、搜到的收获落到 `pending_loot`（还没处理又来一份就并进去，一件不丢）；买到的、事件给的直接到地上；
`equip`：地上 → 棋盘（自动找位）。玩家的战斗单位在开战那一刻从棋盘编译（`compile_player`，套装效果从 tracker 取）。

### 7.1 体力与战败

**战斗输了不等于一局结束。** 输一场扣**体力**，归零才战败。

体力是 run 级的小整数，与战斗内的生命、耐力（4.3）**不是一回事**：战斗内的资源每场重置，
体力跨战斗保留。它是「这一局还剩几条命」，也是 5.4.2 里「战损过高选择提前撤离」的那个「战损」——
偏战斗路线上的玩家看着体力一格格往下掉，就该考虑下一个撤离点了。

```gdscript
# core/run/vitality.gd
class_name Vitality extends RefCounted
signal changed(current, maximum, delta, reason)   # delta 是【实际】变化量
signal depleted(reason)                           # 归零。战败由监听者判定

const PLACEHOLDER_MAX := 5        # 占位，等角色系统

var current: int
var maximum: int

func _init(p_max := PLACEHOLDER_MAX, p_current := -1)
func change(delta: int, reason) -> int     # 唯一真正动手的方法，返回实际变化量
func spend(amount: int, reason) -> int     # 扣，返回实际扣掉的
func restore(amount: int, reason) -> int   # 回，返回实际回复的
func set_max(new_max: int, reason) -> void # 涨上限当前值同量涨，与 ResourcePool 一致
func is_depleted() -> bool / is_full() -> bool / ratio() -> float
func to_dict() / static from_dict()
```

**本类不知道任何数值。** 扣多少、回多少一律由调用方传进来：

```gdscript
vitality.spend(cost, &"battle_lost")   # 输一场，cost 来自节点内容
vitality.restore(amount, &"rest")      # 歇一会儿，amount 来自休息区的配置
```

| 事 | 谁定这个数 |
|---|---|
| 普通 / 精英战斗失败扣多少 | 节点内容（`MapNode.content`）与章节配置 |
| 休息区回多少 | 同上。**不写死** —— 不同休息区、不同角色都可能给不同的数 |
| 侵蚀浅层惩罚扣多少 | `ErosionSchedule`（5.7） |
| 初始与上限 | 角色定义（见下）。角色系统落地前用 `PLACEHOLDER_MAX` |
| 章节 BOSS 失败 | **直接战败**，不论还剩多少体力 —— 这是规则不是数值，归调用方判 |
| 归零 | 战败，`DeathResult` |

数值写进本类的话，调一次就要改一次代码；而且不同角色、不同章节还想给不同的数，
到那时改起来就是把同一个常量从三个地方各挖一遍。

**`Vitality` 也不知道「战败」是什么**，更不知道 BOSS 输了要直接战败 ——
它只在归零时发 `depleted`，由 `GameDirector` 判定结局。BOSS 那条例外同样在调用方：
战斗结算时看一眼「这个节点是不是 core」，是就直接走 `DeathResult`，连 `spend` 都不用调。

#### 角色系统的接入点

不同角色会有不同的初始体力与上限。`Vitality` 从构造参数拿这个数，所以**角色系统落地时
本类与所有调用方一行不改** —— 只是 `RunState` 构造它时从角色定义读，而不是用
`PLACEHOLDER_MAX`。

这与 [`CombatantBaseline`](#42-编译阶段背包--战斗单位)（战斗侧的角色占位）是同一种做法：
结构先立住，数值等内容定稿。两者将来会一起挂到同一份角色定义上 ——
战斗基线管「开局多少血多少耐力」，体力管「这一局还剩几条命」。当初**刻意不建** `CharacterDef`：只有两个占位点，建了也是空壳，
等真的有第三样东西要按角色变时再说 —— 第三样是带入限制（058 第 2 条），**067 建了**：`CharacterDef`（内容种类 `characters`）定棋盘尺寸、体力上限、
基线覆盖项、初始包、带入上限，`RunState.start` 给了角色就按它来；`Vitality`、`CombatantBaseline`、编译器一行没改。

**输了节点也变空白。** 战斗不论输赢，节点都消耗掉（`VISITED`）：赢了有战利品，
输了什么都没有还扣体力。没有「再打一次」—— 所以每一场打不打是一次性的决定，
而 5.10 让玩家在做这个决定之前看得见对手。

> 我原先暂定的是「节点保留、可以重打」，作者纠正。重打会让体力变成可以反复兑换尝试次数的货币，
> 「用体力磨过去」成为最优解；一次性消耗则让地图上的每个敌人都是一道只答一次的题。

**BOSS 是例外：输了直接战败。** 别的战斗输了节点变空白、人还能走；核心变空白了这一局就没有终点，
所以打 BOSS 是一次押上整局的决定 —— 这也让偏搜索路线「尽头是撤离点、可以不打 BOSS」
成了一条真正的退路，而不只是少打一场。

`type_risk`（5.4）就是按这张表定的：一步的风险分 = 输的概率 × 扣的体力。

### 7.2 存档

存档 = `RunState.to_dict()` → JSON 写入 `user://`（`RunSave`）。所有逻辑类实现 `to_dict()` / `static from_dict()`，
因为逻辑层不继承 `Node`，这件事非常顺畅：地图（含每个点的内容与用没用过）、旅程、体力、钱、棋盘、地上、随机流的序号、
累计搜索次数、待拾取的容器、阶段。**内容库不进存档**，只写 id（章节、道具、敌人），读档时由调用方给；
开着的店 / 搜索会话不存 —— 存档那一刻视为离开了那个点，货架与搜索进度本来就在图里。

**存档从第一天就写版本号**（一局 `RunState.SAVE_VERSION = 4`，局外 `MetaState.SAVE_VERSION = 3`，110 加了科技等级与上交记录），读到不认识的版本不猜、返回 null。
一局的 v1 → v2（101）是迁移链的第一个真实用例：子系统搬成模块之后，它们的状态从顶层键（`safe` / `safe_locked`）挪进了 `modules[id]`。

**迁移链**（098，报告 098）：`MetaMigrations` / `RunMigrations`（纯静态）**在字典层逐级升**，一步只认 n → n+1，`match` 显式分派（不走反射）、`duplicate(true)` 不改入参；
只在**读文件**这一层做（`MetaSave.from_text` / `RunSave.from_text`），`from_dict` 继续严格只认当前版本，对象因此永远只有一套形状。
升版规矩：**改语义或改 id 才升版，只加带默认值的字段不升版**（那一类靠 `d.get(key, default)`）。每升一版加一步 + 一份冻结样本（`tests/fixtures/meta_v<n>.json`、一局 `run_v4.json`），链上有洞 `tests/test_save_migration.gd` 立刻红。
173 补两条：**改道具 `state` 的键名、改容器尺寸的语义（不是算出来的容量）、改模块的键也要升版**并加迁移步（这三种常被当成「加字段」）；
存档头写 `content_stamp`（`ContentPaths.content_stamp()`：道具 / 标签 / 信仰 / 章节 / 敌人 / 事件资产文件名排序后的哈希），只作诊断，报告与日志里写「存于内容版本 X，现为 Y」，不参与判断。
`GameSettings` 不进链（设置丢了重设一次）。

**读不出来先备份，绝不静默覆盖**（098，作者定）：`MetaSave.read` 返回 null 而文件还在 → `GameFlow.use_slot` 调 `SaveSlots.backup(n, "meta")` 把老文件改名成 `meta.json.<unix>.bak` 再从零开始；
`continue_run` 对 `run.json` 同理（否则「继续」每次都撞同一面墙）。`SaveSlots.exists / remove` 不看 `.bak`；`GameFlow.meta_backup / run_backup / backup_notice()`，读取存档屏与主菜单各写一句（`slots.backed_up`）。回滚靠备份文件，不做自动回滚。

**新版本的存档在旧版本里只读**（2026-10-07，作者反馈「旧版读新版存档会当成读不出来、新建存档」）：`SaveSlots.newer_version(n)` 看两份文件的 `version`，大于本版本认得的就不是坏档 —— `open` 不读、不备份，`GameFlow.newer_slot` 记下版本号；这时 `save_meta` / `save` / 结算都不写、`continue_game` / `continue_run` 返回 false，`backup_notice()` 提示换回新版本（`slots.newer`），读取存档屏那一行带「更新版本的存档」。玩家自己删掉这一位才解锁。只对改了这条之后的版本有效：更早的旧版本照旧会把新档备份成 `.bak`。

**原子写**（173）：`MetaSave.write` / `RunSave.write` / `GameSettings.save_to` 走 `AtomicFile.write`（`core/save/`）：写 `<file>.tmp` → 现有 `<file>` 改名成 `<file>.prev` → `.tmp` 改名成 `<file>`。
读不出来先试 `.prev`（报告 `prev_used`），再走备份从零。`.prev` 不算存档（`SaveSlots.exists` 不看），`remove` 连 `.prev` / `.tmp` 一起删，`backup` 让 `.prev` 跟着备份。

**内容对账**（173，作者问「存档经常会在版本升级后失效」）：版本链管「格式变了」，`SaveReconcile`（`core/save/save_reconcile.gd`）管「格式没变、内容变了」——
在版本链之后、`from_dict` 之前、字典层：只走归玩家的位置（局外 `warehouse / board`，一局 `board / storage / modules.node_storage / modules.safe / pending_loot / events.search_haul`；敌人棋盘和节点内容不算）。
每件道具按 **真名 → `IdAliases.ITEMS`（改名，写成新名）→ `IdAliases.RETIRED_ITEMS`（`refund` 折钱 / `replace` 换件 / `drop` 丢掉）** 查，哪都查不到的默认折钱（价值按 0）；
折钱、丢掉的把 `def` 清空、原地留壳（地上的 `spots` 与道具一一对应，不能错位），`ItemInstance.from_dict` 读到空 `def` 不告警地跳过。折的钱局外进 `funds`、一局进钱包。`IdAliases.STATE_KEYS` 统一改 `state` 键名。
**原位放不回的不再静默丢**：`GridInventory.from_dict(..., homeless_out)` / `Warehouse.from_dict(..., report, homeless_out)` 把它们交给持有方 ——
仓库按页序找空位、再临时加页（`Warehouse.rescue`）；带回的背包先在背包里找空位、再进仓库；一局的棋盘 / 保险箱 / 待拾取先本容器找空位、再落到地上（`RunState.rehome`，暂存区就是当前点的地）；都不行按价值折钱。
**一局作废前打捞**（待定 2 A）：版本升不上来、章节查不到时，`RunSave` 把棋盘 / 地上 / 保险箱的道具字典留在报告里，`GameFlow.continue_run` 交给 `MetaState.salvage` 放回仓库（包不带回，和撤离一样；钱包随这一局作废），再备份那一局。
每一件都记进 `SaveReport`（`refunded / rehomed / replaced / dropped / salvaged / prev_used`），写到 `user://slots/<n>/last_repair.json`；`GameFlow.repair_notice()` 读一次就删（这次进程里留着），读取存档屏和主菜单各说一句（`repair.*`）。**没有一次丢东西是静默的。**
**内容快照**：`tests/fixtures/content_snapshot.json`（`ContentSnapshot.capture`：每件道具的格数、尺寸、形状、是否包，标签 / 信仰 / 章节 / 敌人的 id 表）。
`tests/content/test_content_snapshot.gd` 拿它对现在的内容：删掉的道具要在改名表或退役表、改了形状的要登记 `IdAliases.RESHAPED`（同时看一眼敌人预设棋盘的 `at`）、消失的标签 / 信仰 / 章节 / 敌人要有改名或 `IdAliases.RETIRED` 记录，否则红；
补完表 `bash tools/snapshot_content.sh` 重生成（有没交代的改动它不写）。**改内容的 PR 要么同时更新快照并补表，要么过不去。**
**存档回归**：`tests/fixtures/saves/<日期>/{meta,run,expected}.json`（作者的真实存档，待定 3 A），每份读得回来、`dropped` 为空、折钱的和 `expected.json` 一致；`bash tools/check_saves.sh` 只读地查本机存档会被怎么对账。

**内容 id 改名表**（098）：`IdAliases`（`ITEMS / TAGS / FAITHS`，旧 → 新）是**内容层**的事，不进版本链。只在「按真名查不到」时问一次：
`ItemDatabase.get_def`、`TagRegistry.get_def`、`FaithPower.restore`（旧信仰的点数并进新池子）。现有两条来自 093 的合并改名（`violence → brute`、`sunfire → sun`，标签同前缀）。
测试守两条：表里的新 id 必须存在、旧 id 不许再被作者数据引用。

**存档位**（089）：`SaveSlots`（`core/settings/save_slots.gd`）管 `user://slots/<n>/`，一局存档与局外 meta 都按位存；`GameSettings.save_slot` 记当前位；
`GameFlow.slots / use_slot / profile_exists / continue_game / start_new_game / new_game_in / load_slot / delete_slot`；主菜单顺序 继续 → 读取存档（`Screen.SLOTS`）→ 新的游戏。老的单存档开游戏时搬进第 1 位。
读档之后接着走，和没存过的那份走同样的路结果一样（测试守着这条；新建道具的 uid 从存档里最大的接着编，那不算状态）。

---

### 7.3 局内技能（082，作者定）

角色的技能是构件 `RunSkill`（注册表 `RUN_SKILLS`）：**被动常驻**（`passive: Array[Effect]`，一局规则 / 掉落的效果，和 buff、难度同一套，开局编进 `RunContext`）+ **可选的主动一击**（子类给：`is_active` / `activate` / `arms_battle` + `prepare_battle`；
`uses` 次数、`cooldown_steps` 冷却由 `RunSkills` 记账）。三个构件：`passive`、`assault`（突击：立旗，下一场战斗先把对方的生命上限乘 1 − `hp_fraction`）、`evade`（躲避：`steps` 步内猎手不开打）。
两个新的一局规则效果：`free_losses`（输给节点敌人前 n 次不扣体力，`NodeEvents.losses_forgiven` 记已免几次，猎手与核心不免）、`stat_bonus`（战斗基线加成，`RunState.effective_baseline` 盖到角色基线上）。

- `RunSkills`（`run.skills`，没角色也有一份空的）：`can_use` / `use` / `on_step`（在猎手的回合之后减冷却与躲避）/ `prepare_battle`（`NodeEvents.before_battle` 回调，在 `BattleSim.run` 之前）；跟着存档走（`skills` 一节），读档回来先放 `skills_saved`，持有方按 id 找回角色时 `RunState.set_character` 接上。
- 主动技能只在地图屏用（作者：大地图移动时使用）；右栏一个技能一个按钮，不能用时灰掉并写原因。
- 三个初始角色（作者定，136 重做，同日修订）：**角色 = 初始面板 + 技能**（基线、初始包、负重上限 + 两个被动、一个主动），外加一条短板；没有身份这一层（作者：「科技不要跟角色绑定，角色的能力就是初始面板和可能的技能差异」）。科技全局通用，和角色被动在 `buff_context()` 里直接叠加。开局屏按 `RunSkill.is_active()` 分「被动 / 主动」行，面板行写生命、耐力、体力、负重、棋盘、开局钱（149）。
  安德烈乌斯：熟门熟路（`travel_discount`：`MapTravel.paid_steps` 数到 `free_step_every` 下一步不花行动点，跟存档）/ 溜得掉（逃跑、潜行、免一败）/ 脱身（`slip`：战前准备屏「溜走」→ `NodeEvents.skip_pending_battle`，点用过、无战利品、不扣体力，搜索遭遇收会话原因 `slipped`、不弹「被赶跑」，核心点不行；猎手事件屏多一项「脱身（必定逃掉）」，`SkillReady` 锁、`RunSkills.consume` 记账）。
  布鲁图斯：被动不往面板上加数；野地里长大（`rest_bonus`、`erosion_resist`）/ 坚韧（`RunSkill.rules`：低于三成生命一次性护甲，`CharacterDef.combat_rules` 编进玩家单位）/ 咬牙（`second_wind`：地图上回体力，满了不让用）。
  马库斯：军功（`battle_reward_mult`，`NodeEvents._pay_battle_reward` 乘、四舍五入）/ 操练（149 起是战斗规则：耐力掉到两成以下回一段，每场一次）/ 突击。`evade` 构件留着，没有角色带。占位的 `default` / `scout` 删了。

**角色差异落在棋盘与面板（149，作者定）**：三个人各占一轴，数都在 `characters/*.json`（占位，作者改）：

| | 安德烈乌斯 | 马库斯 | 布鲁图斯 |
|---|---|---|---|
| 棋盘 `board_size` | 7 × 6 | 8 × 6 | 9 × 6 |
| 生命 / 耐力 / 耐力回复 | 45 / 55 / 4 | 55 / 65 / 5 | 70 / 55 / 3 |
| 体力 `vitality_max` | 5 | 5 | 7 |
| 负重 `weight_capacity` | 40 | 48 | 56 |
| 开局钱 `starting_funds`（-1 = 经济规则的全局数） | 120 | 100 | 80 |

**科技有基数的按百分比**：筋骨（`stat_bonus` 的 `mode = MULT`）、耐久 / 扛重 / 行囊（`vitality_max_bonus` / `carry_capacity_bonus` / `starting_funds_bonus` 的 `percent`）。
`RunContext` 记 Σ百分数（`stat_mult`、`*_mult`），终值 = `roundi(角色的基数 ×（100 + Σ%）/ 100) + Σ加算`（`RunContext.scaled`，133 的先乘后加，乘算之间相加不相乘）；
战斗基线在 `RunState.effective_baseline` 先乘再加技能 / 科技的加算，最后加神坛的；体力的章节加成在最后加。计数类科技（幸运、侦察、细搜、讨价、不屈）不变。
**铁律**：科技与随身道具只做所有人都能做的事，角色只做别人做不到的事 —— 导入器拦「角色被动用的一局规则构件也出现在某个 `tech_*` 局外 buff 里」（`ContentImporter._check_not_in_techs`）。
所以科技「不屈」从免罚败仗（安德烈乌斯独占）改成 `loss_discount`：败仗少扣几点体力，最少扣一点。

## 8. M6 · 场景流

```
MainMenu → SetupScreen(挑一章、挑角色、从仓库往初始包里拖、种子) → MapScreen
                                                      ⇅ 叠层（地图与镜头留着）
              ┌───────────────────────────────────────┴────────────────────────────┐
         EventScreen（先过事件，063）→ BattleScreen（回放）→ ContainerScreen（战利品 / 搜索）    ShopScreen / RestScreen
                                                      ⇅
              ResultScreen（撤离 / 战败结算）→ MetaScreen（仓库与战绩）→ MainMenu
```

**状态机是纯逻辑的 `GameFlow`（`core/run/game_flow.gd`），导演 `GameDirector`（`ui/game/game_director.gd`）只是它的皮。**
flow 只说「现在该显示哪一屏、给它什么」（`screen_changed(screen, payload)`），不认识任何 Node；测试直接驱动它，一屏都不用画。
导演是 `ui/game/game.tscn` 的根（项目的主场景），持有 flow 与内容库，听信号换屏。**不是 autoload**：核心逻辑层没有全局状态（1 节），
一局的状态在 `flow.run`（`RunState`，7 节）里，跨局的在 `flow.meta`（`MetaState`，8.2）里。

**屏分两层。** 底屏（主菜单、开局、地图、结算、局外）互相替换；叠层（战前准备、战斗回放、战利品、搜索、商店、事件、休息）叠在地图上，
`add_child` / `queue_free` 手动管，**不用 `change_scene_to_file`** —— 地图和镜头都留着。
**叠层能最小化**（084，作者定）：搜索屏、战利品屏、商店屏的「收起」是 `GameFlow.hide_overlay()`，什么都不结束（会话还开着、没拿的战利品还在这个点上、地上不动），
导演只把那块叠层藏起来（`visible = false`、停 `process_mode`）；地图屏「回到这个点」`reopen_node()` 把同一块放回来。换了别的屏（走了一步、结算）藏着的才销毁。
没拿的战利品与地上的东西同一时机处理：**走出这个点**（`step_to` / `relocate` / `try_extract`）。159（作者定，所有地图）：没拿的**不再丢掉**，
`RunState._drop_pending_loot` 把待拾取倒进这个点的地上（包先倒空、再放空包），和地上原有的一样跟着点走、回来再拿；
开着的搜索走开时只落搜索屏里亮过的（`RunState.loot_seen` 接 `GameFlow.seen_loot`，关会话之前先记下没亮过的），没亮的算没搜到。
`discard_loot()` 只剩 BOSS 战利品屏的「收起 = 不要剩下的直接撤离」与「拿空了关屏」两条路。
**开打前先停**（084）：`NodeEvents.pause_before_battle` 开着时，节点战斗、事件里选开打、搜索遭遇都先记成 `pending_battle` 发 `battle_pending`，
流程停在战前准备屏（左边自己的棋盘与地上、右边对手的棋盘与读数，跟回放同侧，只有「开战」）；`start_battle()` 才真打。等着的一场跟存档、走不了、收不起、猎手不打扰。
直接驱动 `RunState` 的测试与批量工具不开这个开关，照旧同步打。每一屏是一个 `GameScreen`（`ui/game/game_screen.gd`）：
导演造它、给它 flow 与字体、`open(payload)`；屏只把 flow 的状态画出来、把玩家的动作转成 flow 的方法（1.2 命令进、信号出），不认识导演。

**flow 不自己长逻辑：能独立说清的规则抽成服务**（101 第 4 刀）。`GameFlow` 的本职是「现在该显示哪一屏」加「存盘」，
所以能脱离屏与存盘说清的规则都搬了出去，flow 只留一行转发（界面与测试的调用处一个都不用改）：

| 服务 | 管什么 | flow 还留着什么 |
|---|---|---|
| `Achievements`（`core/meta/achievements.gd`） | 有没有新成就、这个解锁开了什么、现在哪些道具锁着、规则卡看过没有。**纯逻辑**：看局外与内容算结果，不碰存盘、不碰转屏 | `_sync_achievements()` 把局外 / 内容 / 「全部解锁」开关同步过去，拿到结果决定要不要 `save_meta()` |
| `SaveSlots.open(n, items, rules)` | 切存档位的文件层：建目录、算两条路径、读局外，**读不出来先备份再从零开始**（098） | 谁是当前位、设置里记哪一位、这一局怎么办 |
| `MetaState`（已有的类，把账搬回去） | `take_board_to_stash` / `return_stash`（090 带回来的棋盘 ⇄ 开局屏那一栏）；092 的地上一键出售 224 撤了 | 结算屏与开局屏只管画，不再自己算 |

**不许漏接**（`tests/run/test_flow_wiring.gd`）：一局、节点事件与六个模块声明的每个 signal，在 `core/` 或 `ui/` 里都得有人接，
否则测试红。「发了没人听」的表现是某个屏永远不弹、某句提示永远不出现，而编译与别的测试都不会红 —— 这是加了信号忘接线时唯一会响的铃。
确实只给测试或将来留的写进白名单并写明原因（现在只有一条：`NodeEvents.shop_closed`，flow 走会话自己的 `closed`）。

**节点事件排成队。** 事件是同步发生的：`step_to` 一步之内可能连着来「打了一场 → 掉了东西 → 进账」，各自一个信号。flow 把它们排成队，
走完这一步按顺序一屏一屏给玩家看；叠层看完了 `resume()` 看下一个，队空了回地图；一局结束了（战败 / 撤离）最后一定是结算屏 ——
结束之后队里只有那一场的回放还值得看，其余（战利品、会话）跳过。搜索 / 商店会话结束由 flow 自己接着往下走（`session.ended` / `closed`），屏不必管。

```gdscript
class_name GameFlow extends RefCounted
enum Screen { MAIN_MENU, SETUP, MAP, BATTLE, LOOT, SEARCH, SHOP, EVENT, RESULT, META, SETTINGS, PREBATTLE, SLOTS, SAFE, ALTAR }   # SLOTS 089、SAFE 092、ALTAR 093
signal screen_changed(screen, payload)
signal run_changed(state)                    # 140：run_started / run_ended 没人接，删了
func to_main_menu() / new_run() / show_meta()
func begin(chapter, loadout, seed, from_warehouse, character, layout) -> RunState   # SETUP → MAP；老路给 loadout，角色路给 character + layout
func continue_run() -> bool / save() / save_and_quit()
func pick_spawn(id) / step_to(id) / extract()       # 走完 / 撤完看队里下一个
func resume() / take_loot(uid) / take_all_loot() / discard_loot()
func start_battle() / hide_overlay() / can_reopen() / reopen_node()   # 084：战前准备屏开战；叠层最小化与恢复
func finish_result()                                 # 进 meta（只一次）、存 meta、删这一局的存档 → META
static func load_chapters() / load_loadouts() / load_characters() / load_difficulties() / …   # 各内容种类各一个（097：待收口成一个内容库）
func grant_first_kit()                               # 仓库空的第一局发第一套（MetaRules.first_kit）
```

### 7.4 一局的模块：`RunState` 的扩展点（101 第 0 / 1 刀，作者定）

作者要的是「流程控制器将来能扩展、能加东西」。做法是把 069 已经验证过的 `RunMechanic` 升级成**一局的统一插件模型**：
本体功能（保险箱、将来的倒计时 / 神坛 / 合成……）和难度机制走同一条路。

```gdscript
@abstract class_name RunModule extends Resource
@abstract func id() -> StringName        # 存档里的键、run.module(id) 的 id；空 = 不进 modules 存档
func install(run: RunState) -> void      # 开局 / 读档各一次，必须幂等：造自己的状态、订阅信号、挂自己要被调用的能力
func to_dict() / restore(d)              # 自己的状态，进 run.to_dict()["modules"][id]
```

- **生命周期的钩子不写在基类里**：写了就得在 `RunState` 里逐个调，那又回到「每加一个玩法都要改 `RunState`」。
  模块在 `install` 里**订阅已有的信号**（`RunState.leaving` / `phase_changed`、`MapTravel.moved` / `waited`、`NodeEvents.*`），
  和侵蚀、猎手、信力一直以来的接法一样（1.2 命令进信号出）。101 新增一个 `RunState.leaving(node_id)`：要离开当前点了（走一步 / 被事件挪走，在真正动之前），
  「走开就……」的规则（保险箱关上，后面还有地上）都接它。
- **哪些模块装**，三层叠加（`RunState.install_modules`）：章节 `ChapterDef.modules`（没列就用 `RunModules.standard()`）+ 难度 `DifficultyDef.mechanics` + 跑起来之后 `run.install_module(m)`。
- **运行时输入**（不进存档的那些，比如保险箱几格来自 `MetaRules.safe_size`）走 `RunState.module_inputs`（id → 字典），模块在 `install` 里读 `run.module_input(id)`；
  `RunState` 不解释里面的内容（刀 2 会把它并进 `RunSetup`）。
- **存档**：`modules[id]`。读档先 `restore(d)` 分发、再 `install` —— 所以要内容库才能还原的东西（容器里的道具）在 `install` 里用 `run.items` 做。
  新加模块 = 新键、带默认值，不升版（098 的规矩）。
- **注册表**：`EffectRegistry.RUN_MODULES`（旧键名 `run_mechanic` 留作别名），导入器照旧按反射填参数。`RunMechanic` 现在是 `RunModule` 的子类，侵蚀 / 猎手一行没改。

**加一个玩法（天气、声望、商队）的全部工作**：`core/run/modules/xxx_module.gd` 一个文件 + 注册表一行 + 章节 JSON 里 `"modules": [{"type": "xxx", …}]` 一条 + 一个测试。
`RunState`、`GameFlow`、`NodeEvents` 零改动；界面要显示就订阅模块自己的信号。

第一个搬出来的样板是**保险箱**（`SafeModule`，092 的规则一条没变）：容器、锁没锁、`closed` 信号、存档、
「走开 = 关上」与「锁上了就不再开」的接线全在它自己身上，`RunState` 不再有一个 `safe` 字段。取它用 `SafeModule.of(run)`，没装就是 null（这一局没有保险箱）。

**第 1 刀：一局的六个子系统现在都是模块**（`core/run/modules/`，默认清单 `RunModules.standard()` 的顺序就是接线顺序）：

| 模块 | 带走的东西 | 自己接的信号 |
|---|---|---|
| `SafeModule`（092） | 容器、锁、`closed` | `RunState.leaving`；`safe_open` 挂在 `RunHooks`（7.5） |
| `NodeStorageModule`（087） | 哪个点上留着什么、`dropped` / `restored` | `leaving`（留下）、`arrived`（拿回） |
| `CraftingModule`（084 / 279 / 310 / 314） | 配方表、能不能合（`partner_ok`：拿起时标小锤、拖放判搭档）、预览与合成（`preview` / `fuse_items`：确认后合，成品落在被压那件的位置；棋盘、地上都算）、`done(detail)` | 无（由整理面板：拖到搭档上松手 → 确认窗调） |
| `BuffModule`（062） | 一局里拿到的 buff（`entries`、给 / 去 / 查 / 走表）、`buffs_changed` | `stepped`（任何花行动点的方式） |
| `AltarModule`（093 / 095） | 神坛开在哪、用过哪些点、仪式的账与改过的基线、献祭 / 特殊操作、信仰级效果（`perks`）、赐福、`noted` / `item_blessed` | `NodeEvents.altar_opened`、`leaving`（关）、`stepped`（赐福）、`MapTravel.moved`（踩点回调） |
| `CountdownModule`（092 / 094） | 倒计时上限 / 剩余、带入价值与超带罚步、关哪个撤离点、`notice` | `stepped`（归零就 `run.fail`） |
| `BeltModule`（147；160） | 腰带：随身技能 id → 个数（`stacks`，默认 3 种 + `RunContext.belt_slots_bonus`）、`use(id)`、`add(id, n)`、`used` | 无；`belt_use` / `belt_grant` 挂在 `RunHooks` |
| `WearModule`（148） | 不存东西（次数记在实例上） | `NodeEvents.battle_finished`（这一场 `fed_uids` 里的 −1，秒杀不扣） |

**腰带**（147，作者定；160 补充一改成**可堆叠的一次性技能**）：随身的东西不是道具 —— 内容种类 `belt_skills`（`BeltSkillDef extends BeltUse`：名字、说明、价格、`effects`），不进道具库，所以不进仓库、不进图鉴、不算负重、敌人不带、撤离作废。
腰带存「id → 个数」：一种占一格、同种叠一格不限个数，格数限的是种类数；用一个少一个，到零空出那格。`BeltUse` 写「什么时候能用」（地图 / 战前准备屏 / 都行）与效果（`BeltEffect`，第五个作用域 `EffectScope.BELT`，
`RunRegistry.BELT_EFFECTS`：`smoke_escape` 走脱身那条路 `skip_pending_battle`、`mend_vitality` 回体力）；先问每个效果的 `blocked_reason`，都能用才用。
四个来源：事件后果 `grant_belt`（hook `belt_grant`）、商店「随身」一排（`EconomyRules.belt_stock / belt_picks`）、科技 `tech_belt_grant`（推算进 `MetaState.belt_grants`，开局经模块输入）、章节 / 角色能力 / buff 的 `starting_belt`。
界面：`BeltSlots` 一排圆槽（图标 + 右下角数量，双击用一个，用不了在圆上方飘字），地图屏的 `belt` 组件默认锚右下角；背包面板里没有腰带；战前准备屏按钮列出能在那儿用的。
`GridInventory.only_tags / reject_tags / resize_cols`（147 加的）留着，腰带不再用。

**耐久**（148，作者定）：`ItemDef.wear: WearProfile`（满几次、前缀表、破碎前缀与卖价折扣），剩几次记在 `ItemInstance.state.charges`（新的一件满；老档没记按满算）。
**一件道具一个定义**，明亮 / 闪烁 / 黯淡 / 破碎是同一件的状态；名字看实例：`Names.of_item(inst)`（格子标签、悬浮窗、拖拽、回放名字表），只有定义的地方照旧 `Names.of(def)`。
破碎的卖价 `ItemValue.of_instance` 打折；开局带入（`layout_of / place_layout`）也带着 `state`。
**碎成别的**（208）：`WearProfile.broken_into`（三颗晶石写 `crystal_shards` 碎晶，导入器查得是 1 格的道具）。`WearModule` 扣到 0 就 `shatter`：原件摘下、碎晶放在原点那一格（朝向 0），
装载格空出来；原地换件不发 `placed`（信力不记、置入序号不变），原点放不下进地上，再不行原件放回。
老档里已经碎了的，读档时 `SaveReconcile._shatter` 换成碎晶（原点不动、状态清空、报告一条 replace）。

为此 `RunState` 一共多了三个**通用**生命周期信号（都不认识任何具体模块）与一个方法：

- `leaving(node_id)`：要离开当前点了（走一步 / 被事件挪走，**在真正动之前**）。
- `arrived(node_id, first_time)`：到了一个点，**在这个点的事发生之前**。
- `stepped(node_id, reason)`：花掉了行动点、这一步该发生的事都发生完了；`reason` 是 `&"step"` / `&"relocate"` / `&"wait"`。
- `fail(reason)`：这一局当场失败（会话关掉、没拿的战利品丢掉、排着的事清掉、阶段进战败）。倒计时归零用它。

留在 `RunState` 上的是**骨架**（地图、旅程、体力、钱、棋盘、地上、随机流、节点事件、阶段、战斗账）
加几样别处要在模块装上之前就用到的：`buff_defs` / `meta_buffs` / `active_buff_defs()` / `buff_context()`（开局那一刻算体力上限与开局钱，那时模块还没装）、
信仰本身（`FaithState` / `FaithPower`：谁激活、几阶、多少信力）。行数：1359 → 962。

#### 模块开关与暂停

**开关速查 / Module switch reference**

| ID | 中文 | English | 可局中暂停 / Can pause mid-run |
|---|---|---|---|
| `safe` | **撤离点托付**。托付的物品即使战败也能带回。 | **Extraction safekeeping**. Entrusted items return to base even on defeat. | 是 / Yes |
| `node_storage` | **节点地面暂存**。重访时找回留在该点的物品，撤离时不会自动带出。 | **Ground storage by node**. Items stay at that node for later visits and do not leave with you. | 是 / Yes |
| `crafting` | **局内合成**。按配方将两件物品合成一件，锻造另计。 | **In-run crafting**. Combine two items using a recipe. Forging is separate. | 是 / Yes |
| `altar` | **神坛与赐福**。控制献祭、赐福和神坛处理的信仰效果，信仰选择另管。 | **Altars and blessings**. Controls offerings, blessings and altar-based perks. Faith selection is separate. | 是 / Yes |
| `countdown` | **出征倒计时**。控制行动点耗尽判负和定时关闭撤离点，关闭后行动仍计步。 | **Run time limit**. Controls timeout defeat and timed exit closures. Actions still advance the clock when off. | 是 / Yes |
| `growth` | **自然生长**。道具随行动点生长、扎根，战斗胜利加点见 honor。 | **Natural growth**. Items grow and take root as actions pass. Victory points use honor. | 是 / Yes |
| `commission` | **局内委托**。记录本局委托进度，包括撤离点查验和交信。 | **Commission tracking**. Tracks commission progress, including inspections and letter deliveries at exits. | 是 / Yes |
| `meal` | **出征前用餐**。每到一个未访问过的节点，食堂餐的饱腹度减一，局内吃道具见 food。 | **Pre-run canteen meal**. Canteen satiety drops on first visits to new nodes. For edible items, see food. | 是 / Yes |
| `level` | **局内升级**。管理本局经验、升级选牌和祷告，局外科技另管。 | **In-run leveling**. Controls run XP, level-up card choices and prayers. Base research is separate. | 是 / Yes |
| `hunters` | **猎手追击**。控制难度配置的猎手生成、移动和遭遇，普通敌人另管。 | **Hunter encounters**. Controls hunter spawns, movement and encounters for this difficulty. Regular enemies are separate. | 是 / Yes |
| `erosion` | **地图侵蚀**。控制侵蚀扩散、预警和受侵蚀节点效果，出征时限见 countdown。 | **Map erosion**. Controls erosion spread, warnings and affected node effects. For the run limit, see countdown. | 是 / Yes |
| `wear` | **战后耐久消耗**。暂停时参战供给品不扣使用次数，已消耗的次数不返还。 | **Post-battle wear**. Items used to supply a battle keep their remaining charges while paused. Spent charges stay spent. | 是 / Yes |
| `honor` | **胜利军功**。暂停时胜利不再给军功牌加点，已有点数和阶级保留。 | **Victory honors**. Medals earn no points for victories while paused. Existing points and ranks remain. | 是 / Yes |
| `belt` | **腰带随身技能**。暂停时不能发放或使用腰带技能，已存次数保留。 | **Belt skills**. Pausing blocks skill grants and use while preserving stored charges. | 是 / Yes |
| `buff` | **地图增益**。暂停时地图增益失效且剩余步数冻结，局外加成另管。 | **Map buffs**. Pausing suspends map buffs and freezes their timers. Base bonuses are separate. | 是 / Yes |
| `food` | **局内进食**。暂停时不能吃道具，已吃食物的效果暂停、剩余步数冻结。 | **Eating during a run**. Pausing blocks eating and suspends food effects without consuming their remaining action points. | 是 / Yes |

**配置跟随 / Follow current settings**

开局和“继续游戏”都读取当前 `GameSettings.module_switches`。设置文件由各存档位共用。键为表中 ID，值用 JSON 布尔值。省略或 `true` 按章节与难度清单启用，不会给普通难度额外生成猎手。设为 `false` 时，未安装的模块跳过初始化，已安装的模块保留数据并暂停。单个值类型不正确时按关闭处理。

New and resumed runs use the current `module_switches` in the shared settings file. Omit a key or use `true` to follow the chapter and difficulty. Set it to `false` to skip a new module or freeze an existing one. Use booleans, not strings.

在游戏关闭时，可以只修改 `user://settings.json` 中的这个字段，保留其他设置。例如暂停猎手和侵蚀，继续计算行动时限。

```json
"module_switches": {"hunters": false, "erosion": false, "countdown": true}
```

```gdscript
# 保存到设置文件，同时切换当前局。返回 false 表示 ID 不受支持或设置保存失败。
var ok := flow.set_module_enabled(&"hunters", false)
print(flow.run.module_status(&"hunters"))
flow.set_module_enabled(&"hunters", true)

# 仅修改当前局。下次正式续玩重新读取共享设置。
flow.run.set_module_enabled(&"wear", false)
```

- **使用范围**。在两次操作之间切换。直接批量修改 `flow.module_switches` 后用 `flow.save_settings()` 持久化，新配置在下次开局或续玩应用。主菜单、基地及地图暂停菜单的设置页仅在 `DevGate.on()` 时显示「模块开关」。每项常显中英文说明，分开显示配置和本局运行状态。点击后立即生效并自动保存到所有存档共用的设置，保存失败则回滚。Esc 先返回常规设置。配置控制可用性，已经完成的交易、扣费和物品阶级不会回滚。开局没有吃的食堂餐不会在中途启用时免费补发。
- **暂停与恢复**。通过 `module(id)`、`of(run)` 或 `RunHooks` 取得当前可用能力。暂停期间返回空或默认值。存档、唯一物品检查和结算仍能访问保留的实例，已托付物品照常带回。猎手遭遇暂停时让出事件位置，仍在原地点时可以恢复，离开后按新位置重新判断。倒计时、侵蚀和猎手各自扣除暂停时长，不改共享时钟。
- **读档**。`GameFlow.continue_run()` 将设置传给主档和备用档。显式空表表示恢复章节与难度默认配置。底层 `RunSave.from_text`、`RunState.from_dict` 未传 `current_switches` 时给工具和回放保留原快照语义。旧档缺少计时字段时按兼容默认值恢复。未知模块数据保留。查询 `module_status` 可见 configured、enabled、can_pause 和原因 disabled、not_installed、paused。
- **扩展**。子类在 `install` 接信号和能力，信号处理、直接写入和效果入口须检查 `paused`。需要切换附加状态时实现 `pause_changed()`。用命名方法注册 hook，以便识别暂停的拥有者。测试至少覆盖同级模块继续运行、重复恢复只处理一次和存退往返。

### 7.5 一局的能力表 `RunHooks`（101 第 3 刀）

信号是「发生了什么」的出口；**反过来**那一半 ——「踩上保险箱点，还能开吗」「事件里选了撤离，撤得了吗」「要开打了，玩家的战斗单位是什么」——
以前是 `NodeEvents` 上十六个裸 `Callable` 字段加 `EventContext` 上七个，持有方逐个赋值：

```gdscript
events.player_spec = compile_player          # 谁接、签名是什么、没接会怎样，全靠注释说
events.safe_open = safe.is_open              # 接错一个参数的表现是运行时静默报错、断言成片消失
ctx.faith_tier = active_faith_tier           # 同一件事在两个地方各接一份
```

`RunHooks`（`core/run/run_hooks.gd`）把它们收成**带类型的方法**加一张名字登记表：

```gdscript
class_name RunHooks extends RefCounted
const NAMES := { &"player_spec": "RunState：…", &"safe_open": "SafeModule：…", … }   # 认得的名字 → 谁接
func register(name: StringName, fn: Callable) -> void      # 名字不在表里 → push_error，不会默默不生效
func has(name: StringName) -> bool                         # 这条有人接吗（用来决定走默认那条路）
func safe_open() -> bool                                   # 调用方拿到的一定是 bool；没人接就是写在这里的默认值
func player_spec() -> CombatantSpec …
```

- **谁接**：骨架（`RunState._wire_events`）接自己的十条（编译玩家、掉落上下文、一局的规则、buff 标签、段位、传送、撤离、信仰阶与 id、开打前改单位）；
  模块与机制在自己的 `install` 里接自己的（`SafeModule` 的 `safe_open`、`BuffModule` 的三条地图 buff、`AltarModule` 的 `bless_substitute`、`HunterSystem` 的迎战 / 逃跑）。
  **`NodeEvents` 与 `EventContext` 都不认识任何模块**，只认这张表 —— 这是 7.4 那条「加一个玩法不改 `RunState` / `NodeEvents`」的另一半。
- **默认值写在方法里**，所以沙盒、测试、没装那个模块的一局都能照常跑：没装保险箱 = `safe_open()` 为真（踩上去就开），没装神坛 = `bless_substitute()` 原样返回，
  没有猎手 = `bracket()` 为 -1。`NodeEvents.hooks` / `EventContext.hooks` 默认就是一份全默认的 `RunHooks.new()`。
- 加一条能力：`NAMES` 一行 + 一个带类型的方法。名字写错当场报错，这正是裸字段抓不到的那类错。
- 不进这张表的：`EventContext.erosion_depth`（那是节点自己从 `travel.erosion` 现接的，和一局的能力无关）。

---

### 7.6 负重（129，作者定）

作者：「增加负重系统，给道具设计重量（要符合它们的名称和占据空间），给不同角色设计不同的初始负重。增加可以提升负重上限的科技。设计多个递进的负重等级……」；补充：「不要直接降低伤害，可以降低耐力恢复、上限和急速」。

- **重量**：`ItemDef.weight`（0 = 按公式），`ItemWeight.of(def)`：写死的用写死的，否则格数 × 每格重（137 起：`heavy` 4、`metal` 3、`gem / stone` 2、`remedy / food / ammo / keepsake / sigil / treasure / relic` 半格一重、其余 1；先匹配的档生效）。名字说它沉或轻的写死在道具文件里（报告 129 附录 A、137 的重配表）。
- **负重** = 作战棋盘上每件的重量之和（161：包不算重，`ItemWeight` 对包返回 0）（`RunState.carry_weight`）；地上、保险箱、仓库不算。**上限** = `CharacterDef.weight_capacity`（安德烈乌斯 40 / 马库斯 48 / 布鲁图斯 56，137；0 = 不算负重）+ `RunContext.carry_capacity_bonus`（科技「扛重」，`carry_capacity_bonus` 构件）。全派生，不进存档。
- **分级**：`EncumbranceRules`（内容种类 `encumbrance_rules`，章节 `encumbrance_rules` 引用，自由模式用 `standard`，序章不开）。负重**严格大于**上限 × `over` 才到那一级：×1.2 吃力（急速 −10%、耐力回复 −10%），×1.6 超重（急速 −25%、耐力回复 −25%、耐力上限 −20%），×2.2 寸步难行（161 补充一按测算定）（超重的减益照旧 + 走一步行动点 ×2）。**不碰伤害**（导入时拦）。`regen_* / max_*` 的 `flat` 写的是基线比例，`combat_mods(level, baseline)` 折成真值进 `CompileInput.baseline_mods`；急速进 `input.mods`（每件参战道具）。
- **接线**：`RunState.compile_player` 并入减益；`BattlePassives` 列一条「负重：<级名>」；`RunState.refresh_encumbrance` 在棋盘变了、换了角色、开局 / 读档后重算，写 `MapTravel.action_cost_mult`，级数真变了发 `encumbrance_changed`。`MapTravel.cost_of(intent)` 是唯一的「这一步花几点」（`apply` 扣它、地图屏预览与日志读它），`wait()` 不乘。
- **界面**：背包读数一行「负重 w / c　级名」（超重警示色）、道具悬浮窗「重 n」、开局屏读数也算（地图顶栏负重小标 v5.62 删了，看背包窗的负重签）；术语「负重 / 吃力 / 超重 / 寸步难行」，百科「背包」类一页 `encumbrance`。


### 8.1 开局：角色、初始包、从仓库带入

**角色**（`CharacterDef`，`core/run/character_def.gd`，内容种类 `characters`，报告 067）定开一局时按角色变的那几样：战斗基线的覆盖项（没写的沿用 4.2 的默认）、
体力上限、棋盘尺寸、初始包、带入的件数 / 稀有度上限（-1 = 不限，作者：改成字段、默认不限）、**被动技能** `skills`（一局规则的效果构件，和局外 buff 同一套：
侦察 / 潜行 / 逃跑三个构件往 `RunContext` 加数，猎手系统读；主动技能以后走事件层，报告 072）。**没有搜索速度**（作者：搜索在战斗外、不是实时的）。
三个初始角色是作者定的安德烈乌斯 / 布鲁图斯 / 马库斯（7.3，082）；早期的占位 `default` / `scout` 已删。
255（v4.48）再加三样：**短板** `flaw`（一条 `RunSkill`，必填、不能是主动，和被动技能同一套构件，`CharacterDef.traits()` = 技能 + 短板，一局规则 / 掉落 / 战斗规则都按它编；三人各一条：马库斯「不懂药」`unschooled` 只截【药剂】标签的治疗一半（`BuffDef.heal_cut_tags`，`heal(..., source_tags)`，不碰每秒回血）、安德烈乌斯「身子薄」`thin_build` 护甲上限 ×0.8、布鲁图斯「回气慢」`short_wind` 耐力低于两成时每秒回复减半（`BuffDef.regen_cut / regen_cut_below`，`CombatantRuntime.regen_kept`））；**随身之物** `fixed_items`（`FixedItem`：id、origin、rot）—— `CharacterDef.shape_board` 开局（`RunState.start`）与开局屏重摆时钉上去：`ItemInstance.is_pinned`，自带底板（`GridInventory.is_covered` 算覆盖、`requires_bag` 也不要包），`is_locked` 恒真，包压不上去，悬浮窗按钮全灰（`ItemActions.pinned_guard`），拖不动（`DragLayer.refused_notice`），不能标不参战，不进开局屏摆盘（`RunState.layout_of`）、不算带入、撤离不带回（`RunResult.settle`）；**棋盘缺格** `board_mask`（格坐标，`set_blocked`；缺格不放包不放东西，画成透空，`BoardFrame.wrap` 的框沿轮廓走 `contour`：`BoardContour.pieces` 按美术 11:21 的拼件规则排直边 `edge_*` → 凹角 `inner_*` → 凸角 `outer_*`（格 60、框厚 20，按格边长缩放），图在 `assets/ui/board/mask/<name>.png`；整块矩形照旧九宫格）。导入器：棋盘最宽九格（`CHARACTER_BOARD_MAX_W`），缺格在盘内不重复、没有只对角相连的顶点（`BoardContour.pinch_points`，拼不出框），随身之物找得到 / 不是包 / 不是封印 / 在盘内 / 不压缺格 / 不互相重叠。

**开局屏**（161 拆成三页，右下角大号「返回 / 继续」）：一、选角色（角色卡：`StatSealPlate` 一排火漆属性牌（生命 / 耐力 / 耐力回复 / 体力，255），技能，初始包预览；179：三栏间距 36（255 选人页 B 起两栏坐木牌 `PANEL_HOME_PLAQUE`、棋盘栏不垫板），中栏撑满、棋盘栏按这个角色的棋盘宽贴右，负重上限 / 棋盘 / 开局金币是三块 `CapTile` 图标牌，技能「被动」小字 + 名字 22 粗体亮黄铜描边、说明 17（`CharacterDef.skill_entries`），不放角色说明与背包行；三页不再坐石板，整屏是 `setup/bg_hall` 背景画，没图纯色，`GameScreen._painted_screen`）；二、配道具（预设、这个角色的棋盘 —— 初始包已经摆好、地上、右边分页仓库（163），同一层拖拽）；三、选地图、规模、难度、种子，出发摘要。
**从仓库往包里拖，放得进的就是带的** —— 带入的真正限制是初始包的空间，没有第二套规则去数格子。拖上棋盘那一刻东西就离开了仓库；
出发时把棋盘记成 layout（一件一行：定义、落点、朝向），`RunState.start(..., character, layout)` 按它原样摆回一局的棋盘并存 meta；「回主菜单」放回仓库。
**包不能带入**：局外不收包（`MetaState.keeps`），仓库的格子把同一条规则接成准入回调（`GridInventory.accept_filter`），初始包拖不进去。
上限出发时查（`CharacterDef.carry_problem`），超了拦下说原因。读档只写角色 id，`GameFlow._adopt` 按 id 找回基线。

**仓库空的第一局**：`MetaRules.first_kit` 指一套开局装备，开局屏打开时仓库空着就把它的非包道具发进仓库（`GameFlow.grant_first_kit`）。
作者说正式游戏由新手教程关发第一套（第 8 阶段），这是那之前的配置占位。

`LoadoutDef`（`core/run/loadout_def.gd`，内容种类 `loadouts`）于是只剩两件事：第一套的清单，和没有角色定义时的老路（`begin(chapter, loadout, seed)`：
清单里的包先上棋盘，其余按顺序往包里放、放不下到地上，`RunState.give_kit`）。校验：每件得存在，至少一个包。现有三套占位。

### 8.2 结算与局外

`RunResult.settle(state)` 从结束了的一局里算一份账（只读）：撤离 = 棋盘上的全部（含包）按价值（6.4）计、剩多少钱；
地上的记成「遗落」只提一句（3.4：地上的道具 = 不存在）；战败 = 什么都没有。走了几步（179 前叫「行动点」）、踩过几个点、打赢 / 打输几场（`RunState.tally`，跟着存档）。

`MetaState`（`core/meta/meta_state.gd`）是跨局的状态（作者定的形态，058 第 4 / 6 / 7 条，报告 061）：

- **仓库分页**（163，作者定）：`Warehouse`（`core/meta/warehouse.gd`，`ItemContainer`）是一串一样大的格子页（每页 `MetaRules.warehouse_size`，10 × 8，不要求包），各页独立不共享空间；自动放按页序，读取 / 移除跨页，`owns(container)` 认自己的页；页数由科技「仓库扩建」推算（每级一页，满级七页），只删末尾的空页。存档逐页，老的单块档按页切。界面是 `WarehousePages`（左边竖排页签「一」「二」……，锁着的灰着带锁，拖着东西停在页签上 0.4 秒切页），结算屏、开局屏第二页、基地右半边共用。
- **撤离不直接进仓库。** 棋盘原样带回来（`MetaState.board`：一块和棋盘一样大、不要求包的格子，非包道具按原位置 —— 作者说的「包统一替换成最大的默认背景包」），
  玩家在结算屏 / 局外屏拖或**一键置入**（按栏位顺序逐件放，放不下就停在那一件提示）。没清空**不再拦**开新局（090，原 058 第 7 条的门撤了）：进开局屏时带回来的东西挪进屏中间的**地上**（记原位），拖上包 = 带上、拖进仓库 = 置入、留着的**出发就没了**（`GameFlow.begin` 清掉带回来的棋盘，不经开局屏的路一样）、回主菜单原样放回（视为没发生过移动；玩家自己拖进仓库的留在仓库）；仓库的东西进不了地上。局外屏只提示。
- **图鉴**（`codex`）：道具 id → 累计带出件数，同一次带出多件各计一次，点亮 = 计数 > 0（本来就幂等）；不代表物品被储存，将来的制作系统读它。
- **包只计图鉴**：什么能存进局外由 `MetaState.keeps(def)` 一处说了算（现在：不是包）。「包」只是当前的承载媒介，将来可能删掉，那时删这一个分支。
- **包架**（225，v3.84；作者 18:27 定甲 包架列表）：包是装备不是货，不占仓库格，住在 `MetaState.rack`（`BagRack`，`core/inventory/bag_rack.gd`，一个只收包的 `ItemStash`，`BagRack.holds(def)` = 是包、又不是 `keeps` 的信仰护符）。撤离时包跟着带回的棋盘回来（这时棋盘 `requires_bag`，包先铺）；`store_all` 先搬货、再把空包收进包架，垫着搬不走的货的包留在棋盘上；`discard_board` 货丢包不丢；`take_board_to_stash` 包不倒地、直接进包架（`pending` 记 `"rack": true`），`return_stash` 先把包铺回原位。开局屏：第一次选某个角色把它的 `starting_bags` 发进包架（`grant_starting_bags`，记在 `bag_grants`，每个存档位每个角色一次），重摆棋盘时从包架把初始包摆上来，双击 / 拖回即收；棋盘没包、包架也空、又没挑预设时军需官发一只粗麻袋（`SetupScreen.ensure_bag`，算「发的」：进不了包架，免得白拿去卖）。基地仓库页最左一列、出售页（双击卖一只，`GameFlow.sell_bag`）都挂包架；一键出售不碰包。存档 `bags`：包 id → 这几只的 uid（读回来逐字节一样；写只数的旧样子也认，删了的包 id 记警告），`bag_grants`。视图 `BagRackView`（`ui/inventory/bag_rack_view.gd`）：227 素框 `board/frame_plain(_dark)` + 格缝，一种一格，×n 角标 `notice/count_badge`（Cinzel），挂牌 `HeaderTag.hanging`（`notice/header_stone_hang`）；`DragLayer` 认它为落点（只收空包）。
- 钱、累计价值、几局几撤几败、最近几局。**保留规则只在 `absorb()` 一个方法里**（15 节第 4 项）：撤离 = 图鉴每件计一次、非包道具带回棋盘、钱全带出；战败 = 全失。
- 局外有自己的 uid 空间：每局的 uid 从 1 重编，进来时重新编号。
- **基地屏布局**（164，作者定；178 改；262 改）：三列 —— 左列竖排页签（178 起 仓库 / 出售 / 科技 / 图鉴 / 成就；262 起 仓库 / 后勤 / 科技 / 书架；262 §七 起 仓库 / 后勤 / 书架，科技并进书架第五格，「后勤」选中时底下滑出 集市 / 铁匠铺 / 出售 三颗分页小键；再点一次回「家」）与左下角「再来一局 / 回主菜单」；中列当前页（默认「家」：这一局、战绩；178：带回来的背包与一键置入 / 整理在「仓库」页，从结算屏带着没清空的背包回来就落这页），各页垫粗布；右半边分页仓库（木架框；178：图鉴 / 成就页收起、中列吃满），格子 `WarehousePages.cell_for` 按宽高取小、夹在 40 ～ 80，10 × 8 整块可见。整屏一层拖拽；双击右边仓库一件按当前页：仓库（178 前是家）→ 置入带回来的背包、出售 → 卖、科技 → 上交。「家」套件（`assets/ui/home/`：`bg_home` 背景、`btn_wood*` 木牌按钮 `BUTTON_HOME / BUTTON_HOME_PRIMARY`、`panel_cloth` 粗布 `PANEL_HOME_BOX`、`shelf` 木架 `PANEL_SHELF`；`tab_mark` 选中页签吊牌 10-31 作者删了）。
  139：开发开关、局外解锁、科技等级、最近几局收在 `DevDrawer`（`ui/game/dev_drawer.gd`）里 —— 右上角的箭头「◂ / ▸」点一下开、再点一下关，默认收起，开着时盖在右半边上、宽 420、自己竖向滚，状态不进设置。
  **格子大小是每块视图自己的**：`InventoryView.cell_px`（默认 `CELL` = 60），基地右半边与带回来的背包按 164 算；`DragLayer` 对着某块视图的落点、残影、整块判定读那块的 `cell_px`，跟手的残影按起拖那块的；`ScrollBox` 跟着 `cell_px_changed` 改尺寸。地图背包、战前、开局、地上、冷却覆盖层仍是 60。图鉴一行几个按宽度算（`codex_columns_for`），不横向滚。
  **棋盘格线（187 → 224 常开）**：作者 2026-10-21 15:19「所有棋盘都显示外框和格线」—— 187 的设置项（`GameSettings.show_grid`、`InventoryView.grid_shown` / `drag_hint`）删了，格线一律画：有外框图的棋盘画格缝（`seams`），仓库画 `InventoryView.ground`（`GROUND_WAREHOUSE`：棕底、浅格线在道具下面、外圈深色细边；`WarehousePages` 三处共用），其余是默认深底格。结算屏 / 基地的「带回来的背包」套 `board/frame_player` 素皮带框（`BoardFrame.box("player", false)`）加格缝。所有棋盘视图在 `InventoryView.GROUP`（点中一件时整组重画）。
  **道具图（201）**：`assets/items/<id>.png`（60 px / 格）与 `@2x/<id>.png`（160 px / 格），画布 = 形状 rot 0 的包围盒，格外透明；`assets/items/manifest.json` 列出有图的 id（`tools/sync_item_art.sh <美术导出目录>` 拷图、重写清单、导入）。`ItemPainter.art_available()` = 清单在不在，`art_of(def, cell_px)`（cell > 60 取 @2x，静态缓存），`draw_art(…, base)` 按 `art_transform`（转 k × 90° 顺时针、左上角偏移 (0,0)/(H,0)/(W,H)/(0,W) 格，和 `ItemShape` 同一套）画，没图返回 false、调用方照旧色块 + 名字。棋盘、包体、残影、收成排、地面、图鉴（没点亮压暗影）有图都画图不写名字；没亮的战利品剪影不用图（087）。地面轮廓（198 第二阶段）有图按透明通道。`tests/content/test_item_art_201.gd` 守尺寸、格外透明、旋转对位。
  **实例变体图（208）**：同一件道具按实例状态换图 —— `assets/items/<id>@<变体>.png`（与 `@2x/` 同名，画布同本图），清单 `variants: {id: [变体…]}`（`sync_item_art.sh` 按文件名里的 `@` 分拣，本图没收的变体不收）。
  `ItemPainter.variant_of(inst)`：耐久没满 `c<剩几次>`，207 生长到阶 `s<阶>`，都有耐久优先；`art_of(def, cell, variant)` 清单里有就取 `<id>@<变体>`（赐福版再找原件的），没有回落本图。
  `draw_art` 多一个 `variant` 参数：棋盘（道具与包）、拖拽中的道具、地面、收成排传；图鉴、剪影、顶替残影不传。
  **次数角标**：没有这一档的变体图时，棋盘在当前朝向最靠左下那一格画 max 个小点（亮 = 剩的，稀有度色；暗 = 用掉的），`charge_dots` 算位置、`draw_charges` 画；满的不画。和赐福印记（右下）错开。
  **赐福版（205）**：派生的赐福版不单画，`ItemPainter.art_id_of(def)` 清单里没有自己的 id 就退回原件（`blessed_of`）的图，以后放进清单的 `<原件>_<神>.png` 自动优先；`draw_art` 画完图在当前朝向脚印最右下那一格的右下角盖信仰印记（`mark_rect`，0.4 格、内缩 0.06 格、不随朝向转，`modulate` 同图），贴图 `mark_of(faith)` 取 `assets/items/marks/<神>.png`（24 px，`@2x/` 64 px），没有退回 HUD 徽记 `assets/ui/faith/<神>.png`；`sync_item_art.sh` 源目录有 `marks/` 一并拷、不进清单。手写的 `blessed_longbow` / `blessed_shield` 不是派生的，不盖印。`tests/ui/test_blessed_art_205.gd`。

一局结束时（`GameFlow._settle_run`，进结算屏之前）就 `absorb`、存 meta、删这一局的存档；结算屏拿到的已经是记完账的局外。
`MetaSave` 与 `RunSave` 同一套做法：`user://meta.json`，版本号 2（v1 是开发期的，作废），只写 id；仓库大小以存档里的为准（成长过的不该被规则缩回去）。
**buff**（059 第 3 条，062）：局外的与一局里的是同一套定义 `RunBuffDef`（内容种类 `run_buffs`：scope、时限步数、标记、`mods` / `rules` / `effects`），
效果树多了 `RunEffect` 分支（9.2），往 `RunContext` 里加数（体力上限、开局钱、多搜几次、商店价、幸运），各系统在对应的点读。
局外的由 `MetaState.active_buffs`（基地屏「调试台」抽屉里的开发开关，139）+ `MetaState.tech_buffs`（科技树给的，118）决定，`GameFlow.meta_buffs()` 合并去重，开局那一刻记进这一局；一局里的由事件后果给（`BuffModule.grant`，101 之后在模块里），
有时限的每走一步少一步，只带 `tags` 的就是标记，事件选项的条件查 `has_buff_tag`。

**局外科技**（110，作者定）：一张定义 `TechDef`（内容种类 `techs`：`effect` 是 `TechEffect` 构件，登记在 `RunRegistry.TECH_EFFECTS`；`tiers` 每级 `TechTier{funds, items}`）+ `MetaState` 里通用的 `tech_levels`（id → 级）与 `tech_deposits`（id → {道具 id → 已交件数}）。
第一条内容是**仓库扩建**（`warehouse_pages`，163：每级加一页，东西原地不动；原来是 `warehouse_rows` 每级 +3 行），6 级：前 3 级只要钱，第 4 级起要建材（钢锭 / 硬木板 / 铆钉盒，稀有度 2、标签 `supply`【建材】、无战斗规则、走掉落、商店 `shop_exclude_tags` 排除）。
规矩：**上交即消耗**（交一件从仓库移除、记一件，可跨多局分批，没有取回）；**钱在按【升级】时一次扣**；材料交齐且钱够才能升，升完清这一项的上交记录。逻辑全在 `TechService`（纯静态：`level / next_tier / needed / can_submit / submit / deposit / ready / upgrade / heal`），`GameFlow.submit_tech / upgrade_tech` 转发并存盘。
读档后 `TechService.heal` 让每项效果按等级自检（`TechEffect.heal`：仓库行数 < 基础 + 3 × 级数就补，只补不缩）。基地第五个页签「科技」（`ui/game/tech_panel.gd`）：左仓库格子，右每项一张卡（等级、钱、每种材料已交 / 需要、【升级】），双击或拖进「上交区」上交。
**科技树**（118，作者定，五项按推荐）：`TechDef` 加 `requires`（前置 id，**每项至少 1 级**才能点）、`column`（手写的列）、`description`（面板「效果」区的一句总述）。深度不写，按前置算（`TechService.depth_of`：根 0，其余 = 最深前置 + 1）；`TechService.prereqs_met / missing_prereqs / layout / cycle_members`，`ready` 多一个前置条件。导入器 `validate_techs`：前置不存在、成环报错；同列同深度撞位**只警告**（按 `order` 左右并排）。
两种新构件：`tech_run_buff`（`buffs[k−1]` = 第 k 级给的 `RunBuffDef`，`scope = META`，替换上一级那条，记进 `MetaState.tech_buffs`；导入器查条数 = 级数、buff 存在且是局外的）与 `tech_safe_size`（每级 `cols / rows` 进 `MetaState.safe_bonus`，`GameFlow.safe_size()` 加上）。两个新字段有默认值，不升存档版本；`heal` 把 `tech_buffs` 修成只留当前级那条、清掉不属于任何科技的，`safe_bonus` 按级数重算。`TechEffect.describe_level(k, buff_defs)` 给面板「现在 / 下一级」两行（buff 型的就是那条 buff 的 `summary()`）。

**科技派生值不入档**（120，作者定）：`tech_levels` 是唯一的进度事实，仓库行数、`safe_bonus`、`tech_buffs` 一律由它 + 科技定义推算（`TechEffect.derive(meta, level)` 幂等，`TechService.derive(meta, defs)`；升级、读档、新建空档、开发区改级数走同一条路），存档里去掉 `tech_buffs` / `safe_bonus`（不升版本）。读档顺序是**先读进度表、再算容量、最后装仓库**：`MetaState.from_dict(d, items, rules, tech_defs)` 在还空着的仓库上 derive，再 `GridInventory.from_dict(w, items, 算出的尺寸)` 放回物品 —— 原位越界 / 被占的先 `try_add` 找空位，还放不下就临时加行并告警，一件不丢。没传 `tech_defs` 时按存档里的尺寸建仓库（兜底）。
基地「科技」页（`ui/game/tech_panel.gd`）改成**左树右板**：左 `TechTreeView`（`ui/game/tech_tree_view.gd`，深度 0 在最下面往上长，按前置画线，两端都点亮是橙线；节点三种样子：已点亮橙底 / 可点亮亮边呼吸 / 锁住暗字，选中的加一圈前景色边；多级一个节点写 Lv n / m，单级写已点亮 / 未点亮）；右板从上到下 名称 → 效果（总述 + 现在 / 下一级）→ 费用（钱、材料已交 / 需要、锁住的写「需要先点亮：…」、满级写已满级）→【点亮】（单级）/【升级】（多级）。下面上交区 + 默认收起的仓库格子，**上交只给选中的节点**（110 的「谁要就给谁」去掉）。首批三列十个节点（后勤 / 体魄 / 探索，数值占位），科技给的十八条局外 buff 在基地右栏的开发开关里归「科技给的」分组。

**229（v3.82）现状**：科技页收起基地右半边的仓库、上交区删掉，上交只走说明板材料行的【交 k】。左树区 `TreeArea`（`tech_panel.gd` 内类）：羊皮底纸 `tech/tech_tree_hide`（936 × 700，放不下等比缩到九成），树放在离图边 `content_inset` 的双线框里居中；每列顶上一枚段头签 `HeaderTag`（`tech.col_<列>`），连线墨 / 朱红圆头。右边 320 宽羊皮说明板：铜名牌（名称 + 等级）→ 效果 → 账目行（名称｜数｜拥有 n｜【交 k】）→【点亮 / 升级】。树要装进羊皮内框：每列同深度最多并排两个，`test_tech_tree` 守着树宽 ≤ 792。
仓库视图都包进 `ScrollBox`（只竖向，最多约 10 行高）；`DragLayer.view_at` 用视图**当前**全局矩形与裁剪祖先的交集（`visible_rect`），滚走的部分不接落点。
仓库「整理」（`GridTidy`）改成**先同类再大小**：种类序是代码常量 `KIND_ORDER`（武器 → 盾 / 防具 / 插件 → 信仰 → 药剂 / 食物 → 弹药 / 工具 / 试剂 → 材料 / 零件 / 宝石 → 珍宝 / 其他，取第一个命中的标签）。

仓库里的东西能**带进下一局**（开局屏勾上；`GameFlow.begin(..., from_warehouse)` 从仓库拿走、立刻存 meta —— 撤离了它们回来、死了就是真没了，
这就是搜打撤的循环）；卖掉、局外货币怎么花还没定。撤离前有一道确认（地图屏）：付多少钱、棋盘上多少件会背出去、地上多少件带不出去（3.4 的提示，不是挽留）。

### 8.3 M6 分三步

| 步 | 做什么 | 状态 |
|---|---|---|
| M6-1 骨架 | `GameFlow`、`LoadoutDef` 走管线、`RunResult` / `MetaState` / `MetaSave`、导演与全部屏的最小版、主场景换成正式游戏 | 完成（055） |
| M6-2 搜刮界面 | 6.2 的渐进揭示（剪影 → 逐件揭示、快速搜索）、从战利品容器拖到棋盘 / 地上、搜索点的收获同一套 | 完成（056） |
| M6-3 打磨 | 撤离确认与遗落提示、仓库里的东西带进下一局、商店屏的道具行、局外屏「再来一局」、截图验收 | 完成（057） |

---

### 8.4 进阶难度：机制清单（069 / 070）

作者：像杀戮尖塔的进阶，但不只提升数值，要加入机制。于是一档难度是一份**清单**（`DifficultyDef`，内容种类 `difficulties`）：
开哪些机制（`RunMechanic` 构件，各带参数，登记在 `EffectRegistry.RUN_MODULES`；101 之后它是 `RunModule` 的一种，见 7.4）、顺带哪些数值修饰（`RunEffect` / `LootEffect`，和局外 buff 同一套构件，
`RunState.buff_context()` 一起算）。机制自己把自己接进一局（`install(run)`：侵蚀接 `MapTravel.erosion`，猎手接 `RunState.hunters`），
开局与读档各调一次，必须幂等；`RunState` 不认识任何具体机制（装的入口是 `install_modules`，7.4）。**没有难度定义 = 普通 = 现在的一切。**
难度是局外解锁的特殊选项：`requires_unlock` 指一个解锁 id，`MetaState.unlocks` 记着（占位开关在局外屏，将来是成长系统），开局屏只列能选的。
侵蚀由此改口：不是每一局都有，是某档难度开的机制；`ErosionMechanic` 的本体在 075（5.7）。
`ChapterDef.difficulty`（这一章本身多难）与进阶难度是两回事。侵蚀本体见 5.7（075）。

### 8.5 猎手：伪 PVP（069 / 071）

作者：地图上出现移动的单位，不和节点互动，距离够近就主动靠近并攻击（或远离，多种行动逻辑），强度按探索度实时变、胜率对参考玩家调到 50%。
落地为难度清单里的一个机制 `HunterMechanic`（几个、第几步出现、出现距离、度量）+ 内容种类 `hunters`（`HunterDef`，一个等级一份：可视性、感知、速度、开打距离、
领地半径、行动逻辑构件、战败结果档、掉落倍数、逃跑、敌人池与强度规则）。`HunterSystem` 挂在 `run.hunters`：玩家每走一步**在进点之前**动一回合（134）——
出现（离玩家与彼此最远）→ 每个按行动逻辑在自己领地里走几小步（不进别人的领地）→ 进感知范围提示一次 → 够得着就**开打前先过事件屏**
（合成的 `EventDef`「迎战 / 逃跑」，登记在 `NodeEvents.extra_defs`，`pending` 多一个 `hunter` 字段跟存档）。玩家正忙时不打扰，空下来 `poke_hunters` 再问。
**猎手战插在进点的事件队列前面**（134，作者：「猎手战不是节点，而是特殊类型的事件」）：`MapTravel.arrival_gate` 是进点前的闸门 —— 人已经挪到点上、步数花了、惩罚结算了，
这个点的事发生之前 `RunState._arrival_gate` 先过猎手的回合；有猎手够得着就**挂起这次进点**（`MapTravel.held`，跟存档），点不标走过、事不发生、`moved` 不发。
那一场了结之后（赢了 / 逃掉了 / 输了但是击退档）玩家空下来 `poke_hunters` → `resume_arrival` 接着进（`finish_arrival`：点的事发生、首访才记）；
输给驱逐档 `LossExpel` 取消进点（`cancel_arrival`）并退回上一步 —— 这个点视为没进，信力只记步数不记首访，再走过去事照常发生。走回走过的点、事件挪人（`relocate`）走同一套；
正忙时才被追上（`poke_hunters` 那条路）这个点已经进过了，驱逐只退位置。
迎战：**按玩家当时的段位定档**（段位只看步数：难度里猎手机制的 `bracket_steps` 划段，猎手定义的 `strength_by_bracket` 每段几档；表空退回探索度的强度规则，074）从猎手专属池（`enemy_pools/hunters`，占位）现造敌人（`EnemyPlacer`），打赢它死、掉落率乘 `drop_mult`；打输执行**这只猎手生成时选定的那一档**的后果构件
（扣体力 / 没事 / 必杀 / 消失 / 退走并歇 / 驱逐 / 赶回上一个点并驻守）。**战败结果档**（134）：`HunterLossOption`（`id`、名字、`weight`、`outcomes`）；`HunterDef.loss_options` 列可能的档，
`loss_pick`（构件，`RunRegistry.HUNTER_LOSS_PICKS`：`random` 按权重 / `fixed` 固定第几档，null = 随机）在 `spawn()` 时选一档，档名记在 `Hunter.loss_id` 跟存档；
至少写一档（140 起旧的 `loss_outcomes` 导入时报错；v3 → v4 迁移把旧存档的 `"default"` 档名清掉、按第一档，挂着的没档名的猎手遭遇丢掉）。被感知之后，地图上悬停那个点与开打前的事件屏都写「输了会怎样」。逃跑按成功率掷，没逃掉扣体力照打。距离度量 `MapMetric`：`steps` 或 `absolute`（地图屏注入按环距归一的坐标）。
随机数走 `RunRNG` 的 `hunters` 流。`RunContext` 多三个字段（侦察距离、感知倍率、逃跑加成），角色的被动技能（072）、局外 buff、难度修饰都能往里加数。
**校准**（073）：正式游戏每走一步记一份玩家配置（`CalibrationRecorder` → `user://calibration/snapshots.jsonl`），`tools/build_dummies.gd` 按难度的段位表分段（或固定段长）、每段挑离平均读数最近的真实配置当木桩，
`tools/bench_hunters.gd` 让木桩对猎手池里每一档打几百场，打印胜率并排「猎手表里这一段的档 / 最接近 50% 的哪一档」—— 工具只做统计，作者对着表改强度规则。数值等系统完整后多场测试。
**平衡方法第一批**（242）：`ArchetypeBuilder`（`tools/build_archetypes.gd`）在没有真实快照时造**流派木桩**——五路（`burst` / `rapid` / `bleed` / 盾 / 防具）× 难度Ⅲ的段位（0 / 5 / 10 / 20 步）× 三个种子；段 k 按池的第 k 档掷件数、取稀有度上限，挑道具走敌人的 `EnemyPlacer.choose_items`（流派 = 这一路的标签，防御两路补一件武器），摆进开局棋盘（marcus 的 8 × 6 与开局包，后两段多一个皮包；一件哪个包都装不下就添一个装得下的，长边 4 的用长条包并排铺满它的外框），写 `data/authoring/calibration/archetypes.json`（073 格式，键 `流派/段/种子`；`dummies.json` 留给真实木桩）。
`BalanceMatrix`（`tools/bench_matrix.gd`）是 `HunterBench` 的推广：木桩按（流派, 段）分组 × 池的每一档，每格 N 场（默认 300，均摊给几个种子；第 i 场的敌人与随机源只看种子、档、i，五路同格打同一串敌人），时限与加时按 `standard` 节点规则；写 `docs/reports/balance/<日期>-<池>.md`：胜率、平均时长、赢时余血、同段五路极差四张表 + 单调性检查，表头带参数与 git 短哈希。只打印不改数。
`CalibrationRecorder.record_run(result, run)`：`_settle_run` 记完账后往 `user://calibration/runs.jsonl` 追加一行（`RunResult.to_dict()` + `version` + `character` + `difficulty`）；快照也带 `version`（`application/config/version`，现为 0.1.0；导出预设的 `product_version` 0.1.0.0，Windows 要四段）。
设置「老手」区的「导出平衡数据」（`DataExport`，玩家版也有）：`ZIPPacker` 把 `user://calibration/` 与 `user://battle_logs/` 打成 `背包搜打撤-数据-<日期>.zip` 放桌面（取不到放 user:// 并打开文件夹）。

### 8.6 序章与章节的门（083）

序章 `prologue` 是一张手写的预设图（`data/maps/prologue.json`，布局 `line`）：生 → 搜 → 战 → 搜 → 精 → 撤，敌人、收获、教程事件全写在节点内容里，没有敌人池。
`ChapterDef` 多了开局屏的门：`order`、`requires_unlock` / `grants_unlock`（局外解锁 id；撤离成功时 `GameFlow._settle_run` → `MetaState.grant_unlock`）、`characters`（能选的角色）、`allow_carry_in`。
`GameFlow.available_chapters()` 按解锁过滤、按 order 排，一章都列不出来就全列；`characters_for(chapter)`。开局屏按它们列，章节换了角色重排、仓库栏按 `allow_carry_in` 隐藏。
**114：序章之后只有自由模式**：三张序章（`prologue` → `prologue_2` → `prologue_3`）通关后开 `free_mode`（原 `chapter_01`，`IdAliases.CHAPTERS` 让老存档还认得），随机环形图、过开局屏；开局屏左栏标题是「模式」。
节点内容里的搜索覆盖（`SearchSession` 读）：`search_max` / `search_min`（搜够才能走）/ `search_curve` / `search_finds`（第 k 次固定收获）/ `encounter`（写死的遭遇）。`has_item` 条件多了 `tag`。事件屏上能整理背包（选项页「整理背包（B）」，收起重画选项）。

### 8.7 地图屏的读数组件与布局文件（150，作者定）

地图屏顶上的读数不再是拼成一行的标签：每种读数是一个组件 `HudWidget`（`ui/hud/`，`PanelContainer`，主题变体 `PanelHud` / `LabelHud` / `LabelHudLarge`），
自己给一行字（`text_of`，空串 = 现在不显示）、自己订阅数据源的信号（`watch`），有大小两档（14 / 34 号）。登记表 `HudWidgets.KINDS`：
`countdown`（颜色与边框随剩余变，121 的两处特例从地图屏搬进这里）、`action_points`、`distances`（撤离 / 休息 / 核心三个距离一件）、`vitality`、`wallet`、
`ground_count`、`encumbrance`（轻装不显示）、`faith`（停上去开悬浮窗）、`buffs`、`erosion`。新加一种 = 一个子类 + 登记一行。
（v5.62：默认藏着的 `distances` 与 `encumbrance` 两件删了，脚本、登记行与文字键一起；旧布局文件里读到这两个 id 静默丢掉，`HudLayout.RETIRED`。）

**摆法**是一份布局（`HudLayout`）：每件 `{id, anchor, offset, line, tier, visible}`，九宫锚点 + 偏移；锚点与偏移相同的几件是一组，组里按 `line` 分行（同行横排），
整组按锚点对齐，没内容的行收起来。`HudHost` 是铺在地图那一块上、不接鼠标的一层：造组件、摆放、窗口变了重排，每件登记进地上层（128）。
地图屏把地图往下让出 `top_inset()`（顶上那几组的底），所以默认布局下画面和以前一样：倒计时顶上居中一行大字，读数一排在它下面。

**文件**：`user://ui_layouts/<屏>.json` → `res://data/authoring/ui_layouts/<屏>.json` → 代码里的默认（`HudLayout.default_for`）。
不走内容管线：这份文件是游戏自己写的，存了立刻生效；读的时候校验 id、锚点、档位、偏移，坏文件整份不用、回默认并在日志里说一句。
**摆读数**：地图屏右栏顶上的调试台抽屉（139 的 `DevDrawer`）里开关。开着时组件显示虚线框与 id、藏着的半透明露出来；拖完松手归最近的锚点、偏移吸附 8 像素网格、自成一组；
右键切显隐，滚轮切大小档。「保存布局」开发版写仓库里那份（作者提交），导出版写 user；「重置」删掉存的那份、回默认。暂时只做地图屏，也不给玩家。

**补充（150 补 1 ～ 补 4，作者定）**：
- 组件 = 屏上任何一块能单独摆的东西，不只是读数。原来右栏里的东西都成了组件，右栏没了：
  - `dev_drawer`（调试台箭头）、`status`（提示行）、`bag_button`、`reopen_button`、`extract_button`、`skills`、`menu_button`、`routes`、`log`。
  - 它们都是 `HudPartWidget`：控件归屏幕，屏幕的 `hud_part(id)` 给出，组件只是挂着。
  - 组件被换掉前（`release`）把控件还给屏幕藏着的架子（`hud_shelve`），所以日志藏起来时照样在记。
  - 列表空了，组件就藏起来；摆读数时组件上盖一层把手接鼠标，按钮不再吃点击。
- `belt`：腰带组件（160 起是一排圆槽 `BeltSlots`，默认锚右下角 `HudLayout.BELT_OFFSET`，布局版本 3）。
  - 没有拖拽（随身技能不是道具）；双击一个圆用一个，走 `GameFlow.use_belt`。
  - 这一局没有腰带模块就空着。
- 默认布局把这些按原来的顺序竖排在右上（`HudLayout.COLUMN`），日志贴右下（166 起改成顶端栏，见下）。
- 锚在右边的（`top_right` / `right` / `bottom_right`）算「右边那一条」：
  - 先按整块摆，占多宽就是 `right_inset()`，地图往左让这么多。
  - 其余的在剩下那块里对齐，所以顶上那排读数仍在地图正上方居中。
  - `top_inset()` 不算右边那一条。
- 调试模式 `GameSettings.debug_mode`：默认开；读的地方一律走 `debug_on()` = `DevGate.on() and debug_mode`，玩家包（导出版）里恒为假（186）。
  - 开关在设置页和基地调试台里，地图调试台头部写着现在的状态。
  - 布局项多一个 `debug_only`；文件里没写，就按默认布局里这件的值（只有日志是）。
  - 关着时宿主不造这些组件，也不占地上；从暂停菜单的设置回来，地图屏照新值重摆（`apply_debug_mode`）。
- `vitality` 画成心：上限几点几颗，前「当前」颗红（`UiPalette.HP`），其余黑（`HEART_LOST`）。
  - 一行最多 10 颗，多了折行；大小两档。
  - 停上去的提示仍是「体力 当前/上限」。

**166（作者定）：顶端栏、图标按钮、图例**：
- 读数层顶上横一条顶端栏：组件 `hud_bar`（`PanelHudBar` 变体，底图 `assets/ui/hud/bar.png`），它本身也是布局里的一件，藏起来就退回老的九宫顶边。
  - 布局多三个锚点 `bar_left / bar_center / bar_right`（`HudLayout.BAR_ANCHORS`），栏槽里的件不用偏移，一槽一组，组里照样按 `line` 分行；栏高 = 最高的那组 + 上下留白，至少 `HudHost.BAR_HEIGHT`（64）。
  - 默认：左槽第一行体力 / 货币 / 信仰（200% 档），第二行负重（v5.62 删了）/ 增益 / 侵蚀（小字）；中槽倒计时（大档）；右槽 `HudLayout.BAR_RIGHT` = 背包、放大镜、技能、调试台箭头。左下路线与图例（`legend`），右下腰带。布局版本 4，旧文件回默认。
  - 摆读数时松在栏里 = 按横向三等分进左 / 中 / 右槽。
- `extract_button`、`menu_button`、`log`、`ground_count` 不再是组件：撤离只在撤离点的事件里选；日志、「地上 N 件」和提示行都在调试台里（调试台 `dock` 在栏下面，悬浮盖着地图，不再挤地图的右边）。
- 地图满幅：`MapView` 铺满整屏，`content_inset`（宿主的 `content_inset()`：上 = 栏与顶上几组的底，下 = 左下 / 右下几组的顶）只影响居中、适配与聚焦用的安全区，剩下不到一半就退回整块。
- `IconButton`（`ui/widgets/`）：48 × 48，图 `assets/ui/hud/icon_<id>.png`，缺图写字；悬浮窗「名字（快捷键）+ 一句说明」；右上快捷键小字、右下次数角标。背包 B、放大镜 N、主动技能 `skill_<id>`（角标 = 这一局还能用几次）。
- 货币只写数字，左边一枚金币（`HudIcon`，`assets/ui/hud/coin.png`）；信仰有就一枚图标（`assets/ui/faith/<id>.png`）+「Lv.n　当前 / 下一级」，缺图退回老的字，没信仰留一个空槽。
- 图例只列这张图上有的节点类型（揭开了的随机点按揭开的算），顺序按 `MapNodeStyle.STYLES`，名字是 `MapNodeStyle.NAMES` 的短名，图标与地图上那枚一样。
- 166 补充一：角色的主动技能对玩家藏着（`RunSkills.ACTIVE_HIDDEN`）—— 右槽的 `skills` 默认不显示（摆读数右键还能放出来验技能），战前屏不建「溜走」，开局屏与百科只列被动；记账与代码都留着，日后翻这一处。
- 自动存档：`GameFlow.step_to` 人到了新点、事件还没给玩家看就存一次；看完叠层回到地图（`_flush` 最后）再存一次。暂停菜单只留「回主菜单」（照旧先存）。

**186（作者定）：调试台只在开发包、玩家看的「提示行」**：
- `DevGate.on()`（`core/dev_gate.gd`）= 不是导出版，或导出时带 `dev` 特性（200：`export_presets.cfg` 两个预设 —— 「玩家版」release、无 `dev`、不出控制台包装器、不打包 `tests/ addons/godot_ai/ docs/`；「开发版」debug + `dev`；`tools/export.bat` 一次导两个）（测试可设 `force_player`）。`BattleArchive.default_on()`、`GameSettings.debug_on()` 都读它。
  - 玩家包里不造：地图的调试台箭头与抽屉（`HudWidgets.DEV_ONLY`）、基地的调试台、设置的「调试」节与「节点浮窗预览」。
  - 地图屏的 `_status` / `_log` 照样造、照样记（不进树），开发提示行写原因。
- 提示行 `notice`（`ui/hud/widgets/notice_widget.gd`）：锚 `top`、偏移 `HudLayout.NOTICE_OFFSET`，在顶端栏下面、和倒计时同一条中线；布局版本 7。
  - 没底板（`PanelBare`），字按地图纸的深浅取色、外加一圈纸色描边；来一句 3 秒 + 0.4 秒淡出，要紧的 5 秒、红字；最多两行，第三句挤掉最老的；同一句只重置时间。
  - 入口：`HudHost.notice(text, urgent)`；地图屏 `say(text)` / `warn(text)`。拒绝原因（`MapTravel.refused(intent, why, code)` 按 `code` 选话）、撤离被拒、倒计时只剩几步、撤离点关闭、侵蚀、动静、保险箱、到了撤离点、负重变级走它，句子都在 `UiText` 的 `notice.*` 键里，不写点号与内部原因。

### 8.8 叠层的石板框、换屏、光标（157）

叠层屏（事件、战前、回放、容器、商店、保险箱、神坛、休息、百科）都走 `GameScreen._centered_panel()`：它造一块 `OverlayFrame`（`ui/widgets/`），
顶上标题条（左标题、右槽）+ 内容区，返回内容区给各屏；标题写 `_frame_title(text)`。外观是主题变体 `PanelOverlay`：`UiTheme.asset_root`（默认 `res://assets/ui/`）
下有石板两张图（`slab_body` + `slab_edge`，157 补充三）就是一整块石板（边距与标题条高读 `slab_edge.json`）—— 换皮只换图。悬浮窗（`HoverTip`）同理走 `PanelTooltip`（170 起是深底 `tip/tooltip_dark.png`，原来的纸 `tooltip_paper.png` 退了）。
宝箱屏整屏铺背景，不套框。
**铜面板三屏**（战前准备、战斗回放、战利品 / 搜索，UI替换美术 bronze3，v3.79）走 `GameScreen._bronze_panel()` = `OverlayFrame.new(margin, true)`：`bronze/panel_bronze` 九宫（边 83、TILE_FIT，内容从 40 起）、tone dark、没有标题条。
三屏的棋盘都套 `BoardFrame`（`ui/widgets/board_frame.gd`，`frame_<kind>_dark.png`：内垫深色半透明，格缝 `BoardFrame.dark_seams()`）；属性签用 `StatsStrip.use_inlay`（战利品屏 152 宽嵌槽、战前屏窄嵌槽两排：自己 生命 / 耐力 / 耗气 / DPS / 负重，敌人把负重换成特殊能力，免疫写在特殊能力签的悬浮窗）。
战前屏两列中间是 `PrebattleLane`（刻线 + 铜钉，双剑铜章压在面板正中；157 的天平拿掉了）。回放的 `BattleView.bronze`：斗技场图 cover 顶对齐铺满、高按内容，`CombatantPanel.bronze` 画美术条（火漆 + 槽 + 九宫填充 + 护甲盖在生命上）和状态小标的嵌槽，不画「▸ 武器名」那行。

换屏：导演加叠层时 0.15 秒、换底屏时 0.2 秒从透明淡入（撤叠层直接撤）；`GameSettings.ui_fades` 关掉，测试与截图工具用 `GameDirector.fades_allowed` 关掉。
**深浅字色（每块底都要标深浅）**：浅底配墨色字、深底配浅色字。面板变体的深浅登记在 `UiTheme.PANEL_TONES`（新加面板变体必须登记，测试看全）；
用了美术图的底（`UiTheme.PANEL_ART`：石板框、悬浮窗的纸）以图旁 json 的 `"tone": "dark" | "light"` 为准（美术交图必须写，测试看）。
`UiTheme.panel()` / `OverlayFrame` / `HudWidget` 按 `tone_of(变体)` 调 `apply_tone`：浅底挂一份只填字色的小主题（标签墨 `#2E2219`、暗色字褐墨 `#5A4433`、
警示 `#9A5A22`，富文本默认墨），里面的字都继承；深底不挂（用全局的浅色字）。按钮自带底，不跟着变。

**字色模板**（169，作者定「固定在亮色背景下指用暗色字体，在暗色背景下指用亮色字体」）：`data/authoring/ui/text_colors.json` 给每个颜色名写两版 ——
`styles`（样式码 `TextTemplate.STYLE_NAMES` + `term` 术语 + `crit` 暴击）、`rarity`（六档）、`damage`（`damage_types/` 里每一种），每条 `{"dark", "light"}`；深版就是原来的代码常量，
浅版由作者挑（暗褐、赭、深蓝一路，不再出现亮橙）。`UiPalette.load_text_colors()` 读（可重入）；缺一条、读不成、文件不在 = 整份不用，回代码默认（深版常量、浅版 `ink_color` 压），问题记在 `text_color_problems`。
取色一个入口：`UiPalette.style_color / rarity_color / damage_color / resource_color(…, tone)`，BBCode 走 `UiPalette.toned(bbcode, tone)`（颜色名按模板取版；浅底上写死的十六进制先查「深版 → 浅版」，已是浅版不动，别的 `ink_color` 兜底）。
**底的深浅由容器说**：`apply_tone` 同时把 `tone` 记在这块底的元数据上，`UiTheme.tone_at(节点)` 往上找第一个带它的祖先（没有 = 深）。`UiTheme.rich_block` 把原始 BBCode 记在 `raw` 元数据、进树时按 `tone_at` 重算，之后换字走 `UiTheme.set_rich`；
`UiTheme.label` 覆写过语义色（生命红、治疗绿……）的标签进树时也按底换版。换底后 `UiTheme.refresh_tones(root)` 重算。调用点不再自己过 `ink_bbcode`（留着当 `toned` 的转发）。
`UiTheme.INK / INK_SOFT / INK_WARN` 读模板 `fg / dim / warn` 的浅版（`*_DEFAULT` 常量是缺文件时的默认）。棋盘格上的道具名有自己的深底，照旧用 `ItemPainter.RARITY_COLORS`。
校验 `TextColorCheck`（`tools/check_content.gd` 调）：两版都在、浅版对纸 `PAPER` ≥ 4.5 算错；深版对 `UiPalette.PANEL` 不够与内容里写死的 `{c:#…}` 只列警告。启动器「配色」页（`ui/palette_preview/`）深浅两列列全部样字与对比度，F5 重读。
现在悬浮窗（主窗与关键词子窗）是深底（170）；石板是浅底。

**石板**（157 补充三，作者定「每个界面（框）在一块完整的石板上显示」，取代原来平铺满屏的石砖墙）：**一屏一块石板，板即框**。
- `SlabStyle`（`ui/widgets/`）是一个两层画的 StyleBox：下层板身 `slab_body.png` 平铺（`AXIS_STRETCH_MODE_TILE`，纹不随框大小拉花，往里缩 json `body_inset`，凿口外透出底下），上层板边 `slab_edge.png` 九宫格（中心透明：手凿轮廓、受光棱、投影、顶上一道刻线）。`UiTheme.slab_box()` 两张图都在才造，否则 null；`UiTheme.slab(c)` 把一块面板挂成石板（`PanelOverlay` 变体 + 按石板深浅挂字色）。没用「两个 Panel 子底」的写法：一个 StyleBox 画两层，凡是挂 `PanelOverlay` / `PanelHudBar` 的都自动是石板，容器排版也不受子底影响。
- 叠层屏：`OverlayFrame` 就是石板；标题字刻在板顶刻线上方（标题条高 json `title_height`，`_art_box` 的顶内边距只留到标题条上沿，`TITLE_LINE_GAP` 6 给刻线）。板外是半透明暗罩（`GameScreen.OVERLAY_SHADE` 0.6），底下的地图压暗透出。
- 底屏（主菜单、设置、存档位、结算；开局三页 179 起改成背景画 + 凹槽板，不走石板）：`GameScreen._slab_screen()` 造一块居中的大石板（宽高各 `SLAB_SHARE` 九成），返回板里的内容区；板外是纯色底（`_backdrop`，091 的底色设置照旧管它）。基地（164）有自己的家底、地图屏（166）是满幅纸底，都不走石板。
- 板里的分区是刻进去的凹槽：`PanelDark` / `PanelLine` / `PanelHud` 都用 `inset.png` 九宫格，**内边距照旧按变体默认值**（`_art_box(name, false, content)`），换皮不改排版。
- 顶端栏（166 `hud_bar`）是一条独立的长石板：同一张板身 + 专用的长条板边 `slab_bar.png`（贴屏幕顶、没有标题刻线、底下一道投影；`slab_box(..., edge_art = ART_SLAB_BAR)`）。`body_inset` 可写一个数或 `[左, 上, 右, 下]`（栏顶边不缩）。作者 2026-10-13「凹槽没有和石板位置对齐，考虑增加顶端栏纵向面积」：`HudHost.BAR_HEIGHT` 64 → 88，栏里的组在板边的上下内边距（8 / 26）之间居中，底下的投影不算板面；栏高 = max(88, 最高一组 + 上下内边距)。
- 退掉：`bg_stone`、`panel_stone`、`panel_inset`、`panel_hud`、`frame_stone`、`hud/bar`；`UiTheme.dress_backdrop / backdrop_art / backdrop_tint / tint_backdrop` 删了，地图视图没底图时就是底色。

**名牌**（157 补充二，作者定「没图也先留框」）：`Nameplate` 是 `PanelNameplate` 底（`nameplate_bronze.png`，2026-10-17 起铜质狗牌，单层九宫格、深底亮字），左边 64×64 肖像位、右边 32×32 徽记位都是 `PortraitSlot`
（`ui/widgets/`）—— 框永远在（`portrait_frame.png` 画在位子外扩 json `inset` 处，不占排版），有肖像填图、没有放 `portrait_empty.png` 剪影（再没有就自己画）。
**回放**（157 补充一）：正式游戏的 `BattleView` 不建逐条文字播报（`show_ticker` 默认假，回放浏览器与战斗沙盒设真；沙盒 v5.61 退役），空出来的高度给棋盘；`BOARD_SCALE` 0.5 → 1.0。

**地图底图**（作者定：每章一张手绘地图，风格各不同）：`ChapterDef.map_skin`（默认 `ruins`）→ `assets/maps/<id>.png` + json（`tone`）。`MapView.skin` 设了就钉在画布上（192：json `safe_area` = 美术留给路网的淡色椭圆的外接矩形，`MapSkin.paper_rect` 把它等比放大到盖住画布、中心对齐，
底图 / 装饰层 / 纸影和路网同一个变换一起缩放平移；画布外平铺桌面 `map/desk`；缩放下限 `zoom_min()` = 整张纸刚好装进安全区，拖动时纸边不越过安全区中心线；开局第三页预览按入局 zoom0 画同一张纸）画在路网底下；浅纸上前景 / 暗色字取字色模板的浅版（`UiPalette.for_tone`，169）。现配：序章一遗迹、序章二北方林地、序章三诅咒之地深处（深）、自由模式帝国营地。

光标：`UiCursor.apply(skin)` 启动时（和设置里换材质时）按 `GameSettings.cursor_skin` 从 `cursors/<材质>/` 取图换上（铠甲手套秘银 / 铁 / 皮革，默认秘银，热点 (2, 2)）；拖拽层拿起是「拖动」、对准了按 `DragLayer.drop_ok_at` 切「可放 / 不可放」、放下还原。

**窗口与分辨率**（172，作者定「市面主流的几种」，待定全按推荐）：设计视口仍是 1600×1000、`canvas_items + expand`，换档只换**窗口**大小，界面按高度等比缩放；窗口不可拖改（`window/size/resizable=false`）。`GameSettings.window_mode`（`windowed` / `fullscreen`，全屏 = 无边框铺满桌面）与 `resolution`（`[宽, 高]`，只认 `GameSettings.RESOLUTIONS`：16:9 的 1280×720 / 1600×900 / 1920×1080 / 2560×1440 / 3840×2160，16:10 的 1280×800 / 1920×1200 / 2560×1600；超宽屏不列；ZERO = 没定过）。`WindowSetup.apply`（`ui/window_setup.gd`）导演启动时套到窗口上并居中，headless 不碰窗口；首次启动窗口模式，按屏幕挑「宽高都 ≤ 屏幕九成」里最大的一档（小屏放宽到整屏，再小随屏幕）并存盘；存的那档比现在的屏大（换了显示器）这次临时按屏挑、不改设置。设置屏最上面一节「显示」（主菜单与 Esc 暂停菜单是同一屏）：窗口 / 全屏两个按钮，分辨率按比例分行、只列放得进屏幕的档，全屏时整块灰掉并注「全屏按桌面分辨率」；改了当场套用并存盘。F11 = 动作 `toggle_fullscreen`（`InputKeys.ACTIONS`，可改键），导演切模式后 `call_group(GameDirector.DISPLAY_GROUP, "refresh_display")` 让打开着的设置屏跟上。

### 8.9 静态教程遮罩（166）

`CoachOverlay`（`ui/widgets/`）：整屏一层阴影（吞掉所有点击），目标周围挖洞（包围盒外扩 `HOLE_PAD` 8，洞边一圈高光），一只手绘箭头（`assets/ui/coach/arrow.png`，图朝右按方向转）从洞外指过来，箭尾一块羊皮纸（`PanelTooltip`）写说明。点任意处 / 按任意键下一步，最后一步收掉、发 `finished`。

- 步骤是数据：`data/authoring/coach/<id>.json` = `{"id", "steps": [{"target": 读数部件 id, "text"}]}`，`CoachOverlay.problems` 校验目标是登记过的部件、写了字。目标位置每一步现问（地图屏给 `HudHost.rect_of`），所以玩家挪了读数，教程跟着走。
- 章节写 `coaches.map`（`ChapterDef`），序章一 = `prologue_map`（体力、货币、背包、放大镜四步）。地图第一次露出来（没有事件 / 规则卡 / 暂停压着、屏在地图上）时放一次，放过记进 `MetaState.coach_seen`（跟着存档位）；调试台有「重放教程」。
- 战斗屏（166 补充二）：章节写 `coaches.battle`（序章一 = `prologue_battle`，时间轴 / 播放 / 倍速 / 跳过 / buff 行 / 继续六步），目标是 `BattleView.COACH_TARGETS`，位置走 `BattleView.control_rect`（「继续」由战斗屏 `add_coach_target` 登记）。要放时战斗屏一开就 `BattleView.hold()`，叠层淡入完了放，收掉 `release()` 按原状态接着放；同记 `coach_seen`，地图屏调试台「重放战斗教程」把那条删掉。`CoachOverlay.problems(steps, known_ids)` 按屏分开认目标。

### 8.10 字体（168）

游戏自带三款 OFL 字体，`assets/fonts/` 里是**按文案裁过字的子集**（原始字体不入库）：正文 / 读数 / 按钮是思源宋体 Regular（Noto Serif CJK SC，主题默认字体；170 定稿换掉了 168 的霞鹜文楷），富文本 `[b]` 是思源宋体 Bold，标题（`LabelTitle`，名牌也用它）与叠层标题条（`LabelOverlayTitle`）是朱雀仿宋，大标题（`LabelDisplay` 40 号：主菜单游戏名、开局第三页与开场事件的章节名、宝箱屏说明）是马善政。

- `UiPalette.cjk_font / cjk_font_bold / title_font / display_font` 都是 `FontVariation`：正文后备系统字体，仿宋后备思源宋体 Bold，马善政后备仿宋 —— 缺字不出方块；文件不在退回后备。编辑器、沙盒直接拿 `cjk_font()` 的跟着换。
- 裁字：`tools/font_charset.py` 扫 data / ui / core / tools 的文案写 `assets/fonts/charset.txt`，`tools/subset_fonts.sh` 按它裁四个子集（要 fonttools）。三款都没有保留字体名，子集照原名（168 时文楷要改名 PackSDC Kai，换掉后这一步删了）。
- 兜底：`FontCoverage`（`tools/font_coverage.gd`）查文案用到的字都在字集里、用到的汉字正文子集都有；`tools/check_content.gd` 与 `tests/ui/test_fonts_168.gd` 都跑它，红了就重裁。

### 8.11 音频（204）

- **自动加载 `Audio`**（`ui/audio.gd`，类名 `AudioHub`）：运行时 `AudioServer.add_bus` 造 `SFX` / `Music` 两条总线送 Master，8 个 `AudioStreamPlayer` 轮用。别处只调静态的 `AudioHub.play(cue)` / `AudioHub.apply(settings)` / `AudioHub.music(track)`：`--script` 跑的测试主脚本先于自动加载编译，直接写 `Audio` 编译不过。
- **cue 表** `data/authoring/audio/cues.json`（手写，直接读，不走内容管线、不进快照）：cue 名 `组.名` → `files`（相对 `res://assets/audio/`，多个随机挑、连续两次不挑同一个）、`volume_db`、`pitch_var`、`cooldown`（默认 0.04 s）。`music.json` = 曲名 → `file`、`volume_db`（先空）。读和校字段的是 `core/audio/cue_table.gd`（`CueTable`，RefCounted，不认识 ui）。不在表里的 cue 静默，记进 `AudioHub.missing`。
- **按钮音一处钩子**：`Audio` 接 `SceneTree.node_added`，凡 `BaseButton` 进树就接它的 `pressed`（松开时发，拖出去不响），播按钮 meta `sfx`（默认 `ui.press`，空串 = 不响）。要专属声就在造按钮的地方 `set_meta("sfx", &"…")`，不加新钩子。
- **开 / 关窗**：`GameDirector._switch_screen` 叠层新造 / 恢复 = `ui.open`，收起、回底屏撤叠层 = `ui.close`，叠层换叠层只响开（`_drop_overlay(silent)`）；`FloatingWindow` 进树开、出树关。底屏换底屏不响。
- **音量**：`GameSettings.sfx_volume`（0.8）/ `music_volume`（0.6），0～1 线性，0 = 静音。导演 `_ready` 与设置屏「声音」一节（音效一行，− / + 一步 10%）套用；音乐那行等第一首曲子再露出来。
- **素材**：`assets/audio/sfx/*.ogg`（Vorbis、单声道、不循环）+ `assets/audio/CREDITS.md`（每个文件的来源、作者、许可）。`tools/sync_audio.sh <美术目录> [--variant v1]` 拷文件和 CREDITS、导入一次（给了 `--variant` 就把 `ogg/<cue>_v1.ogg` 拷成 `sfx/<cue>.ogg`；定稿目录已是最终名，整体拷），cue 表手填。测试 `tests/ui/test_audio_204.gd` / `test_audio_206.gd` 看 `AudioHub.recent`（最近 32 个 cue），`clock_override` 拨钟。
- **别名与限频（206）**：表里一条只写 `{"alias": "<真名>"}` = 别名（不许带别的字段、不许指向别名、指向的必须在表里，违者报错并去掉）；`cue()` 先解别名，冷却、限频、`recent` 都按真名记。`max_per_sec`（默认 0 = 不限）：一秒滑动窗口里同一个 cue 到了上限就静默丢掉，给高倍速回放的洪水兜底。
- **第二批挂点（206）**：拿起 / 放下按材质分三类（`core/audio/sfx_material.gd`：重 / 金属 / 宝石 / 石 → `metal`，皮 / 木 / 骨 / 陶 → `leather`，其余 `cloth`，包按皮）。
  - `DragLayer`：上手（含被顶出来自动上手）`bag.pick.*`，放进棋盘 `bag.place.*`，放不下退回 `bag.invalid`（Esc / 右键取消不响），旋转 `bag.rotate`，顶出一批 `bag.bump`。
  - `GroundLayer.advance_landing`：一帧落稳几件只响一声，有一件沉（`land_profile.sink`）就 `bag.land.heavy`，否则 `light`。
  - `LootView`：逐张揭开 `loot.flip.r<稀有度>`，翻完（至少亮过一张）`loot.flip_done`，快速搜索只响翻完。`ContainerScreen.take_all` 搬走了才响 `loot.take_all`（火漆按钮 meta `sfx` 空串，不叠 `ui.press`）。
  - `BattleView._sfx(cue)` 一个门：`_suppress_popups`（跳转）时全不响；`speed() ≥ 4` 只放行开场、暴击、反应、倒下、胜负。开场 `BATTLE_START` 响 `battle.start`（号角）；命中 `battle.hit.<伤害类型>`（吸血 / 反伤别名到物理），暴击叠在命中上，格挡减了伤 `battle.block`，护甲由正到 0 `battle.armor_break`，反应 `battle.reaction.<id>`（十个反应别名到四声），buff 首层按 `is_debuff` 响 `buff_down` / `buff_up`，倒下 `battle.fall`，收尾 `result_cue`（玩家一方赢 win、输 lose、平局不响）。

## 9. 套装与跨域效果

> **已实现、暂无内容**（140 登记，见 [status.md](status.md)）：本节的套装、道具跨域效果、包体加成、敌人 `loadout` 代码与测试都在，数据里还没有一份；第一份内容待流派 / 掉落设计需要时再写。

**套装是由道具触发的独立系统，不是编译期的一步。**

道具身上显示的套装信息**纯粹是 UI 提示**（按激活状态做暗／亮切换），不参与任何结算。
真正的效果写在套装定义上，由背包层持续维护激活状态。

### 9.1 激活发生在背包层，不是战斗层

物品一拖进棋盘，[SetTracker] 立刻重新计数；达到档位即激活，并发出
`activation_changed` 供 UI 实时刷新。**不必等到进入战斗**。

这不只是为了 UI 及时。更要紧的是：套装效果的作用域**超出战斗** ——
「提升战胜后的战利品掉落」根本不在编译期能处理的范围内。

```
拖入／取出棋盘
      │ GridInventory.changed
      ▼
SetTracker.recount()  →  activation_changed  →  UI 暗／亮切换
      │
      │ effects_in_scope(scope)
      ├──► BattleCompiler   取 combat：属性加成与规则
      └──► 掉落系统（M4）    取 loot：额外掉落、稀有度偏移
```

**只数棋盘上的。** 地上的物品不参战，也不该凑套装，与 3.4 的参战规则一致。
**包不算部件** —— 它是承载物，即便标了 `set_id` 也不计入。

### 9.2 一棵效果树，道具与套装共用

早先套装效果（`SetEffect`）与战斗效果（`Effect`）是两棵独立的树，结果是同一个概念存在两遍，
而且战利品效果被锁死在套装上 —— 「这把刀让敌人多掉一件东西」这种完全合理的单件道具
反而写不出来。现在统一成一棵，**按作用域分支**：

```gdscript
@abstract
class_name Effect extends Resource
@abstract func scope() -> StringName        ## EffectScope.COMBAT / LOOT / MAP
func describe() -> String                   ## 给 UI 与编辑器的一行说明
```

```
Effect
  CombatEffect   战斗内，【依赖扳机】       DealDamage / ApplyStatus / RemoveStatus / ChangeResource
  LootEffect     战利品，激活即生效         RarityBias / CategoryBias / ExtraRolls / DropOwnedChance
  MapEffect      地图，占位（M3 再填）
  RunEffect      一局的规则，激活即生效     VitalityMaxBonus / StartingFundsBonus / ExtraSearches / ShopPriceMult / LuckBonus（062，buff 携带）
```

基类**只声明作用域，不声明执行方法**。各分支的调用签名本就不同
（战斗要 `RuleContext`，掉落要 `LootContext`），强行统一只会得到一个没人能用的签名。

| 分支 | 何时生效 | 由谁调用 |
|---|---|---|
| `CombatEffect` | 扳机命中且消耗付清后 | `RuleEngine` |
| `LootEffect` | 进入战利品计算阶段，**只要处于激活状态** | M4 掉落系统 |
| `MapEffect` | 待定 | M3 地图系统 |
| `RunEffect` | 一局在对应的点算 `RunContext` 时（开局、开搜索、开商店、掷掉落），**只要 buff 激活** | `RunState` / `NodeEvents`（062） |

**只有战斗这一支依赖扳机。** 掉落效果不需要时机 —— 它没有「什么时候发生」可言，
掉落计算阶段本身就是它的时机。硬给它配一个 `Trigger` 只会多出一个永远填 `Always` 的字段。

#### 道具与套装是两个入口，不是两套词汇

```gdscript
class_name ItemDef extends Resource
@export var effects: Array[Effect]     ## 道具自带的跨域效果
@export var combat: CombatProfile      ## 战斗规则（含扳机）走这里
```

道具自带的跨域效果**不需要凑套装，在棋盘上就算激活**；套装的那份要满足件数门槛。
两者最终汇入同一个查询：

```gdscript
tracker.effects_in_scope(EffectScope.LOOT)   # 道具的 + 已激活套装的
```

各系统只查自己那一档，彼此不需要认识对方。**新增一个作用域 = 加一个 `Effect` 子树 +
对应系统去查询**，不改基类，也不动其他系统。

#### 伤害类型不绑定乘区

`DealDamage.damage_type`（`physical` / `fire` / …）与乘区分类（133 已取消）
（`EMPOWER` / `SHARP` / `ELEMENT` / …）是**两个正交的维度**，刻意不做映射。

绑在一起看似省事，但立刻会写不出「强化影响全部伤害」这种最常见的加成 ——
那是一个乘区作用于所有类型。反过来，「火焰抗性」是按类型减伤，与乘区无关。
让内容作者各填各的，比替他们建立一个总要开后门的对应表更诚实。

`damage_type` 的唯一用处是给伤害事件打标签，供 `OnDamage` 和未来的抗性系统筛选。

### 9.3 数据形态

```gdscript
class_name ItemSetDef extends Resource
@export var id: StringName
@export var display_name: String
@export var count_mode: CountMode          ## INSTANCES / DISTINCT_DEFS
@export var tiers: Array[SetTier]          ## 按 pieces 升序

class_name SetTier extends Resource
@export var pieces: int                    ## 达到几件时生效
@export var mods: Array[StatModifier]      ## 编译期属性修饰，按物品施加
@export var rules: Array[AbilityRule]      ## 战斗规则（需要扳机）
@export var effects: Array[Effect]         ## 非战斗作用域，激活即生效
```

**三个列表分开，而不是并成一个 `Array[Effect]`**，是因为它们的生命周期确实不同：
`mods` 在编译期一次性并入、`rules` 由扳机驱动、`effects` 在别的系统的别的阶段被查询。
并成一个列表后消费方还是得按类型分拣，只是把分拣从编辑期挪到了运行时。

`ItemDef.set_id` 只是归属标记 —— 道具上记载的套装信息是**纯 UI 提示**
（可暗／亮切换显示是否激活），真正的激活由 9.1 的计数决定。

| `count_mode` | 语义 |
|---|---|
| `INSTANCES` | 每件实例算一件（带两把同样的剑 = 2 件） |
| `DISTINCT_DEFS` | 同一定义只算一次（逼玩家集齐不同部件） |

档位**累加**而非互斥：4 件套同时享有 2 件档与 4 件档。想要互斥就把高档数值写成增量，
不为此增加机制。

### 9.4 战斗作用域的并入

编译器**不认识 `SetTracker`，也不自己数件数** —— 计数与激活是背包层的事，
物品一拖进棋盘就已经算好了（UI 要实时显示暗／亮）。它只接收两份筛好的列表：

```gdscript
BattleCompiler.compile(board, base_hp, tracker.combat_mods(), tracker.combat_rules())
```

- `mods` 按物品施加，作用于棋盘上的**全部**参战物品
- `rules` 挂到 `CombatantSpec.set_rules`，**不属于任何物品**，来源 uid 为 0，
  取属性时退回单位级

**战斗效果不从 `effects_in_scope()` 出。** 它需要扳机，因此只能以 `AbilityRule` 的形式
存在；那个查询返回的是「激活即生效」的那一类。

**想改单位级属性（生命上限之类）不要写在 `mods` 里** —— mods 是按物品施加的，
逐件放大再求和不等于整体放大。改用一条
`OnBattleStart + Always + ApplyStatus(某 buff)` 的规则，让 buff 去改单位属性。

### 9.5 单位级属性的聚合规则

单位级属性表由各物品属性求和而来，但**乘法单位元类属性不能跨物品累加**：
haste 每件都是 1.0，逐件相加会得出「N 件物品 = N 倍速度」。

判据是 `BattleStats.default_base(key) != 0` —— 有非零单位元的属性跳过累加。
同理，这类属性在缺席时返回自己的单位元而不是调用方传的 fallback，
否则漏传一处就会把速度当成 0，冷却随之被放大上万倍。

---

## 10. 内容制作管线

道具是本作内容量最大的部分，必须能**不写代码**地增删改。本节定义从制作到入库的整条路径。

### 10.1 两层：作者数据与引擎资产

```
data/authoring/items/*.json         道具源数据
data/authoring/buffs/*.json         增益源数据
data/authoring/sets/*.json          套装源数据
data/authoring/loadouts/*.json      开局装备（8.1：第一套的清单、老路）
data/authoring/characters/*.json    角色（8.1）：基线覆盖、体力、棋盘、初始包、带入上限
data/authoring/difficulties/*.json  进阶难度（8.4）：机制清单 + 数值修饰 + 解锁要求
data/authoring/run_buffs/*.json     buff：局外的 / 一局里的（8.2、9.2）
data/authoring/events/*.json        事件：文字、选项、条件与后果（6.5 事件层）
data/authoring/enemies/*.json       敌人（6.0）
data/authoring/enemy_pools/*.json   敌人池（6.0）
data/authoring/hunters/*.json       猎手（8.5）：一个等级一份
data/authoring/drop_rules/*.json    掉落规则（6.1）
data/authoring/node_rules/*.json    节点规则（6.2 / 6.5）
data/authoring/economy_rules/*.json 经济规则（6.6）
data/authoring/meta_rules/*.json    局外规则：仓库多大、第一套（8.2 / 8.1）
data/authoring/chapters/*.json      章节（5.3）
        │  tools/check_content.gd    JSON ⇄ .tres 一致（100；test.sh 每次跑）
        │  tools/import_content.gd   校验 + 生成（顺序：tags → damage_types → run_buffs → faiths → items → loadouts → characters → difficulties → events → enemies → enemy_pools → hunters → drop_rules → node_rules → economy_rules → meta_rules → chapters）
        │  tools/normalize_content.gd 把作者数据重写成导出器的格式（导入 → 导出 → 不同就写回）
        ▼
data/items/*.tres   data/buffs/*.tres   data/sets/*.tres   data/run_buffs/*.tres   data/loadouts/*.tres   data/characters/*.tres   data/difficulties/*.tres   data/events/*.tres
data/enemies/*.tres data/enemy_pools/*.tres   data/hunters/*.tres   data/drop_rules/*.tres   data/node_rules/*.tres   data/economy_rules/*.tres   data/meta_rules/*.tres   data/chapters/*.tres
```

目录常量只在 `ContentPaths` 一处：种类 → [作者数据目录, 资产目录]，`ORDER` 就是导入顺序（后者按 id 引用前者）。

**源数据用 JSON 而不是直接编辑 `.tres`**：`.tres` 的数组与子资源字面量手写极易出错，
且改动的 diff 不可读；JSON 可以人写、可以脚本批量生成、评审时看得懂。

`.tres` 是生成物，但**仍然入库** —— 否则每次 clone 都要先跑一遍导入才能打开工程。
导入器需具备幂等性：源数据未改时重复运行不产生 diff。

**两份必须一致，有人守着**（100 第 1 步）：`ContentCheck`（`core/authoring/content_check.gd`）把每种内容的 `.tres` 用
`ContentExporter` 倒成字典，和磁盘上的 JSON **深比较**（字典字段的键顺序、int / float 不算差异）；
JSON 有资产没有 = 没跑导入，资产有 JSON 没有 = 孤儿资产（游戏会把它当内容用），对不上则打印第一处差异的键路径。
命令行 `tools/check_content.gd`，`tools/test.sh` 每次都跑，测试 `test_content_pipeline.run_assets_match_json` 调同一段逻辑。
**不重跑导入**：导出器对每种都现成，而重跑会把「导入器变了」和「内容变了」混在一起。

`sets` **暂时不在 `KINDS` 里**（100，作者定）：独立的套装文件一份都还没有，
所以批量导入与这道检查都不跑它。它在 `ContentPaths.EDITOR_ONLY_KINDS` 里 —— 路径还是只在 `ContentPaths` 一处算
（`dirs_of / authoring_file / asset_file` 两张表都查），套装编辑器照旧存得下；
真有了第一份独立内容，把它搬进 `ORDER`（`KINDS` 按 `ORDER` 生成）、排在 `items` 之前，它就自动进管线与检查。
`buffs` 在 146 这么搬回去了，同时新增 `rule_parts`：顺序是 …信仰 → buff → 构件 → 道具…。编辑器单件导入用 `ContentLibrary.context()`
（盘上的 buff 与构件已登记），引用才解析得到。

### 10.2 导入器不认识任何具体效果

这是整条管线的关键约束。导入器只做三件事：读 JSON、按**注册表**解析类型名、写 `.tres`。

```gdscript
# core/battle/effect_registry.gd
## 类型名 → 脚本路径。新增一种效果＝加一个脚本 + 在这里登记一行，
## 导入器、BattleSim、编辑器三方都不需要改。
const EFFECTS := {
    &"deal_damage": "res://core/battle/effects/deal_damage.gd",
    &"heal":        "res://core/battle/effects/heal.gd",
    ...
}
const TRIGGERS := { ... }
const CADENCES := { ... }
```

JSON 里写类型名与参数，导入器按注册表构造对应 Resource 并逐字段赋值：

```json
{
  "id": "rifle",
  "display_name": "步枪",
  "shape": ["1", "1", "1"],
  "rarity": 2,
  "tags": ["weapon"],
  "set_id": "scavenger",
  "combat": {
    "rules": [
      {
        "trigger": {"type": "on_schedule"},
        "cadence": {"type": "cooldown", "seconds": 2.0},
        "effects": [{"type": "deal_damage", "amount": 10.0}]
      },
      {
        "trigger": {"type": "on_damage", "direction": "TAKEN"},
        "cadence": {"type": "always"},
        "costs": [{"type": "charge", "n": 3}],
        "effects": [{"type": "deal_damage", "amount": 4.0}]
      }
    ]
  },
  "adjacency": {
    "grant": {
      "cells": [[1, 0]],
      "filter": ["weapon"],
      "mods": [{"stat": "damage", "mode": "MULT", "amount": 25}]     // 133：只有「乘算 / 加算 + 一个数」，没有乘区
    }
  }
}
```

形状是一张**布尔矩阵**：每行一个由 `0`（空）与 `1`（占格）组成的数字串，
在文本编辑器里直接看得见形状。单行字符串也可以，用 `\n` 分行：

```json
"shape": ["11", "10"]          // L 形三格
"shape": "11\n10"              // 同上，等价写法
"shape": ["010", "111", "010"] // 十字五格
```

代码侧对应 `ItemShape.from_bits()` 与 `to_bits()`，两边同一种记法，
导入器不需要做任何转换。`from_ascii()` 收的是同一种写法按行拆开的数组（140 删了旧的 `#` 写法，测试也一律用 0/1）。

### 10.3 校验必须比引擎严格

导入器是内容质量的唯一关口，宁可啰嗦：

- id 唯一、与文件名一致、非空
- 形状非空、无重复格
- 引用的 `set_id`、属性键、类型名都存在
- 邻接标记格不与自身轮廓重叠（重叠说明作者搞错了坐标系）
- `AbilityRule` 三项齐全；`CooldownCadence` 的秒数为正
- 数值落在合理区间（区间写在配置里，越界只警告不阻断）

**校验失败一律拒绝生成**，不产出半成品资产。导入器以退出码区分成功／失败，
可直接接进 `tools/test.sh` 之后的流水线。

### 10.4 反射是这条管线的地基

导入器、导出器、编辑器**三方都不认识任何一种具体效果**。它们只会两件事：

1. 问 Godot「这个类有哪些导出属性、各是什么类型」（`get_property_list()`，
   类型化数组还能用 `get_typed_script()` 问出元素类）；
2. 碰到抽象基类（`Trigger` / `Cadence` / `Cost` / `Effect`）时，
   按 JSON 里的 `type` 去注册表查。

注册表按层分成三张（101 第 5 刀，依赖方向见 1.3.1）：`EffectRegistry`（`core/battle`：扳机、频率、消耗、战斗效果）、
`LootRegistry`（`core/loot`）、`RunRegistry`（`core/run`：一局的规则与模块、事件的条件与后果、局内技能、信力行为与信仰级效果、猎手、侵蚀）。
查法三家共用 `RegistryLookup`；**内容管线要的是三张合起来**，由 `ContentRegistries`（`core/authoring`）合并，
种类名（`trigger` / `run_module` / `faith_perk`……）全局唯一，撞键会在合并时报错。导入器、导出器、校验、编辑器只认 `ContentRegistries`。

`ScopedMod`（105，见 4.2）暂时**不在注册表里**：现在只有信仰 perk 程序化地造它，内容里还没有写它的字段。
等第一个要在内容里写「这局所有武器 +10%」的用例出现（`RunBuffDef` / 套装档位加一个 `scoped` 字段），
再在 `EffectRegistry` 登记种类 `scoped_mod` —— 反射管线自动就认得，不用改导入器。

于是**新增一种效果 = 加一个脚本 + 注册表登记一行**，整条工具链自动认得：
命令行导入器接受它、导出器倒得出来、编辑器的下拉框自动多一项。
`ContentSchema` 是这层反射的唯一出口。

只有三处例外，都是「JSON 写法与资源结构本来就不同构」，各自在代码里注明了理由：

| 例外 | 为什么 |
|---|---|
| 形状写成 0/1 数字串 | 硬要作者写 `{"cells": [[0,0],[1,0]]}` 是把人当解析器用 |
| 增益可按 id 引用 | 也允许内联 —— 只被一件道具用到的 buff 没必要单开文件；导出时和库里那份一样就写回 id（146） |
| 规则部件可写 `"@id"` | 146：扳机 / 节奏 / 消耗 / 效果引用 `rule_parts`，导入复制并记 `part_ref`，导出带 `part_ref` 的写回 `"@id"` |
| 裸 int 枚举登记表 | 当初给乘区用（-1 表示「不加乘区」）；133 取消乘区后登记表为空，机制留着 |

#### 两个坑，都写进注释了

**Godot 给的枚举名不是源码里的名字。** `@export var target: Target` 的
`hint_string` 是 `Opponent:0,Self:1,Both:2` —— 引擎为了检视器好看，
把 `OPPONENT` 美化成了 `Opponent`。作者数据该用源码里的写法，
所以两边都归一化成 SCREAMING_SNAKE 再比。

**导出形状要返回普通 `Array` 而不是 `split()` 给的 `PackedStringArray`。**
后者过一趟 JSON 会变成 `Array`，在内存里直接回灌导入器时却不是 ——
于是「导出→导入」在内存里失败、经过 JSON 反而成功，最难查的那种不一致。

#### 往返测试

`导出 → 导入 → 再导出` 必须逐字节相同。这条测试比任何断言都能守住
「不认识具体效果」这个性质：**新增一种效果如果没走通用路径（比如有人在导入器里
写了个 if），往返立刻就崩。** 测试同时拿 `data/items` 下的真实资产过一遍 ——
手写的测试数据总是碰巧合规，真资产才会暴露漏掉的字段。

### 10.5 可视化编辑器

`ui/editor/content_editor.tscn`，给开发者与 MOD 作者。
左边选道具，中间改属性，右边画形状、看校验、看 JSON。

**它不是另一条通路，只是同一条通路的另一个入口**：存盘存的是
`data/authoring/items/<id>.json`，和命令行导入器吃的是同一种文件。
手写与 GUI 两条路产出的数据完全等价，不存在「GUI 能表达而 JSON 不能」的分裂。

**保存同时产出 JSON 与 `.tres`**，不需要再手动跑一次导入器。产出资产走的就是
导入器那条路（先导出成 JSON、再导入回来），所以界面存出来的和命令行存出来的
逐字节相同 —— 「省一步」不能以「两条路产出不同资产」为代价。
命令行导入器仍然需要：手改 JSON、批量重建、CI 都走它。

目录常量集中在 `ContentPaths`，只有一处定义。三方各写一份的话，
某天改了目录就会出现「编辑器存到 A、导入器读 B」这种谁都不报错、
但内容就是不生效的情况。

三件事让它对 MOD 作者成立：

- **表单由反射生成**（`PropertyForm`），效果类型下拉框来自注册表。
  新增一种效果，下拉框自动多一项，编辑器一行不用改。
- **规则表是列表 + 浮窗**（145）：`Array[AbilityRule]` 在表单里是一张四列 `Tree`（#、时机、消耗、效果；文案走 `Glossary.timing_text / costs_text / effects_text`，
  不合法的序号前加「！」），下面一排新建 / 复制 / 删除 / 上移 / 下移 / 编辑；双击弹 `RuleWindow`（`FloatingWindow`），触发（扳机 + 节奏）/ 消耗 / 效果三个页签，
  每页是只显示那几个字段的 `PropertyForm`（`only`），即改即生效。浮窗挂在 `AuthoringEditor` 的弹窗层（`popup_layer`，各编辑器都经 `_form_for` 拿表单）；
  没有弹窗层的表单照旧内联卡片。
- **字段的形状跟着声明走**（111）：`@export_enum("a", "b")` 的字符串字段是下拉（值存原字符串，显示名查 `FieldText.ENUM_LABELS`）；
  `@export_range(min, max)` 的数字框按范围限；资源声明 `const FIELD_WHEN := {字段: {别的字段: [允许的值]}}` 就能让字段按条件显隐
  （`ContentSchema.field_visible`；例：`FaithBonus` 按阶只露「阶」、按信力露「每份信力 / 最多几份」（`max_shares`，137 从 `max_stacks` 改名）、激活即都不露），
  作者切走后被藏的字段归默认值，JSON 里不留看不见的旧值。表单不认识任何具体类。
- **实时校验走的就是导入器本身**，不是另写一份规则 ——
  那样界面和命令行迟早给出不同答案，而作者会相信先看到的那个。
- **JSON 预览始终可见，且能直接改了套用**。界面覆盖不到的角落不该把人挡在外面。

**切走不丢改动**：改到一半想去看另一件道具长什么样，回来改动还在。
草稿只在内存里（关掉就没了），列表上用一个点标出哪些还没存。
「改回原样」会自动撤掉标记 —— 否则看一眼就被标成改过，标记也就没意义了。

形状用能点的网格编辑：形状本来就是一张布尔矩阵，让作者去数坐标是在为难人。
**邻接标记格画在同一张网格上**，切换「占格／增益格／受益格」三层 ——
「加成的是上下相邻那一格」是一条相对偏移，脱离形状就看不出来。
标记格在轮廓之外、偏移可以是负数，所以网格四周留了边距，边距按已有标记自动撑开
（装不下就等于看不见，而看不见比画错更糟：作者会以为没配）。

顺带还有编译期的**预估 DPS**，因为编译是纯函数（4.2），这条读数和真打出来的一致。


**左侧按标签分类**，页签竖排。页签集合从 `data/authoring/items/*.json` 的 `tags`
里长出来，不是写死的枚举 —— MOD 作者加一个标签，这里自己就多一页。

标签页签上面还有一排**分组**（144）：全部 / 有效果 / 包 / 无效果。「有效果」由 `ItemDef.has_effect()` 从定义算
（有战斗属性或规则、增益格、跨域效果、包体加成、信力加成，或是信物 / 特殊道具），不是标签；**包（`is_bag`）单独一组**（作者定），不算进「有效果」；
标签页签只在当前分组里长出来。列表上方一个**搜索栏**（id / 各语言名字 / 标签 id 与显示名，不分大小写的子串）。
筛选 = 分组 AND 标签页签 AND 搜索；页签计数按「分组 + 搜索」算。定位一件看不见的道具（新建、存盘）时三级一起清掉。

列表的行号对应的是**筛过之后**的那一份（`_shown`），不是全集（`_ids`）。
两者混用的表现是「点第三行打开了第五件」，而且只有加了筛选之后才错。

**构件库**（146）：`ContentLibrary`（`core/authoring`）读盘上的 buff 与 `rule_parts`，给编辑器下拉与单件导入用，存盘后 `reset()`。
`PropertyForm` 的「添加」下拉在「新建：」各类之后列「库：」同类构件；选库里的那件进来是只读卡片（「来自库：名字」），
「断开」去掉链接变成内联可改，「去库里改」跳到构件编辑器 / buff 制作器并打开那一件（有没存的改动时不跳，状态栏提示）。
**构件编辑器**（`ui/part_editor/`，启动器入口）列表按 全部 / 扳机 / 节奏 / 消耗与检查 / 效果 分组 + 搜索，右边是一句预览和「谁在用」。

**列表 / 草稿 / 存盘只有一份**（141）：道具、事件、buff、套装、构件、标签、铸炉七个编辑器继承 `AuthoringEditor`（`ui/editor/authoring_editor.gd`），
列表（盘上的 id + 没存过盘的草稿）、草稿与判脏（按打开时的 id 记，和盘上那份规范化 JSON 比）、打开、存盘（导出 → 导入器建资产 → 写 `.json` 与 `.tres`，有错不写）、
另存、套用 JSON、放弃、重扫都在基类；子类只给种类、导出 / 导入那一对、新建的那一件、表单和提示语。改 id 时旧名字下的草稿撤掉、盘上也没有就从列表里消失，七个一样。
**界面的外壳也只有一份**（精简第四批）：四边边距与三栏（`_left_column / _mid_column / _side_column`）、列表与它下面那排按钮（`_list_block`）、id 行与名字行（`_id_row / _name_row`）、
中栏能滚的那块（`_scroll_body`）、校验框与 JSON 框（`_status_block / _json_block`）、回填与重建表单（`_sync_fields / _rebuild_form`，子类给 `_fill_fields / _form_skip`）都在基类，
各编辑器只写自己多出来的控件；宽度、高度这些不一样的地方是参数。提示语两套（`TEXTS`、`LIBRARY_TEXTS`），固定的字一张表（`LABELS`）。

**事件编辑器**（`ui/event_editor/event_editor.tscn`，报告 064）是同一套做法对着事件（6.5）的第二个入口：左边事件列表，中间 id、标题、多行正文、配图、选项表单，
右边预览、校验、挂进节点规则、JSON。选项、条件、后果的表单由 `PropertyForm` 反射生成，「添加」下拉从注册表来，加一种构件编辑器不改；
标题、正文、配图在表单之外有专门控件（表单里跳过这三个字段，免得两处能改同一个值）。配图用系统文件对话框挑，复制到 `assets/events/<id>.<ext>`，
路径写进 `image`；`EventImage.load_texture` 先问 ResourceLoader、拿不到按原始文件读，事件屏与预览共用，作者导完图立刻看得见。
预览照着事件屏画，每个选项底下一行写它的条件与后果（构件的 `describe`）。「挂进节点规则」把权重写进某份 `NodeRules.events_by_type`，
这一步也是导回来校验再按导出器的格式写（没保存过的事件挂不上）。没做成 Godot 之外的独立程序：构件种类、字段、校验、id 表全在注册表与导入器里，
独立程序要么复制一份要么不校验；要给不开 Godot 的作者用，导出预设把项目导成 exe 即可。

### 10.6 启动选择器

`ui/launcher.tscn` 是项目主场景，列出三个开发期入口：背包沙盒、战斗沙盒、道具编辑器（两个沙盒 v5.61 退役）。
在此之前主场景写死成其中一个，另外两个只能在 Godot 里手动挑（F6）。

它只负责切场景，不碰任何游戏状态。真正的场景流（进关、战斗、结算）是 M6 的事，
到时候它会退化成一个调试入口，或者直接删掉。

**回来的路由 `DevNav` autoload 提供**：任意场景右上角一个按钮，快捷键 F1。
做成 autoload 而不是让每个场景自己加按钮 —— 后者漏装的表现是
「F6 直接跑进去就出不来，只能关掉重开」，而那时没有人替它装。

不用 Esc 当返回键：拖拽中的取消是 Esc，编辑器的输入框也可能吃掉它，
而「手一滑回到主界面」在编辑器里意味着草稿全没。

场景可以实现 `has_unsaved_changes() -> bool` 来要一次确认。用鸭子类型而不是
让场景继承什么东西：这一层是开发期脚手架，不该为了一个提示在正经场景的类型里留下痕迹。

### 10.7 与测试的关系

`tests/test_item_assets.gd` 已有的「校验磁盘上的真实资产」思路继续保留并扩充：
导入器保证生成时正确，资产测试保证**入库后**仍然正确（防止有人手改 `.tres`）。

---

## 11. 目录结构

仓库里真实的树（2026-09-23，210 个脚本）。`core/` 纯逻辑、零 Node 依赖、可单测；`ui/` 只接线与绘制；`tools/` 命令行；`tests/` 一键全跑。

```
res://
  core/
    authoring/      content_schema  content_importer  content_exporter  content_paths  import_report
    inventory/      item_container  grid_inventory  item_stash  item_shape  item_def  item_instance
                    item_database  item_value  inventory_service
    battle/         compiler  combatant_spec  combatant_baseline  combatant_runtime  compiled_item
                    battle_sim  battle_context  battle_event  battle_result  schedule_heap
                    rule_engine  rule_runtime  rule_context  ability_rule  trigger  cadence  cost  combat_effect
                    stat_math  stat_value  stat_set  stat_modifier  battle_stats  resource_pool
                    adjacency_profile  combat_profile  buff_def  buff_instance  effect_registry
      damage/       damage_type_def  damage_types  damage_packet  damage_resolver
      triggers/     on_schedule  on_battle_start  on_damage  on_before_damage  on_item_fired
                    on_resource_below  on_stacks_at_least  damage_trigger
      cadences/     always  cooldown_cadence
      costs/        resource_cost  charge_cost  status_stack_cost  uses_cost  chance_condition
      effects/      deal_damage  modify_damage  reflect_damage  apply_status  remove_status  change_resource
    effects/        effect  effect_scope  run_effect           # 效果树的根（9.2）；RUN 分支的基类
    sets/           item_set_def  set_tier  set_database  set_tracker
    loot/           loot_effect  loot_context  drop_rule  drop_resolver  drop_bonus_source
                    meta_drop_bonus  map_drop_bonus  loot_packer
      effects/      extra_rolls  rarity_bias  category_bias  drop_owned_chance
    map/            map_graph  map_node  map_edge  map_node_types  map_generator  map_generator_registry
                    map_validation  map_navigator  map_source  map_preset  map_grid_text  map_junctions
                    zone_rules  map_effect
      generators/   ring_map_generator  ring_map_config  ring_spec  route_style  danger_zone_spec
                    map_scale_profile  ring_type_assigner  grid_script_generator  grid_script_config
    enemies/        enemy_def  enemy_pool  enemy_pool_entry  strength_tier  strength_rule  enemy_loadout
                    enemy_placer  enemy_kit  enemy_database
    run/            chapter_def  run_state  run_save  run_rng  map_travel  move_intent  action_clock
                    vitality  wallet  node_events  node_rules  search_rules  search_session
                    shop_session  economy_rules  paid_extracts  loadout_def  game_flow  run_result
                    storage_warning  run_buff_def  run_buffs  run_context
      events/       event_def  event_option  event_condition  event_outcome  event_context  event_placer   # 事件层（6.5）
        conditions/ has_buff_tag  has_map_buff  can_afford  vitality_at_least
        outcomes/   give_item  give_random_item  restore_vitality  spend_vitality  change_money  grant_map_buff
                    remove_map_buff  start_battle  open_search  open_shop  next_event  say
      effects/      vitality_max_bonus  starting_funds_bonus  extra_searches  shop_price_mult  luck_bonus   # RunEffect 构件（062）
    meta/           meta_state  meta_save  meta_rules              # 跨局（8.2）：仓库格子、带回来的棋盘、图鉴、局外 buff
    settings/       game_settings                                  # 玩家设置（偏好：自动关战利品屏、底色、战斗倍速……；跨局跨存档位）
  data/
    authoring/      buffs/  rule_parts/  items/  loadouts/  characters/  difficulties/  enemies/  enemy_pools/  hunters/  hunters/  drop_rules/  node_rules/  economy_rules/  meta_rules/  chapters/  maps/
    buffs/  rule_parts/  items/  loadouts/  characters/  difficulties/  enemies/  enemy_pools/  drop_rules/  node_rules/  economy_rules/  meta_rules/  chapters/     # 导入器产出，也进 git
  ui/
    launcher  dev_nav  ui_palette
    game/           game_director  game_screen  main_menu  setup_screen  map_screen  inventory_panel   # 正式游戏（8 节），game.tscn 是主场景
                    battle_screen  container_screen（战利品 / 搜索合一）  shop_screen  event_screen  rest_screen  result_screen  meta_screen
                    settings_screen  warehouse_panel  loot_view  event_image
    inventory/      inventory_view  container_view  stash_view  drag_layer  item_painter
    battle/         battle_view  combatant_panel
    editor/         authoring_editor（141 各内容编辑器的基类）  content_editor  property_form  shape_editor
    event_editor/   event_editor      # 事件编辑器（10.5，报告 064）
    part_editor/    part_editor       # 构件编辑器（146）
    map/            map_view  map_layout  ring_layout_base  ring_map_layout  grid_map_layout
                    ring_angle_solver  map_node_style
    map_editor/     map_editor
  tools/            import_content  normalize_content  check_scripts  check_content  map_stats  build_dummies  bench_hunters
                    demo_fill        # 截图演示（101 第 6 刀；只在 DEMO_SCREEN 非空时被导演 load）
                    bench_battle  capture_scene  cli_tool
  tests/            run_tests  test_case  support（公共装载）                      # 102：按层分目录（2026-10-06：108 个套件）
    inventory/      test_*（12）   背包、格子、拖拽
    battle/         test_*（8）    编译、效果、伤害、数值
    map/            test_*（10）   图生成、导航、形态、地图编辑器以外的地图逻辑
    run/            test_*（35）   一局：流程、模块、存档、经济、事件、信仰   flow_support（跑流程的公共壳）
    meta/           test_*（1）    跨局
    ui/             test_*（3）    屏与控件（帧测试）
    authoring/      test_*（7）    内容管线与各编辑器
```

还没有的（设计里提过、待后面的阶段）：6.2 的渐进揭示（M6-2，`ui/game/loot_screen` 现在是最小版）、
`core/run/erosion_field` / `erosion_schedule`（第 7 阶段）。`RunState`、`GameFlow` 按 1 节的约定是纯 `RefCounted`，不是 autoload；
`GameDirector` 是主场景的根，也不是 autoload。

### 11.1 测试怎么摆、怎么跑（报告 102）

**一个套件 = 一个文件 = `tests/<层>/test_<被测的东西>.gd`**，按它测的那一层放目录（上面的树）。
文件名跟着**被测对象**走，不跟着报告号走：报告号属于用例标题（`t.begin("保险箱 · …（092）")`），
那里才是要回溯「这条是哪次改的」的地方。此前有十个 `test_author_0NN.gd`，一个文件里装着
那一批改动顺手写的几条互不相关的用例 —— 改保险箱的人不会想到去 `test_author_092.gd` 里找它的测试，
于是同一个东西被测两遍、或者改坏了没人发现。102 把它们按被测对象拆散归位（跟着 101 每刀一起搬）。

**跑器自己发现套件**：`tests/run_tests.gd` 不再维护 `preload` 清单（加一个套件要改两个文件，
忘了改的表现是「写了测试但从来没跑过」），改为 `DirAccess` 递归扫 `res://tests` 下所有 `test_*.gd`、
按路径排序后加载。两阶段照旧：`run_*(t)` 直接跑，`frame_*(t, root)` 在第一帧跑（见 v1.15）。
不想被收集的公共代码**不叫** `test_*`（`support.gd`、`run/flow_support.gd`）。

**带一个词就只跑相关套件**：`bash tools/test.sh safe` → 路径或用例标题里含 `safe` 的套件。
全套 ≈5 分钟，改一处等五分钟会让人干脆不跑。过滤只影响单元测试那一步，
后面 `check_scripts` / `check_content` 两步全项目检查照常跑（它们和过滤无关、也快）。

**类缓存不进仓库**（102 第 B1 条，推翻 v2.04 的做法）：`.godot/` 整个目录 `.gitignore`。
全局类缓存是编辑器扫脚本生成的**生成物**，提交它等于拿版本控制当分发渠道 ——
每加一个 `class_name` 都要记得提交、两个分支各加一个就冲突、跑完测试工作区就脏。
三条用得到它的路各自解决：编辑器打开项目时自己重建；`tools/test.sh` 每次先 `--import`；
**158 起**：`DevNav` 缺类时不再起编辑器，`tools/class_cache.gd`（无 `class_name`，preload）扫全项目脚本头（`class_name` / `extends` / `@tool` / `@abstract` / `@icon`，路径式 extends 往上找类名）写出和编辑器**逐字节一样**的缓存（全项目约 0.1 秒），盖一屏「已重写」后带原参数重开；`tools/import_check.gd`（v7.04 起在工作线程里扫，扫完 `_process` 里接手；机械硬盘冷缓存要 80 多秒，不能挡第一帧。且只在 Git 提交号变了才扫：扫完一个不缺记进 `.godot/devnav_import_head`，同一提交号下次跳过）发现没导入的素材（`.import` 的目标不在、或新图旁没 `.import`）才后台 `--import`，不盖板、不重开，右上角小字「新素材导入中……下次启动生效」。`run_game` 不再先 `--import`。`tests/tools/test_class_cache.gd` 拿编辑器刚写的那份逐条对照。以下 115 的导入式自救是原来的做法：不开编辑器也直接跑即可（115）：`DevNav`（autoload，代码里不引用任何项目全局类，缓存全坏也解析得了）发现缺类就盖一屏「正在重建」，`OS.create_process` 后台 `--headless --path <根> --import`，`_process` 里轮询，导完带原用户参数加 `cache-rebuilt` 重开自己并退出；重开过还缺（导入失败）就回落红字、不循环。门是「非导出包、`Engine.is_editor_hint()` 为假」—— 不能用 `OS.has_feature("editor")`，编辑器版 Godot 直接跑游戏时它也是真。`tools/run_game.sh` / `.bat` 可选，省一次重启。

**176 起**（启动卡住两三秒）：GDScript 没有预编译，主场景静态引用到的每个全局类都要在第一帧之前从源码编译。所以主场景是 `ui/boot.tscn`（`ui/boot.gd`，**不引用任何全局类**，颜色写死、字体按路径 `load()`）：第一帧只画游戏名和一条进度，`ResourceLoader.load_threaded_request` 在后台线程载 `game.tscn`，每帧 `poll()`，载好 `change_scene_to_packed`；载失败写「载入失败，请重启游戏」。导演 `_ready` 的内容加载（约 0.5 秒）仍在主线程。游戏侧不得静态引用导入器、导出器、表格工具、编辑器、启动器：`ContentLibrary` 只管读库，导入上下文在 `core/authoring/authoring_context.gd`（无 `class_name`，编辑器与测试 `preload`）；`DevNav` 只按路径字符串换场景，玩家版导出里 `_ready` 第一件事自卸（`DevNav.keep_in()`，200 起 = `DevGate.on()`，按路径 preload）。`tests/tools/test_startup_graph.gd` 从 `boot.tscn` 与 `game.tscn` + `dev_nav.gd` 出发扫静态引用（去掉字符串与注释后的全局类名、`preload` / `extends` 路径、场景与资源里的脚本路径；运行时 `load()` 不算），断言启动屏只碰到自己、游戏碰不到上面那些；同一套件读 `export_presets.cfg` 断言脚本导出为二进制令牌（压缩，`script_export_mode=2`）。渲染器（176 待定 1）仍是 Forward+ / D3D12，等作者对照后定。
`DevNav` 的缺类自检因此只在**非编辑器**运行时提示（编辑器里缓存必然是新的，提示只会是误报）。

---

## 12. 实施顺序

| 阶段 | 内容 | 产出 | 状态 |
|---|---|---|---|
| **1** | M1 网格背包 + 拖拽 + 序列化 | 可玩的整理沙盒，核心手感可验证 | 完成 |
| **2** | M2 编译 + 效果系统 + 模拟 + 极简可视化 | 两个背包能打起来，可批量跑平衡 | 完成 |
| **3** | 内容制作管线（第 10 节） | 不写代码就能造道具，数值可迭代 | 完成 |
| **4** | M3 环形地图生成 + 单步导航 + 渲染 + 行动计数 | run 的骨架成立 | 完成（030～044；作者七条 052、设想 053） | 进行中：M3-1（030）、M3-2（032）、M3-3（033）、编辑器与地图来源（034）、高危区（036）、M3-3b 与规模模板（037）完成，M3-3c（039）、M3-4（042）、M3-5（043）、M3-6 渲染与沙盒（044）完成 —— **M3 全部落地**，计划见 027 |
| **5** | M4 节点内容：敌人池 + 掉落 + 随机点与搜索点 + 节点事件 + 经济 | **循环闭合，第一个可玩 Demo**（沙盒里） | 完成（045～050）；搜刮揭示的界面与撤离动作归 M6 |
| **6** | M5 存档 + M6 场景流打磨 | 可对外试玩 | 完成：M5（051）、M6（055～057，8.3）—— 正式游戏从主菜单一条线玩到仓库 |
| **7** | 进阶难度（机制清单）+ 猎手 + 侵蚀本体 | 难度骨架 ✅（070）、猎手 ✅（071～074）、侵蚀本体 ✅（075） | 完成 |
| **8** | 内容扩充（物品 / 敌人 / 事件 / 新章节地图形态 / 扩展移动机制） | 此后 90% 的时间 | 进行中：规划与 8-1 传送点 ✅（076）、8-3 事件构件 ✅（077）、8-2 沙漏与塔 ✅（078）、8-4 起步：世界观（待确认）+ 封存现代道具 + 小说里的十九件（079）、地上一移动就清（080）、信仰体系 ✅（081） |

**内容制作管线紧跟在 M2 之后**：战斗系统一旦能跑，瓶颈立刻从「有没有机制」变成
「有没有内容可调」。此时手写 `.tres` 会成为迭代速度的天花板，而管线本身依赖 M2
定下的效果系统结构（第 4.4 节），早做也没有稳定的目标可对。

**侵蚀系统排到循环闭合之后**：地图 + 行动计数本身就能跑通一整局，侵蚀是叠加在上面的
压力层。先让无压力版本可玩、可调，再加时间压力，才分得清节奏问题来自地图结构还是
侵蚀参数。

**先把 M1 做到能跑，再动其他模块。**
常见失败模式是先做地图（因为最容易看到画面），结果背包系统定型后地图与战斗全部要改。

---

## 13. 已知风险

1. **异形物品的拖拽手感调优被严重低估** —— 抓取偏移、旋转轴心、吸附容差需要反复迭代，预留充足时间。
2. **邻接加成的结算顺序**必须在实现前定死分层规则，后期修改将导致全部物品数值重平衡。
3. **地图形态硬编码风险** —— 任何时候在 `MapGraph` / `MapNavigator` / `MapView` 主体里看到 `ring` / `angle` 字样，就是在给第二章挖坑，立即重构进 `layout` 字典或布局策略。
4. **侵蚀节奏的数值调校是第一章最难平衡的部分。** `first_at_action` / `interval_actions` 与地图规模强耦合，改环数或节点密度就必须重调。建议写一个“给定策略下的行动点消耗”模拟脚本（用贪心 AI 走图），批量跑出行动点分布再反推侵蚀时间表，不要靠手感拍数字。
5. **扩展机制的预留缝容易被无意堵死。** 凡是在 `ActionClock` / `ErosionField` / 存档 / HUD 里直接写死 `+1`、或绕开 `MoveIntent` 直接读 `edge` 的地方，都是在给传送与定点移动挖坑。见第 14 节。
6. `godot_ai` 插件（v5.60 起不进仓库，各开发机自己装，和 `ziva_agent` 一样）启用时会注册 autoload `_mcp_game_helper`，**正式导出前必须摘除**，避免打进发布包。
7. 使用 Godot 4.7（较新版本），自定义 Resource 的 `@export var x: Array[Vector2i]` 在编辑器内联编辑时偶有异常。`.tres` 出现数据丢失时优先排查泛型数组导出问题。

---

## 14. 扩展机制的预留接口

已知会在后续加入、但**当前不实现**的机制。本节只记录它们将挂在哪条接缝上，用途是防止底层把路堵死。

原则：**留缝，不留实现。**

| 扩展机制 | 接入点 | 底层必须避免的假设 |
|---|---|---|
| 传送 / 定点移动 | `MoveIntent.kind` 新增类型 | 不假定"一次移动 = 走一条边"，不假定行动消耗恒为 1 |
| 新的地图形态 | `MapGenerator` + `MapLayoutStrategy` 子类 | `MapGraph` / `MapNavigator` / `MapView` 主体不出现 `ring` / `angle` |
| 侵蚀方向变体（如由内向外） | 生成器对 `erosion_band` 的标注方式 | 不把 `erosion_band` 与 `tier` 合并成一个字段 |
| 非矩形 / 可扩容背包 | `GridInventory._blocked` 与 `size` | 不假定容器是满矩形、尺寸不变 |
| 物品损坏与随机词条 | `ItemInstance.state` 字典 | 不把运行时可变状态写进 `ItemDef`。**次数制耐久已实现**（148：`WearProfile` + `state.charges`，7.4）；随机词条仍未做 |
| 宝石镶嵌 | `ItemDef.gem_slots` + `ItemInstance.state.gems`，编译期在包体效果之后插一步 | 宝石不占网格，效果随宿主类型（武器／护甲／散放）而变；`socket` 一词留给它，不要用在邻接标记上 |
| 效果的新作用域（地图、商店、撤离…） | `Effect` 子树 + 该系统调 `tracker.effects_in_scope()` | 一棵树按作用域分支；各系统只查自己那一档，互不认识。道具与套装共用同一套词汇 |
| 新的消耗种类（层数、充能、耐久…） | `Cost` 子类 + 注册表登记 | `costs` 是列表且 AND 语义；消耗与冷却**故意不原子**，失败跳过效果但冷却照走 |
| 新的资源种类（法力、护甲值…） | `ResourcePool` 的新键 + `max_*` 属性键 | 不为每种资源单开事件，统一走 `resource_changed(key, delta, reason)` |
| 新的触发时机／频率／效果 | `Trigger`／`Cadence`／`Effect` 子类 + `effect_registry` 登记一行 | 不在 `BattleSim` 或导入器里出现任何具体效果名；连带触发是 `OnItemFired` 子类，不是特例字段 |
| 合成配方 | 新增 `RecipeBook` + 回合边界的结算钩子 | 匹配的是**相对偏移模式**而非「挨着」；`state` 预留 `locked` 标志 |
| 原地旋转（不经拖拽） | `detach_bag` + `attach_bag_shedding(payload, origin, 新朝向)` | 140 删了 `rotate_item` / `rotate_bag`；要做就是这一行，脱落规则和拖拽同一条路 |

**这张表的用法是防御性的**：实现底层时对照检查有没有踩到右列，而不是现在就去实现左列。

---

## 15. 待确认事项

| # | 事项 | 当前假设 | 若改变的影响面 |
|---|---|---|---|
| 1 | ~~run 内是否存在持久生命值~~ 已定：**体力**（7.1），战斗失败扣 1 / 2，归零战败 | 数值一概不写死：扣多少回多少由调用方传给 `Vitality`，初始与上限等角色系统（7.1） | 无 —— 接口已经把数值挡在外面了 |
| 2 | 侵蚀损失的具体形式 | 浅层扣生命值，深层额外损坏背包物品 | 同上，只改效果实现与参数 |
| 3 | 节点事件的额外行动消耗 | 搜刮 +1 ／ 休息 +2 ／ 商店 +0。**未做**：现在一律只按边的 `action_cost`；加的话在 `NodeEvents` 里对 `travel.clock.spend` | 仅影响节奏调参 |
| 4 | 撤离后的保留规则 | **作者已定（058 / 061）**：撤离时棋盘原样带回局外，玩家在结算屏拖或一键置入仓库（放不下就停）；没清空也能开新局（090：开局屏地上，出发就没了、回主菜单原样放回）；图鉴每件计一次；包只计图鉴；钱带出；战败全失。局外货币怎么花、卖东西未定 | 影响 meta 成长曲线，不影响任何模块接口 |
| 5 | ~~棋盘尺寸与开局可用格数~~ 已收进角色（067）：`CharacterDef.board_size` 与 `starting_bags`，占位角色 8×6、两个 2×3 的包 | 纯数值，改 `characters/default.json` | 无 |
| 6 | 合成配方是否纳入第一章 | 暂缓，先跑通包体系统与战斗 | 独立子系统，可后加 |
| 7 | ~~地上的清空时机~~ 已定并实施（060），**作者 2026-09-24 改成一移动就清**（080：离开一次、进入一次，地上只是节点内的临时区），走之前按设置档位提示（3.4） | 档位与阈值是 `GameSettings` 里的数据 | 商店 / 事件 / 休息屏还没有背包按钮（事件层重做那三屏时一起加） |
| 8 | ~~各角色的基线数值（见 4.2）~~ 已收进角色（067）：`CharacterDef.base_stats` 覆盖 4.2 的默认，占位角色生命 60；体力上限 `vitality_max` | 数值在 `characters/*.json`；编译器与战斗不改 | 无 |
| 9 | 元素类型各自的性质 | 目前只有 `fire` 占位，性质同物理 | 加一份 `DamageTypeDef` 即可，结算管线不改 |
| 10 | ~~耐力等资源是否回复~~ | **已定：按时间自动回复，懒结算**（见 4.5） | 速率是 `regen_xxx` 属性，因此自动吃 buff。当前数值是占位：基线 4/秒，口粮 +2/秒 |

| 11 | 作者的提议（[058](reports/archive/058-author-five-proposals.md)、[059](reports/archive/059-event-layer-and-buffs-proposal.md)）：地上在离开发生过事的点时清空、分层提示；仓库格子化（随局外成长）与图鉴；结算屏保留棋盘 + 一键置入；开局预选（带入的限制就是初始包的空间，包只出不进）；搜索揭示按稀有度计时、未搜的只能在容器内挪位；**事件层**（每个节点先过事件屏，选项带条件与后果构件）；**局外 buff 与地图 buff**（同一套构件，效果树加 RUN 分支） | 三轮问答后已定大半，**未实施**；顺序：地上 → 仓库与结算与图鉴 → buff 骨架 → 事件层（含容器屏合一）→ 开局预选 → 搜索揭示 → 外框（可选） | 问题已全部有答案（058 第六节、059 第六节），按 059 第四节的顺序实施，每项一份报告 |

这几项都被刻意隔离在参数层或单个类的内部，**推迟决定不会阻塞任何模块的开工**。

更完整的「留给作者定的」清单（含 M4 各报告与 053 的设想）在 [status.md](status.md)。
