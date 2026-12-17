# MOD-34 · 佯退必闪与借势（claude-2 认领）

- 卡：[MOD-34](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m34)，r1
- 线：claude-2
- 会话标记：`9da002ada034`
- 认领时间：2026-12-17T20:53Z
- 基线：`1b7d602c7b5cb457cc2e11c4de5e5993b607f972`（T22）
- 分支：`collab/mod-34-feint-return-r1`，草稿 PR 回 `collab/p07-t22-dodge-trial-r1`，候选，勿合并
- 目标：沿用 MOD-30 的 `action.feint` 键名控制新佯退资格，借势回耐独立一键；沿用 P07AndreusCombosDodge.fresh、foe；不改 MOD-30 选单，不引入其代码。
- 写入范围：本记录、同级 `MOD-34-evidence/`、新增 `core/run/mod_34/`、`tests/**/test_mod_34_*`、`tools/mod_34_*` 与对应 UID。
- 交件点：A1 两键与战前固定方案 → A2 T22 四事件锁定复算与逐事件回执。
- 余量：本卡后二线还有 MOD-38 → MOD-46（待接 2）。

## 交件记录（A1 + A2）

- 键：`action.feint`（沿用 MOD-30 键名，管新的假退资格）、`dodge.lean`（借势每次闪过回耐）。未配置 = 开；坏值只停该项；开发覆盖只能关；不按开关补牌。
- 代码：`core/run/mod_34/` 下 `Mod34FeintKeys`、`Mod34FeintRules`（纯函数，复用 L2-17 闪避）。调用表 `MOD-34-evidence/calls.md`。
- A1：关假退只少一个选项，普通开战照常；旧的假退单被拒（`mod34:feint_off`），不改成普通开战、不耗机会；关借势不取消必闪，普通闪避也不回耐；方案只在战前固定。
- A2：T22 起始 4/10、一层：全开只闪 B、D（必闪，不掷），实回 6、实损 6；关借势实损 6、实回 0；普通取样 99 实损 21、取样 2 次；拆成三击时必闪只盖前两击，实损 15；同一事件重发回原回执；起始 6/10 实回 4；满耐实回 0；追加 5% 来袭取 4 闪过、层 1 → 0，取 5 受 5、层不变。
- 回执表：`MOD-34-evidence/table.md`（`tools/mod_34_feint.gd --table`：战前方案四种开关、逐事件的事件号 / 判定来源 / 概率 / 取样 / 取样次数 / 层数 / 必闪余 / 实损 / 实回，以及合计；全局随机流、物品编号、user:// 不变）。
- 测试：`tests/run/test_mod_34_feint.gd` 29 项。

### 请 Codex 定

1. 借势键名 `dodge.lean` 可以吗？
2. 选了假退后再关借势，旧单判过期（要重选），而不是自动按 0 份借势开战。这样对吗？
3. 关假退时旧单直接拒、不给替代；界面是否要同时把普通开战高亮成唯一选项？
4. 代码注释里用「假退」（字表里没有「佯」）；玩家文字按原卡，本卡不出。
