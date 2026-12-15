# P07-1L 对照试抽 · 两组可复现

代码 `6751ed841`。命令：`godot --headless --path . --script res://tools/p07/earth_pool_draw.gd -- --table=<文件>`，退出码 0。

由 `tools/p07/earth_pool_draw.gd -- --table=<out.md>` 生成。样例：`tools/p07/earth_pool.gd` 的 default 真实开局（种子 1），升到 4 级、拿过 `god_earth_rock`、质变位已选 1 次、可重选 2 次；下一次是第 2 级的普通选牌（抽牌计数 0）。两边都是这份样例经存档格式复制出的独立副本，默认侧不改，禁用侧只把被禁的牌记进副本的本局移除（草稿来源，不占移除次数），再各自用 `LevelModule.offer()` / `reroll()`。

## 组 1：默认首抽命中被禁的牌（暂时禁用 `god_earth_heavy`）

| 操作 | 侧 | 实际 ID | 可抽集合 | 张数 / 应摆 | 越界 | 隐藏 | 重复 | 漏神牌 | 漏必出 | 被禁牌出现 | 两边 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 对照试抽 | default | `god_earth_heavy, card_regen, card_vitality` | 25 张（含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 |  |
| 对照试抽 | banned | `god_earth_jade, card_regen, card_vitality` | 24 张（不含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 | 不同 |
| 再选一次 | default | `god_earth_thick, god_earth_strive, god_earth_gem` | 25 张（含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 |  |
| 再选一次 | banned | `god_earth_thick, god_earth_strive, god_earth_dig` | 24 张（不含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 | 不同 |

再选一次后：两边各剩 1 次；默认与从未打开演练的同种子局一致：是。这一批默认独有 `god_earth_gem`，禁用侧换来 `god_earth_dig`。

## 组 2：首抽两边相同（暂时禁用 `god_earth_gem`）

| 操作 | 侧 | 实际 ID | 可抽集合 | 张数 / 应摆 | 越界 | 隐藏 | 重复 | 漏神牌 | 漏必出 | 被禁牌出现 | 两边 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 对照试抽 | default | `god_earth_heavy, card_regen, card_vitality` | 25 张（含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 |  |
| 对照试抽 | banned | `god_earth_heavy, card_regen, card_vitality` | 24 张（不含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 | 相同 |
| 再选一次 | default | `god_earth_thick, god_earth_strive, god_earth_gem` | 25 张（含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 |  |
| 再选一次 | banned | `god_earth_thick, god_earth_strive, god_earth_dig` | 24 张（不含被禁牌） | 3 / 3 | 无 | 无 | 无 | 否 | 否 | 否 | 不同 |

再选一次后：两边各剩 1 次；默认与从未打开演练的同种子局一致：是。这一批默认独有 `god_earth_gem`，禁用侧换来 `god_earth_dig`。

## 每份样例能否试抽

| 样例 | 结果 |
|---|---|
| fresh | 可试抽 |
| no_rerolls | 可试抽 |
| last | 可试抽 |
| dealt | 只读：`dealt` |
| qual | 只读：`qual` |
| generic | 只读：`generic` |
| repick | 只读：`repick` |
| select | 只读：`special` |
| faithless | 只读：`not_earth` |
