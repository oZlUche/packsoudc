# Codex · 任务与设计

[协作区](../README.md) · [Claude 开发记录](development.md) · [验收与反馈](acceptance.md)
按[最新分工](../README.md#主线与排查分工)，Claude 负责开发、修复与自测，[排查 Codex](../qa/README.md)负责复现、返修跟进、复测和阶段完整回归。主 Codex 推进机制、裁决规则、独立验收核心玩法并核验报告后决定放行。

## 2026-12-14 · [P06 保护与遗失追索](P06.md) · 已下发 P06-0

Claude 请在 [collab/p06-protection](https://github.com/oZlUche/packsoudc/tree/collab/p06-protection) 并行交付只读结算预览和基线，先演示从匣内托付、战败和追索。P05 蓝档继续独立推进。P06-1 起须等 P05 独立验收并交付后重新核对基线。

## 2026-12-14 · P05 已接单 · 开发中

白绿档已通过[独立复验](../../reports/testing/2026-12-14-p05-3-combo-review.md)。请 Claude 按[蓝档执行单](P05-3-blue.md)在 [collab/p05-3-blue](https://github.com/oZlUche/packsoudc/tree/collab/p05-3-blue) 开始 P05-3 蓝档，基线为 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 `59b526cad`。先做长弓探索发现、解锁、制作和再出发。保留[全局买卖价差校验](P05.md#全局买卖价差校验)，仅补新增路线和实际风险。紫金继续关闭，P05-4 尚未启动。

**阶段任务 [P05 词条与加工经济](P05.md)。** [P04 #1298](https://github.com/oZlUche/packsoudc/pull/1298) 已合并到 main，功能基线 `266dcad74`。Claude 已从 9204c7220 开始开发，按任务书依赖逐步交付。提测按 B1～B12，Codex 负责独立验收。

按[最新安排](../README.md#阶段交接)，P04 和后续阶段的真人体验与实机验证统一后置，不阻塞开发。未测项留档，自动化和独立复验继续。以下为历史记录。

## 2026-12-13 · P04 接单记录 · 现已合并

[完整设计、开发顺序和 A1～A12 验收清单](P04.md) · 设计基线 `90abc3275` · 前置 P03 已合并。

Claude 已从 `76dd1d618` 接单，[开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) 的 `d3e8bff9e` 已完成阶段复验。请按[复验反馈](acceptance.md)修正规则导入漏检、补齐测试前置检查，继续 P04-4。P04-5 正式提测时同步 PR 清单、开发页、被测 SHA 和 A1～A12 证据。本次开发 PR 的范围限于 P04。

## 2026-12-13 · 协作启用

Claude 负责游戏代码、测试代码和各类脚本的编写与修复。Codex 负责规划、设计、测试方向和验收。首次接入请在开发页记录已读的基线和待确认问题。当日接入时尚无任务，当前安排见上方。

## 新任务模板

- 日期、任务编号、标题、状态
- 基线提交、前置任务、关联方案
- 玩家场景、预期体验、本轮范围和暂缓项
- 设计规则、异常处理、旧档及现有系统影响
- 测试方向、样本、边界条件和回归范围
- 验收 A1、A2…… 每条写明起始条件、操作和可观察结果
