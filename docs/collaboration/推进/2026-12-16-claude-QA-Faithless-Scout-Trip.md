# QA-Faithless-Scout · L2-03 同趟接上修正版（修复线）

2026-12-16 · 修复线 · 记录 [QA-Faithless-Scout](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Scout.md)「L2-03 同趟工具 · 合入修正版时同步核对」（main `d25d74dca`）。

- 分支 `fix/QA-Faithless-Scout-Trip` → `collab/p07-l2-03-andreus-opener-r1`（基线 `8bdae2ce9`）。
- 代码 `cb9de82dd`。
- 与 #1558（同一基线的选中态修复）互不依赖。

## 问题

L2-03 引入的 1V 是原候选 `2a4d9c97e`，探头估时不算藏身。同趟 B 路里，探头报 1.0 秒，实战与 1V 账都是 2.0 秒。[同趟用例](https://github.com/oZlUche/packsoudc/blob/5a88b34cc9f9b063f2860b92c664692e75bcfa57/tests/run/test_p07_andreus_opener_trip.gd#L141-L154)把「实际严格晚于估计」当成通过条件，等于拿旧误差作证明。

## 改法

1. **引入修正版**：从 `fix/QA-Faithless-Scout`（#1552，`801a5e700`）原样取 1V 的文件，L2-03 原来的引入方式也是这样。
   - 涉及：核心、窗口、工具、`StoneChip.focus_ring`、1V 与修复线测试。
   - 引入前先核对过：本分支里这些文件与 `2a4d9c97e` 逐字相同，所以取过来就等于套用 #1552 的改动。
   - 只换文件、不改用例时，失败 1 条，就是上面那条「实际晚于估计」。
2. **同趟 B 路预期**：
   - 探头估计 2.0 秒。
   - 实战首扣、1V 账与估计相同。
   - 不算藏身的对照仍是 1.0 秒。它也是原候选的估计，留作负例：与实战不符。
3. **用合法差异证明先手只看实际扣血**：另开一趟 B，探头付费后用 1V 的构造把绷带放进空位。
   - 再看：仍是付费时的 2.0 秒，说背包变了。
   - 开战：藏身不生效，第一箭 1.0 秒就扣血，先手在那一箭中断，不等探头说的 2.0 秒。
4. **工具同趟表（`--trip`）**：
   - 首扣格加「不算藏身」对照。B 路现在是：实际 2.0s · 1V 账 2.0s · 探头估 2.0s（不算藏身 1.0s）。
   - 01S3 的差集改为「按修正版；#1552 待排查线复测」，引用加上修复线测试。
   - 与原表（二线证据 `trip.md`）的差集只有这两行。

二线的交付记录和证据（`工作中/claude-2/P07-L2-03*`）没改，新表在本证据夹。

## 结果

| 情况 | 结果 |
|---|---|
| 变异：探头换回原候选 / 同趟开战一律算藏身 | 3 / 4 条失败，共 55 条（[mutation.txt](evidence/2026-12-16-qa-faithless-scout-trip/mutation.txt)） |
| `andreus` 3 个套件；`faithless` 6 个套件 | 846、1042 条通过（[suites.txt](evidence/2026-12-16-qa-faithless-scout-trip/suites.txt)） |
| 工具 | `--trip` 表见 [trip.md](evidence/2026-12-16-qa-faithless-scout-trip/trip.md)；`--replay` 中文 17 步 0 不符 |

`check_scripts` 无解析错误，`warnings.sh` 只有基线 3 条，字表无缺字。

没做：
- #1552 本身待排查线复测。若复测后还要返修，本分支要再取一次。
- 没跑全量，没重出截图（只改估时数字与用例，窗口未动）。
