# QA-Faithless-Scout · L1-09 选牌：先手准备、假退牌面图标，截图残留提示（修复线）

- 记录：[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md) 的「L1-09 选牌」一节，以及「L1-09 A2 佯退选件」末句「背景起点提示和专属牌空圆框」。
- 分支：`fix/QA-Faithless-Scout-Prep`，从 `collab/p07-l1-09-andreus-feint-run-r1` 的 `34bb7febf` 切出，PR 回该分支（不合并）。
- 可测：`af5089b7e`。
- 证据：[evidence/2026-12-16-qa-faithless-scout-prep/](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-prep/)。

## 原因

1. **圆章是空的。** L1-09 从 L1-06 `3c2bc9731` 切出，不带 L1-07 / L1-08，也就没有 #1545 的牌面图标接入。四张专属牌（先手准备、谈判、讨个价、假退）圆章都空，名字下也不写常驻 / 主动。
2. **「挑一个出生点」残留。** 与 L1-07、L1-08 同一个原因。两个截图工具出发时没在出发页选出生点，地图因此说了这句；随后工具直接在流程上设了出生点（`flow.pick_spawn`），这句卷轴还挂着。正常出发必须先在出发页插旗选出生点（`can_depart` 不放行），地图进场就站在出生点上，不会说这句。记录里「区分截图辅助升到 6 级与正常走图」：只有截图辅助会这样。

## 改动

1. **牌面**：照 #1545 / #1579 / #1583 接入，是同一段代码。
   - 圆章放 `level/faithless_<id>` 图（`P07FaithlessRun.card_icon`），名字下写「常驻 / 主动」（`card_kind`，文本键 `k_01P1/k_01P2/k_01S2/k_01S4`）。
   - 图标不接鼠标，点牌照常。
   - 谈判、讨个价两张图与 #1545 是同一份文件。
   - 新画先手准备：直剑旁三级台阶（对应 3、6、9）。新画假退：折返箭头。都是 56 与 @2x 112，白色图形，游戏里染墨；脚本见证据 `make_prep_icons.py.txt`。
2. **截图工具**：`tools/p07/p07_andreus_feint_run_shot.gd`、`p07_andreus_feint_run_feint_shot.gd` 设完出生点后先收掉那句卷轴。截图内容和原来同一场。

## 测试

**新测 `tests/ui/test_qa_prep_card_ui.gd`（17 条）**：

- 这条分支接好的四张专属牌就是 `WIRED`。
- 中英两语下，每张圆章都有图，名字下写常驻 / Passive 或主动 / Active。
- 图不接鼠标。

| 情况 | 结果 |
|---|---|
| 新测 | 17 全过 |
| 含 faithless 的 5 个套件 | 637 全过 |
| 含 andreus_feint_run 的 2 个套件 | 84 全过 |
| 含 andreus_opener 的 1 个套件 | 188 全过 |
| `check_scripts` | EXIT 0（[suites.txt](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-prep/suites.txt)） |
| 告警 | 只有 bake.gd 3 条基线（[warnings.txt](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-prep/warnings.txt)） |
| 截图工具 | 两个工具 × 中英 × 大小号都 EXIT 0，无脚本报错 |

截图都是 960 宽，共 28 张：

| 截图 | 看点 |
|---|---|
| `p07_prep_*_1_slot6`、`p07_feint_*_1_slot6` | 四张专属牌圆章有图，写常驻 / 主动 |
| `p07_feint_*_2_prebattle`、`p07_prep_*_2_three` | 没有「挑一个出生点」 |
| 其余 | 与原来同一场 |

变异（每个只改一处，跑完还原，[mutations.txt](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-prep/mutations.txt)）：

| 变异 | 改了什么 | 失败 |
|---|---|---|
| no_new_art | 挪走先手准备、假退的图（= 本单之前） | 8 / 17 |
| no_kind | 不写常驻 / 主动 | 8 / 17 |

## 待 Codex 看

- 先手准备、假退的「常驻 / 主动」沿用 #1545 写法，英文 Passive / Active 是草稿。两枚新图是草稿，可换。

## 不在本单

- 「L1-09 A2 佯退选件」的同名选件与选中样式：单独分支 `fix/QA-Pick-Style-Feint`。
- 「未核合流后是否仍有」：排查线。
