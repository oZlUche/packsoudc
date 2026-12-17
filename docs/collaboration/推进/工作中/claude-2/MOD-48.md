# MOD-48 · 普通逃跑与趁乱脱身的选单和提交（claude-2 认领）

- 卡：[MOD-48](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m48)，r1
- 线：claude-2
- 会话标记：`f46a401d6435`
- 认领时间：2026-12-17T22:39Z
- 基线：`2286f891e9da77abf2ca394e71b2fe79528f35bc`（MOD-26 #1858）
- 分支：`collab/mod-48-escape-menu-r1`，草稿 PR 回 `collab/mod-26-chaos-escape-r1`，候选，勿合并
- 临时配测：#1856 `a7f159cd4` 的 `core/run/mod_30/`、`tests/run/test_mod_30_*` 与 p07_action_choice、p07_action_choice_practice（含 UID），只在本地工作区用，不提交。
- 写入范围：本记录、同级 `MOD-48-evidence/`、新增 `core/run/mod_48/`、`tests/**/test_mod_48_*`、`tools/mod_48_*` 与对应 UID。
- 交件点：A1 同一遭遇出发的选单与提交 → A2 四组合与旧凭据。
- 余量：本卡后还有 MOD-52（待接 1）。

## 交件记录（A1 + A2）

- 代码：`core/run/mod_48/mod48_escape_menu.gd`（`Mod48EscapeMenu`，挂在 L2-16 `P07EscapeOddsPractice` 上的演练替身）；测试 `tests/run/test_mod_48_escape_menu.gd`（49 项，含 MOD-30 配测时全过）；工具 `tools/mod_48_escape_menu.gd --table`；证据 [MOD-48-evidence/](MOD-48-evidence/)（table.md、calls.md）。
- A1：同一个演练出一份快照给 L2-13 原选单（经 Mod30Choice 过滤），L2-13 的趁乱行换成 Mod26ChaosHost.preview 的行；两键各自只拿掉自己的行，迎战照列；没持 01S5 不列也不补。趁乱只走原 Host.submit（L2-16 唯一一次取样）；免费逃、溜走不掷，其他角色的概率逃由本层掷一次，不进 L2-16。
- A2：六种情形 × 两键见 table.md。轻装一格带探头 85%：种子 222 掷 84 走，种子 122 掷 85 转战斗；关普通逃跑趁乱仍 85%，关趁乱溜走仍费 1。确认前再偷、换敌、换章、变负重都拒（`mod48:stale` / `mod26:stale`），关本项回关闭原因，余量与判定数不变。已判定同号读回、关键后都回原结果，结清每遭遇一次，读回再结清被拒。去向只到 leave / battle。
- 依赖：MOD-30（#1856）与 L2-13 原选单本分支不带，代码按路径现取。
- 余量：本卡后 MOD-52（待接 1）。

### 请 Codex 定

1. 其他角色的概率逃：原服务是 L2-13 演练自己的取样，本层不开第二个演练，改用本层取样（种子、敌人、章、遭遇、请求号）。可以吗，还是要接正式的逃跑取样入口？
2. 选单的趁乱行概率按 L2-16（MOD-26）；L2-13 自己的 chaos_pct 表不再显示。两表若有不一致以哪张为准？
3. 选物中免费逃这一行仍列（原因 picking），因为整理前本次遭遇还没算「已偷」。整理前是否该直接显示成溜走？
4. 趁乱凭据的负重、探头、版本变化沿用 MOD-26 的 `mod26:stale`，敌人、章、已取实例的变化回 `mod48:stale`。是否要统一成一个原因码？
