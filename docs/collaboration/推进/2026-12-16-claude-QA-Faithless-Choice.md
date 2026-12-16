# QA-Faithless-Choice · 足额后不再白扣偷袭，付钱键首屏可见（修复线）

- 来源：[QA-Faithless-Choice](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Choice.md)（main `2352db0eb` 收录），裁定 [acceptance#faithless-choice](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#faithless-choice)。
- 分支：`fix/QA-Faithless-Choice`，从二线 P07-1T `collab/p07-1t-faithless-choice-r1` 的 `004c22148`（可测代码 `623894f38`）切出，PR 进该分支。不改二线开发分支本身。
- 代码 + 测试：首版 `9fbddaa9e`。按 Codex 裁定（main `71146271f` / #1533）补改 `1665277e9` + `41ada01a3`，以最后一版为准。
- 证据：[evidence/2026-12-16-qa-faithless-choice/](evidence/2026-12-16-qa-faithless-choice/)。

## 原因

`haggle_why()` 只看牌、核心处、暂停、偷袭次数，不看这一笔还欠不欠钱。`pay()` 只要报价里有「讨个价抵 12」就扣 1 次偷袭。原价 30、陶俑和细毛皮各 18 时，托盘已经抵足，开不开都付 0，照样能开、成交照样扣。

## 改动

核心 `core/run/faith/p07_faithless_choice.gd`：

- 新增 `haggle_saving()`：同一托盘、同一谈判状态下，不开和开的应付差，即真正少付的金币。
- `haggle_why()` 加两个不能开的理由：
  - `covered`：托盘（加谈判）已抵足。
  - `no_saving`：还欠钱，但 40% 取整为 0。
- `drop_idle_haggle()`：放上、拿回、补败仗、读档之后，开关开着却已省不了钱的，自动关。不会自动重开，要玩家再按。
- `pay()`：只有真省钱才扣 1 次偷袭、记讨价。返回里多一个 `saved`。
- `compare()` 的四种付法理论值不变。

演练窗 `ui/game/p07_faithless_choice_window.gd`：

- 讨个价能开时，多一行「用 1 次偷袭，少付 N 金」。
- ~~放件后讨个价自动关时，右栏顶上提示~~（第二轮按裁定去掉，原因只留在状态行）。
- 有求饶时，刷新后接下来 6 帧把讨个价、付钱、不求饶这一行滚进右栏可见处，只滚到刚好整行露出。右栏也跟随焦点。
- 已选的牌签、托盘件改用浅字（`StoneChip.set_state_ink("on", INK)`），深色底上能看清。

## 新测

`tests/run/test_qa_faithless_choice.gd`（35 条）：

1. 原价 30，只放陶俑：应付 5，能开，成交只扣 1 次、只省 5。
2. 陶俑加毛皮足额：开不了、不扣。
3. 没谈判但足额、谈判后刚好足额（构造原价 23）、40% 取整为 0（构造原价 2）：都开不了、不扣。
4. 开关被直接写成开、托盘足额：成交也不扣。
5. 开关：
   - 先开，再放到足额：自动关；拿回一件：不自动开，手动可再开。
   - 撤回、不求饶不扣。
   - 读档：带旧开关、仍能省钱的照旧开；旧档开着但已足额的读回来是关。
   - 旧回调（这一场已经结束）不动账。
   - 偷袭次数改成 0：开不了，照付全价。
6. 同价先后：先放的那件算谈判；重放两遍账一样。

`tests/ui/test_qa_faithless_choice.gd`（46 条），演练窗真按键，每一按前后对照钱包、物品、偷袭余次、这一场的身份：

- 陶俑上托盘：讨个价能按，写「少付 5 金」。
- 开，再放毛皮：自动关、键灰、提示，不动账。
- 拿回毛皮：不自动开，键能按。
- 再开、付钱：不补金、只扣 1 次、交出陶俑、记一次。
- 成交后再按旧付钱键、再调一次付钱：不动账。
- 已选托盘件是浅字。
- 中英 × 中、大号：讨个价开着和足额自动关两种状态下，按键行整行在右栏可见处。

图形工具 `tools/p07/qa_faithless_pay_shot.gd`：真帧，鼠标事件从根窗口推进去，中英 × 中、大号，1600×900。

```
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/qa_faithless_pay_shot.gd -- [--lang=zh,en] [--tiers=medium,large] [--shot=<dir>]
```

每一步后检查讨个价、付钱、不求饶整行在右栏可见处。付钱是真点击，点中才成交。也检查样例局、编号计数、随机流、`user://` 下文件都不动（与已有档隔离）。有 BAD 就退出 1。

## 结果

| 情况 | 结果 |
|---|---|
| 修复后：两个新套件 + 1T 原有两个套件 | 580 条通过（[suites_after.txt](evidence/2026-12-16-qa-faithless-choice/suites_after.txt)） |
| 修复后图形工具 | 中英 × 中、大号 0 BAD，退出 0（[tool_after.txt](evidence/2026-12-16-qa-faithless-choice/tool_after.txt)） |
| 1T 工具重放 `--replay --lang=zh` / `en` | 都是 REPLAY OK · 22 步 · 0 处不符 |
| 反证：撤掉核心判定（新成员留着，只去掉行为） | 17/80 失败（[mutation_core_off.txt](evidence/2026-12-16-qa-faithless-choice/mutation_core_off.txt)） |
| 反证：只撤滚动 | 界面测试 8/46 失败；图形工具 12 BAD，含中英大号付钱键不在首屏、实点没成交（[ui](evidence/2026-12-16-qa-faithless-choice/mutation_no_scroll_ui.txt)、[工具](evidence/2026-12-16-qa-faithless-choice/mutation_no_scroll_tool.txt)） |
| 反证：只撤浅字 | 2/46 失败（[mutation_no_light_ink.txt](evidence/2026-12-16-qa-faithless-choice/mutation_no_light_ink.txt)） |
| 反证：只撤成交兜底 | 35 条照样通过（[mutation_pay_guard_only.txt](evidence/2026-12-16-qa-faithless-choice/mutation_pay_guard_only.txt)） |

最后一行的原因：`current_quote()` 本来就只在 `haggle_why()` 为空时才算讨个价，而现在省不了钱时 `haggle_why()` 一定不为空。所以 `pay()` 里的 `saved > 0` 只是兜底，单独撤掉看不出差别。

截图：

- [英文大号开讨个价（原第 13 帧）](evidence/2026-12-16-qa-faithless-choice/qa_faithless_en_large_haggle_on.jpg)
- [英文大号足额自动关](evidence/2026-12-16-qa-faithless-choice/qa_faithless_en_large_covered.jpg)
- [英文大号成交后](evidence/2026-12-16-qa-faithless-choice/qa_faithless_en_large_paid.jpg)
- [中文大号开讨个价](evidence/2026-12-16-qa-faithless-choice/qa_faithless_zh_large_haggle_on.jpg)
- [中文大号足额自动关](evidence/2026-12-16-qa-faithless-choice/qa_faithless_zh_large_covered.jpg)
- [中文中号开讨个价](evidence/2026-12-16-qa-faithless-choice/qa_faithless_zh_medium_haggle_on.jpg)

`tools/check_scripts.gd` 无解析错误。`tools/warnings.sh` 除基线 `bake.gd` 外 0 条。字表无缺字。

## 第二轮：按 Codex 裁定补改（`1665277e9` + `41ada01a3`）

裁定见 [acceptance.md#1530](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md) 与 QA 记录「2026-12-16 · 修复交件与共享窗口」。只改窗口，核心未动。

- **文案定稿**

  | 情况 | 中文 | 英文 |
  |---|---|---|
  | 足额 | 已抵足，无需讨价 | Already covered. |
  | 取整为零 | 这次讨价省不了钱 | No savings on this offer. |
  | 有收益 | 用 1 次偷袭，少付 %d 金 | Use 1 ambush to save %d gold. |

  三句都是讨个价状态行的整句，不再加「讨个价：」前缀。
- **自动关只留一处原因**：去掉右栏顶上的重复提示，点不动时也不再重复。讨个价键本来就不是开关键，自动关时同步变灰。
- **选牌**：点牌后，接下来几帧把带牌名那一行（「选【谈判】」）、预览和「就选它 / 取消」一起滚进左栏可见处。
  - 只滚到刚好；放不下时，牌名行顶到最上。
  - 不自动确认，也不抢焦点（避免回车误选）。
  - 取消：回到点牌时左栏的位置，那张牌还在原处。
  - 换选另一张也一样：取消回到点第二张时的位置。
- **对齐的挂法**：两栏的对齐从 `_process` 改挂 `process_frame` 信号（`_settle_frame`）。原因是 1V 的 `P07FaithlessScoutWindow` 继承本窗口、有自己的 `_process`，会盖掉基类的对齐；基类的 `set_process(false)` 还会停掉它的探头跟随。

测试与工具：

- 界面测试加 `frame_qa_card_confirm`（中英 × 中、大号）：
  - 先滚到那张牌再点。
  - 检查三样一起可见、牌名行写的是这张牌、记录不变。
  - 取消后滚动值和牌的全局位置都回到原样；换选再取消同样。
- 自动关的检查改为：顶上不提示，状态行原因只出现一次，讨个价键不按下且变灰。
- 图形工具加两轮实点：点牌、取消、再点、就选它。
  - 「取消」「就选它」点击前必须已在可见处，不能靠工具代滚。
  - 只有 12 级的讨个价牌本身在第二屏，工具按玩家的做法先滚到它，日志里有 `(scrolled to …)`。

| 情况 | 结果 |
|---|---|
| 修复后：两个新套件 + 1T 原有两个套件 | 628 条通过（[suites_after.txt](evidence/2026-12-16-qa-faithless-choice/suites_after.txt)） |
| 修复后图形工具 | 中英 × 中、大号 0 BAD（[tool_after.txt](evidence/2026-12-16-qa-faithless-choice/tool_after.txt)） |
| 1T 重放（中、英） | REPLAY OK |
| 反证：去掉左栏对齐 | 界面测试 20/94 失败，工具 BAD（[ui](evidence/2026-12-16-qa-faithless-choice/mutation_no_list_scroll_ui.txt)、[工具](evidence/2026-12-16-qa-faithless-choice/mutation_no_list_scroll_tool.txt)） |
| 反证：加回自动关的顶上提示 | 4/94 失败（[mutation_dup_notice_ui.txt](evidence/2026-12-16-qa-faithless-choice/mutation_dup_notice_ui.txt)） |

截图：

- [中文中号点谈判](evidence/2026-12-16-qa-faithless-choice/qa_faithless_zh_medium_pick_neg.jpg)
- [中文中号点讨个价](evidence/2026-12-16-qa-faithless-choice/qa_faithless_zh_medium_pick_haggle.jpg)
- [英文大号点讨个价](evidence/2026-12-16-qa-faithless-choice/qa_faithless_en_large_pick_haggle.jpg)
- [英文大号足额（只状态行写原因）](evidence/2026-12-16-qa-faithless-choice/qa_faithless_en_large_covered.jpg)

### 与 1V 组合（本地试拼，未推送）

`41ada01a3` + `collab/p07-1v-faithless-scout-r1` `8aa83e474`（代码 `2a4d9c97e`）。`git merge` 无冲突，组合只在本地。

- 1T、1V、QA 共 6 套件 1114 条通过。
- 1V 重放中、英、英文大号出图都 OK，1T 重放中英 OK。
- QA 实点工具 0 BAD。

见 [combo_1v.txt](evidence/2026-12-16-qa-faithless-choice/combo_1v.txt) 和组合截图：

- [1V 点藏身：确认区可见](evidence/2026-12-16-qa-faithless-choice/combo_1v_en_large_03_preview_hide.jpg)
- [1V 探头答案仍跟随](evidence/2026-12-16-qa-faithless-choice/combo_1v_en_large_09_peek.jpg)

未核：
- 探头键在求饶开着时没有禁用（只有试打键禁用）。如果求饶中探头，同一帧里 1V 的 `_process` 后跑，右栏以探头答案为准。
- 求饶中探头这一组合没有单独实测。

## 请 Codex 定（首轮所列，已由裁定答复）

- **文字**：中文「讨个价：已抵足，无需讨价」照记录写。下面这些是草稿：
  - 「讨个价：这一笔抵不了钱」（取整为 0）
  - 「用 1 次偷袭，少付 %d 金」
  - 三句英文
- **自动关的提示和状态行同字**：右栏顶上的提示和讨个价那一行写的是同一句。要不要只留一处？
- **选牌后「就选它」不在首屏**（新发现，本记录没提）：左栏选了牌后，预览和「就选它 / 取消」排在全部牌之后。中文中号下「就选它」在 y≈1292，左栏可见处只到 646，要往下滚才看得到。图形工具里是先滚到它再点。如果也自动滚过去，刚点的那张牌会被顶出屏外，所以没改。
- 字表缺「佯」（01S4 正式名「佯退」），演练仍用「假退」，正式展示前按字体流程处理。真人实机另列，均未动。

## 未做（待统一验证）

- 没跑全量。
- 一线 L1-04 复用求饶报价时，请带上 `9fbddaa9e` 的核心改动（`haggle_saving` / `haggle_why` / `drop_idle_haggle` / `pay`），窗口以 `41ada01a3` 为准。
- L2-03 复用选牌窗口时同样以 `41ada01a3` 为准。子类不要靠覆写 `_process` 来停掉基类的对齐，基类的对齐挂在 `process_frame` 上。
