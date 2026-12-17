# QA-Entrust-Coverage · MOD-25 非布尔开关仍按开处理 · r1 · fix-04

- 原单：[QA-Entrust-Coverage #formation-star-scout / #qa-1848](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#formation-star-scout)；实测 reports/testing/2026-12-17-formation-star-scout.md
- 线程：fix-04（修复线四）· 会话随机标识 f04-25b1 · 认领 2026-12-17T19:05Z · 修复区统筹分派
- 基线：MOD-25 #1852 `b55478c49`（代码 44c4fdaba）→ 唯一分支 `fix/QA-Entrust-Coverage-MOD25-Bool-r1` → 草稿 PR 目标 `collab/mod-25-scout-r1`（勿合并）
- 写入范围：core/run/mod_25/mod25_config.gd 缺键与坏值分开（坏值只停本项，原因 invalid）；tests/run/test_mod_25_scout.gd 旧断言改正并补坏值用例；本单证据。不动三键表、原侦察规则、正式地图与战斗。
- 状态：已交付待复测。代码 `2c2a661eb` + `3e52e4c3a`（测试小改），简报 [推进/2026-12-17-claude-QA-Entrust-Coverage-MOD25-Bool-r1.md](../../../推进/2026-12-17-claude-QA-Entrust-Coverage-MOD25-Bool-r1.md)，证据 docs/reports/testing/evidence/2026-12-17-qa-mod25-bool/runs.txt。
- 下一交接点：三键逐个给整数、字符串、空值 → 仅该项关、原因 invalid、兄弟项与未知键保留；资格与实际效果随之关；两轮读回不变；缺服务仍 absent；原默认、显式开关与八组合不变。
