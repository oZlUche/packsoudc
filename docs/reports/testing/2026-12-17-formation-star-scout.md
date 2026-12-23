# 12 月 17 日 · MOD-23、24、25 核心路线定向验证

Linux Godot 4.7.1.stable.official.a13da4feb。每版按下表提交独立导出项目运行文件，复用导入缓存，各自隔离 HOME 和 XDG。在项目根运行 `godot --headless --import`，再运行 `godot --headless --script res://tests/run_tests.gd -- test_mod_NN test_layering`，NN 替换为 23、24、25。三版导入及运行均退出 0，无退出错误，筛选内跳过与未覆盖均 0。

| 版本 | 本轮亲测 SHA | 玩法断言 | 分层 |
|---|---|---:|---:|
| [MOD-23 #1849](https://github.com/oZlUche/packsoudc/pull/1849) | [4b17427886c3950a9aefd3d5aa674a6621a30872](https://github.com/oZlUche/packsoudc/commit/4b17427886c3950a9aefd3d5aa674a6621a30872) | 356 | 12 |
| [MOD-24 #1850](https://github.com/oZlUche/packsoudc/pull/1850) | [8d15567f3d36afdb00e31bb30a63e10bcb179f1e](https://github.com/oZlUche/packsoudc/commit/8d15567f3d36afdb00e31bb30a63e10bcb179f1e) | 59 | 12 |
| [MOD-25 #1852](https://github.com/oZlUche/packsoudc/pull/1852) | [44c4fdabafeb470ebe12d1b178dcd5406f988f04](https://github.com/oZlUche/packsoudc/commit/44c4fdabafeb470ebe12d1b178dcd5406f988f04) | 184 | 12 |

23、24 取包含交件记录的提交，代码分别为 e00173060、c631b3782。25 后续 b55478c49 只加记录与表。三版只新增专属适配、测试与工具，独立调用原演练，未合并宿主。

## 核心范围与限制

- 23 对照原阵型计划与事件流。八张牌逐关、全关、未持、合法组合、同盾与异盾、先后手、取消、返还与溢出、两次存读。A→A→B 是不触发接力的负例。
- 24 原演练样本地图抽取、改点、选择、行走和抵达。保护点、无目标、过距与次数用尽是预期拒绝。核旧待选、反悔、步行历史与重读。样本池和不建敌人属于演练构造。
- 25 核三键八组合、五图路线、行走计层、探头旧请求、开场偷袭与首动、按敌读回。取消、无路和停用拒绝均属预期。只记录预计费用，未验证实局扣时。

**玩法与断言冲突。** 在 [配置解析](https://github.com/oZlUche/packsoudc/blob/44c4fdabafeb470ebe12d1b178dcd5406f988f04/core/run/mod_25/mod25_config.gd) 中，非布尔只改原因，未把有效值置关。[现有用例](https://github.com/oZlUche/packsoudc/blob/44c4fdabafeb470ebe12d1b178dcd5406f988f04/tests/run/test_mod_25_scout.gd) 传 scout.probe=false、opening.rush=1，期望只停 01S3，实测符合旧断言。按本轮裁决应同时停 01S1，暗记不变。未证明正常玩家设置可达。通过数只说明当前套件执行结果。

## 运行记录

```text
4.7.1.stable.official.a13da4feb
4b1742788 MOD-23: 交付记录与前后表
e00173060 MOD-23: 马库斯阵型八个 ID 开关适配层、测试与前后表
c23703bcd MOD-23: claude-3 认领（仅工作记录）
4b1742788 import=0
4b1742788 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_23、test_layering」的套件：2 个
最慢套件（仅计方法执行时间）
  6906.3 ms  356 项  res://tests/run/test_mod_23_formation.gd
  6891.8 ms  12 项  res://tests/test_layering.gd
跳过 0，未覆盖 0

======================================================
通过  368 项断言，2 个套件，耗时 14056 ms
======================================================
8d15567f3 MOD-24: 交付记录与前后表
c631b3782 MOD-24: 改星九项开关适配层、测试与同图同种子前后表
e4c9f83a6 MOD-24: claude-3 认领（仅工作记录）
8d15567f3 import=0
8d15567f3 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_24、test_layering」的套件：2 个
最慢套件（仅计方法执行时间）
  6964.6 ms  12 项  res://tests/test_layering.gd
  1992.0 ms  59 项  res://tests/run/test_mod_24_star.gd
跳过 0，未覆盖 0

======================================================
通过  71 项断言，2 个套件，耗时 9146 ms
======================================================
44c4fdaba MOD-25: 侦察三键开关（暗记 / 探头 / 抢先一步）与同路线前后表
778d7f700 MOD-25: claude-3 认领（仅工作记录）
00021421e Merge pull request #1740 from oZlUche/fix/QA-Trial-Viewport-P3-r1
44c4fdaba import=0
44c4fdaba exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_25、test_layering」的套件：2 个
最慢套件（仅计方法执行时间）
  7412.7 ms  12 项  res://tests/test_layering.gd
  91.2 ms  184 项  res://tests/run/test_mod_25_scout.gd
跳过 0，未覆盖 0

======================================================
通过  196 项断言，2 个套件，耗时 7688 ms
======================================================
```

[答复与接续](../../collaboration/推进/acceptance.md#formation-star-scout) · [原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#formation-star-scout)。未把开发自测计入，未验正式实局、自动图形、真人或实机，未跑阶段全量。
