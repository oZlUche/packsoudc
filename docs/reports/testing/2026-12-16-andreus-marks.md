# P07-L1-08 A1 · 安德烈乌斯暗记

2026-12-16 · [#1573](https://github.com/oZlUche/packsoudc/pull/1573) · [`794735c89`](https://github.com/oZlUche/packsoudc/commit/794735c8951a6141869f2a43a3a93cb9474e8b35) · [开发交接](../../collaboration/推进/acceptance.md#rush-yield)

**主路径通过。** 相同种子、相同战斗点，默认偷袭后敌人生命上限显示 221，两记偷袭显示 189。步行、存读和消费记录一致。本次只验独立候选，未合并开发代码。

## 复现与独立实测

从[认领至 A1](https://github.com/oZlUche/packsoudc/compare/56d18d6a2b7a5e48f019d351ab2c00ab64fdd536...794735c8951a6141869f2a43a3a93cb9474e8b35)检查步行信号、按章保存和恢复、开战前处理、专用地图层及测试，git diff --check 通过。规则在[开战处](https://github.com/oZlUche/packsoudc/blob/794735c8951a6141869f2a43a3a93cb9474e8b35/core/run/p07/p07_andreus_rush_run.gd)对目标普通战斗消费已经扣过次的偷袭标志，合计后取整，避免重复削减。该分支从固定基线独立起步，尚未同时接入藏身和抢先。

1. 根分区空间不足，在内存盘导出该 SHA 的项目、资源、数据、脚本、工具、测试及内容检查依赖，隔离 HOME 与 TMPDIR。Godot `4.7.1.stable.official.a13da4feb`，无头导入退出 0。
2. `"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_p07_andreus_rush_run /test_p07_faithless_run` 退出 0。暗记流程 61、无信者规则 83、无信者界面 37，共 181 项通过，跳过 0，工具报告未覆盖 0。
3. [流程脚本](https://github.com/oZlUche/packsoudc/blob/794735c8951a6141869f2a43a3a93cb9474e8b35/tests/ui/test_p07_andreus_rush_run_flow.gd#L78-L179)以候选开关开启、预置到访、明确无信、种子 38、出生点 7 出发。辅助升到 6 级，两组均将测试角色生命上限设为 10,000，只比较入口与结算。以下断点逐次用 locals、c 读数后继续，退出 0，61 项重放不累加。

```bash
file=res://tests/ui/test_p07_andreus_rush_run_flow.gd
"$GODOT" --headless --path . --debug --breakpoints "$file:131,$file:143,$file:177" --script res://tests/run_tests.gd -- /test_p07_andreus_rush_run_flow.gd
```

| 操作 | 断点和断言结果 |
|---|---|
| 先到 17 再拿暗记，走 16、17、16、15 | 拿牌不追认，重复到 16 不刷新。26 来向 16、15，额外 10 个百分点，共 40%。27 来向 17，额外 5 个百分点，共 35% |
| 同章保存读回，再回 16 | seen 与 marks 保持，未重复记账 |
| 第 26 点偷袭 | 记录 3150000 → 1890000，扣一次，次数 3 → 2。实战对象显示 189。仅清 26 |
| 第 27 点直接开战 | 用 0、清 1，余次仍为 2 |
| 改选谈判，走相同路线 | 无暗记、无加成行，默认削 30%。315 × 0.7 为 220.5，战斗对象显示 221 |

## 图形与边界

Xvfb、Mesa 软件渲染下以 zh、en 分别执行 `PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_andreus_rush_run_shot.gd -- "$OUT" "$LANGUAGE"`。各退出 0。查看两语各四帧的质变选择、地图箭头、战前提示和战斗开场。截图工具在出生点拿牌，和上面先到 17 再拿牌的时点不同。当前视野可见两支箭头，不能据此宣称另一处单箭头也已看清。图形观察交 [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md)。

- [边界样本](https://github.com/oZlUche/packsoudc/blob/794735c8951a6141869f2a43a3a93cb9474e8b35/tests/ui/test_p07_andreus_rush_run_flow.gd#L182-L229)经过精英邻点及随机点。换敌和换型直接改节点，搜索与猎手直接指定战斗类型，换章改记录章号。这些仅验证对应分支。未独立走完整换章、传送、行程中断、改信、核心遭遇及 A2。未做普通生命胜负、全部字号、真人与实机、阶段回归。
- 未见本段阻塞玩法的错误或需解释的预期负向报错。引擎报告资源残留和图形退出错误，另有垂直同步警告。按[原检验单](../../collaboration/qa/未解决区/QA-Earth-Preview.md)留存，不据此认定运行期持续增长。
