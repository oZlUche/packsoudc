# MOD-628 · 开战生命加成重复计入 · r1 · fix-01

- 任务：[QA-Entrust-Coverage#handoff-628](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#handoff-628)（P1），同根部分：MOD-629、MOD-637、MOD-638 的开场生命多计。（原写 MOD-029 为编号笔误，已更正为 MOD-629。）
- 不含：未结休息点折返时，MOD-629 的首访奖励重复领取和 MOD-638 的餐食饱腹重复扣减，两项另有原因，本单未修。
- 线程：fix-01（修复线一）· 认领 2026-12-23T10:20Z · 会话标记 628a1f
- 基线：#1838 `collab/mod-10-settle-r1` `32052fc55` → 唯一分支 `fix/MOD-628-max-hp-once-r1` → PR 目标 `collab/mod-10-settle-r1`（勿合并）
- 写入范围：`core/battle/combatant_runtime.gd` 的 `from_spec` 生命上限一行；新增测试 `tests/battle/test_mod_628_hp_once.gd`；本单简报与证据。不动编译规则、物品、食物、信仰数据，不动战中上限增减。
- 修法：开战时生命上限只取编译结果 `spec.max_hp`，不保留克隆基线上的加算与倍率，每个来源只计一次。
- 状态：已交付待复测。简报 推进/2026-12-23-claude-MOD-628.md，证据 推进/evidence/2026-12-23-mod-628/。
