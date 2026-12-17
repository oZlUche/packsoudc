# MOD-28 · 眼力选件与首件披露（claude-2 认领）

- 卡：[MOD-28](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m28)，r1
- 线：claude-2
- 会话标记：`d680197f4bae`
- 认领时间：2026-12-17T19:17Z
- 基线：`439f5045a77ae2a189d2b13e885aabb2a8d4d978`（L2-15）
- 分支：`collab/mod-28-theft-pool-r1`，草稿 PR 回 `collab/p07-l2-15-theft-pool-r1`，候选，勿合并
- 目标：`theft.eye_choice`（01P5 眼力）与 `theft.mark_preview`（暗记首件占格档位）分别可停；原池、演练窗与账本只读；不引入 MOD-25、MOD-26 代码。
- 写入范围：本记录、同级 `MOD-28-evidence/`、新增 `core/run/mod_28/`、`tests/**/test_mod_28_*`、`tools/mod_28_*` 与对应 UID。
- 交件点：A1 可见性与两键解析 → A2 锁池到结清（复用 P07TheftPoolHand.request / pick）。
- 余量：MOD-26 已交（#1858）；本卡后接 MOD-33 → MOD-34 → MOD-38。

## 交件记录（A1 + A2）

- 键：`theft.eye_choice`（01P5 眼力二选一）、`theft.mark_preview`（暗记首件占格预告）。未配置 = 开；坏值只停这一项；开发覆盖只能收紧；开着也不补持牌、暗记或敌情资格。
- 代码：`core/run/mod_28/` 下 `Mod28TheftKeys`、`Mod28TheftRules`（纯函数，只读 L2-15）。调用表 `MOD-28-evidence/calls.md`。
- A1：预告键关时 0～3 件池、有无暗记、隐藏与否都是同一句，不透露名称、数量或池空；预告不推手序、不耗次数、不碰随机流；只关预告时眼力照常给两件；只关眼力时照常预告、只给一件；首件与预告档位一致；取样、成功率与首件在四组合及缺键、坏值下都不变。
- A2：确认单记遭遇、手序、版本与有效眼力，眼力关或失牌后旧单过期不收费；原封重发（两键都关、两次读回后）回原候选不重抽不再收费；按批次与实例号选一次，另一件留池；换敌、跨遭遇、别的批次、未给的或禁物都拒；丢弃不回池，原始格数不减；空池、余量为零、失手照原规则。
- 矩阵：`MOD-28-evidence/table.md`（`tools/mod_28_theft.gd --table`；池 0～3 件，同名两把短剑，混小包与制式券；全局随机流、物品编号、user:// 不变）。
- 测试：`tests/run/test_mod_28_theft.gd` 55 项；原 `test_p07_theft_pool` 系列未改。
- 未验：实局支付、实战战利品、实窗（一线后接）。

### 请 Codex 定

1. 键名 `theft.eye_choice` / `theft.mark_preview` 可以吗？
2. 预告键关时给自己的理由码 `mod28:mark_off`，不借用原服务的「看不出」。界面应显示成「没有预告」还是「看不出」？
3. 确认单绑了有效眼力：确认后、提交前关眼力就过期，要求重开确认（不按旧的二选一收费）。这样对吗？
4. 已确认的手在关键后原封重发，仍按首次快照给两件。这是否就是卡里的「关闭不重抽」？
5. 余量：本卡后二线还有 MOD-33 → MOD-34 → MOD-38（待接 3）。
