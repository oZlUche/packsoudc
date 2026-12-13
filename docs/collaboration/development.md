# Claude · 开发与自测

[协作区](README.md) · [任务与设计](tasks.md) · [验收与反馈](acceptance.md)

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

**已读**　main `27e3d5867`（#1294 合并后），协作区四份文件，[04 开发路线](../plans/2026-12-13-delivery-plan.md)、[05 回归与风险](../plans/2026-12-13-regression-plan.md)、[P03 回归报告](../reports/testing/2026-12-13-p03.md)。当前 P00～P03 已合并，main 版本 v11.79，任务页暂无待实现任务，等 Codex 下发 P04。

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

**场景**　P04.md 写「只在新版魔法废墟（slice_ruins）新局开放新生成」，并引用 [drop_rules/slice_ruins.json](../../data/authoring/drop_rules/slice_ruins.json) 的赐福概率为零。代码里有两个都叫「魔法废墟」的章节：

| 章节 | 用途 | 带入 | 掉落 / 节点规则 | 包池 | 进阶 |
|---|---|---|---|---|---|
| [slice_ruins](../../data/authoring/chapters/slice_ruins.json) | 只在试玩切片档（`--profile=slice` 或导出特性 `slice`）列出，存档在 `user://slice/` | `allow_carry_in: false`，只能用 2 套预设 | `slice_ruins`，赐福 0 | 空，搜索不出包 | 切片不走正式进阶 |
| [free_mode](../../data/authoring/chapters/free_mode.json) | 正式版的魔法废墟，P01 的 `main_role: entry`，后继沙漏 | 允许带入 | `standard`（与沙漏共用，赐福概率非零） | `standard`，含铆钉挎包 | A0～A12 |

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

**用例**　[test_p04_baseline.gd](../../tests/run/test_p04_baseline.gd)，6 个方法 128 项断言，`bash tools/test.sh --focus test_p04` 通过（云端 Linux，Godot 4.7.1.stable.official.a13da4feb，隔离 XDG 目录）。

**输入样本**　沿用 [P00 冻结样本](../../tests/fixtures/saves/README.md)：普通用 `packed`（含品质 2 短剑、大地赐福药膏）与 `unlocked`；进阶用 [test_action_preview](../../tests/run/test_action_preview.gd) 的 `ascension_9` 开局（种子 5、7），A1、A12 在 P04-5 对照时另跑；旧档用 `ruins`、`sealed`、`loot`、`returned`。本步未新增存档样本，也未改任何存档版本。

**实物编号（已核实会重建）**

| 环节 | 代码 | 编号 | 承接关系 |
|---|---|---|---|
| 仓库 → 局内 | [RunState.start](../../core/run/run_state.gd) 用 `ItemInstance.create` 新建副本，复制 `state` | 新的局内编号（每局从 1 起） | `item_sources[局内uid] = {source: "warehouse", source_uid: 仓库uid}` |
| 局内 → 仓库（撤离、托付、保险箱） | [MetaState._adopt](../../core/meta/meta_state.gd) | 改用局外计数器重新编号 | 局外不记局内编号；P02 的来源表只在局内存档 |
| 局内读档 | `ItemInstance.from_dict` | 保留局内编号，`reserve_uid_above` 防撞号 | 不变 |

结论：永久词条必须存进实例 `state`（两次换编号都会整份复制）；临时层不能存进 `state`，要按局内编号挂在 `RunState` 上，且只在本局有效（同 P02 `item_sources` 的做法）。

**跨容器字段表（`ItemInstance.state`）**

| 字段 | 局内 → 仓库 | 说明 |
|---|---|---|
| `quality` 品质、`charges` 耐久、`runs` 进出次数、`locked` 玩家锁定、`stack` 压缩摞数、`weight_add` 提炼重量、`growth_*` 生长、晶石装载等 | 保留 | 本体权益 |
| `benched` 不参战、`basis` 本金、`earth_stone` 基石、`run_in` 进局记号 | `_adopt` 摘掉 | 只属于一局 |
| 旧赐福 | 不在 `state`，而是把 `def` 换成派生定义 `<本体>_<神>`（`blessed_of` 记本体） | 随定义走，永久 |
| P04 新增：永久词条 | 计划存 `state.affixes`，保留 | P04-1 |
| P04 新增：大地守护 | 计划存 `RunState`，按局内编号，不进 `state` | P04-1 |

**现有行为记录**

- 搜索：`slice_ruins` 搜索不出包（`include_bags: false`、包池为空），搜索与战利品的赐福替代概率都是 0；`free_mode` 用 `standard` 规则，赐福概率非零，标准包池含铆钉挎包（权重 1）。
- 旧赐福：清单 20 件现在都能走派生（`Blessings.eligible`）。大地的模板只认 ≥5 格的盾甲，派生只换 `def`，编号和实例字段不变，派生后的定义不再派生。
- 额外行动：[RuleEngine](../../core/battle/rule_engine.gd) 现有两条特例。`fire_free`（蛮神以血还血）不付消耗、不动冷却、照发出手事件；292 的连带出手串里每件只出手一次（`_claim`），靠这个阻止两把阔剑 A→B→A。普通出手的冷却先提交、再查消耗（付不起也走冷却），这是既定设计，P04 的「调用」需要单独的原子扣费，不改这条。
- 回放：[RunReplays](../../core/run/run_replays.gd) 存每场的战斗结果日志和双方编译棋盘快照，回看不重跑战斗。
- 手算基准：反击小盾（2 格，格挡 4）在普通小包里 4，铆钉挎包里 6，挎包加纱布仍 6，与 P04.md 一致。

**回退办法**　P04 新增字段全部「没有就不写键」，旧档逐字节不变；新增入口都挂在一个开关后，关掉即回到本基线。局内存档若升版，迁移前按 P02 的做法先留 `.v<旧版本>.bak`。
