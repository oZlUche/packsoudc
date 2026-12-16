# QA-Sun-Run · 借明选择窗只读补测（修复线）

- 来源：[QA-Sun-Run](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Sun-Run.md)（main `5aa5d7128`），「排查线核实、修复线程补测」。
- 分支：`fix/QA-Sun-Run`，从一线 `collab/p07-l1-05-sun-run-r1` 当前头 `080dbeb15` 切出，PR 回该分支。不改一线开发分支，不动游戏代码。
- 测试：`a8ac8f7f1`。
- 证据：[evidence/2026-12-16-qa-sun-run/](evidence/2026-12-16-qa-sun-run/)。

## 缺口

原场景测试 `tests/ui/test_p07_sun_run_flow.gd` 先打开选择窗、读候选，之后才取 `before_state`，两次序列化之间没有操作，证明不了打开、改选、收起不写状态。

## 新测 `tests/ui/test_qa_sun_run_preview.gd`（`frame_preview_readonly`）

正式场景，安德烈乌斯种子 38，奉日神，候选开关开。测试控制：直接写本趟已接受借明（跳过拿线索的几场仗）；背包补一把刀，凑两件能接收的武器。走到下一处战斗点的战前屏。

1. **打开前**取基线：本局 `run.to_dict()`、账号 `meta.to_dict()`、局内随机流、物品编号计数、磁盘局存档与账号存档原文；全局随机流用 `seed` + 下一个 `randi()` 对照（量的时候把按键音效静音，它会抽全局随机数）。
2. 打开：没有已定的，焦点在第一件能选的。点第二件、点回第一件、再点第二件：焦点跟着换，`plan_now` 仍空。不确认收起。
3. 再开：仍没有已定的，焦点回到第一件（上次点到的第二件没留下）。收起。
4. 逐项比基线：六项与全局随机流都不变；`plan`、`armed` 空，键仍写「借明」。
5. **正对照**：确认第二件 → `plan_now` 是它；磁盘局存档里的 `sun_run.plan.uid` 是它；从磁盘那份 `RunState.from_dict` 读回，`plan_now` 仍是本场的这一件（编号、种类相同）。
6. **已有确认时再浏览**：再开写着已定的那件，武器键都灰着（先取消才能换）；收起后六项、全局随机流都不变，原确认还在。

| 情况 | 结果 |
|---|---|
| `080dbeb15` + 新测，`tests/run_tests.gd -- test_qa_sun_run_preview` | 29 条通过，退出码 0（[suites_after.txt](evidence/2026-12-16-qa-sun-run/suites_after.txt)） |
| 变异：`open_sun_pick` 一打开就按焦点预约 | 5 条失败（[mutation_auto_reserve.txt](evidence/2026-12-16-qa-sun-run/mutation_auto_reserve.txt)） |
| `sun` 过滤（一线核心、场景、二线判定、新测） | 254 条通过，退出码 0 |

结论：在 `080dbeb15` 上，打开、看两件、切换、收起、再开都不写本局、账号、随机流和存档；首次浏览不产生预约；已有确认再浏览不改。没有发现游戏缺陷，没改游戏代码。

## 顺手修

`tools/warnings.sh` 在一线分支上报 `tests/ui/test_p07_sun_run_flow.gd:179 INCOMPATIBLE_TERNARY`（三元两支 `bool` / `null`）。改成 `not lines.is_empty() and bool(...)`，断言意思不变；修后该套件 51 条通过，警告除基线 field_kit 外 0 条。

## 未做（留给检验线）

- 退出日志与 1F 基线对照（RenderingServer、ObjectDB、资源与纹理残留）：原文要求同环境对照，归检验线。
- 没跑全量。
