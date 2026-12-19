# QA-Entrust-Coverage · MOD-47 行动设置跨版丢失 r1 修复简报（fix-05）

2026-12-18 · [原单 #qa-1901](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1901) · [检验线复现](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-choice-ledger.md) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-mod47-choice-r1.md) · 分支 `fix/QA-Entrust-Coverage-mod47-choice-r1` → PR 目标 `collab/mod-47-choice-ledger-r1`（[#1888](https://github.com/oZlUche/packsoudc/pull/1888)，勿合并）

## 1. 原因

MOD-30 不在时，`Mod47Config.from` 把四个行动键放进 `unknown`，`to_dict` 的 `mod30` 写空表。MOD-30 回来后 `from_dict` 读到空表按默认全开，`unknown` 里的行动键再没人解析，于是显式关闭和坏值在恢复后都变成开启，选单露出，手动确认原本关闭的偷取会扣共享次数。

## 2. 修法（只改 `core/run/mod_47/mod47_config.gd`）

- 新增 `held30`：MOD-30 不在时收到的行动设置按 `Mod30Config.to_dict` 的格式原样留（`{keys}`），缺键、坏值、显式关各照原值；不在只影响可用性（`absent`），不进 `unknown`。
- `to_dict`：MOD-30 在写它的表，不在写 `held30`。
- `from_dict`：`mod30` 子表加上旧档误放进 `unknown` 的行动键（子表已有的为准）合成一份，MOD-30 在交 `Mod30Config.from_dict` 按原键解析，不在继续原样留；`unknown` 只剩真正未知的字段。
- 账本、休息号、`outside`、MOD-31 表一字不改；MOD-30、31、45 与公共存档不碰。
- 代码 `62af2f39c`，注释用字与测试参数名 `6313a2cfd`。

## 3. 测试

- `tests/run/test_mod_47_choice_ledger.gd` 新 `run_absent_keeps`：四键 × 显式关 / 字符串坏值 / 缺键共 12 档，两轮存读后未知字段原样（嵌套）、账本与休息号原样、休息开关照原；不在时原值原样留、提交拒且不扣次；在场时按原键得开关与原因，并与同输入直接构造对照。另读回按不在时格式写出的档；旧档误放进 `unknown` 的行动键迁回并按原键解析。
- 分支上没有 MOD-30，所以在场这一半另配副本：同版加 #1856 `a7f159cd4` 的 `core/run/mod_30` 与 `p07_action_choice*`，跑检验线原探针。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-18-qa-mod47-choice/tests.txt) 与 [probe-results.txt](../../reports/testing/evidence/2026-12-18-qa-mod47-choice/probe-results.txt)：探针修前恢复 34/122 失败（与检验线一致），修后 122/122、退出 0；定向分支 112、配套 159 通过；反向 18 / 2 条失败；全量 62521 项，修字前 4 项字体覆盖失败（本单注释用字），改后字体套件 42 项通过，静态警告只剩基线 `bake.gd` 3 条。

## 5. 未覆盖与交接

- 未测正式宿主、完整一局、图形与实机（与检验线范围一致）。
- 接收人：检验线独立复测。
