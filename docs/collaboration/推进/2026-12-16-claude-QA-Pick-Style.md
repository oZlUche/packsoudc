# QA-Faithless-Scout · 抢先、借明、狩猎的选中样式（方案 A，修复线）

- 记录：[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)「抢先、借明、狩猎的选中反馈」；裁定 [acceptance.md#star-window-pick](acceptance.md#star-window-pick)。
- 三处按所在分支分开交，共用的 `ui/widgets/pick_key.gd` 与它的 `.uid` 三条分支是同一个文件，合流时不冲突：

| 选择块 | 分支 → PR 目标 | 可测 | 证据 |
|---|---|---|---|
| 抢先选武器 `ui/game/p07_andreus_rush_run_pick.gd` | `fix/QA-Faithless-Scout-Marks`（#1583）→ `collab/p07-l1-08-andreus-rush-run-r1` | `35b3c934c` | `docs/reports/testing/evidence/2026-12-16-qa-faithless-scout-marks/`（`*_3_pick_style.jpg`） |
| 借明选武器 `ui/game/p07_sun_run_pick.gd` | `fix/QA-Pick-Style-Sun`，叠在 #1555 `fix/QA-Sun-Run-Name` 上 → `fix/QA-Sun-Run-Name` | `a4d0a97ec` | `evidence/2026-12-16-qa-pick-style-sun/` |
| 狩猎分标 `ui/game/p07_hunt_run_pick.gd` | `fix/QA-Pick-Style-Hunt`（从 `1395020fc`）→ `collab/p07-l1-03-hunt-run-r1` | `ddf0adc33` | `evidence/2026-12-16-qa-pick-style-hunt/` |

#1583 先合入了一线最新交件 `81add90f8`。一线已把 rush_flow 第 149 行改成同样的 `res`，合并后只剩一份改名；牌面短句用一线的。借明叠在 #1555 上，是因为同一行要写同名所在格。

## 原因

三处都用同一种平签（`UiTheme.flat_key`）。已选件只把边线加深到 `KEY_HOVER`，字从浅墨变正墨。悬停任何一件也是这条深线，所以鼠标停在另一件上时，两件看起来一样。签是 `FOCUS_NONE`，键盘拿不到焦点。

## 改动

`PickKey.make(text, on, size, font)` 仍以平签为底，在上面改样式：

- **已选**（`on` = 当前件且现在能选）：深棕底（`KEY_HOVER`）、纸色字。悬停时底不变，只把线换成墨色。禁用（锁定）时仍是深底浅字，所以借明、狩猎定了以后还认得出定的是哪件。
- **没选**：纸底浅墨，悬停只把线换深，不填底。没选又禁用的签照原来的禁用样子。失效项不会实心（`on` 要求能选）。
- **键盘焦点**：签外 3 像素一圈 2 像素暗金框（`focus` 样式，不填底），和已选、悬停都分得开。签改成 `FOCUS_ALL`。
- **重建**：三处在每次选择后都会重建整块。重建前用 `focused_name` 记下焦点在哪枚签，重建后用 `refocus` 放回同名的新签（禁用的不放）。

三处只把建签那一句换成 `PickKey.make`，已选的条件里加上「能选」，并在重建前后各加一行。没动的有：同名所在格（借明 `label`）、已定说明、禁用原因、取消后再换、提交条件、次数、存读。确认、取消、关闭键不变，仍只认鼠标。

## 测试

每条分支一份界面测试，都挂在根窗口上真拿焦点：

- 开窗只有一枚实心。
- 已选、没选两种样子逐态比对：普通、悬停、禁用的底色和线色、字色、焦点框不填底且外扩 3 像素。
- 聚焦另一件：已选不变，没提交，也没作废。
- 按下另一件：它成为唯一实心，焦点在重建后的新签上。
- 确认：只发一次；签灰着时定下的仍唯一实心，而且禁用样子也是深底。
- 取消：撤一次，签恢复可按。
- 看失效项：没有签实心，确认灰着。

| 分支 | 新测 | 相关套件 | 变异：退回原平签 | 告警 | 截图（中英大号） |
|---|---|---|---|---|---|
| 抢先 | `test_qa_pick_style_rush` 9 全过 | andreus_rush_run 111 全过 | 7 / 9 失败；不放回焦点 1 / 9 | 只剩 bake.gd 3 条 | EXIT 0，第 3 帧棍棒实心 |
| 借明 | `test_qa_pick_style_sun` 12 全过 | sun_run 191 全过 | 9 / 12 失败 | 只剩 bake.gd 3 条 | EXIT 0，第 4 帧选中、第 5 帧定下仍实心 |
| 狩猎 | `test_qa_pick_style_hunt` 9 全过 | hunt_run 185 全过 | 9 / 9 失败 | 只剩 bake.gd 3 条 | EXIT 0，第 5 帧主副目标各一枚实心、第 6 帧定下仍实心 |

三条分支 `check_scripts` 都是 EXIT 0。

## 留给检验线

- 中英三档实测：选甲后悬停或聚焦乙，甲仍唯一实心，乙没提交。
- 移出、切换、锁定与取消、同名异格、卸下装备、重复确认。
- 狩猎只核已有选择位。
