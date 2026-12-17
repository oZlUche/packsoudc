# QA-Entrust-Coverage · MOD-25 非布尔开关 · fix-04 r1

原单 [QA-Entrust-Coverage #formation-star-scout](../qa/未解决区/QA-Entrust-Coverage.md#formation-star-scout)；实测 reports/testing/2026-12-17-formation-star-scout.md。分支 `fix/QA-Entrust-Coverage-MOD25-Bool-r1`，基线 #1852 `b55478c49`（代码 44c4fdaba），PR #1861 → `collab/mod-25-scout-r1`，勿合并。

## 原因

`Mod25Config.from` 读到非布尔值时只把 source 记成 invalid，`want` 仍是默认 true，于是该项 effective 开着；原因字段虽写 invalid，资格判定和实际效果都照开。旧用例 `opening.rush: 1` 断言“抢先坏值仍开”。

## 改动

- core/run/mod_25/mod25_config.gd：缺键仍按默认开（source default）；写了非布尔值 → 该项 configured / effective 均 false，source 与 reason 都是 invalid（不被 disabled 覆盖）；显式 false 仍 disabled；服务不在仍 absent（优先）。其他项、未知键不动。to_dict 原样写 "invalid"，读回仍是坏值 → 仍关。
- tests/run/test_mod_25_scout.gd：改正旧断言（rush=1 只停 01S1，暗记照开，资格原因 invalid；not_held 改用全开配置单独断言）。新增 run_bad_values：三键 × 八种坏值（1、0、"true"、""、null、1.0、[true]、{"on": true}）逐个核只停本项、兄弟项默认开且可用、未知键保留、持牌也无资格、实际路线与开场同显式关、两轮读回、缺服务 absent；显式 true 同原版；行走 / 探头 / 开场快照三处的原因都是 invalid；显式关 + 坏值 + 显式开混合。

## 结果

- 修复后 `--related test_mod_25 test_layering`：348 项通过（336 + 12），跳过 0、未覆盖 0，退出 0。
- 同一测试配旧代码：102 / 336 失败（含旧断言改正处），退出 1。
- 静态警告：仅基线 3 条 tools/field_kit/bake.gd INTEGER_DIVISION，本单 0 条。

## 未改 / 留给检验线

- 原默认、显式开关、八组合、五图路线、按敌存读用例未动，均通过。
- 未知键的值经 JSON 读回后整数会变浮点（如 7 → 7.0），原版就如此，本单未动；如要保留原类型请另裁。
- 未接正式实局，未跑全量。
