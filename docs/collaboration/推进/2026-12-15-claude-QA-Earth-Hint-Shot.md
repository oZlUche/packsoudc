# QA-Earth-Hint-Shot · 提示回放末步截图越界（修复线）

记录 [QA-Earth-Hint-Shot](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Earth-Hint-Shot.md) · 1G 候选 [#1435](https://github.com/oZlUche/packsoudc/pull/1435) `b6c26f88d` / `9a93b547d` · 修复分支 `fix/QA-Earth-Hint-Shot` → `collab/p07-1g-earth-hints-r1`。只改工具 `tools/p07/earth_demo.gd`，不动提示玩法。

## 原因

截图模式下，每一步在第 1 帧执行、第 8 帧截图后序号才加一。「close」一步在执行时就把序号加一（窗口已关，不截），第 8 帧仍进截图分支，用越界序号取步骤名，报 `Out of bounds get index '14'`。脚本错误不会让工具判失败，所以仍打印 REPLAY OK 并退出 0。1C 的 `--replay --shot` 末步同样是 close，问题相同（越界序号是 19）。

## 改了什么

- 截图分支只在序号未越界时进入。
- close 一步不截图，日志写明 `SHOT SKIP NN close: the window is gone after closing, nothing to capture`。
- 截不到图（图像为空或写盘失败）记一次 BAD，退出 1。
- 结束时核对张数，应为步数减去 close：
  - 1G：13 张 / 14 步
  - 1C：18 张 / 19 步
- 不对记 BAD。
- 文件名、步骤与编号的对应关系不变：`p07_<1g|1c>_<lang>_<tier>_<NN>_<step>.png`，NN 为步骤序号。

## 结果

见 [runs.txt](evidence/2026-12-15-qa-earth-hint-shot/runs.txt)：

| 运行 | 退出码 | 截图张数 | 脚本错误 | 日志 |
|---|---|---|---|---|
| 改前 zh medium `--hints --shot` | 0 | 13 | 1 条越界 | — |
| 改后 zh medium `--hints --shot` | 0 | 13 | 0 | SKIP 14 close，13 shots for 13 steps |
| 改后 en large `--hints --shot` | 0 | 13 | 0 | 同上 |
| 改后 zh small `--replay --shot`（1C） | 0 | 18 | 0 | SKIP 19 close |
| 改后截图目录不可写（`--shot=/proc/nope`） | 1 | — | — | 13 条 BAD shot + 张数不符，REPLAY FAIL |
| 改后 headless `--replay` / `--hints`，不截图 | 0 / 0 | — | — | 19 / 14 步 0 差异 |

导入退出 0，`tools/warnings.sh` 除 bake.gd 旧 3 条外 0 条。

## 交接

中英三档六组全量出图、逐帧审图，以及两种模式的复核，交排查线。本单只做了上面三组截图运行。
