# P06-3B 战败后能查到每件物品的去向 · claude-1 简报

2026-12-15 · [发布卡](发布/P06-3B.md) · [P06 规则与 C1～C12](P06.md) · 认领记录 [工作中/claude-1/P06-3B.md](工作中/claude-1/P06-3B.md)

## 交接信息

| 项 | 内容 |
|---|---|
| 任务与轮次 | P06-3B r1，线程 `claude-1`，会话 `33662dfb` |
| 分支与父版 | `collab/p06-3b-loss-ledger-r1`，基线 `e123155b5`（P06-3 可玩代码） |
| 代码 | `72f65e6a7` |
| PR | [#1420](https://github.com/oZlUche/packsoudc/pull/1420) → `collab/p06-3-loss`，候选，勿合并 |
| 开关 | 只在战败页出现；没开 P06 试验时也能列（只是没有托付、匣、行囊那些行） |
| 下一项 | 按一线顺序：P06-2A 背包取用（`collab/p06-2a-bag-access-r1`） |

## 玩家能看到什么

1. 战败页照旧：标题牌、简短账单、「继续」。
2. 「继续」右边多一枚小石键「逐件去向」（英文 Item by item）。按下后账单先全显（「继续」可点），换成一块可滚动的明细；键字变「收起」，再按换回账单。
3. 明细按组排，空组不出：
   - **已保住**：托付、牺牲匣送回各写「已到账」或「待领：回基地在仓库页置入」（仓满落在待置入棋盘的）；旧背包写「旧包本体回包架（里面的东西另算）」。
   - **可追索**：这一次留下的那件，写「留在<章节> · 危险 N · N 次机会；找回后仍要带出」。已有旧行囊时只写一行「旧行囊还没找回，这次没有新增」，旧件不列进来。
   - **已损失**：匣子消耗（空匣也消耗）、没有保护、没入选（每次只留一件）。
   - **去向待核实**：P06-3 选中却归属对不上的那件（不算已损失也不算可领），或结算里认不出的去向（写件数）。
4. 每行「名字 ×N · 说明」：同名同说明并成一行，件数按堆叠加；同名不同去向分开（例：两只匣，一只「匣子消耗」，一只「没有保护」）。
5. 撤离页和空手战败没有这枚键。

## 规则落地

- `core/run/p06/loss_ledger.gd`（`P06LossLedger.groups(result, meta, items, eligible)` / `row_text`）：只读 `RunResult`（`safe_items`、`sacrifice_items`、`homed_items`、`lost_pack_reason`、`lost_pack_item`、`box_used`、`lost_items`、`destinations`）和 `MetaState.board`（认待领）。不改归属、存档、发奖或追索次数，读两次结果一样。
- 借用回收（锁定件、委托件、商人的东西）在 `RunResult` 那里本来就没有去向，不进任何一组。
- 归属对不上（`lost_pack_reason = invalid`）：用同一份名单再跑一次二线选择（纯函数，不改东西），选到的那件只进「去向待核实」；名单本身坏了选不出，就只写一行说明。
- `ui/game/result_screen.gd`：`_add_detail`（只在战败）、`detail_sheet`（刻槽底 + 竖滚动框 + 组头 + 折行）、`toggle_detail`；给测试的 `detail_toggle()` / `detail_panel()` / `detail_scroll()` / `detail_texts()` / `detail_groups()`。键用结算第二页同款小石键图 `result/btn_small_stone`，180 × 67。没加新的主题覆盖调用。
- 文案 `loss_ledger.*`（中英）在 `core/text/ui_text.gd`。

## 自测

| 范围 | 命令 | 结果 |
|---|---|---|
| 本卡 `tests/ui/test_p06_loss_ledger.gd` | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_loss_ledger` | 49 项通过，EXIT 0。用例：甲托付 / 乙匣内送回 / 丙可追索 / 丁未保护 + 匣消耗（真实开局到战败）；无候选、旧记录再败、双匣；仓满待领、同名合并、归属对不上、认不出的去向、撤离不列；界面展开 / 收起 / 滚动框 / 继续回基地，账目（`meta.to_dict()`）前后一样；英文 |
| 相邻套件 | `-- /test_p06_ /test_result /test_no_bare_text_226 /test_fonts_168 /test_theme /test_fusion_reform_c /test_screens_157 /test_boards_framed_227` | 15 个套件 1278 项通过 |
| 静态警告 | `bash tools/warnings.sh` | 3 条，都是 `tools/field_kit/bake.gd` 的旧 INTEGER_DIVISION（#1364），本卡 0 条 |
| 全量 | `GODOT=/usr/local/bin/godot bash tools/test.sh --full` | `72f65e6a7`：通过 60458 项断言，443 个套件；SCRIPT ERROR 0、非预期 ERROR 0；EXIT=1 只因静态警告门的 3 条旧 bake.gd（#1364），本卡 0 条 |
| 图形 | `xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/loss_ledger_shot.gd -- <dir> zh\|en`，字号 `PACKSDC_TEXT_SIZE=small\|medium\|large` | 中英 × 三档共 6 组、18 张：账单 → 展开 → 滚到底；每组打印 `LAST_VISIBLE true rows=46`（最后一行完整在框内） |

证据：[evidence/2026-12-15-p06-3b-loss-ledger/](../../reports/testing/evidence/2026-12-15-p06-3b-loss-ledger/)（960 宽 JPG）。

## 待统一验证

- 真机上滚轮、拖动滚动条的手感；手柄 / 键盘焦点能不能落到「逐件去向」键上（沿用结算页既有的焦点处理，没单独做）。
- 「待领」写的是回基地在仓库页置入；明细里没有直接跳转按钮（卡上允许二选一，这里选了明确说明）。
