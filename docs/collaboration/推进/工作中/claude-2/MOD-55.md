# MOD-55 · 轻步实持与假退共用背包开场（claude-2 认领）

- 卡：[MOD-55](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m55)，r1
- 线：claude-2
- 会话标记：`e07afa385435`
- 认领时间：2026-12-17T23:43Z
- 基线：`28f53c46e1a4c638eadfb67017b8acb7d6d296d9`（MOD-46 #1898）
- 分支：`collab/mod-55-pack-feint-r1`，草稿 PR 回 `collab/mod-46-lightstep-growth-r1`，候选，勿合并
- 临时配测（按 docs/reports/testing/2026-12-17-pack-fight-pairs.md#inputs，不提交）：#1859 `53e42e932` MOD-31 + p07_action_ledger{,_cards,_practice}；#1885 `c160adfb2` MOD-34 + p07_trial_dodge；#1891 `9ad9ddafd` MOD-49。
- 写入范围：本记录、同级 `MOD-55-evidence/`、新增 `core/run/mod_55/`、`tests/**/test_mod_55_*`、`tools/mod_55_*` 与对应 UID。
- 交件点：A1 背包与持牌只读一份，交 Mod49Fight.open → A2 战斗期间锁定与 T24/T22 对照。
- 余量：本卡后 MOD-60（待接 1）。

## 交件记录（A1 + A2）

- 代码：`core/run/mod_55/mod55_pack_feint.gd`（`Mod55PackFeint`）；测试 `tests/run/test_mod_55_pack_feint.gd`（28 项）；工具 `tools/mod_55_pack_feint.gd --table`；证据 [MOD-55-evidence/](MOD-55-evidence/)。
- A1：背包、轻步 / 借势份数、躲藏牌只在一份 46 状态里；`held` 交 `Mod49Fight.open`，轻步只交额外份数（四份 = 固有 1 + 4 = 5 层）。趟号按首次出现给整数（trip-a 1、trip-b 2、east 3），凭据另记原始趟号，换趟 `mod55:stale`。49 路径固定方案与逐击都只调 49，46 的锁定保持空。无 MOD-34：可选只有普通，选假退 `mod55:no_feint`（不改普通），普通开战走 46。
- A2：开战后升级、选牌、跳过、换包、换轻、换趟、改方案全拒，账本不动；战中新到升级同号只记一次，回背包可开、可选（选后四份）。T24 换轻三份 40%、四份 45%；只关躲藏 25%（5 层）、只关轻步 25%（1 层）；七份 60%。假退四份：B、D 必闪，E 掷 44 闪过（层 5→2，下一击 30%）、45 命中（实损 6）。同重换件、关躲藏、再拿一份 → `mod49:stale`；换趟 → `mod55:stale`；只关轻步供选旧单照过。
- 测试与版本（Godot v4.7.1.stable.official.a13da4feb）：
  - 配套版：`test_mod_55 test_mod_46 test_mod_31 test_mod_33 test_mod_34 test_mod_49 test_layering` 336 项全过（报告原 308 + 本卡 28）；工具退出 0。
  - 独立版：`test_mod_55 test_mod_46 test_mod_33 test_layering` 45 项通过、11 项跳过；工具退出 1（不出表）。
  - 全量（独立版）：见 PR。
- 未测：正式背包页与战斗宿主（归一线）；趟号整数只在本层的状态里，存读未接 Mod49Run。
- 余量：本卡后 MOD-60（待接 1）。

### 请 Codex 定

1. 有 MOD-49 但没有 MOD-34 时，普通开战走 46 的 confirm / hit（49 的 fix 在无 34 时拒）。可以吗，还是要求 49 也能走普通开战？
2. 趟号整数按本存档里首次出现的先后分配（1 起），数字样的趟号（"7"）也不照抄成 7。是否要数字样趟号直接用其数值？
3. 战中新到的升级机会只记 ID，回背包才开（开时按当时账本决定供选）。是否要在到达时就锁定供选？
