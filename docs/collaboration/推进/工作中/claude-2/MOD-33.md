# MOD-33 · 躲藏与轻步（claude-2 认领）

- 卡：[MOD-33](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m33)，r1
- 线：claude-2
- 会话标记：`4e2da05d0e53`
- 认领时间：2026-12-17T20:18Z
- 基线：`8fc57bcb3870a19947ff31a90089b12ea4c4396f`（T24）
- 分支：`collab/mod-33-hide-load-r1`，草稿 PR 回 `collab/p07-t24-loadhide-trial-r1`，候选，勿合并
- 目标：躲藏常驻概率与轻步额外层数分开控制；用 P07AndreusCombosDodge 的 hide_pct、fresh、chance 复算；供选归 MOD-31。
- 写入范围：本记录、同级 `MOD-33-evidence/`、新增 `core/run/mod_33/`、`tests/**/test_mod_33_*`、`tools/mod_33_*` 与对应 UID。
- 交件点：A1 两键与 T24 三组复算 → A2 确认核实例与重放逐击。
- 余量：本卡后二线还有 MOD-34 → MOD-38（待接 2）。

## 交件记录（A1 + A2）

- 键：`dodge.hide`（01P3 躲藏常驻百分点）、`dodge.light_step`（轻步每份一层）。未配置 = 开；坏值只停这一项；开发覆盖只能关。关效果不删牌，固有一层与委托货不受影响。
- 代码：`core/run/mod_33/` 下 `Mod33DodgeKeys`、`Mod33DodgeRules`（纯函数，复用 L2-17 闪避公式）。调用表 `MOD-33-evidence/calls.md`。
- A1：T24 全带 44、换轻 45、卸件 46，与 T24 自己的预览一致；换轻一组仅关躲藏 25（常驻 0 + 5 层）、仅关轻步 25（常驻 20 + 固有 1 层）、全关 5，常驻与层数分列；无 01P3 时常驻 0。
- A2：确认单按实例记携带、实重、空格、换轻与两键，同名 A、B 换位（同重）、换回重件、确认前改键都让旧单过期；移除 A 的 46 不达标；45 用 44 重放闪过、5 → 2 层、下一击 30，用 45 未闪、下一击 45；同一事件重发回原结果；两组 25 闪过后：关躲藏剩 2 层、下一击 10，关轻步剩 0 层、下一击 20；上限 8 层 70%；锁定后改键不回写，下一场全关 5、再全开 45。
- 对照表：`MOD-33-evidence/table.md`（`tools/mod_33_dodge.gd --table`：四组 × 四开关、按实例保货结果、逐击分解、旧单；全局随机流、物品编号、user:// 不变）。
- 测试：`tests/run/test_mod_33_dodge.gd` 33 项。

### 请 Codex 定

1. 键名 `dodge.hide` / `dodge.light_step` 可以吗？
2. 关躲藏时常驻直接为 0，不保留躲藏基础 10。是这样吗？
3. 锁定后改键不影响这一场，下一场开战时才重新读键。对吗？
4. 关轻步只去掉额外层，固有一层照给；游走补层（不是轻步）不受影响。对吗？
