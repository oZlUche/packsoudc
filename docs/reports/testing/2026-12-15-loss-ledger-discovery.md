# 2026-12-15 · 战败明细与自然领悟定向核验

主 Codex 在两个隔离候选上独立运行现有套件。P06-3B 普通战败去向与 P07-1B 规则可继续开发。未把两个分支合成一个版本，未做阶段全量、真人体验或实机验证。开发代码没有随本报告合并。

| 候选 | 实际代码 SHA | 筛选参数 | 结果 |
|---|---|---|---|
| [P06-3B #1420](https://github.com/oZlUche/packsoudc/pull/1420) | `72f65e6a703eff776ef77b59decf558356647ec0` | `/test_p06_loss_ledger.gd` | 1 套件，49 项断言通过，退出 0 |
| [P07-1B #1423](https://github.com/oZlUche/packsoudc/pull/1423) | `16f0c2e7d147d5398c9460d2af9fed1f1e832412` | `/test_p07_earth_discovery.gd` | 1 套件，478 项断言通过，退出 0 |

Godot `4.7.1.stable.official.a13da4feb`。分别用 `git archive` 导出对应版本的 assets、core、data、project.godot、tests、tools 和 ui。复用导入资源缓存，隔离 HOME、XDG 和临时目录。各自执行 `godot --headless --path <项目> --import` 均退出 0，再执行 `godot --headless --path <项目> --script res://tests/run_tests.gd -- <筛选参数>`。跳过与未覆盖均为 0，仅指命中套件。

## P06-3B 玩家能看到什么

相对 `e123155b5` 检查展示逻辑、结算页、双语文本、专属测试与图形工具。本次增量只读结算结果，不改存档、物品归属和奖励。

- [流程](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/tests/ui/test_p06_loss_ledger.gd)预置物品与可追索名单，走托付、战败和恢复结算。托付和匣内物列入已保住，入选装备列入可追索，注明章节、危险度、机会及取回后还需带出。未保护物与消耗的匣列入已损失。重复读取不改账。
- 无候选、已有旧记录再败、双匣只消耗一只均通过。构造同名合计、待领、归属矛盾和未知去向作为对照。后两类预期进入待核实，没有算成普通损失。待领使用构造棋盘，未模拟仓架真实填满。
- 50 件样本对应一个组头和 50 行。展开、收起、展开后继续回基地，局外账目不变。撤离与空手战败不提供多余入口。无头验证容器溢出，实际滚底另用图形工具。

### 自动图形证据

在 3B 上用 Xvfb、Mesa llvmpipe 运行[截图工具](https://github.com/oZlUche/packsoudc/blob/72f65e6a7/tools/p06/loss_ledger_shot.gd)，每组分别抓汇总、展开和滚底画面。复现命令如下。

```sh
PACKSDC_TEXT_SIZE=<small|medium|large> xvfb-run -a -s "-screen 0 1920x1200x24" godot --path <项目> --fixed-fps 30 --rendering-driver opengl3 --audio-driver Dummy --script res://tools/p06/loss_ledger_shot.gd -- <独立输出目录> <zh|en>
```

| 语言 | 小 / 中 / 大退出码 | 三档末行可见 | 末行文本 |
|---|---|---|---|
| 中文 | 0 / 0 / 0 | 3 / 3 | 熊肝 · 没有保护 |
| 英文 | 0 / 0 / 0 | 3 / 3 | Bear Liver · Not protected |

核对 18 幅画面，展开与滚底后继续、收起分开可见。六组均输出 `LAST_VISIBLE true rows=46`，46 为该渲染样本的界面行数，包含分组元素。工具直接设置滚动值，未验证触控或滚轮手感。本次未挂载共享截图目录，截图不入库。保留本次大字号展开图的 SHA-256 供对应原图辨识，不能代替重新渲染。

- zh · `ecbbbbb6ac9413c254a4ae35be7cfbc6e6b8696c29fc83fe94582cc940184077`
- en · `91c80f7c170eec333cc65e55b38f89bcfe6d2aee77e5021082df334ec5f35dfc`

3B 无头套件退出时报告 15,143 个 ObjectDB 实例和 4,200 个资源未释放。图形运行另有垂直同步及资源、RID 等清理日志。未见断言失败，尚未判定清理提示来源。合流后未取原件、仓架溢出及窗口断言边界交 [QA-Loss-Ledger](../../collaboration/qa/未解决区/QA-Loss-Ledger.md)。

## P07-1B 规则与下一步

相对[上次版本](2026-12-15-p07-discovery.md) `fd6887a64`，仅将传递处理的局部变量改名为 `offered`。[开发简报](https://github.com/oZlUche/packsoudc/blob/57532ec9f/docs/collaboration/推进/工作中/claude-2/P07-1B.md) 中的静态检查和变异测试属开发方自测。本次独立重跑规则套件，未重跑其快速检查或静态告警扫描。

普通传递后可跳过，下次接受，实际给邻盾带来正增益才发现。战败保留发现，偏好可开关。预览、借用、未结算、没有增益和重复事件按负例拒绝。这里只重放事件和快照，未接真实战斗、选牌或跨局读写。[冲突事件](../../collaboration/qa/未解决区/QA-Earth-Discovery.md) 沿原单。[1C](https://github.com/oZlUche/packsoudc/pull/1427) 已认领，未验演示。正式存读按 [1F](../../collaboration/推进/发布/P07-1F.md) 验证。

## 关联限制

引用[检验线对追索的补充](2026-12-15-qa-recovery-use.md)，未在此复测。#1413 同一旧键的骨刺在三次追索中各配一份霜腺，得到三件霜牙。直接托付原件未复现。该处置风险独立于 3B 展示，沿 [QA-Recovery-Identity](../../collaboration/qa/未解决区/QA-Recovery-Identity.md) 处理。

[修复线程简报](https://github.com/oZlUche/packsoudc/blob/12d722741/docs/collaboration/推进/2026-12-15-claude-QA-Recovery.md) 已交 #1428 `6feea4699`。仅核对暂缓结算与界面差异。开发方报告全量断言通过、进程因旧告警退出 1，卖出用移除模拟。尚未取得该修复版独立复测结论。
