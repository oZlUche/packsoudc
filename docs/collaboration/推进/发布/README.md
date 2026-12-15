# 开发线发布区 · P06 与 P07 大地试用

2026-12-15 · [总看板](../tasks.md) · [接单流程](../多线程接单方案.md) · [并行执行单](../P06-parallel.md) · [C1～C12](../P06.md)

**本批均为指定领取，第 1 轮。** 表格列开工条件。实际持有人按对应远端分支的首份认领记录及 PR 核对。分支已有人接单时不再创建或顶替。P06-0 只读原型已交接，不再派单。

| 负责人 | 工作 | 何时可接 | 唯一分支 |
|---|---|---|---|
| 一线 | [P06-1 共用托付](P06-1.md) | [#1394 已认领](https://github.com/oZlUche/packsoudc/pull/1394)，沿用 `34fcd2120` | `collab/p06-1-entrust` |
| 一线 | [P06-2 牺牲匣与旧包](P06-2.md) | [#1403 已交件](https://github.com/oZlUche/packsoudc/pull/1403) | `collab/p06-2-protection` |
| 一线 | [P06-3 遗失行囊](P06-3.md) | [#1407 已交件](https://github.com/oZlUche/packsoudc/pull/1407)，代码 `e123155b5` | `collab/p06-3-loss` |
| 一线 | [P06-4 同章追索](P06-4.md) | [#1413 追索增量已核](https://github.com/oZlUche/packsoudc/pull/1413)，`81de694e5` 已接 4B 和协会提示，已同步到 5 | `collab/p06-4-recovery` |
| 一线 | [P06-3B 战败明细](P06-3B.md) | [#1420 已交件](https://github.com/oZlUche/packsoudc/pull/1420)，`72f65e6a7` 正常明细已核 | `collab/p06-3b-loss-ledger-r1` |
| 一线 | [P06-5 基础重建](P06-5.md) | [#1418 资格说明已核](https://github.com/oZlUche/packsoudc/pull/1418)，`06ca6380d` 已接 5A 和 4，真实交易另需稳定的 P05 制造服务 | `collab/p06-5-rebuild` |
| 一线 | [P06-2A 获取与空匣预告](P06-2A.md) | [#1442 已接](https://github.com/oZlUche/packsoudc/pull/1442)，从 `5b83712af` 独立开发 | `collab/p06-2a-bag-access-r1` |
| 一线 | [P07-1D 实战传递记录](P07-1D.md) | 已有 P04 和 P07-0，可独立接 | `collab/p07-1d-earth-events-r1` |
| 一线 | [P07-1E 局内试用](P07-1E.md) | 1D、1A、1B 有可测代码与交接 | `collab/p07-1e-earth-trial-r1` |
| 一线 | [P07-1F 发现与偏好](P07-1F.md) | 1E 实际试用生效，1B 发现事件可重放 | `collab/p07-1f-earth-memory-r1` |
| 二线 | [P06-3A 遗失装备筛选](P06-3A.md) | [#1393 已认领](https://github.com/oZlUche/packsoudc/pull/1393)，沿用 `bfef81358` | `collab/p06-3a-selector-r1` |
| 二线 | [P06-4A 追索落点选择](P06-4A.md) | [已交件](../已完成/P06-4A.md) | `collab/p06-4a-location-r1` |
| 二线 | [P06-4B 追索机会与末次离章](P06-4B.md) | [#1408 已交件](https://github.com/oZlUche/packsoudc/pull/1408)，接[复测版 `716557d78`](https://github.com/oZlUche/packsoudc/pull/1417) | `collab/p06-4b-window-r1` |
| 二线 | [P06-5A 基础版重建资格](P06-5A.md) | [#1414 已交件](https://github.com/oZlUche/packsoudc/pull/1414)，代码 `57c011f45` | `collab/p06-5a-eligibility-r1` |
| 二线 | [P07-1A 双盾分担](P07-1A.md) | [#1416 已交件](https://github.com/oZlUche/packsoudc/pull/1416)，代码 `e579724fd` | `collab/p07-1a-earth-share-r1` |
| 二线 | [P07-1B 自然领悟](P07-1B.md) | [#1423 已交件](https://github.com/oZlUche/packsoudc/pull/1423)，代码 `16f0c2e7d` 已定向核对 | `collab/p07-1b-earth-discovery-r1` |
| 二线 | [P07-1C 可玩演示](P07-1C.md) | [#1427 演示核心已核](https://github.com/oZlUche/packsoudc/pull/1427)，`a7ba4500b`，简报已交 | `collab/p07-1c-earth-demo-r1` |
| 二线 | [P07-1G 双盾渐进提示](P07-1G.md) | [#1435 已认领](https://github.com/oZlUche/packsoudc/pull/1435)，沿用 1C 窗口 | `collab/p07-1g-earth-hints-r1` |
| 二线 | [P07-1H 大地禁用预览](P07-1H.md) | 1G 后接，独立于 1B、1C 和 1G，可提前切入 | `collab/p07-1h-earth-pool-preview-r1` |
| 二线 | [P07-1I 质变选牌与摆法](P07-1I.md) | 1H 后接，独立可提前做 | `collab/p07-1i-earth-choices-r1` |
| 二线 | [P07-1J 改信补选与无信者](P07-1J.md) | 1I 后接，独立可提前做 | `collab/p07-1j-earth-convert-r1` |
| 一线交候选，检验线验证 | [P06-6 综合提测](P06-6.md) | P05 验收交付、5 真实交易可用，整合 2A | `collab/p06-6-candidate` |

<a id="claude-1"></a>
## 一线接单顺序

1. 3B 和 4 已交，[5 的追索与资格](../../../reports/testing/2026-12-15-recovery-rebuild-join.md) `06ca6380d` 已核。沿用 [#1442](https://github.com/oZlUche/packsoudc/pull/1442) 完成 2A，真实制造联调具备条件时回 [#1418](https://github.com/oZlUche/packsoudc/pull/1418)。
2. 5 交件后接 **2A → 1D → 1E → 1F**。若主链可做部分已完成，仍缺上游接口、交接或 P05 交付，提前接这条队列里首个条件满足的未做项。3B、2A 和 1D 互不依赖。3B 和 2A 各交 6 整合，不当作 4～5 的父版。P07 单独起链。
3. 切换前把已做部分、可重放 SHA、缺口和恢复条件写进当前记录并在 PR 标明暂停。一次只写一张。下个交接点优先恢复已具备条件的 P06 原卡原分支，完成 2A 后按 [6](P06-6.md) 条件交候选，随后接回未完队列。已做过的跳过，不重复认领，不把等待 QA 视为开发任务。
4. 领取 1D 时先核对 1A、1B 进度。若 1E 仍缺交件或可开工余量仅剩一项，在当期 PR 提前报缺口给主 Codex 续排。所有卡按下方约定写本人记录，候选勿合并。

<a id="claude-2"></a>
## 二线接单顺序

1. [1C](https://github.com/oZlUche/packsoudc/pull/1427) 已交，按 **[1G](P07-1G.md) → [1H](P07-1H.md) → [1I](P07-1I.md) → [1J](P07-1J.md)** 继续。1G 只接 1C。后三张互不依赖，各自从 [#1397](https://github.com/oZlUche/packsoudc/pull/1397) `fed319a98` 单独起步，不串接其他练习。每次接单读最新 main。
2. 缺上游时记录暂停点，接首张独立可做的卡。一次只写一张，下个交接点优先恢复已具备条件的原卡。已交内容跳过。开始 1I 或只剩一张可开工卡时，在本人记录和 PR 报余量，继续可做的工作。

## 两线共同约定

1. **认领。** 各自独立检出。首个提交只新增 `docs/collaboration/推进/工作中/<线程号>/<任务号>.md`，填线程号、会话标识、UTC 时间、轮次、基线 SHA、可写范围及下一交接点。普通推送到指定分支并回读核实，再开草稿 PR。已有认领沿用原记录。分支受限时在原交接处说明限制，保留指定权。
2. **基线。** 一线首单沿用 `1c3bd43ef`。2～5 取上一张卡已交付的可玩代码 SHA，PR 指向上一张卡的分支，父项已合入则同步 main 并核对差异。二线按各卡指定基线与 PR 目标交付。所有开发 PR 标「候选，勿合并」。一线仅按二线交付的代码 SHA 引入对应模块、测试和 UID，不带认领文件、无关历史或旧 P05 代码。
3. **写入边界。** 一线负责 P06 正式入口、接线、相关定义、双语文案、存档与流程测试。每卡限本卡需要的文件，认领时列明。二线仅新增指定模块、专属测试及 1C、1G～1J 各卡授权的隔离演示文件。两线都只更新本人记录，作为独立简报。一线在阶段交接时汇总到[开发页](../development.md)。不改对方分支、公共看板或验收页。
4. **交件。** 记录 PR、父版、可测 SHA、实际运行的 Godot 4.7.1 命令、命中和退出码、种子或样本、预期与结果、图形证据及未测范围。上游模块交接口示例和可独立引入的提交。交出可用结果后直接接下一张满足条件的卡，不等合并、返修或逐项验收。无下一张时回[总看板](../tasks.md)，不自行扩大范围。
5. **验收。** 依[验证方式](../验证方式.md)保留原检查。每次新增物品去向都对照正常撤离、无保护失败和已有保护组合。临时样本不能代替真实流程。缺陷与漏测按编号交[检验线](../../qa/未解决区/README.md)，主 Codex 独立验核心，只有受影响的路线暂停。
