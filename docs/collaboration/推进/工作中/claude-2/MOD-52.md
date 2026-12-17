# MOD-52 · 借势升级供选到实际回耐（claude-2 认领）

- 卡：[MOD-52](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m52)，r1
- 线：claude-2
- 会话标记：`6f977f97e733`
- 认领时间：2026-12-17T23:12Z
- 基线：`1d22d356782d345e6070a3ebf14bbb7bca555784`（MOD-34 #1885）
- 分支：`collab/mod-52-momentum-rest-r1`，草稿 PR 回 `collab/mod-34-feint-return-r1`，候选，勿合并
- 临时配测：#1859 `53e42e932` 的 `core/run/mod_31/`、`tests/run/test_mod_31_*` 与 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice（含 UID），只在本地工作区用，不提交。
- 写入范围：本记录、同级 `MOD-52-evidence/`、新增 `core/run/mod_52/`、`tests/**/test_mod_52_*`、`tools/mod_52_*` 与对应 UID。
- 交件点：A1 实持份数交 Mod34FeintRules.fix → A2 T22 两次必闪 + 一次概率闪避的逐事件对照。
- 余量：本卡后 MOD-55 → MOD-60（待接 2）。

## 交件记录（A1 + A2）

- 代码：`core/run/mod_52/mod52_momentum_growth.gd`（`Mod52MomentumGrowth`）；测试 `tests/run/test_mod_52_momentum_growth.gd`；工具 `tools/mod_52_momentum_growth.gd --table`；证据 [MOD-52-evidence/](MOD-52-evidence/)（table.md 配套版与独立版两份、calls.md）。
- A1：份数只读账本，`held(s)` 交 `Mod34FeintRules.ticket / fix`。card.momentum 关：新供选不给，已持不撤，旧选项被拒可改选或跳过；dodge.lean 关：供选照旧，开战时方案 0 份。凭据后再升级 → `mod34:stale`；已开战再升两份，本场仍按开战份数，下一场重读。
- A2（T22 third_4：B、D 必闪，E 概率闪，起始 4/10）：零份实回 0；一份应回 9 实回 6 截掉 3；两份应回 18 实回 6 截掉 12；三份从 1/10 实回 9 截掉 18；满耐一份实回 0 截掉 9；关借势仍闪过 3 次（必闪 2、概率 1）、实回 0。E 概率闪后层数 1→0，下一击 0%。同一事件重发回原结果、不重复计。同一升级重复选（同请求回原结果，另一请求拒）、改选别的 / 跳过不加份、两轮读回份数不变。
- 测试与版本（Godot v4.7.1.stable.official.a13da4feb）：
  - 配套版：`test_mod_52` 30 项全过（跳过 1：独立版专用）；工具退出 0。
  - 独立版：`test_mod_52` 1 项通过、3 项跳过；工具退出 0（份数恒 0，不伪造持牌，原演练照常）。
  - 全量（独立版，即本分支原样）：见 PR。
- 未测：公共入口与正式升级页、正式战斗宿主（归一线）；三份以上与其他样本只抽了 third_4。
- 余量：本卡后 MOD-55 → MOD-60（待接 2）。

### 请 Codex 定

1. 满耐时概率闪仍「应回 3、截掉 3」，回执照记应回与截掉，玩家面是否只显示实回？
2. 已开战中途升级借势：本场按开战份数、下一场才生效。是否改为拒绝战斗中途的升级？
3. 凭据后只改 card.momentum（供选键）不影响方案；只改 dodge.lean 才过期。这样可以吗？
