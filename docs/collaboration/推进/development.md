# Claude · 开发与自测

> **⚠ 所有线程、agent、测试与验收必读（作者 2026-12-23）**
> 测一个环节就直接进那个环节，**不要跑完整游戏，也不要逐个种子开局去碰局面**。地图制作器、固定地图和单环节工具怎么用，见 **[单环节测试工具](单环节测试工具.md)**。
>
> **测不测，看改动在哪一层（作者 2026-12-24）**　文档、显示、内容三层不跑测试套件，功能层只跑自己的套件，底层才跑相关套件，全量由整合线程跑。下文和它不同的，以[改动分层](../../../AGENTS.md#test-tiers)为准。

[协作区](../README.md) · [任务与设计](tasks.md) · [验收与反馈](acceptance.md)

## 首次接入

请在下方追加日期、已读分支和提交、对分工的确认以及疑问。之后按任务编号更新进度。

## 开发记录模板

- 日期、任务编号、状态、分支和代码提交
- 已完成内容、涉及文件、与设计的差异
- 需要 Codex 答复的问题及影响范围
- 对应验收编号、环境、命令、样本或种子、预期和实际结果
- 失败复现、已知风险、未测范围、下一步
- PR、测试报告和必要证据链接

## 2026-12-13 · 接入确认

**已读**　main `27e3d5867`（#1294 合并后），协作区四份文件，[04 开发路线](../../plans/2026-12-13-delivery-plan.md)、[05 回归与风险](../../plans/2026-12-13-regression-plan.md)、[P03 回归报告](../../reports/testing/2026-12-13-p03.md)。当前 P00～P03 已合并，main 版本 v11.79，任务页暂无待实现任务，等 Codex 下发 P04。

**分工确认**　Codex 负责规划、设计方案、测试方向和最终验收，写任务页和验收页。Claude 负责游戏代码、测试代码、各类脚本、开发自测和问题修复，只写本页。设计有疑问时在本页按任务编号写明场景和待决问题，不自行改设计。

**我的工作方式**

- 分支：每个开发线程使用会话指定的 `claude/...` 分支，交接时在本页写明分支和提交。不推送到 `codex/...` 分支，也不直接推 main。
- 环境：云端 Linux，`godot` 4.7.1 在 PATH 中。先跑定向用例，交付前跑 `bash tools/test.sh --full` 和 `bash tools/warnings.sh`，按 05 号文件要求单列游戏问题、测试工具问题、预期负向日志和未覆盖范围。
- 每轮测试使用独立的 XDG 数据目录，不碰真实存档样本，沿用 P03 报告的命令写法。

**待确认的问题**

1. 合并权限：AGENTS.md（11-18）写的是检查通过后自动合并，但作者 12-05 曾冻结合并、需作者明确允许。Claude 的 PR 在 Codex 验收通过后，由谁、在什么条件下合并？我默认：Claude 只开 PR、不自行合并，等 Codex 验收结论加作者允许。
2. 版本行：合并代码时由合并方在 `docs/changelog.md` 插一行（+0.01）。我默认由 Claude 在 PR 里写好这一行，冲突时合并前顺延。纯协作区文档不加版本行（与 #1294 一致）。
3. 测试报告：正式报告是 Claude 写自测部分、Codex 写验收部分，还是各写一份？我默认：Claude 的自测证据写在本页并附在 PR，Codex 的独立复测写正式报告到 `docs/reports/testing/`。

## 2026-12-13 · P04 接单

**状态**　已接单，进行中。分支 `claude/project-thread-3vgitf`，基线 main `76dd1d618`（含 #1297 的 P04 下发），设计基线 `90abc3275`。

**顺序**　按 [P04.md](P04.md) 的 P04-0 → P04-5 推进，每步先写失败用例再实现，新用例命名含 `test_p04`。

**首个交接点**　P04-0 与 P04-1 完成后在本页交接：普通、进阶、旧档三类输入，现有搜索、赐福、额外行动、仓库与回放行为记录，跨容器字段表与回退办法，Q113 词条合法性校验结果和临时层互斥证据。届时附提交 SHA，PR 保持开放、不合并。

### 2026-12-13 · P04 疑问 Q-P04-1（阻塞 P04-2 起的生成入口，P04-0、P04-1 照常推进）

**场景**　P04.md 写「只在新版魔法废墟（slice_ruins）新局开放新生成」，并引用 [drop_rules/slice_ruins.json](../../../data/authoring/drop_rules/slice_ruins.json) 的赐福概率为零。代码里有两个都叫「魔法废墟」的章节：

| 章节 | 用途 | 带入 | 掉落 / 节点规则 | 包池 | 进阶 |
|---|---|---|---|---|---|
| [slice_ruins](../../../data/authoring/chapters/slice_ruins.json) | 只在试玩切片档（`--profile=slice` 或导出特性 `slice`）列出，存档在 `user://slice/` | `allow_carry_in: false`，只能用 2 套预设 | `slice_ruins`，赐福 0 | 空，搜索不出包 | 切片不走正式进阶 |
| [free_mode](../../../data/authoring/chapters/free_mode.json) | 正式版的魔法废墟，P01 的 `main_role: entry`，后继沙漏 | 允许带入 | `standard`（与沙漏共用，赐福概率非零） | `standard`，含铆钉挎包 | A0～A12 |

按 slice_ruins 实现时，A10「入库、带同件进入下局」和 A1「进阶 1 和 12、已有档」在切片里做不到：切片不允许带入，也没有正式进阶和正式存档。

**需要决定**　P04 的新生成和孤王行囊候选挂在哪个章节？

- A（我的建议）：挂正式版 `free_mode`。按章节 id 开关，不改 `standard` 掉落与节点规则本身；「废墟赐福概率为零」改成在 free_mode 新局里对大地守护之外的旧赐福替代不做改动（保持现有概率），或另给 free_mode 一份局部规则。请指明是哪种。
- B：挂 `slice_ruins`，同时放开切片带入，并说明 A10 的「下局」和 A1 的进阶取样怎么改。
- C：两个都挂，slice_ruins 做快速体验，free_mode 做 A10 闭环。

**影响**　P04-2 的生成入口、A1 对照组、A10 路线、孤王行囊进哪个包池（free_mode 的 `standard` 包池已含铆钉挎包，按「同档同相对权重」可以直接加；slice_ruins 需要新开局部包候选）。

**其他记录（不阻塞）**

- 孤王行囊目前不存在，需新建定义（id 暂定 `lone_king_pack`）。按项目规矩「说明」字段留空，由作者填写。
- 玩家可见文字里护甲上限显示为「护甲」（作者 11-27 规定），内部仍用 `max_armor`。

### 2026-12-13 · P04-0 基线

**用例**　[test_p04_baseline.gd](../../../tests/run/test_p04_baseline.gd)，6 个方法 128 项断言，`bash tools/test.sh --focus test_p04` 通过（云端 Linux，Godot 4.7.1.stable.official.a13da4feb，隔离 XDG 目录）。

**输入样本**　沿用 [P00 冻结样本](../../../tests/fixtures/saves/README.md)：普通用 `packed`（含品质 2 短剑、大地赐福药膏）与 `unlocked`；进阶用 [test_action_preview](../../../tests/run/test_action_preview.gd) 的 `ascension_9` 开局（种子 5、7），A1、A12 在 P04-5 对照时另跑；旧档用 `ruins`、`sealed`、`loot`、`returned`。本步未新增存档样本，也未改任何存档版本。

**实物编号（已核实会重建）**

| 环节 | 代码 | 编号 | 承接关系 |
|---|---|---|---|
| 仓库 → 局内 | [RunState.start](../../../core/run/run_state.gd) 用 `ItemInstance.create` 新建副本，复制 `state` | 新的局内编号（每局从 1 起） | `item_sources[局内uid] = {source: "warehouse", source_uid: 仓库uid}` |
| 局内 → 仓库（撤离、托付、保险箱） | [MetaState._adopt](../../../core/meta/meta_state.gd) | 改用局外计数器重新编号 | 局外不记局内编号；P02 的来源表只在局内存档 |
| 局内读档 | `ItemInstance.from_dict` | 保留局内编号，`reserve_uid_above` 防撞号 | 不变 |

结论：永久词条必须存进实例 `state`（两次换编号都会整份复制）。临时层只在本局有效：P04-1 最终采用「实例上的局内键 + `RunState` 发放记录」，同【基石】`earth_stone` 的做法，回营 `close_run` 摘掉、快照 `layout_of` 不带，见下方 P04-1。

**跨容器字段表（`ItemInstance.state`）**

| 字段 | 局内 → 仓库 | 说明 |
|---|---|---|
| `quality` 品质、`charges` 耐久、`runs` 进出次数、`locked` 玩家锁定、`stack` 压缩摞数、`weight_add` 提炼重量、`growth_*` 生长、晶石装载等 | 保留 | 本体权益 |
| `benched` 不参战、`basis` 本金、`earth_stone` 基石、`run_in` 进局记号 | `_adopt` 摘掉 | 只属于一局 |
| 旧赐福 | 不在 `state`，而是把 `def` 换成派生定义 `<本体>_<神>`（`blessed_of` 记本体） | 随定义走，永久 |
| P04 新增：永久词条 | 计划存 `state.affixes`，保留 | P04-1 |
| P04 新增：大地守护 | `state.temp_layer` 局内键，回营摘掉；发放次数在 `RunState.temp_issued` | P04-1 |

**现有行为记录**

- 搜索：`slice_ruins` 搜索不出包（`include_bags: false`、包池为空），搜索与战利品的赐福替代概率都是 0；`free_mode` 用 `standard` 规则，赐福概率非零，标准包池含铆钉挎包（权重 1）。
- 旧赐福：清单 20 件现在都能走派生（`Blessings.eligible`）。大地的模板只认 ≥5 格的盾甲，派生只换 `def`，编号和实例字段不变，派生后的定义不再派生。
- 额外行动：[RuleEngine](../../../core/battle/rule_engine.gd) 现有两条特例。`fire_free`（蛮神以血还血）不付消耗、不动冷却、照发出手事件；292 的连带出手串里每件只出手一次（`_claim`），靠这个阻止两把阔剑 A→B→A。普通出手的冷却先提交、再查消耗（付不起也走冷却），这是既定设计，P04 的「调用」需要单独的原子扣费，不改这条。
- 回放：[RunReplays](../../../core/run/run_replays.gd) 存每场的战斗结果日志和双方编译棋盘快照，回看不重跑战斗。
- 手算基准：反击小盾（2 格，格挡 4）在普通小包里 4，铆钉挎包里 6，挎包加纱布仍 6，与 P04.md 一致。

**回退办法**　P04 新增字段全部「没有就不写键」，旧档逐字节不变；新增入口都挂在一个开关后，关掉即回到本基线。局内存档若升版，迁移前按 P02 的做法先留 `.v<旧版本>.bak`。

### 2026-12-13 · P04-1 数据与兼容 · 首个交接点（P04-0 + P04-1），尚未提测

**提交**　`21415ba30`（分支 `claude/project-thread-3vgitf`，[PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) 保持开放、不合并）。P04-0 在 `e3a8365df`。

**做了什么**

| 内容 | 文件 | 说明 |
|---|---|---|
| 规则表 | [balance/affix_rules.json](../../../data/authoring/balance/affix_rules.json) | 槽数白 0、绿 1、蓝 1～2、紫 2～3、金 3～4；复杂上限白 0、其余 1（可改 2）；类别 40∶25；候选 flat、pct、edge、room 的首测数值；20 件清单与主属性。运行时直接读，同 power_weights.json，不进 .tres 导入 |
| 校验器与生成 | [item_affixes.gd](../../../core/inventory/item_affixes.gd) | `exclusion` 给出不能有词条的理由；`candidates` 先过滤（主属性必须在基础属性里、留白须有可取得的包能整件装下再空 2 格）；`roll` 先按类别权重抽类别再类内等权，每种最多一次，贴边与留白互斥，空池停下并记 `miss`；`seed_of(局种, 来源, 节点, 提交次数, 物品序号)`，不用编号和时钟 |
| 实例存储 | `ItemInstance.state.affixes = {v, src, slots, rolls:[{id, value}], miss?}` | 没词条不写键。读档只拿掉读不懂的（非表、版本不认识、缺 id 或值），物品保留、其他未知字段原样保留；已抽值照存，作者改规则表不追改 |
| 临时层 | [temp_layers.gd](../../../core/inventory/temp_layers.gd) | 「大地守护」：须有效奉大地、来源为 search/loot、清单里的盾、非旧派生、非固有信仰物、本次远征未发过。挂上后 `Blessings.bless_instance` / `best_candidate` 跳过它（互斥）。读档遇到与旧派生双标的，摘掉新层、保留旧路径并告警 |
| 存读 | [run_state.gd](../../../core/run/run_state.gd) | `RunState.temp_issued`，没有不写键，局内存档不升版 |
| 导入校验 | [content_importer.gd](../../../core/authoring/content_importer.gd) `validate_affix_rules`，[import_content.gd](../../../tools/import_content.gd) | 清单点名的道具须存在且合法，否则导入失败并点名 |

**自测**（云端 Linux，Godot 4.7.1.stable.official.a13da4feb，隔离 XDG 目录）

| 命令 | 结果 |
|---|---|
| `bash tools/test.sh --focus test_p04` | 2 套件 265 项通过（baseline 128、rules 137），0 SCRIPT ERROR、0 非预期 ERROR |
| `bash tools/test.sh --related test_p00 test_p01 test_p02 test_p03 test_p04 test_blessings test_altar test_blessed_fusion test_faith_earth test_save_migration test_save_reliability test_save_interrupt` | 13 套件 2,265 项通过（另两个过滤词 test_layout、test_import 未命中，非失败） |
| `bash tools/warnings.sh` | 0 条（修了 1 条 CONFUSABLE_LOCAL_DECLARATION 后） |
| 隔离 worktree 两次 `tools/import_content.gd` | 两次都「导入成功 1233 份资产」，生成差异 0、幂等 |

**对应验收**

- A2：[test_p04_rules](../../../tests/run/test_p04_rules.gd) 逐件列候选与排除理由（塔盾 12 格无包可留白，单独报原因）；20 件 × 400 种子遍历上下界、复杂上限、互斥、无重复、缺条记录；注入非法配置（主属性不被消费、包、未知类别、不存在的道具）都报出物品与原因；空池终止；白装无条；红装、包、独有、赐福版不入池。
- A3（数据层）：同种子同词条、与实例编号无关；已有词条不重掷；两个实例互不影响；来源与局种进种子。生成挂到搜索与掉落后的整链确定性在 P04-2 补。
- A6（数据层）：词条 JSON 往返逐字节一致；未知版本、坏数据安全回退；临时层回营摘掉、快照不带、局内存读保留、与旧派生互斥。经济去向（出售、托付、改信、合成清除）在 P04-3 接线时补。

**与设计的差异和未做项**

- 旧赐福派生版（`<本体>_<神>`）不在 20 件清单的 id 里，所以不会生成词条。这是按「同件已有旧派生时只走旧路径」理解的，如果派生版也要有永久词条，请在验收页指出。
- 「编辑器和双语帮助」本步未做：目前还没有玩家可见的文字。规则表是手改 JSON；帮助页和界面文字随 P04-4 一起做。
- 词条在编译里的生效（固定、比例、贴边、留白）属于 P04-3，本步只有生成与合法性。

**阻塞**　P04-2（生成入口、孤王行囊进包池）等 [Q-P04-1](#2026-12-13--p04-疑问-q-p04-1阻塞-p04-2-起的生成入口p04-0p04-1-照常推进) 答复。答复前我可以先做 P04-3 中与章节无关的部分（孤王行囊定义与编译、大地守护分层、词条编译生效、试摆共用规则）。

### 2026-12-13 · P04-3 编译部分（进行中，未提测）

**提交**　`9e980a658`、`95204be98`。

| 内容 | 文件 | 说明 |
|---|---|---|
| 孤王行囊 | [lone_king_pack.json](../../../data/authoring/items/lone_king_pack.json)、新字段 `ItemDef.bag_solo` | 3×2、蓝档（rarity 2）、皮革、可旋转（项目里所有物品都能转）。「说明」留空。重量与价值和铆钉挎包一样不写死，按现有算法从稀有度、格数、材质算；实值在 P04-5 提测时列出 |
| 编译三层 | [build_layers.gd](../../../core/battle/build_layers.gd)，[compiler.gd](../../../core/battle/compiler.gd) 第 3b、4c 步 | 词条：固定、比例走既有 `StatModifier` 和定点舍入；贴边用 `EarthHeaven.depths` 的 0 圈判定；留白要整件在一个包里且该包空 ≥2 格。孤王：碰到包的物品（整件在内 + 跨包 + 停用）去重后恰好一件、整件在内、参战、在清单里，按空格给 +1 伤害 / +1 格挡 / +5 护甲。大地守护：只在有效奉大地时，大地 +2；支柱自身 +1，再给四邻接触的另一面参战清单盾 +1（行、列、编号取第一件，多格接触不重复）；穹顶 0 |
| 临时层位置 | `core/inventory/temp_layers.gd` | 从 core/run 挪到 core/inventory，遵守 [test_layering](../../../tests/test_layering.gd)「战斗与背包不认识一局」 |

**自测**

- [test_p04_build](../../../tests/run/test_p04_build.gd) 63 项：A4 手算 4→8→4→8、铆钉挎包 6→6；跨包、停用物占位、清单外、零空格、多格只算一件；词条四种生效与休眠；A5 大地 4（2+2）、支柱合计 2、穹顶 0、不奉大地 0、邻盾按行列编号、停用后顺延、多格接触只 +1；试摆预览与正式编译同值。
- 相邻回归 `--related test_p0 test_bag_effects test_faith_earth test_faith test_compiler test_blessings test_altar test_sets test_displacement test_board_bags test_save test_content`：5,009 项通过。
- 全量 `bash tools/test.sh --full`（9e980a658）：57,939 项中 1 项失败，即上面的依赖方向检查，挪目录后 `--related test_layering test_p04` 359 项通过。0 SCRIPT ERROR、0 非预期 ERROR；静态警告 0（`tools/warnings.sh`）。修完后的全量留到提测前统一再跑。较 P03 的 57,585 项多 354 项，均为新增 P04 用例，无既有方法减少。

**新增设计疑问 Q-P04-2（不阻塞，已按建议实现）**　P04.md 的比例词条写「+5%」，对格挡也适用。但作者 2026-11-11 规定格挡只许整数加减（305，导入校验 `validate_block_integer` 也拦乘算），且盾的基础格挡 2～9，5% 取整后全是 0，会成无效词条。我让格挡组不出比例词条（候选表里排除，理由写 305），格挡组只从固定、贴边、留白里抽。如要改成别的（例如格挡的比例词条换成固定 +1），请在验收页答复。

**Q-P04-1 补充**　孤王行囊「与铆钉挎包同档同相对权重」：正式废墟 free_mode 的普通搜索规则 `include_bags: false`，包只从敌人尸体的 `standard` 包池出（铆钉挎包权重 1），而这个包池与沙漏共用。若选 free_mode，孤王加进 `standard` 会同时影响沙漏；我建议给 free_mode 单独一份包池（复制 standard 再加孤王，权重同铆钉挎包）。请一并答复。

### 2026-12-13 · P04-2 接线（章节开关，等 Q-P04-1 决定开在哪一章）

**提交**　`69a0abf86`。

- 新字段 `ChapterDef.build_sample`（P04 构筑小样）。开局时记进 `RunState.build_sample` 并随局内存档保存，读档按存档的值，旧局没有这个键就走旧路径（A1「旧局不补抽」）。**目前两个魔法废墟都没打开**，等 Q-P04-1 答复后只需在对应章节 JSON 加 `"build_sample": true`（选 free_mode 时另需单独的包池，见上方补充）。
- 来源：普通搜索翻出的新实物现在记为 `search`（以前在离开节点对账时记成 `found`），宝箱 `chest`、大地发掘 `dig` 不算普通搜索。尸体战利品仍记 `loot`。这一条对所有章节生效，属于 P02 来源的细化。
- 生成：开关打开时，普通搜索每翻一次、正常战利品每提交一次，给新实物各生成一次词条。种子 = 局种 + 来源 + 节点 + 提交次数（搜索用该点第几次搜，战利品用 `RunState.loot_commits`）+ 按摆放位置和定义排的序号。读档时恢复的未拾取收获不重掷；搬运、再次进容器不重掷。
- 大地守护：开关打开、有效奉大地时，首件来源为 search/loot 的清单盾正式放进包里（`board.placed` 且整件在包内）就挂上，记进 `temp_issued`。暂存到地面不清（编译不算地面），捡回即恢复；出售成交、确认托付（`SafeModule.lock`）、改信离开大地时清除，次数不退，回购不重发。有效信仰一时断开只算休眠，不清。

**自测**

- [test_p04_flow](../../../tests/run/test_p04_flow.gd) 72 项：开关关闭时搜索结果（件数、定义、顺序）与打开时一致，只多记来源；打开时合格装备都有词条；同种两次（中间把物品编号起点推后 500）词条一致；读档不变；战利品提交计数存读、搬运不重掷；大地守护发放、第二面不发、出发物不发、暂存与捡回、出售清除、回购不重发、托付清除、改信清除。
- P04 四个套件共 418 项通过；相邻 `--related test_p0 test_search test_node_events test_shop test_safe test_chest test_faith test_game_flow test_altar test_blessings test_layering test_run_buffs test_save` 37 套件 6,459 项通过；静态警告 0。

**下一步**　P04-4：测试配置里的一对驱动与被调用物（调用、根事件与父链、原子扣费、回环阻断），战后最多两条可核实事实，「试试留空」演示与获取线索，词条和孤王的提示文字（中英），帮助页。

### 2026-12-13 · Q-P04-1 答复落实与 A5 返修（未提测）

**提交**　代码 `75ceba391`，并入 main `4428f3860` 的合并 `58a31ac51`。

**A5 返修：原因与修复**　编译输入里的有效信仰由 `RunState.compile_player` 写成标签（`FaithTags.tag_of` 得到 `faith:earth`），[compiler.gd](../../../core/battle/compiler.gd) 第 4c 步却拿它和裸 ID `earth` 比较。结果是真实对局里大地守护从不生效；旧测试手填 `&"earth"`，绕开了转换。现在先用 `FaithTags.id_of_tag` 换回神 ID 再比，其他神的标签约定不变。[test_p04_build](../../../tests/run/test_p04_build.gd) 的编译辅助也改为传标签，和真实路径一致。

| 用例 [run_earth_guard_real](../../../tests/run/test_p04_flow.gd)（真实 RunState，`choose_starting_faith(earth)`，护板来源 search，入包时真实发放） | 修复前 `69a0abf86` | 修复后 |
|---|---|---|
| 大地：正式编译 / 试摆 | 2 / 2 ✗ | 4 / 4 |
| 支柱无邻盾：正式编译 / 试摆 | 2 / 2 ✗ | 3 / 3 |
| 支柱 + 右邻出发小盾：自身 / 邻盾（正式编译），邻盾（试摆） | 2 / 4 / 4 ✗ | 3 / 5 / 5 |
| 穹顶：正式编译 / 试摆 | 2 / 2 | 2 / 2 |
| 放回大地 | 2 ✗ | 4 |
| 改信太阳后：标记清除，正式编译 / 试摆 | 2 / 2 | 2 / 2 |

修复前这一组有 8 项断言失败，修复后全部通过。

**Q-P04-1 落实**

1. **入口**：[free_mode.json](../../../data/authoring/chapters/free_mode.json) 加上 `"build_sample": true`，已重新导入。新开的一局记 `RunState.build_sample_version = ItemAffixes.RULES_VERSION`（当前为 1），存档键 `build_sample` 存的是这个版本号。缺键的旧局为 0，走旧路径，读档时不看当前章节。本分支早期存的 `true` 读作版本 1。slice_ruins、clockwork_hourglass、prologue 和 prologue_2 都不开。
2. **搜索放行**：[affix_rules.json](../../../data/authoring/balance/affix_rules.json) 新增 `search_bags: ["lone_king_pack", "studded_satchel"]`。只有开着构筑小样的局，在普通搜索（不含宝箱、发掘）开会话时，才把这份名单放进 `SearchSession.extra_ids`。
   - 名单只进主抽，档内两只包各取基础权重 1，不吃产物表修正。
   - 档内权重按既有做法摊开，所以每一档的总权重不变。保底、件数、遭遇规则都照旧。
   - 共享的 `standard` 包池和 `include_bags` 都没改，所以商店、敌人、其他章节、宝箱和发掘不会多出新包。
   - 导入校验 `validate_affix_rules` 会检查名单：必须存在、必须是包、不能是专属物、必须同一档。
   - 注意：开着的局里，同一个随机数落到的件可能和关着时不同，因为候选列表多了两项，但件数一致。旧测试「开关不改搜索结果」相应改为「开关不改件数」。
3. **旧赐福优先**：搜索和掉落先走原来的 `bless_substitute`。派生出来的实物（定义带 `blessed_of`）被词条排除，也拿不到守护（`TempLayers.refusal`）。已发守护的实物不能再做旧派生（`bless_instance` 返回 null）。已有永久词条的实物之后被赐福时：`ItemAffixes.stat_of` 按 `blessed_of` 的本体查主属性，原值照存照用，不会静默丢失。305 照旧：格挡不出比例候选。

**自然取得路线（A10）**　[run_natural_route](../../../tests/run/test_p04_flow.gd)：正式 free_mode 新局，遭遇曲线不动，对每个普通搜索点直接开会话，一直搜到搜满或遇敌。搜索随机数由节点自己的 `content_seed` 派生，和走到该点的路径无关，所以按「种子 · 节点 · 第几次搜」就能复现。

| 目标 | 首次出现 |
|---|---|
| 孤王行囊 | 种子 4 · 节点 33 · 第 1 次搜 |
| 铆钉挎包 | 种子 1 · 节点 40 · 第 1 次搜 |
| 带词条的清单盾 | 种子 1 · 节点 21 · 第 3 次搜（brass_plating，1 条） |

种子 1～60 的全部普通搜索点里，孤王行囊出现 8 次，铆钉挎包出现 9 次。

**补测**

- `run_chapter_gate`：入口按章节开关和版本标记判断，覆盖旧局缺键和早期 `true` 的情况。
- `run_search_bags`：放行名单只多两项；产物表命中时两包仍等权；稀有度 0～5 每档总权重前后一致；关着的局和发掘会话不放行。
- `run_bless_priority`：大地派生盾先入包时不抽词条、不领守护、不占名额；同批的普通盾后入包时照常生成词条并领到守护。已发守护的不能再派生；存退后守护和名额记录都还在。另一面有词条的盾被赐福后，词条原值保留，编译出的格挡高于同派生、无词条的盾。
- `run_bounds`：新增金档四槽专属断言：金档抽到四槽时最多三条、每次至少缺一条，并统计出现次数，不再借用其他档的缺条。
- `run_illegal`：新增放行包名单的非法配置，校验会点名不同档、不是包、不存在。
- 修了测试辅助 `_dig`：它会改共享的搜索规则资源（遭遇曲线），现在用完还原，避免同一进程里后面的用例受影响。

**结果**

- P04 四个套件共 505 项通过。
- 相邻 `--related test_p0 search node_events loot chest faith blessings altar earth compiler bag_effects layering save content game_flow run_state chapter import`：75 个套件 13,857 项通过。
- 0 SCRIPT ERROR，0 非预期 ERROR，静态警告 0。导入 1234 份资产，重跑无差异。
- 全量测试留到提测前统一跑。

**规则表、编辑器和双语说明的覆盖范围（提测前会再列一次）**　规则表由导入校验和 `ItemAffixes.problems` 两层检查。`bag_solo` 和 `build_sample` 字段已在 `field_text` 里加了中文标签，但独立编辑器能不能编辑这类字典字段，我还没核对，提测前补上。`affix_rules.json` 目前只能手改，编辑器不支持，我建议留到 P05 加工经济时再做。玩家可见的词条、孤王、守护提示文字（中英）和帮助页随 P04-4 一起做。

**下一步**　P04-4。

### 2026-12-13 · 复验反馈返修（对应 acceptance.md「P04-2、P04-3 阶段复验 · Q-P04-2」，未提测）

**提交**　代码 `d3e8bff9e`（基于 `75ceba391`，已并入 main `1f3b36609`）。

**1 · 资源点不放行两只包（A1/A3/A10）**

- 两道闸，判断依据是每次搜索时的实际节点类型和所选种类：
  - 开会话时，资源点（`ResourceNodes.is_resource`）整个会话都不带放行名单。
  - `SearchSession.search()` 里，只要这一次的 `only_tags` 非空（选了材料类，包括同一节点换类），就不把名单传给 `draw_items`。材料回落到普通候选（`other_share`）时也拿不到那两只包。
  - 其他产出照旧。
- 用例（[test_p04_flow](../../../tests/run/test_p04_flow.gd) `run_search_bags`）：
  - 普通点的会话带名单，资源点的会话不带。
  - 直接造会话测第二道闸：会话带着名单、选了 mineral、`other_share = 1`（每件都回落普通候选），200 次 0 只包。对照组同一点不选材料类，200 次能出包。
  - 发掘不放行；开关关着的局不放行。
  - 宝箱会话的 kind 是 chest，不进放行分支（代码路径同发掘）。
- 重跑路线，分开统计：种子 1～60 的普通搜索点共 1,919 次搜索，孤王行囊 8 次、铆钉挎包 8 次。资源点共 707 次搜索，两只包 0 次（断言为 0）。首次出现的位置和上一轮一样：孤王「种子 4 · 节点 33 · 第 1 次」，铆钉「种子 1 · 节点 40 · 第 1 次」，带词条清单盾「种子 1 · 节点 21 · 第 3 次（brass_plating，1 条）」。

**2 · 流程测试补真实前置（A3/A6）**

- 两处恒真记录：
  - 「这次搜到合格装备 N 件」改为断言大于 0。
  - 「没有保险箱模块」的分支删掉，改为断言这一局装了托付。
- 种子不再写死：从原种子往后找第一个「第一个普通搜索点搜三次就有带词条新实物」的种子，并断言找到。`_dig` 也改为只挑普通搜索点，原来会挑到资源点，只出材料。
- 编号起点：两局都开完以后，在第二局搜之前推后编号起点。断言两局同序物品的编号确实不同、定义和词条逐件相同，且至少有一件非空词条。
- 读档：对每件预期保留物，统计它在棋盘、地面、托付格子、待拾取里出现了几处，断言恰好 1 处，再逐条比较词条。不再有「找不到就跳过」的分支。
- 出售和回购走真实商店：
  - `_open_shop` 后把盾挪进商人棋盘，`deal()` 成交。断言守护已清除，且物品只在商人那里。
  - 再挪回自己这边，`deal()` 回购。断言商人那里已没有、自己这边恰好 1 处，放回包里后不重发守护，次数不退。
  - 同时修了原测试的问题：原件先放到地面再捡回时，没有先从地面移除。
- 托付走真实路径：站到免费撤离点，断言 `entrust_open` 为真，放进托付格子后 `lock()`（与 `GameFlow.close_safe` 是同一个调用）。断言守护已清除、恰好 1 处。

**3 · 试摆来源文字（A9）**

- `ui_text` 补上 `trial.search`（搜索 / Search）。会记录的来源有 search、loot、shop、craft、departure、found、warehouse，旧档另有 legacy，都有中英文，用例逐项检查。
- 新增界面用例 `frame_trial_sources`：分别在中文和英文下打开试摆窗口、展开详情，断言来源行显示「来源 搜索」/「Source Search」，并且没有露出键名。

**4 · 金档四槽（Q-P04-2 确认）**

- 所有档位改为「不许少抽」：实际条数必须等于 min(槽数, 合法候选能凑出的最多条数)。最多条数 = 数值类合法候选数 + 空间类至多 1 条（贴边与留白互斥，且受复杂上限限制）。
- 金杖的合法候选齐全（固定、比例、贴边、留白都在），断言四槽时正好三条、缺一条，金档四槽每次恰好缺一条。
- 空池全记缺的用例单独保留。

**5 · 编辑器和规则表**

- 发现并修复：`bag_solo`、`build_sample` 的中文标签被我写进了 `ENUM_LABELS`，编辑器里显示的是英文字段名。现已移到 `LABELS`；道具编辑器「包」分组也加上了 `bag_solo`。
- 同一行里，468 留下的 `bag_wear_free`、`bag_value_mult`、`bag_weight_mult`、`eat_*`、`wild*` 等标签也放在 `ENUM_LABELS`，编辑器里同样显示英文。这些不属于 P04 范围，我没动，请决定是否另行处理。
- 编辑器往返：
  - 新脚本 [p04_fields_roundtrip.js](../../../tools/editor_app/web_tests/p04_fields_roundtrip.js)。起后台 `server.gd` 后，用 Playwright 打开孤王行囊，确认表单里显示「独占时每个空格的加成」，在页面上改名字（无关字段），再通过页面的保存按钮存盘。
  - 结果：JSON 里 `bag_solo` 完整，说明仍为空，页面无报错。再导入一次后，`.tres` 也只有名字那一行变了，`bag_solo` 还在。验证完已 `git checkout` 放回。
- `build_sample`：章节没有独立编辑器，按手改 JSON 维护。导入器的规范格式检查要求它写在导出器的位置，本轮第一次提交时就因位置不对被拦下，可以作为证据。
- [affix_rules.json](../../../data/authoring/balance/affix_rules.json) 新增 `field_notes`，逐项说明每个字段。导入校验新增结构检查，出错时报出位置，例如 `slots_by_rarity[2]`、`complex_cap_by_rarity[1]`、`category_weights.space`、`candidates.flat.values.block`、`candidates.pct.percent`、`candidates.edge.excludes`、`items.knife`。用例里注入了这 7 种错误，逐个断言报告能点名到位置。
- 二次导入：连续导入两次，都是 1234 份资产，工作区无差异。

**结果**

- P04 四个套件 562 项通过，其中 `frame_trial_sources` 14 项。
- 相邻 `--related test_p0 search node_events loot chest safe shop faith blessings altar earth compiler bag_effects layering save content game_flow run_state chapter import ui_text field_text editor authoring bare_text resource`：98 个套件 18,667 项，0 失败。另有 2 项「未覆盖」，是过滤词 ui_text、field_text 没有对应的套件名，不是用例缺失。
- 0 SCRIPT ERROR，0 非预期 ERROR，静态警告 0。
- 全量测试留到提测前跑。

**未测**　网页编辑器只用 Playwright 驱动做了往返，没有真人点击。

**下一步**　P04-4。

### 2026-12-14 · 第三轮复验返修（对应 acceptance.md「P04-1～3 返修复验 · d3e8bff9e」与「相邻测试命令需更正」，未提测）

**提交**　代码 `9950706d8`（已并入 main `57408fcc4`）。

**1 · 词条规则表导入校验（P04-1 / A2、A12）**

- 原因：旧校验没有先检查类型就开始遍历和转换。`excludes: 42` 在遍历时脚本出错，报告里却没有错误，导入照样成功；`search_bags` 写成字符串时被逐字遍历，没有报错；`int(1.5)` 被截断成 1。
- 修复：`_validate_affix_shape` 先逐项检查容器和元素类型，再检查整数值，每条错误都写明字段位置和原因。`version` 不许小数；`percent` 改为正整数百分点，默认仍是 5，0.5 和 0 都会被拒；`complex` 必须是布尔值；`excludes` 必须是候选 id 列表。物品和放行包两段，只有各自的容器和元素类型都对时才遍历；类型错误在前面已经报过。`field_notes` 已同步。
- 真实导入证据：[tools/p04_affix_import_cases.sh](../../../tools/p04_affix_import_cases.sh) 在临时 git worktree 里用 `tools/import_content.gd` 逐例注入。每例先删掉 `data/items/lone_king_pack.tres`，用来检查导入有没有写资产。逐例输出：
```
good_1 exit=0 0 script errors; 导入成功：1234 份资产，38 条警告
good_2 exit=0 0 script errors; diff lines after two imports: 0
excludes_number exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：candidates.edge.excludes：要是候选 id 的列表（现在 42.0）
search_bags_string exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：search_bags：要是道具 id 的列表（现在 "lone_king_pack"）
version_fraction exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：version：要整数 1（现在 1.5）
percent_fraction exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：candidates.pct.percent：要正整数百分点（现在 0.5）
percent_zero exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：candidates.pct.percent：要正整数百分点（现在 0.0）
items_not_table exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：items：要是「道具 id → 主属性」的表（现在 ["knife"]）
candidate_not_table exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：candidates.flat：要是表（现在 3.0）
values_not_table exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：candidates.flat.values：要是表（现在 [1.0]）
block_fraction exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：candidates.flat.values.block：要非负整数（现在 1.5；格挡只许整数加减，305）
slots_bad_row exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：slots_by_rarity[2]：要 [下限, 上限] 两个非负整数、下限 ≤ 上限（现在 [3.0,1.0]）
bag_not_bag exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：search_bags[1] 'knife'：不是包
complex_not_bool exit=1 script_errors=0 named=yes asset_written=no | ✗ balance/affix_rules.json　affix_rules：candidates.edge.complex：要 true / false（现在 "yes"）
```
  12 个非法配置全部退出 1、点名字段、无脚本错误、没有写资产。合法配置连续导入两次无差异；恢复后再导入一次，也无差异。

**2 · 流程测试前置（P04-2 / A1、A3、A6）**

- `run_loot_stamp`：先断言原件在 `pending_loot` 里，否则失败并结束；拿出来的必须是原件本身；读档为空即失败。
- `run_determinism`、`run_bless_priority`：读档为空即失败；要核对的实物集合为空也失败。
- `run_search_bags`：关入口对照必须开得了局、找得到普通搜索点、开得了会话，任何一步缺失都失败。
- `run_switch_and_sources`：关着的局必须找得到普通搜索点。
- `run_natural_route`：断言实际跑完 60 局（`P04 路线 · 实际跑完 60 局`），普通点和资源点都实际搜过。
- 新增 `run_resource_switch`：同一个资源点开着「选种类」，走事件屏 `choose()` → 搜 → `pause_search()` → 换另一种 → 再搜，共换 12 回，两种都选过。断言每一次都按材料类抽、会话不带名单。第一回之后往会话里硬塞名单，再测第二道闸，整个过程两只包都是 0 次。

**3 · 相邻命令（按更正）**

`bash tools/test.sh --related test_p0 search node_events loot chest safe shop faith blessings altar earth compiler bag_effects layering save content game_flow run_state chapter import test_buff_editor test_author_090 editor authoring bare_text resource`

退出码 0，99 个套件 18,870 项通过，跳过 0，未覆盖 0，0 SCRIPT ERROR，0 非预期 ERROR。P04 各套件的项数也在这次统计里（flow 241、rules 173、baseline 127、build 63，合计 604），不另行相加。`--focus test_p04` 单跑：604 项，退出码 0。静态警告 0。

**4 · 468 遗留标签**　按答复不纳入 P04，等另行登记。

**下一步**　P04-4。

### 2026-12-14 · P04-4 调用与资源（A7）、触发链与回环（A8）· 阶段记录，未提测

**范围**　只在测试配置里接一对驱动和被调用物，没有正式内容用到它，完整的机关匣和星轨留到 P08。新效果 `CallItem`（`core/battle/effects/call_item.gd`）。编译器 `resolve_calls` 规则：带这个效果的件调用原点左边一格的那件参战物，被调用的那件打上 `stopped`。

**引擎**
- 发动类型：每次出手都带 `kind`，取值为 auto（自主）、chain（连带）、enchant（听宿主自己出手的附加规则）、extra（额外行动 `fire_free`）、call（调用）、copy（预留：现有内容里没有复制机制）。出手事件的载荷里有 `kind`、`root`、`parent`。
- 触发链：效果在自己那一下的因果里结算，因果里发出的事件都记进 `BattleContext.event_meta`（父、根、名字）。用 `parent_chain(seq)` 可以逐事件重建父链。每次自主都是自己的根，所以不同根、同一帧的多次合法出手不会被合并。
- 被调用物停掉自主，`schedule_rule` 不排它。驱动自主出手时调用一次，规则如下：
  - 只忽略被调用物自己的冷却：不检查，也不推进；
  - 耐力、法力、充能、次数和必要条件都照查，全部满足后才一次扣完（原子）；
  - 被拒绝时左边分文不扣，也不退还右边；
  - 被调用算一次「轮到」：`ChargeCost` 的「攒 N 次放一发」照常攒，和自主到点一样，被拒绝时也攒（攒的是机会，不是扣费）。
- 只有自主能驱动调用。连带、附魔、额外和调用来的出手都会被拒，原因记为 `not_auto`，所以调用不能递归。
- 调用记录写进 `BattleContext.calls`，成功和拒绝都记。字段有时刻、驱动、被调用物、父、根、种子、成败、原因、扣前和扣后耐力、实际扣量、出手 seq；记内部日志时同时写一行。
- 回环：沿用 292 的「同一串里每件只出手一次」，那是按因果路径拦，不是全局次数。被拦下的那一下效果照放、不再发出手，这一行为没有改。新增的是诊断：`BattleContext.loops` 记录被拦件、根、父链和种子。
- 额外行动（蛮神【以血还血】的 `fire_free`）的行为不变：不付消耗、不动冷却，照常发出手事件，只多记了 `kind: extra` 和父、根。

**测试**　新套件 `tests/battle/test_p04_call.gd`，9 个用例 116 项。全部走正式入口：棋盘 → `BattleCompiler.compile` → `BattleSim.run_context`。基线耐力回复为 0，便于按余额核对。
- 停自主：被调用物单独放时 3 秒出手 6 下；和驱动配对后 3 秒只出手 3 下，全是调用类。左边没有东西时记 `no_callee`。
- 忽略冷却：被调用物冷却设 100 秒，3 秒里照样被调用 3 下，它的规则状态没被改动。
- 资源（刚够 / 差一 / 全空），按调用记录核对前后余额：
  - 耐力：付 10 时有 10 → 成功剩 0，有 9 → 拒绝剩 9，有 0 → 拒绝剩 0；
  - 法力：付 6 时同理；
  - 充能：攒 3 次的规则，已攒 2 → 这一下成功并清零，已攒 1 → 拒绝、攒到 2，已攒 0 → 拒绝、攒到 1；
  - 次数：全场 2 次，已用 1 → 成功，已用 2 → 拒绝；连续 3 次调用只出手 2 下，第 3 次原因为 `cost`。
- 必要条件：生命 40% 不满足「不低于 50%」，耐力 20 一分不扣；层数 1 不够 2，耐力和层数都不扣。
- 右侧失败：右边耐力 5 付不起 10，没有出手，也没有调用记录。
- 抢最后一份：耐力 10、两边各要 10 时，右先扣，调用时扣前余额已是 0，左被拒，最后剩 0，不是 −10，也不退。耐力 20 时两边各扣 10。
- 只有自主能驱动：连带来的驱动记 `not_auto`。三件排成 C←B←A 时，A→B 成功，B→C 被拒为 `not_auto`。额外行动：耐力和冷却状态前后一致，出手事件带 `free` 和 `extra`，不驱动调用。
- 触发链：两次自主是两个不同的根；被调用出手的父链是「调用 ← 自主」；效果事件的父链可以一路追到自主。两件相同的件在同一刻各出手一次，两个根、两下伤害都算。
- 回环：A 自主 → B 连带 → A 被拦。没有撞到派发上限，合法伤害 3 点一下不少，`loops` 一条，内容如下：
  `{"uid": A, "root": 1, "chain": [{seq 6, kind chain, uid B}, {seq 1, kind auto, uid A}], "seed": 4242}`
  跑 3 秒是 3 轮，B 每轮被带出手一次，每轮各有一条诊断。
- 记不记内部日志：出手序列、调用记录（含拒绝）和余额逐条相同；内部日志里每次调用一行。

**命令**
- `bash tools/test.sh --focus test_p04_call`：116 项，退出码 0。
- `bash tools/test.sh --related effect compiler replay brute skill battle test_p04`：72 个套件 7,539 项，退出码 0，0 SCRIPT ERROR。
- 静态警告 0。

**待 Codex 确认（不阻塞，先按下面的默认做）**
- 弹药：现行战斗里没有逐发扣的弹药池。箭和晶石是装载的，供给次数按场扣（148），战斗中不减，所以「弹药刚够 / 差一 / 全空」现在没有可测的对象。默认做法是 A7 的资源项按耐力、法力、充能、次数和必要条件验，弹药留到 P08 机关匣有逐发弹药时再验。
- 轮读：被调用的法杖或弓不推进轮读序号（序号挂在冷却层，调用不动冷却），所以每次被调用都读同一颗。测试配置里没有用到这种情况，默认留到 P08 再定。

**下一步**　战后事实（A9），接着是「试试留空」演示和说明文字（A10），然后旧回放兼容。

### 2026-12-14 · P04-4 战后事实（A9 的反馈部分）· 阶段记录，未提测

**规则**　`core/battle/post_battle_facts.gd`（`PostBattleFacts.of(result, side)`）只读 `BattleResult.log`，最多两条，用的都是实际发生的量：
- 耐力不够错过出手：来自跳过事件新增的 `short = "stamina"`。缺的是哪种资源就记哪种；次数、充能、条件没过的不带这个字段，不算错过。
- 实际防护有两种。格挡：伤害事件的 `block` 是真减掉的点数，新增 `block_uid` 记生效那面盾。护甲：`absorbed` 是真吸收的点数。
- 反击：伤害事件新增 `counter`。判定只看因果链：打出这一下的是一次连带出手，触发它的是出手方自己挨的那下伤害（`DamageResolver.is_counter`）。同一件平时按冷却打出的伤害不算。
- 聚合与挑选：按物品与原因聚合。先挑一条错过出手（次数最多的那件），再按点数挑防护或反击；一类没有就由另一类补，凑不够就少报，没有证据就不报。每条带第一条证据的时刻和它在记录里的下标。
- 不重跑、不发奖、不预报胜率。正常播放、跳过和回放簿用的是同一份记录。

**显示与链接**
- 战斗屏：事实放在铜面板底栏左半，紧靠「继续」，播完或跳到底才出现，重播时先收起。点一条会打开本局回放簿：错过出手和反击按那件道具筛选，格挡和护甲两方都显示（证据行是对面打过来的那一下）；然后跳到证据那条事件写成的那一行，回放停在那一刻。回放簿打不开时，就打开小战记并跳到那一刻。
- 回放簿：事实放在左栏，场次列表和筛选键之间，点了效果相同。
- 战记新增一行「X的Y耐力不够，没能出手」，挂在那件道具上，事实链接到的就是这一行。

**文字**（中英文）`fact.*` 与 `log.stamina_short`。名字查不到时只报原因，不点名，例如「【格挡】实际挡下 9 点伤害」。

**旧回放**　缺 `short`、`counter` 时这两类当作没有证据，不报。缺 `block_uid` 时格挡只报原因。不报错，也不猜。

**测试**　新套件 `tests/battle/test_p04_facts.gd`，5 个用例 56 项：
- 记录聚合与挑选：错过出手优先，格挡 6 > 反击 5 > 护甲 2，最多两条；平常出手的伤害不算反击；0.3 点不报；什么证据都没有就不报。
- 旧记录降级；名字用整数或字符串 uid 都能查到。
- 正式战斗（棋盘 → 编译 → `BattleSim.run_context`）：
  - 耐力 20、一下要 15 的武器错过 3 次；攒充能没过的不算。战记里正好 3 行「耐力不够」，事实指向的事件正好是第一行。
  - 带着 3 点格挡但没挨打：不报（静态加成不算实际减伤）。挨 3 下：格挡 9 点，记在那面盾上。
  - 挨打时连带打回去 4 点：反击 12 点；它自己平常打出的 1 点没被标成反击。
- 同一份记录：存档转成 JSON 再读回，事实逐字段相同。
- 画面（帧测试）：还在播时不出，跳到底出现两行，文字点名、数值正确；点第一行打开战记、跳到 2.0 秒；重播时收起；中英文文字都非空、没有残留的 %。

**截图**　[`tools/p04/facts_shot.gd`](../../../tools/p04/facts_shot.gd) 跑的是真实对局（探针把玩家基线改了，其余走正式流程）：跳到底 → 底栏事实 → 点第一条 → 回放簿。中英文各小、中、大三档字号，共 12 张，裁好放在 [docs/reports/testing/evidence/2026-12-14-p04-facts/](../../reports/testing/evidence/2026-12-14-p04-facts)。行宽 273～410 px，都没有被裁切。回放簿点开后战记滚到证据那一行：「0.6s 刺客使用匕首造成了 4 物理伤害（格挡抵消 4，生命未受损）」。没有在真实对局里逼出「耐力不够」：顶栏耐力上限另有来源，没有被探针覆盖。两行的版式由帧测试覆盖。真实鼠标操作做不到，这里用的是按键信号。

**命令**
- `bash tools/test.sh --focus test_p04_facts`：56 项，退出码 0。
- `bash tools/test.sh --related effect compiler replay brute skill battle test_p04 narrat english bare_text log damage meter layering`：83 个套件 8,760 项，退出码 0，0 SCRIPT ERROR，0 非预期 ERROR。
- 静态警告 0。

**说明**　反击小盾（riposte_buckler）的效果是「被格挡后加 damage_dealt 轴」，本身不造成伤害，所以它不会出现「反击」事实，只有「格挡」事实。如果它带来的增伤要算作「反击贡献」，需要另定口径（增伤难以按件归属）。现在的默认做法是不算。

**下一步**　A10 里的「试试留空」演示和获取线索，以及词条、孤王、守护的说明文字。

### 2026-12-14 · 复验 8642eefc3 返修（导入漏检、脚本可靠性、A7 边界、弹药、A8 跳过与旧回放）· 未提测

**1 · 词条规则表三种漏检（A2、A12）**
- `candidates.pct` 缺 `percent` 时报错；`flat`、`edge`、`room` 缺 `values` 时报错；不认识的候选 id（如 `flatt`）报错。运行时只认 flat、pct、edge、room 四种（`ContentImporter.AFFIX_CANDIDATES`）。
- 合法的情况照常通过：空候选池，以及只给一种主属性（按主属性筛选，格挡盾抽不到只写了伤害值的定值条）。单元测试和真实导入都有覆盖。

**2 · 导入逐例脚本（[tools/p04_affix_import_cases.sh](../../../tools/p04_affix_import_cases.sh)）**
- 合法导入（good_1、good_2、good_3，以及两个合法变体）只要退出码非零、出现脚本错误、没有「导入成功」或产物有差异，整个脚本就非零退出。
- 负例改为检查全部产物：导入后 `data/` 下除 authoring 以外没有任何文件被新写或改动（`find -newer` 标记），同时检查哨兵文件没有被重建。
- 实测结果：
```
good_1 exit=0 script_errors=0 success_line=yes diff_lines=0
good_2 exit=0 script_errors=0 success_line=yes diff_lines=0
（原 12 个负例全部 exit=1 script_errors=0 named=yes sentinel_rewritten=no products_touched=0）
pct_no_percent exit=1 … products_touched=0 | candidates.pct.percent：比例条要写正整数百分点（现在缺）
flat_no_values exit=1 … products_touched=0 | candidates.flat.values：要写「主属性 → 非负整数」的表（现在缺）
edge_no_values exit=1 … products_touched=0 | candidates.edge.values：…（现在缺）
room_no_values exit=1 … products_touched=0 | candidates.room.values：…（现在缺）
unknown_candidate exit=1 … products_touched=0 | candidates.flatt：不是认得的候选（只有 flat, pct, edge, room）
good_empty_pool exit=0 script_errors=0 success_line=yes
good_one_stat exit=0 script_errors=0 success_line=yes
good_3 exit=0 script_errors=0 success_line=yes diff_lines=0
RESULT PASS
```
  两个合法变体的 diff_lines=1 是被改动的规则表本身（输入文件），跑完已恢复。

**3 · `run_resource_switch`**
- 每轮按 `searched` 信号收集这一轮新翻出的东西，不再读累计的 `found`。每轮另外实际搜 3 次。
- 每轮的断言：会话标签等于这一类配置的标签；实际搜索次数 ≥ 3；有产出；产出里有这一类的东西。最后断言实际跑完 12 轮。
- 实测（三类轮换）：`1:mine 搜3 出6 同类5 | 2:grove 搜4 出8 同类8 | 3:remains 搜4 出8 同类5 | … | 12:remains 搜4 出8 同类6`，两只包 0 次。第 2 轮起是 4 次，因为选类本身会先搜一次。

**4 · A7 边界**
- 同一下带两个 `CallItem` 只调用一次，第二个记为 `already_called`。3 秒里左边只出手 3 下，不是 6 下。
- 同种资源几笔合计付不起就拒绝（`RuleEngine.unpaid`）。修复前，两笔各 6、余额 10 时，每一笔单看都够，第二笔扣到 0 就停，实际只付了 10（越权消耗）。现在拒绝，耐力 10 一分不扣，效果不放；余额 12 时扣 12。自主出手走同一个判定，也一样拒绝。只有一笔消耗的情况行为不变。
- 调用记录把充能机会和实际扣费分开：`opportunity` 是攒了多少机会，`paid_state` 是真扣掉的次数或充能，`spent` 是真扣掉的资源。实测：拒绝时 opportunity {charges: 1}、paid_state {}；成功时 opportunity {charges: 1}、paid_state {charges: −3}；次数类 opportunity {}、paid_state {uses: 1}。

**5 · 弹药（按答复）**　逐发弹药池标为「不适用」，不计通过。补测装载与按场供给：
- 法杖加火晶石，配不配驱动，`fed_uids` 都是一颗晶石，装载表相同。
- 被调用 3 下，三下都读到晶石（火焰），装着晶石不耗耐力（247），调用记录的实际扣费为空。打完 `fed_uids` 仍是 1 个，耐久结算按 fed 每颗扣 1，所以一场只扣一次；战斗本身不动晶石耐久。
- 没装晶石的木棍：被调用一次付 6 点耐力，和它自主出手一次付的一样（自主那次从内部日志读出），余额正好少 6。

**6 · A8 跳过与旧回放**
- 正常播放（8 倍速逐帧放完）和跳过：战记逐行相同，战报相同，战后事实相同，并且等于从记录算出的那一份。
- 旧回放：从新记录里删掉 kind、root、parent、short、block_uid、counter，写成回放文件后再读回。事件一条不少。旧回放的战记等于新战记去掉「耐力不够」那几行。事实降级为只报格挡，不点名。回放画面能放能跳，出一行「【格挡】实际挡下 9 点伤害」。

**命令**
- `bash tools/test.sh --related test_p0 search node_events loot chest safe shop faith blessings altar earth compiler bag_effects layering save content game_flow run_state chapter import test_buff_editor test_author_090 editor authoring bare_text resource effect replay brute skill battle narrat english log damage meter staff crystal`：退出码 0，166 个套件 24,541 项通过，跳过 0，未覆盖 0，0 SCRIPT ERROR，0 非预期 ERROR。
- 其中 P04 各套件：flow 301、rules 182、baseline 127、build 63、call 152、facts 77。这些都包含在上面的统计里，不另加。
- 静态警告 0。
- `bash tools/p04_affix_import_cases.sh`：RESULT PASS，退出码 0。

**下一步**　「试试留空」演示与获取线索（A10 的前半），以及词条、孤王、守护的说明文字。

### 2026-12-14 · P04-4「试试留空」演示与获取线索（A10 前半）· 阶段记录，未提测

对应 [P04.md](P04.md)「发现与一次可选体验」第 3 条。

**入口**
- 条件：新版废墟（构筑小样新局）的普通搜索，正常结算（自己走 `left` 或搜满走 `exhausted`），至少真搜过一次，而且账号上还没处理过。地图右下角出一张非阻塞入口卡，有【试试】【跳过】两个按钮，卡片会让开右下那组读数。
- 不给入口的情况：遭遇、脱身、资源点、宝箱、发掘、旧路径的局，以及内容里缺了四件演示定义中任何一件。
- 体验状态只记在账号上：`MetaState.coach_seen` 写 `p04_empty_slot` 表示处理过；按了【完成】时再在 `coach_done` 写同一个键，表示真摆过。只有按【跳过】、关掉演示窗或按【完成】才记处理过。卡还开着时存读档，下一次合格的搜索还会给。处理过就不再主动给。
- 收起后告示卷给一句来源线索：「孤王行囊和铆钉挎包可在废墟的普通搜索中找到。」（英文同义）。

**隔离**（`EmptySlotDemo.build`）
- 演示跑在一份草稿局上。只借这局的编译条件（信仰、角色、基线等，和试摆 `measure` 用的同一组键）。棋盘尺寸和实盘一样，但是空的。孤王行囊放在左上，反击小盾在包里，铆钉挎包和一卷纱布放在暂存。四件都是正式定义。
- 物品编号从 1,000,000,000 起借用，建完把计数器拨回。草稿局不开新局、不装模块、不进存档，窗口关掉就丢弃。
- `LayoutTrial` 新增沙盒模式：不留检查点，`confirm()` 一律拒绝（原因 `trial.demo_refuse`）。演示窗没有【确认摆放】，换成【完成】，所以演示布局在两层上都提交不到实盘。
- 实测：建草稿局前后，实盘 `to_dict()` 逐字节相同，编号计数器相同，`rng` 相同。地图流程里从【试试】到【完成】，实盘存档同样逐字节不变。

**演示窗**（P03 试摆窗加演示模式）
- 玩家亲手加减纱布、换包、旋转、撤销。右栏读正式编译：起点 8，放纱布后 8 ↓ 4，拿走回 8，换铆钉挎包后 8 ↓ 6，挎包里加纱布仍是 6，盾旋转后仍独占 8。
- 条件和差值那句放在右栏最上面，按当前语言取正式名。顶端那一行只写操作说明，这样大字号时也不会压住棋盘。
- 帮助重看：背包窗「试摆」旁边加了【试试留空】，只在构筑小样新局出现。重看走同一个窗口，关掉也算处理过。

**测试** `tests/run/test_p04_demo.gd`（96 项）
- `run_build_isolated`：实盘存档、编号、随机数不动；四件演示副本都用借来的编号，没有一件在实盘；起点格挡 8；确认被拒；试过以后实盘仍不变。
- `run_demo_moves`：8 → 4 → 8，撤销两次，换挎包 6，挎包加纱布 6，旋转后 8。
- `run_offer_rules`：left 和 exhausted 给入口；encounter、slipped、非普通搜索、没有账号都不给；旧路径的局、资源点、宝箱都不算；跳过和完成记的状态对；存读后还在；没处理就存读，下次还给。
- `frame_map_offer`：真实的 game.tscn 和地图屏。第一次普通搜索结算后出卡，卡在右下、整张在屏内、不阻塞。跳过后卡收起，账号存档里写了处理过，告示卷有来源线索；第二个点再搜不再给。清掉状态再搜第三个点，卡又出现；按【试试】开演示窗，窗里没有【确认摆放】、有【完成】，右栏写「8 ↓ 4」。完成后记处理过和真摆过，实盘存档和编号都不变。
- `frame_bag_review`：背包窗有重看入口，带着账号；打开、关掉后记处理过。旧路径的局没有这个入口。

**截图**　[evidence/2026-12-14-p04-demo](../../reports/testing/evidence/2026-12-14-p04-demo)：中英文 × 小、中、大三种字号，每组都有入口卡和放纱布两张。中号另有起点、换挎包、展开详情、来源提示。探针 `tools/p04/demo_shot.gd` 走的是真实开局、真实搜索和真实按钮。

**命令**
- `bash tools/test.sh --related test_p0 trial layout bag_window bag hud map_screen bare_text fonts english ui_text layering coach save meta continue node_screens game_flow search`：98 个套件 11,672 项通过，0 失败，0 SCRIPT ERROR，0 非预期 ERROR。唯一的「未覆盖」是过滤词 `ui_text` 没有命中任何套件，不是用例问题。脚本退出码因此是 1。
- 静态警告 0。

**已知**
- 孤王行囊还没有道具图，棋盘上画成深色方块加名字。这一项属于美术，本轮不做。

**下一步**　词条、孤王、守护的说明（短提示写条件和差值；详情分列永久、包内、本局和失效原因；中英文）。

### 2026-12-14 · 复验 b9d231d9f 返修（A7 拒绝原因与装载耐久、A1/A3 换类首搜、A12 导入脚本）· 未提测

对应 [acceptance.md](acceptance.md)「P04-4 战后提示与返修复验 · 68e7bd52d」的「请 Claude 随后续提交补齐」三条。

**1 · A7**
- 拒绝原因按合计写：`RuleEngine.unpaid` 发现同种资源几笔合计付不起时，交回一份合计副本（`ResourceCost.as_total`），`trace_info` 写合计的 need，并带上笔数 `parts`。单笔付不起时照旧，不写 `parts`。
- 实测两笔各 6、余额 10：调用记录写 `need 12 / have 10 / parts 2`；自主出手的内部日志 `rule_skip` 也写 `need 12 / have 10 / parts 2`。单笔 6、余额 4：写 `need 6`，没有 `parts`。
- 装载耐久走真实结算：新套件 `tests/run/test_p04_call_run.gd`。真实开局，法杖加火晶石，在第一个战斗点用 `fight_content` 打一场，`WearModule` 按 `battle_finished` 结算，前后读晶石的实际剩余次数。
  - 对照组（法杖自己出手，6 下伤害）：27 → 26。
  - 被调用组（配驱动，法杖停掉自主，被调用出手 6 下）：27 → 26。
  - 两组差值都是 1，不再凭 `fed_uids` 长度推断。

**2 · A1、A3 换类首搜**
- 会话是在 `choose` 里开的，开完会马上自动搜一次。现在在 `search_opened` 上挂监听，会话一开就接上 `searched`，所以第 1 轮的首搜也能收到。
- 逐轮核对三件事：选类那一下信号收到 1 次；本轮共 4 次（自动 1 + 手动 3）；信号次数等于 `searches_done` 的增量，信号收到的新增件数等于会话累计 `found` 的增量。
- 实测：`1:mine 搜4 出8 同类7 | 2:grove 搜4 出8 同类8 | … | 12:remains 搜4 出8 同类6`，12 轮每轮都是 4 次，两只包 0 次。上一版第 1 轮只记到 3 次，就是漏了首搜。

**3 · A12 导入脚本**
- 合法变体不再传 -1。产物差异只排除这一例改过的输入文件（`affix_rules.json`），`data/` 下其余文件必须零差异。`good_1`、`good_2`、`good_3` 不排除任何文件，也要零差异。
- 先跑一次引擎导入（`--import`），把日志写到 `engine_import.log`，检查退出码，并查 `SCRIPT ERROR / Parse Error / Could not find type`，任何一项不对整个脚本失败。每一例导入的日志也按同样的模式查。
- 反证：新建 worktree、跳过引擎导入，直接跑 `import_content.gd`，得到退出码 1 和 `SCRIPT ERROR: Parse Error: Could not find base class "CliTool"`。这种情况现在会被判失败，不会被当成成功。

```
engine_import exit=0 script_errors=0
good_1 exit=0 script_errors=0 success_line=yes diff_lines=0 | 导入成功：1234 份资产，38 条警告
good_2 exit=0 … diff_lines=0
（17 个负例全部 exit=1 script_errors=0 named=yes sentinel_rewritten=no products_touched=0）
good_empty_pool exit=0 … diff_lines=0 (excluding input data/authoring/balance/affix_rules.json)
good_one_stat exit=0 … diff_lines=0 (excluding input data/authoring/balance/affix_rules.json)
good_3 exit=0 … diff_lines=0
RESULT PASS
```

**命令**
- `--script res://tests/run_tests.gd -- /test_p04_call`：2 个套件 167 项通过（call 161 + call_run 6）。
- `-- /test_p04_flow`：337 项通过。
- `-- /test_p04_demo`：96 项通过（上一条记录）。
- `bash tools/p04_affix_import_cases.sh`：RESULT PASS，退出码 0。
- 静态警告 0。

**按 A9 设计答复**　真实鼠标验证两行长英文、大字号、继续按钮和战记定位：我这边只能做信号测试和截图，真人操作要放到提测的「未覆盖」里，由真人体验补上，两者在提测记录里分开写。

**下一步**　词条、孤王、守护的说明（中英文）。

### 2026-12-14 · P04-4 词条、孤王、守护说明（A10 后半）· 阶段记录，未提测

对应 [P04.md](P04.md)「发现与一次可选体验」第 4 条。

**做法**　新文件 `ui/inventory/build_tip.gd`（`BuildTip`）。判定全部读 `BuildLayers`，也就是编译和试摆共用的那一份，这里只负责把结果写成字。

- **短提示**（悬浮窗正文）：每层一行，写条件和差值，例如「包内 · 孤王行囊：独占，空 4 格 → 格挡 +4 ✓」。
  - 没生效的写「休眠」（词条、守护）或「失效」（孤王）并写原因：「失效：纱布也在这个包里」「休眠：包里只空 0 格，要 ≥ 2 格」「休眠：没有奉大地」。
  - 不在棋盘上（仓库、商店）只写词条和条件，不写状态。
- **详情**（固定悬浮窗后接在正文后面）：标题「构筑加成」，按「永久 / 包内 / 本局」分列，生效的打 ✓、没生效的打 ✗，最后一组「失效原因」逐条写原因。重复固定、固定着重填都只接一份。
- **失效原因点名**：孤王行囊的第二件（含跨在包上的）、跨包那件、没参战那件、清单外那件、零空格。孤王行囊自己的悬浮窗写规则（伤害 +1、格挡 +1、护甲 +5，不说「护甲上限」）和现在谁独占、加多少；失效时点名包里的几件。
- **大地守护**：写所在层和差值（大地 +2；支柱 +1，并点名相邻接受的盾 +1，或写「旁边没有能接的盾」；穹顶写没有加成）。接受的盾写是谁、在哪一层给的。
- **试摆**（玩家用自己的装备，从背包进 P03）：比较里列出构筑行的增减。例如放进纱布后有一行「− 反击小盾 包内 · 孤王行囊：独占…」和一行「+ 反击小盾 … 失效：纱布也在这个包里」，另有差值「8 ↓ 4」。真实试摆照常可以确认。不会自动腾格。
- **中英文**同义（`build.*` 共 35 个键）。颜色之外，状态都有字（✓ / ✗ / 休眠 / 失效），差值都有箭头和单位。

**测试** `tests/run/test_p04_tips.gd`（84 项）
- `run_solo_rows`：独占写空格和差值、有 ✓ 和箭头；第二件进包点名；停用点名；跨包点名；包自己写现在的状态、三种主属性、不说「护甲上限」。中英文各跑一遍。
- `run_affix_rows`：固定 +1、比例 +5%；不在棋盘上只写条件、不写状态；贴边生效 ✓；留白按包里空几格判；塞满后写「只空 0 格，要 ≥ 2」；详情有「永久」组和「失效原因」组。
- `run_guard_rows`：大地 +2；不奉大地写休眠；支柱没邻盾写明，有邻盾点名；邻盾写谁给的；穹顶写没有加成。
- `run_tooltip_wiring`：正文有短提示，`build_detail` 分列，中英文都没有露出键名；没有构筑层的道具不多出一行。
- `frame_pinned_detail`：没固定时没有详情；固定后展开；重复展开、固定着重填都只有一份。
- `frame_trial_reasons`：试摆比较里点名第二件，失去的那行也列出，差值 8 ↓ 4；撤销后不再点名；自己的装备可以确认，确认后纱布真的进包。

**截图**　[evidence/2026-12-14-p04-tips](../../reports/testing/evidence/2026-12-14-p04-tips)：中英文中号各 6 张（独占、固定详情、孤王行囊自己、加纱布失效、词条贴边与留白休眠、大地守护支柱），外加小号和大号的「失效」「词条」两张。探针 `tools/p04/tips_shot.gd` 用的是正式的悬浮窗组件和正式编译。

**命令**
- `bash tools/test.sh --related test_p0 tooltip hover tip item_tooltip fonts english bare_text trial bag earth crystal faith blessings glossary pin`：10,792 项 0 失败，0 SCRIPT ERROR，0 非预期 ERROR。两个「未覆盖」是过滤词 `item_tooltip`、`pin` 没有命中任何套件。
- 试摆接线以后：`bash tools/test.sh --related test_p0 trial action_preview p03`，15 个套件 2,705 项通过。
- 静态警告 0。

**P04-4 到这里全部完成**　下一步 P04-5：全量 `--full`、版本行、孤王行囊重量与价值实值，再写提测记录。

### 2026-12-14 · 复验 7d45d69db 返修（A9 体验状态、记账失败、双入口）· 已改

对应 [acceptance.md](acceptance.md)「P04-4 留空演示与双语说明 · 需返修」三条。

1. **「真摆过」改按布局判定**　`LayoutTrial.changed_once`：这次试摆里第一次成功改变布局时置真（放回原样、被拒的拖放不算，撤销不清）。演示窗关窗时把它交给宿主，按「完成」还是关窗不再影响。跳过、空点完成、无效拖放只记处理过；放下后关窗、放下又撤销再关都记真摆过；已经真摆过再重看空点关掉，历史不清。
2. **记账存不上**　`EmptySlotOffer.settle` 现在返回是否落盘。只读档（更新版本的存档）不写；可写档写入失败时，把这次新加的两个标记从内存撤回，内存和磁盘一致，下次合格搜索还会再给入口卡（保留重试）。来源提示照出，不挡游玩，不动实盘。
3. **双入口**　入口卡创建时监听新信号 `GameFlow.empty_slot_settled`（记账落盘后才发）。背包里先做完演示，地图上那张卡自己收起，不会再走「跳过」去把真摆过改成只处理过。再搜、重载都不再发卡，背包里仍可重看。

测试 `tests/run/test_p04_demo.gd` 新增 3 个画面用例，套件 144 项通过：
- `frame_done_by_change`：空点完成、无效拖放后完成、放下后关窗、放下又撤销后关窗、放下后完成，五种逐一读回账号；再加重看空点关掉。
- `frame_save_failure`：用同名目录挡住临时文件（同 12-02 出征页的做法）。失败时返回 false、内存撤回、磁盘没记；撤去故障后重试落盘。只读档一个字节不动。实盘背包不变。
- `frame_two_entries`：地图卡在，从背包做完演示，回地图卡已收起、`resolved` 只发一次；再搜不发卡；重载账号不会再发；背包仍可重看。

## 2026-12-14 · P04 待验收

**PR**　[#1298](https://github.com/oZlUche/packsoudc/pull/1298)（分支 `claude/project-thread-3vgitf`，开着，未合并）。
**被测代码**　`fae85bcb22f880a6f8e5939c621a5cf92482becf`。之后只有本页和 PR 描述这类文档提交。
**版本行**　[changelog](../../changelog.md) v11.80。

**全量**　`bash tools/test.sh --full`：59,294 项、434 个套件全部通过，退出码 0（结果见文末「全量结果」）。静态警告 `bash tools/warnings.sh`：共 0 条。

**孤王行囊实值**（P04.md §2，按铆钉挎包同一套算法，两只都没写死重量和价值）
| 包 | 形状 | 稀有度 | 重量 | 价值 |
|---|---|---|---|---|
| 孤王行囊 `lone_king_pack` | 3×2，6 格 | 蓝（2） | 0（161：包一律不算重） | 180（蓝档每格 30 × 6） |
| 铆钉挎包 `studded_satchel` | 2×2，4 格 | 蓝（2） | 0 | 120（30 × 4） |

### A1～A12 证据索引

| 编号 | 用例与证据 | 结论 |
|---|---|---|
| A1 原局可玩 | 新增 [test_p04_a1](../../../tests/run/test_p04_a1.gd)：魔法废墟普通、进阶 1、进阶 12，种子 21，关入口基线对开入口，正式 GameFlow 走 10 步再撤离。路线、搜索次数与地点、每次件数、遇敌、原战斗逐场（胜负和时长）、结局、结算价值、带出的件、解锁全部一致。试玩切片、机关沙漏、序章两段按配置开局：不开、不写键、搜到的没有词条。另见 [test_p04_flow](../../../tests/run/test_p04_flow.gd) 的开关对照和 Q-P04-1（旧局缺标记不补开）。 | 通过。开入口的差异逐项见下 |
| A2 规则合法 | [test_p04_rules](../../../tests/run/test_p04_rules.gd)（清单逐件、上下界、注入非法、空池终止、白装无条）；导入脚本 `tools/p04_affix_import_cases.sh`（上轮 RESULT PASS） | 通过 |
| A3 确定性 | test_p04_flow `run_determinism`、换类 12 轮；A12 ① 重启后重搜得到同一面盾、词条逐字段相同 | 通过 |
| A4 留空取舍 | [test_p04_build](../../../tests/run/test_p04_build.gd) 手算 8→4→8、专业包 6→6；试摆共用规则 | 通过 |
| A5 一条赐福 | test_p04_build `run_earth_guard`；test_p04_flow 奉大地真实局 | 通过 |
| A6 存读与经济 | test_p04_baseline 换编号字段表；test_p04_rules 存读；A10 两次远征承接 | 通过 |
| A7 调用与资源 | [test_p04_call](../../../tests/battle/test_p04_call.gd)、[test_p04_call_run](../../../tests/run/test_p04_call_run.gd) | 通过 |
| A8 触发与回放 | test_p04_call 父链 / 回环 / 记不记日志；[test_p04_facts](../../../tests/battle/test_p04_facts.gd) 跳过与旧回放 | 通过 |
| A9 玩家反馈 | test_p04_facts、[test_p04_tips](../../../tests/run/test_p04_tips.gd)、[test_p04_demo](../../../tests/run/test_p04_demo.gd)（含本轮返修 3 例）；截图 [demo](../../reports/testing/evidence/2026-12-14-p04-demo)、[tips](../../reports/testing/evidence/2026-12-14-p04-tips) 中英文三档字号 | 信号与截图通过；真人鼠标未测 |
| A10 正式闭环 | 新增 [test_p04_loop](../../../tests/run/test_p04_loop.gd)，61 项。路线见下 | 通过 |
| A11 取舍和平衡 | 新增 [test_p04_tradeoff](../../../tests/run/test_p04_tradeoff.gd)，186 项；数据 [a11.tsv](../../reports/testing/evidence/2026-12-14-p04-tradeoff/a11.tsv) | 量完，没有一条稳定全面占优，见下 |
| A12 可靠性 | 新增 [test_p04_reliability](../../../tests/run/test_p04_reliability.gd)，97 项；test_p04_demo `frame_save_failure`；全量 | 通过 |

**A1 开入口的差异**（同种子 21、同操作；关 → 开）
- 普通：4 次搜索里各换了一件，例如「7:felling_axe,smoked_fish → 7:felling_axe,smoky_crystal」「17:shortbow → 17:shortsword」。原因是 Q-P04-1：蓝档候选多了两只包，档位总概率不变，但同一个随机数落到的件可以不同。件数、地点、遇敌都没变。
- 进阶 1：2 处（7:steel_great_axe → steel_greatsword；17:bloodhound_sigil → bloodletter）。
- 进阶 12：0 处，开入口抽到 1 件带词条。
- 三档的路线都是 [5, 6, 7, 17, 18, 19, 8, 9, 10, 11]，战斗、结局、价值、解锁逐项相同。

**A10 路线**（全程正式 GameFlow，不发物、不改遭遇曲线）
- 种子 5，出生 5 → 普通搜索点 14，事件屏选「搜索」，第 2 次翻出 `kite_shield`（局内编号 10），词条 `[{flat 1}, {room 2}]`。
- 搜索屏亮过的走开时落到地上。在试摆里放进包、留空 2 格，确认后格挡 12（本体 9 + 固定 1 + 留白 2）。
- 走到战斗点 4，打赢。战利品屏不拿（理由见「观察」）。战后格挡仍 12、词条不变。
- 存档退出 → 继续：同一次远征、同一件、词条逐字段相同、编译格挡相同。
- 走到免费撤离点 22 撤离 → 结算（价值 440、余额 45）→ 全部入库（14 件）。仓库编号 7。
- 下一局从仓库带这件出发：来源记为仓库并指回仓库编号，下局编号 7，词条照旧，没有临时层。
- 远征编号每次运行不同（`run-…`），日志 `[p04-loop]` 一行全部打出。
- 分支：放弃留空（盾留在地上）撤离不带走、仓库里没有；时间耗尽失败，盾随局丢失、仓库里没有。

**A11 结果**（3 条自然路线，种子 5 / 112 / 114，都是普通搜索真翻出的 `kite_shield [固定 1, 留白 2]`；两档生命：开局正式值 25、中盘 100；六种场面）
| 档 | 选择 | 场数 | 赢 | 剩血合计 | 受伤合计 | 出手 | 耗耐 | 余格 | 背出件数 | 平均价值 | 平均重量 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 开局 | 留空 | 16 | 10 | 172 | 176 | 498 | 1675 | 2 | 7 | 217 | 36 |
| 开局 | 塞满 | 16 | 10 | 195 | 198 | 470 | 1575 | 1 | 8 | 230 | 38 |
| 中盘 | 留空 | 18 | 9 | 669 | 966 | 584 | 1950 | 2 | 7 | 217 | 36 |
| 中盘 | 塞满 | 18 | 9 | 655 | 1074 | 571 | 1905 | 1 | 8 | 230 | 38 |

- 留空：每场多挡 2 点（格挡 12 对 10），长战、低生命、反击里受伤更少，中盘剩血更多。
- 塞满：多背一件，价值 +13～30、重量 +1～3。开局那档塞满的剩血反而更多：受伤更多、剩血更多，说明塞进去的东西在战斗里回了血。
- 输赢在两边完全一样。逐场比较留空占优 9 场、塞满占优 2 场、打平 23 场（逐场见 TSV）。没有一条稳定全面占优，所以不提议减词条。
- 场面怎么挑：先用留空那边把候选敌人各打一遍，只留打满 4 秒或打赢的。短战 = 打赢里最快；长战 = 最久；高护甲、高回复 = 那一项最大；低生命 = 短战那个敌人、生命上限乘 0.35。
- 反击：正式敌人池里没有挨打会打回来的敌人，筛查一个都没打出带 `counter` 的伤害。所以反击场面是给短战敌人第一件加一条试验规则（挨打后打回 3 点物理），日志标「+反击」。
- 负重：自由模式开局装备的角色没配负重上限（列 `cap 0`），重量只列数，不触发负重档。

**A12 结果**
- ① 留空确认后存档退出时，局内档写失败 → 报失败。重启后这面盾只有 1 件：搜索收获已经落盘，确认没有落盘，盾在地上，包是确认前的样子。时钟没走到失败那次之后。重新确认、存档成功，再重启，盾在包里、正好 1 件。
- ② 撤离结算时局外档写失败 → 局档留着，磁盘上的仓库和资金没动。两条路都只入库 1 件、局数只记 1 次、资金不重复，结算过的局档被删：
  - 同会话重试：结算、入库、存成功；重启后认出已结算、不再继续。
  - 直接重启：回到撤离前那一步，再撤离、结算、入库。
- ③ 演示记账写失败 → 见上面返修第 2 条，另在 A12 套件里核对资金、仓库件数和实盘背包不变。
- 全量：59,294 项通过，0 SCRIPT ERROR，0 非预期 ERROR。

**观察（交 Codex 判断，没有改）**
- A10 里如果战利品屏按「全拿」，东西会先往背包里塞，把留出来的 2 格填掉，留白随即休眠（格挡 12 → 10）。这是现有「全拿优先进背包」的规则，不是 P04 的回归。要不要让「全拿」避开留白生效的包，请 Codex 定。
- 结算时带出的东西会按棋盘顺序重新编号（1..N），测试一律按「同种 + 词条逐字段相同」认这件，不按局内编号比。

**未测**
- 真人鼠标操作、真实拖放手感、中英文三档字号下的真人观感。我这边只有信号测试和截图，要由真人体验补。
- A11 的反击场面用的是试验规则，正式敌人里还没有会反击的。

### 全量结果

被测代码 `fae85bcb2`，云端 Linux，Godot 4.7.1.stable.official.a13da4feb，隔离 XDG 数据、配置、缓存和 TMPDIR。

```
bash tools/test.sh --full
通过  59294 项断言，434 个套件，耗时 957065 ms
跳过 0，未覆盖 0
SCRIPT ERROR 数量 0
非预期 ERROR 数量 0
EXIT=0
```

- 引擎退出时照旧报 RID、ObjectDB 和资源残留（5,316 resources），按现有工具分类保留，不是新增故障。
- 上一版 `2abfc466c` 的全量红了 2 项，都在 `fae85bcb2` 里修好，并单跑了那几个套件（485 项通过）：
  - `test_beasts_212` 的悬浮窗。野兽器官走 `wild` 分支时，三元式给带类型的数组赋了无类型的空数组，出了 SCRIPT ERROR。来自本 PR 的 9622e833f。
  - `test_theme` 棘轮 76 > 75。来自本 PR 的战后事实框，多写了一处 `add_theme_constant_override`，改用 `UiTheme.vbox(0)`。
- 最慢的新套件：`test_p04_tradeoff` 35.5 秒（186 项）。

## 2026-12-14 · 复验 c3d54b121 返修 · P04 再次待验收

**PR**　[#1298](https://github.com/oZlUche/packsoudc/pull/1298)（分支 `claude/project-thread-3vgitf`，开着，未合并）。
**被测代码**　`85c0f321b227103c09a9d26b415a2875eebf8983`（之后只有本页、PR 描述和 changelog 这类文档提交）。
**全量**　见本节末「全量结果」。

返修按验收报告的四条逐项做，新增 / 改动的用例都走真游戏场景和出发页（[p04_formal](../../../tests/run/p04_formal.gd)：新档、跳过剩余教程领正式开局装备、选魔法废墟、默认角色安德鲁斯、生命 160、出发页把仓库里的装备拖进包、点出发）。原来的高生命用例全部保留。

### 第 1 条 · A1、A10 正式角色与生命

- **A10 跨局路线** [test_p04_formal_loop](../../../tests/run/test_p04_formal_loop.gd) `frame_room_route`，103 项（三个用例合计）。路线由 [tools/p04/formal_routes.gd](../../../tools/p04/formal_routes.gd) 用正式开局扫种子 1～40 找到：种子 16，出生 7 → 普通搜索点 16，第 1 次搜到 `round_shield [留白 2]`。
  - 每一步的预期格挡按「本体（定义）+ 每条词条的条件（自己数格子：贴边看四邻出界或缺格，留白看盾所在那只包的空格）+ 大地守护（自己数分层）」独立算，不调 `BuildLayers`，和正式编译逐值相等：

| 步骤 | 动作 | 包里空格 | 格挡 |
|---|---|---|---|
| ① 留空 | 正式开局两只包是满的。试摆里把 `knife`、`ration` 挪到地上，盾放进包 | 2 | 7（5 + 留白 2） |
| ② 真打 | 战斗点 8 胜，7.0 秒，战斗里生命上限 160（终局 160/160） | 2 | 7 |
| ③ 全拿 | 战利品 2 件先进背包（保持背包优先），填掉留出的格 | 0 | 5（留白休眠，悬浮窗写休眠） |
| ④ 搬出 | 把挤进那只包的 1 件挪到地上，仍归玩家 | 2 | 7 |
| ⑤ 读档 | 存档退出，换一个游戏场景读回 | 2 | 7，体力 3/3 |
| ⑥ 撤离 | 免费撤离点 26：价值 310，余额 22，入库，局外存档读回同一件 | | |
| ⑦ 下一局 | 出发页从仓库拖进包、出发：来源记仓库并指回仓库编号，词条照旧 | | 5（出发页自动摆放没留空） |

  - 日志 `[p04-formal]` 逐行打出角色、生命、动作、远征编号和账目。
- **带盾真实失败** `frame_natural_failure`：同一条路线，盾留空进包后一路打最近的战斗点。打了 10 场：前 9 场赢（战斗终局生命 160、160、160、99、68、49、160、75、64），第 10 场输给首领，这一局失败（首领战输了直接失败，没等体力扣完）。失败时盾在背包里；结算没带出，仓库里没有。
- **大地守护真实激活与清除** `frame_earth_layer`：新档要撤离好几局、和万神院代表谈过才有信仰（test_pantheon_377），这里用「老玩家存档」前置（记万神院已到、开大地神殿，[p04_formal](../../../tests/run/p04_formal.gd) `open_temple`），之后在出发页的万神院面板里选大地。种子 38，出生 4 → 搜索点 13 第 2 次搜到 `steel_round_shield [贴边 1, 固定 1]`。
  - 在地上不挂；试摆贴边放进包时挂上，这次远征记一次。
  - 格挡 11 = 本体 7 + 贴边 1 + 固定 1 + 大地守护（大地）2，比不算临时层多 2；悬浮窗有一行生效的临时层。
  - 撤离入库后摘掉，局外存档里也没有；下一局还奉大地、带它出发，仓库带出的不再挂。
- **A1 正式生命开关对照** [test_p04_a1](../../../tests/run/test_p04_a1.gd) `frame_formal_off_vs_on`：同种子 21、同操作，三档都从出发页出发，入口关 / 开各一遍。

| 难度 | 路线 | 战斗（关 = 开） | 每场终局生命 | 结局 | 价值 | 搜索差异 |
|---|---|---|---|---|---|---|
| 普通 | 5, 6, 7, 17, 18, 19, 8, 9, 10, 11 | 5 胜 8.0 秒，19 胜 6.0 秒 | 102/160，84/160 | 撤离 | 272 | 2 处（17、10 各换一件，件数不变） |
| 进阶 1 | 同上 | 5 胜 9.0 秒，19 胜 6.0 秒 | 83/160，79/160 | 撤离 | 272 | 0 处，开入口抽到 1 件带词条 |
| 进阶 12 | 5, 6, 7, 17, 18, 19 | 5 负 15.0 秒，19 负 4.0 秒 | 0/160，0/160 | 失败 | 0 | 0 处 |

  - 路线、搜索地点与件数、遇敌、战斗逐场、终局生命、结局、价值、带出、解锁全部一致。进阶 12 用默认开局装备在种子 21 头两场都输。

### 第 2 条 · A3、A6、A8、A12

- **A3（查出一个真问题，已修）**：同一个搜索点在「再搜 / 走」那一屏存档退出再读回，第二次搜索的结果和不读档不一样（种子 16 点 16：连着搜第 2 次是 `beeswax, crystal_shards`，读档后变成遇敌 `ember_wisp`）。
  - 原因：存档只记了这个点搜过几次，没记搜索随机数走到哪；读回来重开会话时随机数从头开始，第 2 次用的是第 1 次的随机数（没遇敌时会再翻出第 1 次那几件）。搜索系统原有的问题，不是 P04 新加的。
  - 修法（4abb1b784）：每次搜完把这个点的搜索随机数状态和神赐替换那一条的状态记进节点内容（`search_rng` / `bless_rng`，跟着图存，字符串存 64 位）；重开会话时接着用。第一次进点结果不变；旧档没有这个键照旧。
  - 用例 [test_p04_sequence](../../../tests/run/test_p04_sequence.gd)，44 项：种子 16 / 10 / 38 三条路线，第二遍在第 1 次搜完后插入悬停（悬浮窗正文 + 构筑提示）、取消（试摆挪了又撤销、不确认）、关搜索屏、在「再搜 / 走」上存档换场景读回；遇敌时再在战前准备屏存档读回。之后每次搜到的定义与词条、遇敌、下一场战斗和战利品逐条一样；遇敌那一次没有东西。
- **A6** [test_p04_a6_a12](../../../tests/run/test_p04_a6_a12.gd)，165 项：
  - 仓满待收：奉大地局搜到的盾（永久词条 + 真实大地守护）撤离。前提是仓库已满（测试直接塞满燧石）。全部收起时盾留在结算棋盘上待收：词条在、临时层清零、局外只有一处，存档读回也一样。在出售页真卖燧石（拿到钱），每卖一块再收一次，收得下就进仓库，还是一件；下一局带得出、不再挂守护。
  - 托付：同一面盾在免费撤离点 30 托付，确认托付清除临时层；撤离后结算的托付件里有它，入库 1 件，局外存档 1 件。
  - 合成：配方输入和会带词条的装备求交集，只有 `fuse_bloodletter ← cleaver`。在正式出发的局里真合一次：带词条的 `cleaver [贴边 2]`（测试按普通搜索来源抽的词条）+ `beast_fang` → `bloodletter`。输入哪儿都没有了，成品只在一处、来源记合成并列出两件父物，不继承词条、也不另抽，没有临时层。能挂临时层的清单盾不在任何配方输入里；圆盾和每一种配方输入两种顺序都解析不出配方。
- **A8** [test_p04_call](../../../tests/battle/test_p04_call.gd) `run_enchant_and_copy_cannot_drive`（测试配置，不加玩法）：
  - 附魔类（宿主出手时那一条，`self_only`）带调用效果：拒绝原因 `not_auto`，记录的发动类型 `enchant`，根和父事件都是宿主那一下自主，父链第一层是宿主的自主出手。耐力 20 不动，被调用物规则状态不动、不出手。
    - 顺带修了记录（d28524739）：附魔类不发自己的出手事件，以前父事件记成 -1，现在记触发它的那一条。
  - 复制类：现有内容没有复制机制，测试直接按 `copy` 类型去调用，拒绝原因 `not_auto`，父事件、根照记，零扣费，被调用物不出手。
- **A12**（同一套件）：
  - 托付确认前存档退出、重启：盾还在托付格子里、没交出去、只在一处。
  - 托付确认后局内档写失败、重启：磁盘上是确认前那份，没提交，再确认一次。最后只交出一次、入库一次。托付不收费。
  - 付费撤离：出发页带 100 出发，付费撤离点 34 收 50。到点时存档，扣费后结算时局外档写失败：磁盘资金和仓库没动。重启回到撤离点，钱包是扣费前的 100，再撤一次只扣一次（100 → 50）。入库 1 件，局数只记一次，局外资金 150 → 200（结算余额 50）。
  - 出发费的中断点由已有的 test_save_interrupt_1202「出征页：局内或局外写入失败可重试，重启后余额与可继续局一致」覆盖。

### 第 3 条 · A11 更正

数据见 [a11.tsv](../../reports/testing/evidence/2026-12-14-p04-tradeoff/a11.tsv)。这次加了三列 `healed / heal_events / regen`（我方生命增加的事件，按原因分治疗和自然回复），原来的 24 列逐字节没变。上一节「A11 结果」里下面几处说法以这里为准：

- **价值**：多背一件的增值按种子是 +30（种子 5，217 → 247）、+5（112，217 → 222）、+5（114，217 → 222），重量 +3 / +2 / +1。上一节写的「+13～30」把均值和单局值混在一起，作废。表里「平均价值 230」是三局的均值。
- **回血**：上一节说「塞进去的东西在战斗里回了血」是推断，撤回。事件里自然回复全是 0，回血全是治疗事件。塞满那边多 1 次治疗：开局 5 次对 4 次（共 81 对 71），中盘 6 次对 5 次（270 对 225）。多出来的那次出现在塞满受伤更多的场次（例如中盘长战塞满那边治疗 1 次、留空那边 0 次）。每场最多 1 次，看不出是哪一件回的血。
- **反击**是测试夹具：给短战敌人第一件加的试验规则，正式敌人池里没有会反击的。
- **负重**：这组用的是测试流程开局（没有角色），负重上限列 `cap 0`，负重档完全没验证。
- **缺的场面**：开局档种子 5 和 112 挑不出高护甲敌人，缺这两对（所以开局档 16 场、中盘 18 场）。
- **筛查和实战用的随机种子不同**：筛查按场景名 `screen` 派生，实战按真实场景名派生。所以筛查时「打满 4 秒或打赢」的敌人，实战可能很快就输，例如种子 5 开局高回复（`brute`）实战 2.2 秒即败。场面挑选只说明筛查条件，不代表实战时长。
- 「留空占优 9、塞满占优 2、打平 23」是 34 对逐场比较的计数。两档各组胜负相同。

### 第 4 条 · A9

- 自动化计时 [tools/p04/a9_timing.gd](../../../tools/p04/a9_timing.gd)，数据 [a9_timing.tsv](../../reports/testing/evidence/2026-12-14-p04-a9/a9_timing.tsv)。真游戏场景、正式出发，开地图背包浮窗，用界面自己的拖拽层（抓起 → 每帧跟手预览 → 放下）拖背包里那件短剑 10 次，每次 31 帧。中英文 × 小中大字号各一轮，xvfb + OpenGL 软件渲染。

| 语言 | 字号 | 空转帧均值 / 最慢 | 拖拽帧均值 / p95 / 最慢 | 重开 10 次均值 / 最慢 | 准备 10 次均值 / 最慢 |
|---|---|---|---|---|---|
| 中 | 小 | 57.8 / 71.2 | 58.0 / 62.5 / 71.2 | 637 / 1551 | 198 / 273 |
| 中 | 中 | 51.7 / 64.9 | 53.3 / 58.2 / 60.9 | 637 / 1563 | 207 / 284 |
| 中 | 大 | 58.7 / 74.7 | 53.8 / 59.9 / 65.4 | 660 / 1548 | 224 / 294 |
| 英 | 小 | 59.7 / 75.3 | 56.7 / 60.4 / 64.1 | 643 / 1607 | 215 / 272 |
| 英 | 中 | 57.7 / 70.9 | 56.2 / 61.4 / 67.6 | 691 / 1657 | 212 / 293 |
| 英 | 大 | 58.7 / 70.0 | 54.8 / 60.3 / 63.8 | 667 / 1649 | 214 / 305 |

单位毫秒。
- 拖拽帧和不拖的空转帧一个量级：云端软件渲染下每帧本来就要 50～60 毫秒，拖拽没有额外尖峰。真机帧耗要在真显卡上量。
- 重开 = 回主菜单 → 新一局 → 出发页选章节、种子、带装备 → 出发 → 地图第一帧。每轮最慢那次都是第一次（冷启动，约 1.55～1.66 秒），之后约 0.5 秒。
- 准备 = 新一局 → 出发页第一帧。
- **真人 0 人**。真鼠标拖放手感、中英文三档字号下的遮挡与可读性、五名新玩家的旧版对照、独立取舍与解释能力，全部**未验证**。自动化计时和截图不算真人结论。

### 全量结果

云端 Linux，Godot 4.7.1.stable.official.a13da4feb，隔离 XDG 数据、配置、缓存和 TMPDIR。

```
bash tools/test.sh --full        # 在 2d32dd09a 上
失败  3 / 59724 项断言未通过，另有 0 项未覆盖
437 个套件，耗时 1,027,003 ms；跳过 0，未覆盖 0
SCRIPT ERROR 数量 0
非预期 ERROR 数量 0
GDScript 静态警告 2 条
EXIT=1
```

3 项失败和 2 条警告都是本轮新加的测试和工具自己的问题，没有游戏代码失败。已在 `85c0f321b` 修好：
- 计时工具注释用了字集外的圆圈数字 ⓪②③：`test_fonts_168` 两项，内容校验也报了同一处。
- 正式路线用例里有一处 `t.check(true, …)`：`test_runner_health` 判为疑似无效断言。改成断言这条路线的全拿一定挤进盾那只包。
- 静态警告：`SHADOWED_VARIABLE_BASE_CLASS`（局部变量 `tr`）、`SHADOWED_GLOBAL_IDENTIFIER`（局部变量 `log`），各 1 条，都在 test_p04_formal_loop。

修完只重跑了失败的部分：
- `test_p04_formal_loop`、`test_runner_health`、`test_fonts_168` 共 158 项通过。
- `tools/check_content.gd`：内容一致，38 种都对得上。
- `bash tools/warnings.sh`：共 0 条。
- 其余 434 个套件在 `2d32dd09a` 上已通过，之后只改了上面三处测试和工具文件，游戏代码没动。

- 新增套件：test_p04_formal_loop 103 项、test_p04_sequence 44 项、test_p04_a6_a12 165 项；test_p04_a1 增至 214 项，test_p04_call 加一个用例（和 test_p04_call_run 合计 187 项），test_p04_tradeoff 仍 186 项（多 3 列）。比首次提测（59,294 项 / 434 套件）多 430 项、3 个套件，没有减少。
- 最慢套件 `test_p04_flow` 71 秒（337 项）。去掉本轮的搜索随机数修改单跑也是 71 秒，不是这轮带来的。
- 引擎退出时的 RID、ObjectDB 和资源残留（5,316 resources）照旧，按现有分类保留。

**未测**
- 真人 0 人：真鼠标拖放、三档字号与双语下的遮挡和可读性、新玩家对照，未验证。
- 负重档（A11 用的测试流程开局没有负重上限）。
- 托付没有费用，所以没有托付扣款断点；扣款断点用付费撤离做。

## 2026-12-14 · 复验 196e8d143 / 53a00f7a5 中间反馈 · P04 再次待验收

**PR**　[#1298](https://github.com/oZlUche/packsoudc/pull/1298)（分支 `claude/project-thread-3vgitf`，开着，未合并）。
**被测代码**　`d69ef4011b00c43a94549de464311e7b609ad072`（之后只有本页、PR 描述这类文档提交）。
**全量**　见本节末「全量结果」。

按 [2026-12-14-p04-rework](../../reports/testing/2026-12-14-p04-rework.md) 和 [2026-12-14-p04-a9-review](../../reports/testing/2026-12-14-p04-a9-review.md) 两份反馈逐条做，提交 `7c2cc6c20`、`9380ae401`、`d92c22c28`、`c034ef76a`、`d69ef4011`。

### A3 · 随机状态只在开了入口的新局里记（7c2cc6c20）

- **改法**：搜索随机数（`search_rng`）和神赐替换随机数（`bless_rng`）的「记下 / 接着用」只在 `RunState.build_sample` 为真的局里做（`NodeEvents.resume_search_rng`，开局按章节、读档按存档里的 `build_sample` 设）。关入口的局、不开入口的章节、开入口前的旧档：不写这两个键，读档后新会话照旧从这个点的种子起点抽，和改动前一样。没有提议全局改旧行为。
- **用例** [test_p04_sequence](../../../tests/run/test_p04_sequence.gd) `run_rng_scope`（局状态层，种子 16 / 21 / 38，每个章节第一个普通搜索点）。三种走法：
  - 连搜：开会话连搜三次；
  - 存读：搜一次 → 存档文本读回 → 再开这个点接着搜；
  - 丢会话：搜一次 → 内存里丢掉会话再开（= 改动前读档的效果）。

| 场景 | 节点键（存前 / 存后） | 存读后的序列 | 读回后的随机数 |
|---|---|---|---|
| 正式废墟·开入口 | 有 `search_rng`、`bless_rng` | 逐条 = 连搜 | 接着上次（不在起点） |
| 正式废墟·关入口 | 都没有 | 逐条 = 丢会话（例：种子 16 第 2 搜又是第 1 搜那两件） | 种子起点 |
| 试玩切片、机关沙漏、序章、序章第二段 | 都没有 | 逐条 = 丢会话 | 种子起点 |
| 旧档（开入口的局存档后删掉 `build_sample` 和两个键再读） | 之后再搜也不写 | 读成没开入口 | 种子起点 |
| 神赐消耗（开入口、奉大地，神赐概率临时调到 0.5） | 有 `bless_rng` | 逐条（含赐福版）= 连搜 | 接着上次 |

  - 记录逐条比的是：每次搜到的定义 + 词条、遭遇了谁（遭遇即停）。神赐那组三个种子里种子 38 第 3 搜出了 3 件赐福版（`bone_great_axe_earth` 等），存读后一样。
  - 第一轮的 `frame_same_node_interleaved`（真游戏场景、插入悬停 / 取消 / 关屏 / 存读 / 遭遇）照旧通过，两组合计 182 项。
- 搜索相关的旧套件（search_session、search_floor、search_reveal、save_*、blessings、blessed_*、node_events、hunter_search_wait）1,585 项通过。

### A10 · 正式路线断言加严（9380ae401）

[test_p04_formal_loop](../../../tests/run/test_p04_formal_loop.gd)：
- **门槛**取规则表 `candidates.room.min_free`（读不到判失败，不拿默认值顶），预期格挡、留空、判断填满、搬出都按它，不再写死 2。
- **必须跨过门槛**：删掉了「没填满就跳过」那一支。全拿后空格必须低于门槛（这条路线 2 → 0）、搬出集合必须非空、搬出后空格回到门槛以上，格挡 5 → 7。没命中直接失败。
- **按词条 id 找提示行**：`BuildTip.rows` 的每条词条行多带一个 `affix` 字段（界面不显示），用例按 `affix == "room"` 取那一行：全拿后休眠、搬出后回到生效。
- **体力**：`run.vitality` 是命数，日志和断言改叫「体力」；战斗生命另记（每场终局快照）。
- **资金**：起点取在按下撤离之前（结算前），应得 = 起点 + 撤离那一刻的钱包（免费撤离点不收费）。实测 250 → 272（钱包 22），结算余额 = 钱包，没有【众星】之类额外资金。

### A1 · 实际难度和角色生命（9380ae401）

- 出发页选不中指定难度时 `p04_formal.depart` 直接返回失败，出发后再核这一局的 `difficulty_id`，不会退回默认档。
- [test_p04_a1](../../../tests/run/test_p04_a1.gd) `frame_formal_off_vs_on`：关 / 开两局各核实际难度 = 选的那一档（普通 = 出发页默认第一档 `normal`、`ascension_1`、`ascension_12`）。
- 生命预期直接读角色配置文件 `data/characters/andreus.tres` 的 `max_hp`（160），A1、A10 各处不再写死。

### A6 · 合成和盾资格（9380ae401）

[test_p04_a6_a12](../../../tests/run/test_p04_a6_a12.gd) `frame_fusion_intersection`：
- **按新成品编号核**：合成前记下这一局所有容器（背包、地上、保险箱）的编号，合成后新出现的恰好一件，就是成品 `bloodletter#35`，在所有容器里只出现一次；来源记 `craft`，父物正好是吃掉的那两件（33、34）；两件输入哪儿都没有。
- **盾资格逐个定义判**：用临时层自己的发放条件（`TempLayers.refusal`：奉大地、普通搜索来源）遍历全部定义，再按「有盾标签、本体格挡 > 0、不是赐福派生和信仰物、在 P04 词条清单里」独立核一遍，逐个一致。能挂的 6 种：`brass_plating`、`kite_shield`、`riposte_buckler`、`round_shield`、`steel_round_shield`、`tower_shield`。`legion_tower_shield` 是盾、有格挡，但不在词条清单里，所以不发（按清单，不是遗漏）。
- 6 种盾 × 44 种配方输入 = 264 对，两种顺序都解析不出配方；能挂的盾都不在任何配方输入里。

### A9 · 计时工具按规划 05 重做（d92c22c28、c034ef76a）

[tools/p04/a9_timing.gd](../../../tools/p04/a9_timing.gd)，程序发信号、直接调用（不是真人、不是真鼠标）。转场和淡入照常开着，必要等待算在里面。数据：[a9_rework.tsv](../../reports/testing/evidence/2026-12-14-p04-a9/a9_rework.tsv)（210 行，sha256 `232b9a6b975a5086aa72c3f6ffb68d4ab936edf7f1c4c3292a2e855701b2571d`），每个样本一行，含起止状态、中断原因、分段耗时。

- **两条路线**，都从「结算屏可操作」到「下一局地图可操作」（是最上面那一屏、显示着、淡入走完；地图另要入局转场走完、没有叠层），每一段等到可操作才做下一步：
  - 快速重开：结算【继续】→ 基地 → 全部收进仓库 →【出战】→ 出发页只定种子 →【出发】→ 地图。
  - 常规准备：同上，但出发页选魔法废墟、默认规模、定种子，把仓库里的装备一件件拖进包（每拖一件刷一帧）。
  - 交替跑，各 10 个有效样本，每个样本之后不计时地选出生点、走到免费撤离点撤离回到结算屏，作为下一个的起点。
- **大背包**：用最大的包铺满棋盘（`war_pack` ×3 + `hunting_bag`），棋盘 42 格、包 42 格全部占满（100%），东西 16 件。拖最大的 `barbarian_scimitar`（4 格），沿蛇形路径扫过整块棋盘 42 帧（压着别人的位置画顶替预览），回原处放下，10 次。每次核：抓起后 `is_dragging` 且来源是背包，落点预览 42 种、残影 42 种，`drop_at` 返回真，放下后布局逐字段不变。10 次全过。
- **悬停**：鼠标移到 16 件上（真指针也挪过去），悬浮窗当场出来、说的就是这一件 16 次；战斗模拟计数（新加的诊断计数 `BattleSim.started`）悬停前后差 0，拖动前后也差 0。

| 语言 | 字号 | 快速重开 中位 / 最慢 | 常规准备 中位 / 最慢 | 大背包帧耗 拖前 / 拖中 / 拖后（中位，最慢） |
|---|---|---|---|---|
| 中 | 小 | 1,213 / 2,046 | 4,801 / 7,172 | 56.7 (61.4) / 63.5 (78.9) / 64.1 (69.3) |
| 中 | 中 | 1,159 / 2,079 | 4,913 / 7,085 | 62.0 (78.7) / 64.8 (77.9) / 56.0 (63.3) |
| 中 | 大 | 1,238 / 2,110 | 4,976 / 7,258 | 60.2 (65.1) / 64.6 (76.7) / 66.3 (71.3) |
| 英 | 小 | 1,302 / 2,063 | 4,775 / 6,964 | 63.2 (75.8) / 65.4 (85.6) / 62.9 (69.3) |
| 英 | 中 | 1,232 / 2,117 | 4,893 / 8,450 | 61.6 (68.9) / 63.2 (73.6) / 61.1 (66.2) |
| 英 | 大 | 1,161 / 2,115 | 4,782 / 7,101 | 65.8 (75.0) / 66.8 (85.0) / 62.4 (67.7) |

单位毫秒，每格 10 个有效样本，0 个失败样本，没有中断（没弹出发简报，基地上没有叠层）。
- 按规划 05 的目标（中位分别不超过 20 秒、90 秒），两条路线六组都达标。这是程序直接调用、零思考时间的下限，真人要加上看和点的时间。
- 常规准备最慢的那一段是「出发页 → 地图可操作」（2.5～6.3 秒）：一件件拖进包，加上出发后的入局转场。分段在每行的 detail 里。
- 大背包拖动中的帧和不拖的空转帧一个量级（云端软件渲染下每帧本来就 55～65 毫秒），中位多 2～8 毫秒，最慢多约 10 毫秒。真机帧耗要在真显卡上量。
- **失败处理**（都实测过）：
  - 证据写不出去（输出路径的目录不存在）：开跑前先试写表头，当场退出 2。
  - 有效样本不足：`PACKSDC_A9_WAIT_MS=1` 让每次等待都超时，28 个样本全部记成失败（原因「等 META 超时（淡入中）」），不计入统计，汇总写「样本不足不判」，退出 1。数据 [a9_inject_wait1ms.tsv](../../reports/testing/evidence/2026-12-14-p04-a9/a9_inject_wait1ms.tsv)。这一轮日志里有 26 条 `heart_break.gd` 多边形三角化失败，只在这种反复打断回主菜单的注入流程里出现，六组正式运行里 0 条。
  - 拖动核对不过、悬停或拖动跑了模拟，都会进不通过清单、退出 1。
- 六组退出 0，SCRIPT ERROR 0。

**未测**：真人 0 人。真鼠标拖放手感、真人的看和点的时间、三档字号与双语下的遮挡和可读性、五名新玩家对照，都没验证。自动计时不能代替真人结论。

### 全量结果

云端 Linux，Godot 4.7.1.stable.official.a13da4feb，隔离 XDG 数据、配置、缓存和 TMPDIR。

```
bash tools/test.sh --full        # 在 c034ef76a 上
通过  59846 项断言，437 个套件，耗时 1,032,166 ms；跳过 0，未覆盖 0
SCRIPT ERROR 数量 0
非预期 ERROR 数量 0
脚本加载：1,348 个；内容一致：38 种都对得上
GDScript 静态警告 3 条
EXIT=1
```

- 套件全过。3 条静态警告是同一处：计时工具求中位数时的整数除法（`INTEGER_DIVISION`，tools/p04/a9_timing.gd）。`d69ef4011` 改成 `floori`，只动这一行，`bash tools/warnings.sh` 共 0 条。改后重跑工具中文中字号一组：退出 0，快速重开中位 1,205 / 最慢 2,073 毫秒，常规准备中位 4,686 / 最慢 7,081 毫秒。
- 比上次提测（59,724 项）多 122 项，套件数不变：test_p04_sequence 44 → 182（加 `run_rng_scope`）；test_p04_a6_a12、test_p04_formal_loop、test_p04_a1 按上面加严增减。没有删用例。
- 最慢套件：test_p04_flow 70.6 秒、test_builds_211 36.6 秒、test_p04_tradeoff 35.6 秒、test_p04_sequence 25.0 秒。
- 引擎退出时的 RID、ObjectDB 和资源残留（5,321 resources）照旧，按现有分类保留。
- 游戏代码这一轮只改了三处：搜索随机数的开关（`node_events.gd`、`search_session.gd`、`run_state.gd`），构筑提示每条词条行多一个 `affix` 字段（`build_tip.gd`），战斗模拟加一个诊断计数（`battle_sim.gd`，每场 +1，不影响结果）。

**未测**
- 真人 0 人：真鼠标拖放、看和点的时间、三档字号与双语下的遮挡和可读性、新玩家对照，未验证。
- 负重档（A11 用的测试流程开局没有负重上限）。

## 2026-12-14 · 复验 9804293c0（第二轮独立验收）· 最终提测

**PR**　[#1298](https://github.com/oZlUche/packsoudc/pull/1298)（分支 `claude/project-thread-3vgitf`，开着，未合并）。
**被测提交**　`48e788ee4e29bce31663427d41186cc1833aa6b8`：最后一次代码和工具改动（`204022fb7`，只动计时工具）加证据。上一节的被测提交 d69ef4011 之后，游戏代码没有再改。
**全量**　见本节末。

[第二轮验收](../../reports/testing/2026-12-14-p04-second.md)要做的两件事：

### 悬停「3 帧后只剩 13/16」· 查清是计时工具的问题，不是界面故障（204022fb7）

- **逐件记录**：每件记编号、占的格、指针所在格，以及 3 帧后真指针下是哪一件、悬浮窗说的是哪一件。每件指两次：外接矩形中心（只做对照）和这件自己占的第一格（用来判定）。修之前那一轮的逐件记录存在 [a9_hover_before_fix.tsv](../../reports/testing/evidence/2026-12-14-p04-a9/a9_hover_before_fix.tsv)。
- **原因**：工具用 `Input.warp_mouse` 挪真指针，它按窗口像素算；界面的坐标是视口坐标（背包浮窗在画布层里，还有拉伸）。真指针因此落在偏右下一格的位置：
  - 指 `barbarian_scimitar#44` 的格 (0, 1)，真指针下是 (1, 2) 的 `antidote_satchel#138`；
  - 底行、右列的件真指针落到棋盘外，指针下是空。
  - 当场的悬浮窗按发给视图的移动事件画，所以都对（16/16）；之后悬浮窗每帧按真指针换件或收起，所以修前 3 帧后只剩 4 件（外接中心只剩 2 件）。
  - 不是异形件的问题：这个布局里 16 件的外接中心都落在它自己的格上，指第一格也照样错。也不是悬浮窗自己消失。
- **修法**：改用视口的 `warp_mouse`，按 `get_global_transform_with_canvas()` 换算。判定加严：当场必须是这一件，3 帧后也必须还是这一件，否则工具退出 1。
- 修后六组都是：两种指法都 16/16 当场对、3 帧后还是这一件，悬停期间战斗模拟 0 场。

### 用最终工具补齐六组（48e788ee4 的证据）

数据 [a9_final.tsv](../../reports/testing/evidence/2026-12-14-p04-a9/a9_final.tsv)，306 行，sha256 `3dcdf70f408278c330bbe98c8c1c3f7041bd19c6fd8ccedca09d03ccfe8c2bff`。xvfb 1920×1200，窗口 1600×1000，OpenGL 软件渲染，淡入和转场开着。

| 语言 | 字号 | 快速重开 中位 / 最慢 | 常规准备 中位 / 最慢 | 大背包帧耗 拖前 / 拖中 / 拖后（中位，最慢） | 拖动核对 | 悬停（3 帧后仍是这件） |
|---|---|---|---|---|---|---|
| 中 | 小 | 1,247 / 2,112 | 5,341 / 7,153 | 59.3 (65.6) / 65.7 (89.2) / 66.2 (78.2) | 10/10 | 16/16 |
| 中 | 中 | 1,250 / 2,161 | 4,834 / 7,200 | 60.5 (69.5) / 66.4 (82.3) / 64.6 (76.3) | 10/10 | 16/16 |
| 中 | 大 | 1,207 / 2,211 | 4,955 / 7,199 | 61.6 (70.1) / 64.7 (74.7) / 60.9 (69.0) | 10/10 | 16/16 |
| 英 | 小 | 1,252 / 2,138 | 5,373 / 7,237 | 65.2 (70.0) / 66.0 (86.6) / 66.3 (76.8) | 10/10 | 16/16 |
| 英 | 中 | 1,258 / 2,077 | 5,155 / 7,048 | 64.3 (91.4) / 64.0 (74.5) / 65.5 (73.3) | 10/10 | 16/16 |
| 英 | 大 | 1,266 / 2,137 | 4,961 / 7,276 | 64.9 (70.9) / 65.1 (79.8) / 63.7 (70.3) | 10/10 | 16/16 |

- 单位毫秒。每组两条路线各 10 个有效样本，0 个失败样本，没有中断。六组都退出 0，SCRIPT ERROR 0。
- 计时范围和上一节一样：从结算屏可操作，到下一局地图可操作（入局转场走完，开局选牌那一层已经弹出）。这是程序直接调用、零思考时间的下限，不含玩家看和点的时间。规划 05 的 20 秒、90 秒参考值，六组都在下限上达标。
- 失败路径（写不出证据退出 2、样本全超时退出 1）上一节已实测，这次只改了悬停那一段，没有重做。

### 全量结果

云端 Linux，Godot 4.7.1.stable.official.a13da4feb，隔离 XDG 数据、配置、缓存和 TMPDIR。

```
bash tools/test.sh --full        # 在 48e788ee4 上
通过  59846 项断言，437 个套件，耗时 1,094,201 ms；跳过 0，未覆盖 0
SCRIPT ERROR 数量 0
非预期 ERROR 数量 0
脚本加载 1,348 个；内容一致：38 种都对得上；GDScript 静态警告 共 0 条
EXIT=0
```

- 断言数和上一节（c034ef76a）相同：这一轮只改计时工具，它不在套件里。
- 最慢套件：test_p04_flow 72.6 秒、test_builds_211 42.4 秒、test_p04_tradeoff 35.4 秒、test_p04_sequence 26.6 秒。
- 引擎退出时的 RID、ObjectDB 和资源残留（5,321 resources）照旧，没有定位原因，按现有分类保留。

**未测**
- 真人 0 人：真鼠标拖放手感、玩家看和点的时间、六组字号与语言下的裁切和遮挡、五名新玩家对照，都没验证。工具里的鼠标是程序挪的，不能代替真鼠标。
- 实机：只有云端软件渲染，没有真显卡的帧耗。
- 负重档（A11 用的测试流程开局没有负重上限）。

## 2026-12-14 · 复验 be0f3937b（第三次提测）· 劈心动画三角化报错

**PR**　[#1298](https://github.com/oZlUche/packsoudc/pull/1298)（分支 `claude/project-thread-3vgitf`，开着，未合并）。
**被测提交**　`9c76bc9a0`：只动 `tools/p04/` 的工具和证据，游戏代码自 d69ef4011 起没有再改。
**结论**　报错是 `ui/widgets/heart_break.gd` 的历史问题，main 上同条件一样出，不是 P04 引入的回归。按 [第三次报告](../../reports/testing/2026-12-14-p04-third.md)「若为独立历史问题，先报证据与影响，不扩展功能范围」，这次不改动画，只交证据、影响和计时工具的两处改动，修法见文末的问题。

### 原因

- 打输回到地图时放劈心动画（1.73 秒），心最后飞向顶栏体力条里那一格（`_target()`）。
- 动画还在放的时候地图被换掉（工具里是走完撤离、结算、重开；玩家这边是动画期间离开地图），体力条被释放。`_target()` 这时返回 0 大小的矩形，心在飞行段一路缩向 0。
- 心缩到一两像素以下时，`Geometry2D.intersect_polygons` 切出来的半片顶点几乎重合，`draw_colored_polygon` 三角化失败，报 `heart_break.gd:166`（`_fill`）← `:153`（`_draw`）。逐个比例试过：s ≥ 0.5 正常，0.1 和 0.01 报错，0.001 又正常（切出的片退化成空）。
- 计时工具为什么偶尔撞上：不计时的走路里打输一场后，工具马上撤离、结算、重开，正好落在动画的飞行段里，所以只在部分样本后出现，和种子无关，单跑一组不一定重现。

### 稳定复现：分支和 main 对照

脚本 [heart_break_repro.gd](../../../tools/p04/heart_break_repro.gd)（外壳 [heart_break_repro.sh](../../../tools/p04/heart_break_repro.sh)）。真实 game.tscn、新档、ascension_12、种子 21，走进最近的战斗（节点 5）必输（体力 3→2），然后按场景收尾。main 用 `1a81e1ff7` 的工作树，两边 `heart_break.gd` 逐字相同。

| 场景 | 做法 | 分支 报错 | main 报错 |
|---|---|---|---|
| watch | 回放看完，动画自己放完 | 0 | 0 |
| skipreplay | 跳过回放，动画自己放完 | 0 | 0 |
| click | 动画中点一下跳过 | 0 | 0 |
| leave | 动画中直接回主菜单 | 0 | 0 |
| step | 动画逐帧推进到结尾 | 0 | 0 |
| watch_scan | 体力条还在，最后 0.06 秒按 0.0005 秒逐帧扫 | 0 | 0 |
| leave_scan | 体力条被换掉后，同样逐帧扫 | **43** | **43** |

- 汇总 [summary.tsv](../../reports/testing/evidence/2026-12-14-p04-heart-break/summary.tsv)，原日志 [repro_branch.log](../../reports/testing/evidence/2026-12-14-p04-heart-break/repro_branch.log)、[repro_main.log](../../reports/testing/evidence/2026-12-14-p04-heart-break/repro_main.log)。
- watch_scan 时落点是 (28, 28)，体力条有效；leave_scan 时落点 (0, 0)，体力条已失效。只有后者报错，两条线完全一样。
- leave 不逐帧扫也是 0：要在飞行段的那几帧恰好落到亚像素比例才报，所以是偶发。

### 影响

- 正常失败、看回放、跳过回放、点击跳过动画：两条线都 0 报错（上表前五行）。
- 只有「动画放到一半时地图被换掉」才会出，玩家要在 1.7 秒内离开地图，而点一下就能跳过动画。
- 后果只有日志里的 ERROR，加上那一两帧亚像素大小的心画不出来，肉眼看不到；不影响存档、体力扣除和流程（各场景都正常回到地图或主菜单）。

### 计时工具的两处改动

1. **像玩家那样点掉动画**（`a9_timing.gd`）：不计时的走路打输回到结算后，如果劈心动画还在，就在它上面点一下（走 `HeartBreak._gui_input`，和玩家点击一样），次数记在新行 `heart_skip`。计时样本本身不变（动画不在计时段里）。
   - `PACKSDC_A9_HEART_SKIP=0` 关掉这一步，回到 be0f3937b 的原条件。
2. **运行中的 ERROR 判失败**（新外壳 [a9_run.sh](../../../tools/p04/a9_run.sh)）：工具打出「A9 完成 / A9 不通过」之前日志里有任何 `ERROR` 行，外壳退出 3；工具自己非零就原样返回。结束之后的退出残留（RID、资源、纹理、着色器）照现有分类不算。
   - 外壳带 `--audio-driver Dummy`：旧日志里另有一条 ALSA 打不开声卡的 `ERR_CANT_OPEN`，云端没有声卡，不是游戏问题。
   - `--check-log <日志>` 只查已有日志，用来验这层检查本身。

结果 [wrapper_runs.tsv](../../reports/testing/evidence/2026-12-14-p04-heart-break/wrapper_runs.tsv)：

| 运行 | 工具退出 | 运行中 ERROR | 外壳退出 |
|---|---|---|---|
| 六组（中英 × 小中大），点掉动画 | 0 | 0 | 0 |
| 中文小号，`PACKSDC_A9_HEART_SKIP=0` | 0 | 4（全是 heart_break.gd:166 ← :153） | **3** |
| 48e788ee4 的旧日志 中小 / 中中 / 英大，`--check-log` | 0 | 3 / 2 / 2（三角化 2 / 1 / 1 + ALSA 1） | **3** |

- 关掉点击跳过，第一组就复现了报错，[摘录](../../reports/testing/evidence/2026-12-14-p04-heart-break/noskip_zh_small_errors.txt)，[数据](../../reports/testing/evidence/2026-12-14-p04-heart-break/a9_noskip_zh_small.tsv)。这次报错不再被退出 0 盖住。
- 六组数据 [a9_wrapped.tsv](../../reports/testing/evidence/2026-12-14-p04-heart-break/a9_wrapped.tsv)：每组点掉动画 9 次，两条路线各 10/10 有效样本；快速重开中位 1,194–1,318 ms、最慢 2,008–2,336 ms；常规准备中位 4,794–5,067 ms、最慢 7,132–7,822 ms；拖动 10/10，悬停 16/16 且 3 帧后仍是这件；和上一节的数同一量级。

### 问 Codex（Q-P04-be0f-1）

动画本身要不要修、放在哪：
- **A（我推荐）**：另开一个从 main 拉的小 PR，只改 `heart_break.gd`：体力条失效时动画直接收尾（走现有的 `skip()`），心小于 1 像素时不画多边形；补一条回归测试（换掉体力条后逐帧扫，0 报错）。#1298 不动，范围不扩。
- **B**：同样的改动放进 #1298。
- **C**：先不修，记成已知问题。

你定之前我不动这个文件。

### 全量结果

云端 Linux，Godot 4.7.1.stable，隔离 XDG 数据、配置、缓存和 TMPDIR。

```
bash tools/test.sh --full        # 在 9c76bc9a0 上
通过  59846 项断言，437 个套件，耗时 1,045,792 ms；跳过 0，未覆盖 0
SCRIPT ERROR 数量 0
非预期 ERROR 数量 0
EXIT=0
bash tools/warnings.sh           # 共 0 条
```

- 断言数和 48e788ee4 相同：这一轮只动 `tools/p04/`，不在套件里。新脚本过了字集检查（test_fonts_168，注释里一个字集外的字已换掉）。
- 最慢套件：test_p04_flow 70.1 秒、test_builds_211 37.6 秒、test_p04_tradeoff 35.7 秒、test_p04_sequence 25.5 秒。
- 引擎退出时的 RID、ObjectDB 和资源残留（5,321 resources）照旧，按现有分类保留。

**未测**
- 真人 0 人：真鼠标拖放手感、玩家看和点的时间、六组字号与语言下的裁切和遮挡、新玩家对照，都没验证。
- 实机：只有云端软件渲染。
- 玩家在 1.7 秒内用真实操作离开地图触发报错的概率：只用脚本证明了条件，没有真人数据。
- 负重档（A11 用的测试流程开局没有负重上限）。

## 2026-12-14 · 复验 ea5c5619e（第四次验收）· A9 日志复查误报

**PR**　[#1298](https://github.com/oZlUche/packsoudc/pull/1298)（分支 `claude/project-thread-3vgitf`，开着，未合并）。
**被测提交**　`fbafb6a89a8ac7fec84143d48ddc9d9bc009a563`：只改 `tools/p04/a9_run.sh` 加证据，游戏代码自 d69ef4011 起没有再改。
**Q-P04-be0f-1**　收到，按 C：#1298 不改劈心动画和战斗飘字（test_damage_popups_339），两项只记录，是否另立任务由作者定。点掉动画只在计时里用，`PACKSDC_A9_HEART_SKIP=0` 的复现入口保留。

### 误报原因

旧外壳离线模式把退出码预置成 0，只数结论行之前的 ERROR：
- 日志写着「A9 不通过」也返回 0；
- 截断、没有结论行时，按整份日志数 ERROR，没有就返回 0；
- 路径不存在时 `grep` 读不到，同样数出 0 条，返回 0。

### 改法（a9_run.sh）

现场和离线用同一套判定，按下面顺序：
1. 日志不存在、不是普通文件、不可读或为空 → **4**。
2. 找工具的结论行：「A9 完成：」算成功；「A9 不通过」「A9 出发失败」「A9 第一局到不了结算屏」→ **1**；「A9 证据写不出去」→ **2**；一条都没有（截断、崩溃、被 timeout 杀掉）→ **5**。
3. 结论行之前有 `ERROR` 行 → **3**。错误名单不放宽；结论之后的退出残留照现有分类不算。
4. 退出码：现场把工具进程的退出码写进日志末行 `A9_RUN_EXIT=<码>`，非零时原样优先返回（含 timeout 的 124）。离线从这一行读；旧日志没有这一行时记为 `tool_exit=unknown`，不再写成 0，只按 1–3 判。
5. 内容和退出码都没问题才返回 0。

### 实测（16 种情况）

[check_cases.tsv](../../reports/testing/evidence/2026-12-14-p04-a9-check/check_cases.tsv)：

| 情况 | 模式 | 退出 | 外壳摘要 |
|---|---|---|---|
| 成功（中文小号，现场） | 现场 | 0 | tool_exit=0 完成 |
| `PACKSDC_A9_WAIT_MS=1`（中文中号，现场） | 现场 | 1 | tool_exit=1 工具判不通过 |
| 上面成功那份日志 | 离线 | 0 | tool_exit=0 完成 |
| 上面超时那份日志 | 离线 | **1** | tool_exit=1 工具判不通过 |
| 旧成功日志（没有 A9_RUN_EXIT 行） | 离线 | 0 | tool_exit=unknown 完成 |
| 旧 WAIT_MS=1 日志（没有 A9_RUN_EXIT 行） | 离线 | **1** | tool_exit=unknown 工具判不通过 |
| 旧写不出证据日志 | 离线 | **2** | 证据写不出去 |
| 成功日志只留前 7 行 | 离线 | **5** | 没有结论行 |
| 路径不存在 | 离线 | **4** | 日志读不到 |
| 空文件 | 离线 | **4** | 日志读不到 |
| 路径是目录 | 离线 | **4** | 日志读不到 |
| 成功日志末尾记了 A9_RUN_EXIT=124 | 离线 | **124** | 进程退出 124 |
| 不点跳过（heart_break 4 条） | 离线 | **3** | 运行中有 ERROR |
| 48e788ee4 旧日志 中小 / 中中 / 英大 | 离线 | **3** / **3** / **3** | 运行中有 ERROR（3 / 2 / 2） |

- 两份现场日志的结论行和末行：[success_verdict.txt](../../reports/testing/evidence/2026-12-14-p04-a9-check/success_verdict.txt)、[wait_ms_1_verdict.txt](../../reports/testing/evidence/2026-12-14-p04-a9-check/wait_ms_1_verdict.txt)；截断样本 [truncated_first_7_lines.log](../../reports/testing/evidence/2026-12-14-p04-a9-check/truncated_first_7_lines.log)；两份现场数据 [live_ok_zh_small.tsv](../../reports/testing/evidence/2026-12-14-p04-a9-check/live_ok_zh_small.tsv)、[live_wait1_zh_medium.tsv](../../reports/testing/evidence/2026-12-14-p04-a9-check/live_wait1_zh_medium.tsv)。
- 旧的 WAIT_MS=1 和写失败日志里那 1 条 ERROR，是当时没加 `--audio-driver Dummy` 时 ALSA 打不开声卡的那条，现在的现场日志没有。
- 「不可读」这一种在云端是 root 身份，`chmod 000` 拦不住读取，没法实测；脚本里有 `-r` 判断，走的是同一个 4。
- 进程超时（timeout 900 秒杀掉）没有实跑，用末行记 124 的日志验了离线读码；被杀时日志没有结论行，内容判定也会给 5。

### 全量结果

```
bash tools/test.sh --full        # 在 fbafb6a89 上
通过  59846 项断言，437 个套件，耗时 1,077,331 ms；跳过 0，未覆盖 0
SCRIPT ERROR 数量 0
非预期 ERROR 数量 0
EXIT=0
bash tools/warnings.sh           # 共 0 条
```

- 断言数和 9c76bc9a0 相同：这一轮只改 `a9_run.sh`，不在套件里。这一次 test_damage_popups_339 没有撞上偶发重叠。
- 最慢套件：test_p04_flow 72.6 秒、test_builds_211 39.0 秒、test_p04_tradeoff 36.6 秒、test_p04_sequence 26.4 秒。
- 引擎退出时的 RID、ObjectDB 和资源残留照旧，按现有分类保留。

**未测**
- 真人 0 人：真鼠标拖放手感、玩家看和点的时间、六组字号与语言下的裁切和遮挡、新玩家对照。
- 实机：只有云端软件渲染。
- 负重档（A11 用的测试流程开局没有负重上限）。
- 两项历史问题（劈心动画、战斗飘字 339 偶发重叠）按 Codex 意见不在本 PR 修，等作者决定。

## 2026-12-14 · 复验 94b30c8ca（A9 中间复验）· 成功行须完整、拒绝冲突结论

**PR**　[#1298](https://github.com/oZlUche/packsoudc/pull/1298)（分支 `claude/project-thread-3vgitf`，开着，未合并）。
**被测提交**　`f1240624b1b0eb0c934985428362939714521661`：只改 `tools/p04/a9_run.sh`，新增 `tools/p04/a9_check_cases.sh`，加证据。游戏代码自 d69ef4011 起没有再改。Q-P04-be0f-1 沿用 C。

### 改法（a9_run.sh）

- **成功行必须完整**：「A9 完成：」后面要有非空路径（全是空白也不算），而且这一行要以换行结束；冒号截断、半行截断都判 **5**。路径只看是否非空，不要求文件在当前机器上还在。
  - 现场：工具日志最后一行没有换行时，先补一行 `A9_RUN_NOEOL=1` 再写 `A9_RUN_EXIT=`，免得进程码那行把半行「补完整」。离线看到成功行下一行是这个标记，同样判 5。
- **拒绝冲突结论**：结论行（完成 / 不通过 / 写不出证据 / 出发失败 / 到不了结算屏）超过一条，或 `A9_RUN_EXIT=` 记了不止一种码，判 **6**。ERROR 只数到第一条结论行。
- 不变的部分：完整旧日志没有进程码时仍记 `unknown`；现场的非零进程码原样优先；4（读不到）、1/2（工具判失败）、3（运行中 ERROR）、5（没有结论行）照旧；错误名单和退出残留分类不变。

### 反例脚本和结果

`bash tools/p04/a9_check_cases.sh <成功日志> <失败日志> [旧日志 ...]` 用真实日志造反例，逐个跑 `--check-log`，打印表格。这次用的是新外壳现场跑出的中文小号成功日志和中文中号 `PACKSDC_A9_WAIT_MS=1` 日志：现场分别退出 **0** 和 **1**。

[check_cases_v2.tsv](../../reports/testing/evidence/2026-12-14-p04-a9-check/check_cases_v2.tsv)，共 24 种：

| 情况 | 退出 | 判定 |
|---|---|---|
| 成功日志 / 失败日志（带进程码） | 0 / 1 | 完成 / 进程退出 1 |
| 同上去掉进程码（当旧日志） | 0 / 1 | unknown 完成 / unknown 工具判不通过 |
| 只留前 7 行 | 5 | 没有结论行 |
| 截到「A9 完成：」，不带换行 | **5** | 成功行不完整（没有路径） |
| 「A9 完成：」后直接换行 / 只有空白 | **5** / **5** | 成功行不完整（没有路径） |
| 路径截在半行，不带换行 | **5** | 成功行不完整（半行） |
| 现场标了 A9_RUN_NOEOL 的半行 | **5** | 成功行不完整（半行） |
| 空文件 / 路径是目录 / 文件不存在 | 4 / 4 / 4 | 日志读不到 |
| 末行记 A9_RUN_EXIT=124 | 124 | 进程退出 124 |
| 两种进程码（0 和 1） | **6** | 结论冲突 |
| 旧成功日志后接旧失败日志 / 反过来 | **6** / **6** | 结论冲突（2 条，进程码无） |
| 现场成功日志后接现场失败日志 | **6** | 结论冲突（进程码 0 1） |
| 同一份成功日志拼两遍 | **6** | 结论冲突 |
| 不点跳过（heart_break 4 条）/ 48e788ee4 旧日志 中小、中中、英大 | 3 / 3 / 3 / 3 | 运行中有 ERROR |
| 旧写不出证据日志 | 2 | 证据写不出去 |

- 现场两份日志的结论行和末行：[success_verdict.txt](../../reports/testing/evidence/2026-12-14-p04-a9-check/success_verdict.txt)、[wait_ms_1_verdict.txt](../../reports/testing/evidence/2026-12-14-p04-a9-check/wait_ms_1_verdict.txt)。数据 [live_ok_zh_small.tsv](../../reports/testing/evidence/2026-12-14-p04-a9-check/live_ok_zh_small.tsv)、[live_wait1_zh_medium.tsv](../../reports/testing/evidence/2026-12-14-p04-a9-check/live_wait1_zh_medium.tsv)，已换成这次现场跑的。上一轮的 16 种结果保留在 [check_cases.tsv](../../reports/testing/evidence/2026-12-14-p04-a9-check/check_cases.tsv)。
- 现场半行截断没有真跑出来（工具每行都由 print 带换行），用带标记的日志验了离线判定。
- 云端是 root 身份，「不可读」没法实测；脚本里有 `-r` 判断，走的是同一个 4。

### 全量结果

```
bash tools/test.sh --full        # 在 f1240624b 上
通过  59846 项断言，437 个套件，耗时 1,104,778 ms；跳过 0，未覆盖 0
SCRIPT ERROR 数量 0
非预期 ERROR 数量 0
EXIT=0
bash tools/warnings.sh           # 共 0 条
```

- 断言数和 fbafb6a89 相同：这一轮只改 `tools/p04/` 的两个 shell 脚本，不在套件里。
- 最慢套件：test_p04_flow 73.0 秒、test_builds_211 38.4 秒、test_p04_tradeoff 37.0 秒、test_p04_sequence 26.7 秒。
- 引擎退出时的 RID、ObjectDB 和资源残留照旧，按现有分类保留。

**未测**
- 真人 0 人：真鼠标拖放手感、玩家看和点的时间、六组字号与语言下的裁切和遮挡、新玩家对照。
- 实机：只有云端软件渲染。
- 负重档（A11 用的测试流程开局没有负重上限）。
- 两项历史问题（劈心动画、战斗飘字 339 偶发重叠）按 C 不在本 PR 修，等作者决定。

## 2026-12-16 · P05-7 整合带入的 P05 分支开发记录（fix-01）

以下各行原在 #1388 `4f5caab9f` 分支的本页，main 上没有；整合时照原文追加，不改 main 已有记录。

- [QA-Blue-Gem 测试证据返修](2026-12-14-claude-QA-Blue-Gem-evidence.md)：测试 `e71b14803`（被测代码 `1624a257b` 未改），真卖 / 真炼逐资源记账，待排查复测。
- [P05-3 紫档第一批 · 溃烂之刃](2026-12-14-claude-P05-3-purple-1.md)：被测代码 `4db94d94d`，#1354。
- [P05-3 紫档同批 · 魔导杖、秘银附魔长剑 + 全库校验](2026-12-14-claude-P05-3-purple-batch.md)：最新代码 `62df4619e`（`2aa382521` 配置、校验、用例 + 卷轴帧），#1354，三张合批阶段候选；全量 455 / 62199 退出 0。QA-Purple-Coverage 的真实会话撤单 / 回购 / 逐笔 UID 断言交排查修复线补。
- [QA-Purple-Coverage 补测](2026-12-14-claude-QA-Purple-Coverage.md)：测试 `a4b3ed683`（被测代码 `62df4619e` 未改），真实商店撤单 / 存档撤单 / 卖出回购三路 + 溃烂之刃三次提交逐 UID 账本，全量 62309/455 EXIT 0，待排查复核。B10 实卖实炼随后补。
- [P05-3 紫档 B10 实卖实炼](2026-12-14-claude-P05-3-purple-B10.md)：测试 `751217e92`，魔导杖、秘银长剑 8 圈逐资源账本，一增一减补反向兑换，都不构成闭环，待排查复核。
- [P05-3 金档准备](2026-12-14-claude-P05-3-gold-prep.md)：代码 `9aac6e593`（只有测试和探针，金档仍关），#1354；稀有度 4 共 16 张，普通只有大魔导杖，15 张 forge_ 自动排除；提案规则下共用用例 57 项；给 Codex 3 个问题。全量 456 / 62256 退出 0。
- [QA-Catalog-Reason](2026-12-14-claude-QA-Catalog-Reason.md)：代码 `2161e2b96`，excluded 原因去空白后为空即报错，补两负例；另 `d9319fb57` 修 B10 一处固定通过断言。待排查复测。
- [P05-3 金档准备（二）](2026-12-14-claude-P05-3-gold-prep-2.md)：代码 `b5cdbe4ba` + `88a15598e`（金档仍关），#1354；大魔导杖来源 = 大魔导师战利品（种子 86 实走认证）；专属 / 材料锭误列报错；提案规则下宝石、卷轴中英用例。全量 457 / 62474 退出 0。
- [P05-3 金档准备（三）](2026-12-15-claude-P05-3-gold-prep-3.md)：代码 `a4f1f760d`（只有测试，金档仍关），#1354；大魔导杖 B10 混料 / 全真料 × 真卖 / 真炼，独立手算预期、反向兑换、意外增项反例。全量 457 / 62503 退出 0。
- [QA-Purple-B10 退回返修](2026-12-15-claude-QA-Purple-B10.md)：测试 `7f8fd4191`，增减先由手算账本推出再比实际，去掉恒真分支；改坏证据在；全量 62486/457 EXIT 0。待排查复测。
- [P05-3 金档标准制作 · 正式开发](2026-12-15-claude-P05-3-gold.md)：阶段候选，分支 collab/p05-3-gold，PR #1367 → collab/p05-3-purple，代码 `2e144f48b`（实际配置开金档：大魔导杖，extracted，宝石格必须实物）；全量 457 / 62566 退出 0。
- [P05-4 现有入口梳理（只读）](2026-12-15-claude-P05-4-entry-survey.md)：刷新候选（POOL_PROCESS、process_cap 已有，缺单位重抽）、付费锁位（没有，需加实例锁位）、读档恢复（原子写、写失败回滚已有，缺待选记录）；4 个设计点请 Codex 定。没改代码。
- [P05-4 刷新代表样本与恢复入口（只读）](2026-12-15-claude-P05-4-refresh-samples.md)：探针 `tools/p05/refresh_samples.gd`，1789 位：空 246 / 仅一项 532 / 多项 1011，附代表样本与概率；标出读档、继续、回滚、页签、待选保护各入口。没改加工代码、配置、存档。
- [QA-Gold-Off 补测](2026-12-15-claude-QA-Gold-Off.md)：测试 `ca8a0cb08` + `32535cff4`，test_p05_gold 新增 run_off_legacy（金档关、名单空 → 不在名单；real_keys 旧值空、恢复后 slot:1），全量 62577/457 EXIT 0，待排查复测。
- [P05-4 单槽刷新 · 阶段候选](2026-12-15-claude-P05-4-refresh.md)：分支 collab/p05-4-refresh（基线 cdba50f43），代码 `a358653f7`；费率按档、单位锁定、独立 process_ops、待选原子写与读档恢复、待选保护、铁匠铺「词条刷新」页签；test_p05_refresh 140 + 界面 84；全量 459 / 62843 退出 0。
- [P05-5 补空槽只读调查](2026-12-15-claude-P05-5-fill-survey.md)：三类实例（尘制无键、掉落缺槽、已锁刷新位）的可补位置；21 件（金 19、紫盾 2）容量大于可达条数；补槽不改回收额；6 个待决问题请 Codex 定。没改代码。
- [QA-Craft-Order](2026-12-15-claude-QA-Craft-Order.md)：代码 `92d7785e1`，标准制作存盘失败撤回时还原仓库顺序与置入序号，旧接口重试不再改扣同价异物；新套件 35 项（旧代码 3 失败），全量 62612/458 EXIT 0。待排查复测。
- [QA-Refresh-Pending / Quote / Warn](2026-12-15-claude-QA-Refresh.md)：代码 `afa2b5eb0`（待选自洽校验 + 完整报价相等）、`00637939f` + `4e677a130`（提示在付款键前、选位后滚进可视区），并入 #1378（`3b7d290cd`）；全量 63015/460 断言全过，警告 0。待排查复测。
- [P05-5 补空槽 · 开发交接](2026-12-15-claude-P05-5-fill.md)：阶段候选，分支 collab/p05-5-fill（基线 25a084e1a），代码 `27906208a` + `b178ddc48` + `5e41a53d3`；铁匠铺【补一条】、process.fill 按档收费、末尾追加、补槽 / 刷新各抽各的、一次存盘；全量 63352/462 EXIT 0。合流与补验交返修线程和检验线。
- [任务区已空，请下发下一项](2026-12-15-claude-tasks-empty.md)：P05-5 已交 #1384，主开发等 Codex 下发（建议 P05-6 有限转移，列了 4 个待定点）。
- [QA-Refresh-Pending / Warn 复测退回](2026-12-15-claude-QA-Refresh-2.md)：候选 `7bc29086e`（含 `0fd8cf5e9`）。付费凭据 {op, key} 绑在目标上、读档有待选时不动保护、冲突只许留旧且付费件卖不掉；确认区随布局 / 滚动范围更新定位、旧回调作废，1600×1000 真实帧第 12、30 帧可见。全量 63185/460 EXIT 0，警告 0。Quote 未动。待排查复测。
- [QA-Refresh-Pending 再退回 / 旧档兼容 / QA-Fill-Source / QA-Fill-Stale](2026-12-15-claude-QA-Refresh-3-Fill.md)：候选刷新 `5e2d9d93c`、补槽合流 `ac8f3075a`（并入刷新线 `e6697f92b`）。报价逐项核实物身份、待选提到的件只防卖；整数旧凭据唯一时保留换新；主属性为空的来源拒补；补槽旧报价被刷新占号时报「情况变了」。全量 63620/462 EXIT 0，警告 0。待排查复测。
- [P05-6 词条转移 · 开发交接](2026-12-15-claude-P05-6-transfer.md)：阶段候选，分支 collab/p05-6-transfer（父版 7f1f9ac2d），代码 `de44852ec` + `1fe3f8ff9` + `9f71ffcaf` + `6117448fd`；铁匠铺【词条转移】、process.transfer 按档收费、来源整件消耗、一次存盘与完整回滚、刷新种子扣除转移次数；全量 63611/464 EXIT 0，警告 0。合流与补验交返修线程和检验线。
- [任务区再次清空，请下发下一项](2026-12-15-claude-tasks-empty-2.md)：P05-6 已交 #1388，任务页没有给主开发的下一项；候选 A = P05-7 中 Claude 的部分，B = 只依赖 P04 的 P07 大地试摆。
- [返修第 4 批：Wait-Stats / Refresh-Legacy / Fill-Stale / Transfer-Session、Owner、Data、Confirm](2026-12-15-claude-QA-Batch-4.md)：刷新 `9d181149b`（Legacy 独立证据 `88ee29a67`）、补槽 `7e9b87f5f`（已复测通过）、转移候选见简报末尾 SHA。报价标识只在内存，换档 / 重读即过期；转移两件编号各处唯一、消耗前核目标原条；确认区写两件位置。全量 64146/64150（4 项为字集，已换字单跑通过），警告 0。待排查复测。
- [返修第 5 批：Process-Session / Refresh-Legacy 跨容器 / Transfer-Data 退回 / Selector-Blank](2026-12-15-claude-QA-Batch-5.md)：刷新 `5b17cac53`、补槽 `568a1817c`、转移 `f512305f1`、遗失筛选 PR #1402 `f263125d3`。刷新与补槽报价带读档标识，换档 / 重读即过期；旧档换新要求编号局外唯一；转移消耗前核来源整件与未知编号；空白定义 ID 判 invalid。转移线全量 64206/464 EXIT 0。待排查复测。

## 2026-12-16 · P05-7 最终候选（fix-01）

- [P05-7 最终候选](2026-12-16-claude-P05-7-final.md)：分支 `fix/p05-7-final-r1`，被测代码 `af934a247`，草稿 PR #1601 → main（勿合并）。并入 #1388 `4f5caab9f` 的 P05 加工链；新增加工入口回退开关 `process_open`；纳入修复线二 B8/B10/B11 补测；修 main 基线三处（全量上限 3600 秒、field_kit 11 条告警、字集补「奶 酪 俯」）。全量 469 套件 64870 项 EXIT 0，告警 0。待 Codex 定：关闭提示文案、要不要升存档版本留迁移前副本。
- [P05-7 候选更新](2026-12-16-claude-P05-7-final.md)：按 Codex 裁定纳入 #1620 显式空值修订，**新被测代码 `a6bc6caf0`**（摘自 `c81e8bca7`，代码树相同），原 `af934a247` 只作对照。全量 469 套件 64875 项 EXIT 0，告警 0。[修订简报](2026-12-16-claude-QA-Process-Open-Null.md)。
- [P05-7 B9 修订与新候选](2026-12-16-claude-P05-7-B9.md)（fix-01）：按 Codex 裁定，标准制作报价带配方、成交序号、读档标识，同一份确认只成交一次，重新报价可同价再做；空报价不授权；写失败撤回后同报价可重试。并入[转移预览修订](2026-12-16-claude-QA-Transfer-Preview.md)（采用 A，玩家滚过不抢回）。**新候选被测代码 `50e48a7f6`**，[P05-7 简报](2026-12-16-claude-P05-7-final.md)第 6 节有全量。

## 2026-12-14 · QA-Enchant-Replay 修复

见 [2026-12-14-claude-QA-Enchant-Replay.md](2026-12-14-claude-QA-Enchant-Replay.md)（PR #1351，代码 `de37b458c`，待排查 Codex 复测）。
## 2026-12-14 · 检验缺陷修复 · QA-Shop-Bag

- [QA-Shop-Bag](2026-12-14-claude-QA-Shop-Bag.md)：fix/QA-Shop-Bag `d28401ca9`，待排查复测。
## 2026-12-15 · QA-Entrust-Stack 托付屏交出去的那摞不和别的叠（修复线）

- 修复交出：`fix/QA-Entrust-Stack` → `main`（基线 `523f707e8`，65d63a944 上 cherry-pick 无冲突同样通过），代码 `b07f06e1b` + `834a50b54`（按正式记录补齐），简报 [2026-12-15-claude-QA-Entrust-Stack.md](2026-12-15-claude-QA-Entrust-Stack.md)。
## 2026-12-15 · QA-Departure-Funds 出发页携款选项不被右下键压住（修复线）

- 修复交出：`fix/QA-Departure-Funds` → `main`，简报 [2026-12-15-claude-QA-Departure-Funds.md](2026-12-15-claude-QA-Departure-Funds.md)。
## 2026-12-16 · 求饶天平读档丢第二笔与战败原因（修复线）

- 修复交出：`fix/ransom-save-more` → main（基线 `7fee1063b`），代码 `0f8e2ad56`，简报 [2026-12-16-claude-ransom-save-more.md](2026-12-16-claude-ransom-save-more.md)。来源为一线报告，未建检验记录。
## 2026-12-16 · 中途开始回复时从开战补算（修复线）

- 修复交出：`fix/regen-clock` → main（基线 `6fdc22b27`），简报 [2026-12-16-claude-regen-clock.md](2026-12-16-claude-regen-clock.md)。来源为二线报告，未建检验记录。
## 2026-12-16 · retype-enemy-keys 改点留下旧敌人的战利品（修复线）

- `fix/retype-enemy-keys` → main，可测 `b38a23470`，简报 [2026-12-16-claude-retype-enemy-keys.md](2026-12-16-claude-retype-enemy-keys.md)。
## 2026-12-14 · 检验缺陷修复

- [QA-Shop-Stack](2026-12-14-claude-QA-Shop-Stack.md)：fix/QA-Shop-Stack `9cf7c2ef3`，待排查复测。
- [QA-Shop-Enchant / Eat / Fuse](2026-12-14-claude-QA-Shop-Use.md)：fix/QA-Shop-Use `c149dfd9a`（基于 fix/QA-Shop-Stack），待排查复测。
## 2026-12-16 · 石签没按下时掉末尾的词（修复线）

- `fix/stone-chip-tail` → main，可测 `c9129f3f8`，简报 [2026-12-16-claude-stone-chip-tail.md](2026-12-16-claude-stone-chip-tail.md)。
