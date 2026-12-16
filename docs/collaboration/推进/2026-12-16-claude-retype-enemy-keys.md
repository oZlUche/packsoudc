# retype-enemy-keys · 改点留下旧敌人的战利品（修复线）

- 来源：二线在 L2-07 占星师改星演练里发现，转修复线（PR #1576 工作记录 A1 节，二线在自己副本上先清再改，提交 `46bbeb135`）。
- 分支：`fix/retype-enemy-keys`，从 main `41b8b2dbc` 切出，PR 回 main（不合并）。
- 可测：`b38a23470`。
- 证据：[evidence/2026-12-16-retype-enemy-keys/](evidence/2026-12-16-retype-enemy-keys/)。

## 原因

`NodeEvents.retype` 只清 `enemy`、`items`、`strength`、`bags`、`bag`、`board`。`EnemyPlacer.build_content` 还会写 `spoils`（魔兽按几率掷中的肉与器官）、`build`（套路）和 `wild`（魔兽标记），这三项留在节点里。

main 上走这条路的有两处：

- 大地之神神坛「改点」（`AltarReshapeNodePerk`，不限次数）
- 大地营地（`earth_camp`，改成休息）

带魔兽的战斗点被改走再改回战斗，或者在战斗与精英之间来回改，新敌人如果不是魔兽，有两个后果：

- 打赢后照旧掷那份 `spoils`（`DropResolver` 读 `content.spoils`），会掉出旧魔兽的肉与器官。
- `wild` 还在，道具悬浮窗按魔兽持有的那一面写（`EnemyKit` 读 `content.wild`）。

## 改动

- `EnemyPlacer.CONTENT_KEYS`：列出 `build_content` 会写的全部键（`enemy`、`strength`、`board`、`items`、`spoils`、`build`、`wild`）。
- `NodeEvents.retype` 清掉以下各项：
  - `CONTENT_KEYS` 里的全部键
  - 两项进阶倍率（`hp_mult`、`stamina_mult`，改回战斗时会按新敌人重写）
  - 旧的 `bags`、`bag`

其余（事件、结果、类型）照旧。

## 测试

新测 `tests/run/test_retype_enemy_keys.gd`（8 条）：

- 战斗点带上魔兽的 `spoils`、`build`、`wild` 与两项倍率，改成休息后这些键一个不留。
- 再带上旧魔兽的键、改回战斗：敌人那几项与「同一个点、同一条随机数新造的敌人」逐项相同；不会掉旧魔兽的东西，魔兽标记只跟新敌人本身走。
- 全部敌人各造一次：生成写的键都在 `CONTENT_KEYS` 里，敌人库里确有魔兽。以后敌人生成加新键而这里没列，这条会失败。

| 情况 | 结果 |
|---|---|
| 修复前（变异 old_retype） | 2 / 8 失败 |
| 相关套件 | `test_node_events` 253、`test_elite_chest_404` 65、`test_altar` 88、`test_beast_flesh_394` 1225、`test_god_earth` 126、新测 8，全过 |
| `check_scripts` | EXIT 0 |
| 告警 | main 基线 11 条（tools/field_kit，#1364） |

## 未做

- 没走一遍神坛实际改点的画面。
- 没跑快速档全量；没加变更记录行。
- 二线 #1576 里的绕行写法合流后可以去掉，由二线决定。
