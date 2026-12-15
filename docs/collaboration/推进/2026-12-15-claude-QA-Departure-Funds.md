# QA-Departure-Funds · 出发页携款选项不再被右下两颗键压住（修复线）

记录 [QA-Departure-Funds](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Departure-Funds.md)。修复分支为 `fix/QA-Departure-Funds`，从 main `14e72031c` 切出，PR 指向 main。2A 只在棋盘下加了牺牲匣一行，与此无关。

## 来源与原因

- **不是 2A 引入的，main 原本就有。** 在 main 上用新工具测量：中号和大号下，中英文都有相交，小号没有。中文大号下，用真实鼠标点「一半」，点到的是「继续」，直接翻到第三页（携款仍为 0），这就是记录里担心的误出发。
- 右下「返回 / 继续」在 12-06 加高到 `NAV_BTN_H` 150，离屏边 36；内容区底部仍只留 `NAV_ROOM` 140。所以两颗键的上沿比内容区底部高出 46。
- 第二页的仓库框高度按「填满到内容区底」计算（`_fit_warehouse`），框底下那条携款便条（无 / 一半 / 全部）正好在两颗键的正上方。字号大到仓库框需要填满时，便条就伸进键里。

## 改了什么

- `ui/game/setup_screen.gd`
  - 新增 `nav_cut()` = max(0, 36 + 键高 + `NAV_CLEAR` 12 − `NAV_ROOM`)，即现在的 58。
  - `_fit_warehouse` 算页高时减去它：仓库框底边停在两颗键上沿之上，再留 12 的空隙。
  - 仓库本来就能滚动，按钮、便条位置、经济规则都不动。
  - 只影响第二页仓库框。小号原本就没填满，不受影响。
- 新工具 `tools/qa/departure_funds_shot.gd`
  - 走真实开局屏第二页，分仓库余额 0 和 500 各截一张。
  - 判断携款便条和三颗快捷金额是否与返回 / 继续相交。
  - 用真实鼠标点一次「一半」，核对携款变成 250 且没有翻页。
  - 任何一项不对，工具退出 1。

## 结果

见 [runs.txt](evidence/2026-12-15-qa-departure-funds/runs.txt) 与截图：[改前中文大号](evidence/2026-12-15-qa-departure-funds/before_zh_large.jpg)、[改后中文大号](evidence/2026-12-15-qa-departure-funds/after_zh_large.jpg)、[改前英文大号](evidence/2026-12-15-qa-departure-funds/before_en_large.jpg)、[改后英文大号](evidence/2026-12-15-qa-departure-funds/after_en_large.jpg)。

| 运行 | 改前 | 改后 |
|---|---|---|
| 中英 × 小号 | 相交 0 | 相交 0 |
| 中英 × 中号 | 各 4 处 | 0 |
| 英文大号 / 中文大号 | 12 / 10 处 | 0 / 0 |
| 中文大号点「一半」 | 点到「继续」，翻页，携款 0 | 携款 250，没有翻页 |
| 中号中英、英文大号点「一半」 | 250（便条边缘被压，按钮中心还露着） | 250 |

- 相关套件全部通过：`test_cash_note_1024` 32、`test_departure_383` 111、`test_setup_179` 95、`test_setup_180` 191、`test_setup_pages_161` 55、`test_setup_preview_213` 59。
- `check_scripts` 无解析错误；`warnings.sh` 除 bake.gd 原有 3 条外 0 条。

## 交接

- 仓库框在中号、大号下矮了 58，多出的格子要滚动查看。如需换别的排法（例如把便条挪开），请主 Codex 定。
- 焦点 / 键盘、双匣与 2A 合流后的样子，以及真人和实机，留给排查线补验。
- 这是 main 上的修复，开发分支要等合流后才带上。
