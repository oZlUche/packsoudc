# QA-Faithless-Scout · L1-09 假退选件：同名带行列，选中改共用选择签（修复线）

- 记录：[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md) 的「L1-09 A2 佯退选件」一节；样式按 [acceptance#star-window-pick](acceptance.md#star-window-pick) 方案 A，同名按 QA-Sun-Run 已裁定的行列写法。
- 分支：`fix/QA-Pick-Style-Feint`，从 `collab/p07-l1-09-andreus-feint-run-r1` 的 `34bb7febf` 切出，PR 回该分支（不合并）。
- 可测：`29c2db41c`。
- 证据：[evidence/2026-12-16-qa-pick-style-feint/](evidence/2026-12-16-qa-pick-style-feint/)。

## 原因

1. **同名分不出。** `P07AndreusFeintRun.feint_rows` 每行只交名字（数据里按实例编号区分）。种子 38 原配有两把「制式短剑」，选择块两枚键字一样，玩家对不上背包里是哪一把。
2. **选中不显眼。** 选择块自己画键：选中只是线色深一档、字从浅墨变正墨，悬停任何一件也是同一深线。鼠标停在另一件上时，两件看起来一样。抢先、借明、狩猎原来也是这个写法，已按方案 A 改成共用的 `PickKey`。

## 改动

1. **同名带行列**：`feint_rows` 每行加 `label`。背包里同名的不止一件时写「制式短剑（1 行 1 列）」/「Issue Shortsword (row 1, col 1)」，左上那一格、从 1 数，先行后列，和借明的写法一样；独一件只写名字。只是显示：确认、开战照旧按实例编号；挪了位置重开这一块就写新位置；原件不在了确认被拒，不会换成同名的另一件。
2. **选中样式**：选择块改用 `ui/widgets/pick_key.gd`（与 #1583、#1586、#1587 同一个文件、同一个 .uid）。当前那件深底浅字（唯一实心），悬停只换边线，键盘焦点是签外独立的金框；点别的键才改选，焦点移动不改。选择块每次重建后焦点放回原来那枚签。失效项不显示成实心。

## 测试

**新测 `tests/ui/test_qa_pick_style_feint.gd`（25 条）**，正式路线（种子 38、出生点 7、拿 01S4、走到 26 狂战士战前屏）：

- 两把短剑各写自己的行列，两键字不同；其余独一件只写名字。
- 开窗默认第一把实心；换到第二把，实心跟着换。
- 焦点框是不填底的金框；焦点移到第一把，确认目标仍是第二把；重建后焦点留在第一把。
- 拿掉选的那把再确认：被拒、不开战；重开后那把不在、剩下一把不再带位置。
- 放回背包另一处再重开：写新位置。
- 偷袭次数清零：照常列、照常实心、能确认。
- 确认开战：战记里扣住的是选的那把的实例编号。

| 情况 | 结果 |
|---|---|
| 新测 | 25 全过 |
| andreus_feint_run（2 个套件） | 84 全过 |
| andreus_opener | 188 全过 |
| faithless（5 个套件） | 645 全过 |
| prebattle（2 个套件） | 109 全过 |
| `check_scripts` | EXIT 0（[suites.txt](evidence/2026-12-16-qa-pick-style-feint/suites.txt)） |
| 告警 | 只有 bake.gd 3 条基线（[warnings.txt](evidence/2026-12-16-qa-pick-style-feint/warnings.txt)） |
| 截图工具 `p07_andreus_feint_run_feint_shot` | 中英 × 大小号都 EXIT 0，16 张 960 宽 |

看 `p07_feint_*_3_pick`：两把短剑分别写「1 行 1 列」「3 行 2 列」，第一把实心。键按字长加宽（同 #1555 裁定「按需加宽」）。这条分支没有 #1592 的截图修正，所以背景仍可能有出生点提示，与本单无关。

变异（每个只改一处，跑完还原，[mutations.txt](evidence/2026-12-16-qa-pick-style-feint/mutations.txt)）：

| 变异 | 改了什么 | 失败 |
|---|---|---|
| old_pick | 选择块退回本单之前 | 10 / 25 |
| no_label | `feint_rows` 不带行列 | 5 / 25 |
| no_refocus | 重建后不放回焦点 | 1 / 25 |

## 不在本单

- 「L1-09 选牌」牌面与截图提示：`fix/QA-Faithless-Scout-Prep`（#1592）。
- 合流后两处 `PickKey` 是同一文件，直接取任一份即可。
