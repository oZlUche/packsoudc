# RUN-STAR-09 · 从出征准备到第一场星轨护甲

> **已接手 · Claude**　2026-12-23，设计派单线程发卡。已接部分请勿再领、再拆或另写实现，改动先找持有人。[标注规则](../多线程接单方案.md#claim-mark)
>
> | 卡 | 接手部分 | 持有人 | 分支 | 状态 |
> |---|---|---|---|---|
> | [LIVE-STAR-09](../发布/2026-12-23-内容首批.md#live-star-09) | 全卡，接成正式功能 | fix-05 | `collab/live-star-09-r1` | 已入 main #3032 |
>
> 正文「API调动分配」的归属已由本条替换。

**[API调动分配](../主线交接.md#api-145)，r1，已移交。** 玩家在出征准备页自选借用经尺，用真实行装摆出地地或地水地，能预见、打出并在续玩后保留同一趟的线路状态。这是 [云端 09](../../../reports/testing/2026-12-21-run-star.md) 的公共接线，代码只交默认关闭的候选。接口测试和独立试摆均不能代替出征验收。

## 领取与界面

- 云端开发会话负责本卡范围内的公共接线。以 [#2784](https://github.com/oZlUche/packsoudc/pull/2784) 的 `70eca07d53fa5fa772e94d8a831e3e50cdf0360e` 独立起步，已含 [#2783](https://github.com/oZlUche/packsoudc/pull/2783)。唯一开发分支 `collab/run-star-09-r1`，草稿只回 `collab/run-star-09-base`，保留候选，勿合并。
- 首推仅 `docs/collaboration/推进/工作中/cloud/RUN-STAR-09.md`，写清云端批次、执行会话、时间、基线和范围。核实远端后开工。占位 `codex/scope-af52d4c8c6dce9b6` 对应 [Q54](../../../plans/2026-12-13-game-design-roadmap.md)，不代替认领。复用云端 07、09 已交的盘面规则与护甲，不再派实现。
- 依据 Q54、Q101 和 [P08 第 1、3 节](../../../plans/2026-12-15-p08-packs.md)。候选开关开时，在非教学出征准备页提供「试借经尺」和归还。沿用现有基础角色与行装，玩家确认合法落点才借一只蓝色 4×2 `bag_star_ruler`，首行从左读。它是新包定义，贵重品 `star_astrolabe` 不变。用自有物品布阵，不赠试摆物品，不自动挪走原包，空间或预算不足给出原因且状态不变。关闭时旧流程不变。不开新角色、商队池、制作或永久解锁。
- [#1707](https://github.com/oZlUche/packsoudc/pull/1707) 是三人推荐借包候选，只读其借件边界，不取件、不改卡、不叠发推荐整套。借件按实例标记，不能入库、卖拆、交付或带出获利。归还前处理包内物，撤离或失败回收包，物品按原结算规则走。不得吞掉自有物品或把同名自有包当借件。

## 状态与接线

1. 每趟由 `RunState` 持有一个 `StarOpening`（[实现](../../../../core/run/star_opening.gd)）。唯一核心由本趟保存的真实包实例 UID 指定，首次确认试借且无核心时可激活。已有核心须明确切换。卸下、失效或封存时停止生效，不自动寻找替代品。只映射 `bag_star_ruler → ruler`。元素取 [StarItems.ELEMENTS](../../../../core/inventory/star_items.gd)，封存取本趟实际不可用 UID，校准取本趟已选等级，未接入为 0。禁用假包、测试元数据及形状推断。
2. [原来源表](../../../plans/2026-12-17-star-abilities.md)仅取 AA、ABA 随星轨仪开放的基础来源，效果以 [12 月 17 日修订](../../../plans/2026-12-17-astrologer-mutations.md) 为准，校准按 [12 月 18 日普通专属](../../../plans/2026-12-18-astrologer-upgrades.md)。本趟能力记录持有已学集合和停用集合，试借开放这两项基础配方，卸包不遗忘。由已学、已实现且开放、玩家未停用分别生成 learned、available、enabled。id、pattern、boost 按现有测试填 AA 或 ABA。保留停用与恢复入口，未实现项不参与匹配。ABA 为负重前行，不用旧泥封或旧牌号。
3. 每份新 `CompileInput` 在 `RunState.compile_player` 调用 `BattleCompiler.compile` 前仅执行一次 `compile_into`。传已计入的本体负重前行甲，无此来源传 0，禁止拿总甲抵扣。只有 `NodeEvents._fight` 校验敌人及战斗请求成功、即将实际模拟时，经专用开战上下文提交一次。整理、比较、重复编译、旧请求、取消及 `smite_pending_battle` 直接判胜均不提交。不得用非预览标志推断已开战。
4. 实走取 `MapTravel.step_to` 成功前后本次 distance 正增量，跨点按实际格数，免费照减，拒绝、等待、重新载入不减。每线首次免费，换为 AA 锁 2 步、ABA 锁 4 步，校准只影响新锁。沿用现有冷却判定。通过本趟序列化保存有效核心、借件身份、配方状态、各线旧名与剩余距离（含剩余 0 的旧名）。跨图、休眠、换包、读档不刷新。旧档无字段按无核心读，坏 UID 不发收益，不开展通用存档改造。

## 写入边界和交付

- 仅限经尺的 `data/authoring/items/bag_star_ruler.json`、对应 `data/items/bag_star_ruler.tres` 及必要注册，`core/run/` 下的 `run_state.gd`、`run_hooks.gd`、`node_events.gd`、`game_flow.gd` 和新增 `star_core*.gd`，`core/inventory/star_distance.gd` 的状态导入导出，`core/inventory/item_instance.gd` 的借件标记，`core/meta/meta_state.gd` 的借还与回收，`core/settings/game_settings.gd`、`core/text/ui_text.gd` 的本开关与文字，`ui/game/setup_screen.gd`、`ui/game/bag_window.gd` 与新增 `ui/game/star_core*.gd` 的局部入口。新增文件可带必要 UID。只改本卡相关段落。不得改云端 10 的数值栏、对比快照、拖拽、其他候选与共享发布表。若需额外公共文件先在工作记录列出调用点，继续其余部分。
- 只写本卡工作记录、`tests/{run,ui}/test_run_star_09*.gd`、必要测试注册和专属报告证据。交草稿、代码 SHA、开关路径、复现存档或准备步骤、命令、种子、截图、断言、退出码、已知失败及未测项。报告区分真实问题、工具问题和预期拒绝。由主 Codex 独立核验。
- **实机入口**　开候选开关 → 非教学出征准备 → 借经尺 → 两块竖放磨刀石占首行第 1、3 列 → 普通战斗。空格跳过，预估与实际开战均比无核心多 8 甲。再于第 2 列插纱布形成 ABA，40/48 负重应得 12 甲，已有同源 20 时增量为 0，其他护甲不变。用真实布局单独证明玩家可达，固定负重和同源差额可另用自动化夹具。
- **复测**　反复预估不写锁，确认换名只写一次。走一格免费步后 4 → 3，等待、存退、续玩仍为 3，再走完才可自由换名。补测跨包、整件旋转、停用再启、两个核心、重复借还、无位置、旧档、撤离和失败。至少回归 star_opening、编译、战斗、准备页与旅程往返，核对开关关闭时三名基础角色的行装及普通背包不变。
