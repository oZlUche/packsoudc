# MOD-46 · 升级持牌到轻步开场（claude-2 认领）

- 卡：[MOD-46](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m46)，r1
- 线：claude-2
- 会话标记：`7c1d55d59c60`
- 认领时间：2026-12-17T22:04Z
- 基线：`13d6a53e18a85995bd790faa9b975f206b364665`（MOD-33 #1877）
- 分支：`collab/mod-46-lightstep-growth-r1`，草稿 PR 回 `collab/mod-33-hide-load-r1`，候选，勿合并
- 临时配测：#1859 `53e42e932` 的 `core/run/mod_31/`、`tests/run/test_mod_31_*` 与 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice（含 UID），只在本地工作区用，不提交。
- 写入范围：本记录、同级 `MOD-46-evidence/`、新增 `core/run/mod_46/`、`tests/**/test_mod_46_*`、`tools/mod_46_*` 与对应 UID。
- 交件点：A1 供选与牌效拆开（实持份数 + 真实背包进 start）→ A2 从升级到下一击（三键八组）。
- 余量：认领时本卡是队列最后一张；交件时主线已加 MOD-48 → MOD-52（见交件记录）。

## 交件记录（A1 + A2）

- 代码：`core/run/mod_46/mod46_light_growth.gd`（`Mod46LightGrowth`）；测试 `tests/run/test_mod_46_light_growth.gd`（49 项，含 MOD-31 配测时全过）；工具 `tools/mod_46_light_growth.gd --table`；证据 [MOD-46-evidence/](MOD-46-evidence/)（table.md、calls.md）。
- A1：份数只读账本（Mod31Ledger.open_up / pick 之后的实持），和 T24 真实背包一起进 `Mod33DodgeRules.start`；T24 固定四份另列对照列。card.light_step 只滤新供选；dodge.light_step 只管额外层；dodge.hide 只管常驻。开着时开的升级，关供选后选轻步被拒（账本不动），可改选或跳过；关效果仍可选、份数照加；同一请求重发不加份。
- A2：换轻、持躲藏、常驻 20：三份 40%、四份 45%；只关轻步效果 25%（一层），只关躲藏 25%（五层），掷 0 后下一击 20% / 10%；零份一层 25%；七份八层 60% 且不再供选；无躲藏常驻 0；三键八组见 table.md。确认前换货、换趟、份数、任一战斗键有效值变化都拒旧单；只关供选旧单照过。开战后再拿一份，本场仍按快照；逐击不碰账本；下一场重读 45%。
- 依赖：MOD-31（#1859）与原账本、卡牌脚本本分支不带，代码按路径现取；不在时供选与选牌回 `mod46:no_ledger`、开场按零份，测试跳过。
- 余量：主线 README 二线还有 MOD-48 → MOD-52（待接 2），交完接 MOD-48。

### 请 Codex 定

1. 「有效战斗键」按键的最终值比（坏值、开发覆盖关都算变）；没持躲藏牌时翻 dodge.hide 也让旧单过期。是否改成只在影响开场数值时才过期？
2. 关供选后被拒的旧选项，回的是 MOD-31 的原因（disabled / invalid / absent），本层不另起原因码。玩家面文字由谁接？
3. 换趟只换趟号，账本与背包照旧（同一趟内升级照常累计）。换趟是否该同时清背包或开新账本（`new_run`）？
4. 开战中途仍允许开升级、选牌（份数照加，本场不变、下一场生效），背包则锁定。中途升级是否该拒？
