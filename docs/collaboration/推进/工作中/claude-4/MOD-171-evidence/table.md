# MOD-171 普通敌人与首领的难度加成分离（原入口 RunState.stamp_enemy_hp / NodeEvents 倍率 / EnemyKit.spec_of）

## 调用点

- start：RunState.start: Mod171Scaling.apply(run, cfg) instead of stamp_enemy_hp (map enemies + NodeEvents inputs)
- resume：GameFlow resume (sets events.enemy_hp_mult / enemy_stamina_mult only): Mod171Run.resume() so boss.hp / boss.speed follow the same switches
- hunter：HunterSystem.build_content: after original stamping, Mod171Scaling.stamp_hunter(content, run, cfg) (shared normal HP factor follows enemy.hp; ramp / hunter-only / damage kept)
- jimie：JimiePath.plant runs after start: Mod171Run.apply() again (shared factors only; the trial node is never a boss)
- temporary：NodeEvents._enemy_for / _battle_at keep stamping from events mults; Mod171 sets those inputs (neutral = 1, existing stale keys erased on apply)
- config：module settings: enemy.hp / enemy.stamina / boss.hp / boss.speed (default on; non-bool stops only that item)

## 开关组合

| 开关 | 点 | 生命倍率 | 耐力倍率 | 速度倍率 | 出战生命 | 预览 = 出战 | 敌人 | 强度 |
|---|---|---|---|---|---|---|---|---|
| 全开 | battle | 1.50 | 1.30 | 1.00 | 181.1 | 是 | assassin | 0 |
| 全开 | core | 2.10 | 1.30 | 1.25 | 1411.2 | 是 | core_guardian | 3 |
| {"boss.hp":false} | battle | 1.50 | 1.30 | 1.00 | 181.1 | 是 | assassin | 0 |
| {"boss.hp":false} | core | 1.50 | 1.30 | 1.25 | 1008.0 | 是 | core_guardian | 3 |
| {"enemy.hp":false} | battle | 1.00 | 1.30 | 1.00 | 120.8 | 是 | assassin | 0 |
| {"enemy.hp":false} | core | 1.40 | 1.30 | 1.25 | 940.8 | 是 | core_guardian | 3 |
| {"enemy.stamina":false} | battle | 1.50 | 1.00 | 1.00 | 181.1 | 是 | assassin | 0 |
| {"enemy.stamina":false} | core | 2.10 | 1.00 | 1.25 | 1411.2 | 是 | core_guardian | 3 |
| {"boss.speed":false} | battle | 1.50 | 1.30 | 1.00 | 181.1 | 是 | assassin | 0 |
| {"boss.speed":false} | core | 2.10 | 1.30 | 1.00 | 1411.2 | 是 | core_guardian | 3 |
| {"boss.hp":false,"boss.speed":false,"enemy.hp":false,"enemy.stamina":false} | battle | 1.00 | 1.00 | 1.00 | 120.8 | 是 | assassin | 0 |
| {"boss.hp":false,"boss.speed":false,"enemy.hp":false,"enemy.stamina":false} | core | 1.00 | 1.00 | 1.00 | 672.0 | 是 | core_guardian | 3 |
