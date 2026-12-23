# MOD-629 / MOD-638 · 未结休息点折返重复领奖、重复扣饱腹 · r1 · fix-01

- 任务：`qa/未解决区/QA-Entrust-Coverage.md` 的 MOD-629、「MOD-637、638 进食与折返」两节中折返部分。开场生命多计在 #3001（MOD-628）另修。
- 线程：fix-01（修复线一）· 认领 2026-12-23（原认领在 #3007，基线 #1838；因 main 已有首次到达判断，改为从 main 起步，#3007 由本单取代）
- 基线：main `c309339d3` → 分支 `fix/MOD-629-rest-revisit-main-r1` → PR 目标 `main`。合并由「接手 Codex 的整合并合进 main」线程处理。
- 写入范围：`core/run/map_travel.gd`、`core/run/modules/meal_module.gd`、`core/run/modules/altar_module.gd`、`core/run/faith/faith_perk.gd`、`core/run/faith/perks/earth_heaven_perk.gd`、`tests/run/test_mod_629_rest_revisit.gd`、本单文档。
- 状态：已交付待复测。
