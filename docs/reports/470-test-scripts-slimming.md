# 470 测试脚本精简

作者 2026-12-12：「主要是当前的测试脚本太多，我认为并不是全都有必要，需要精简」。这份报告是逐个文件的删留清单。作者 12-12 11:18 选 **A：三层都精简**，已实施，结果见文末「实施结果」。数据取自 main `d5a61481`，测试耗时取自 2026-12-07 的逐用例计时。

## 现状

| 层 | 数量 | 谁会运行它 | 代价 |
|---|---|---|---|
| A. docs 下的一次性走查脚本（`.gd` / `.sh` / `.py`） | 297 个，107 个目录，约 5.3 万行 | 没有。只是当时跑一次、留作证据 | 翻目录、搜代码时全是噪声；新线程常照抄旧脚本 |
| B. `tools/` 里只服务过一份报告的探针、分析脚本 | 约 21 个（tools 共 73 个） | 没有测试或其他工具调用 | 同上，且会被 GDScript 警告检查扫描 |
| C. `tests/` 测试套件 | 416 个，全量约 1000 秒 | `tools/test.sh` | 每次全量 15–20 分钟；最慢的 23 个套件（每个 ≥10 秒）合计约 433 秒，占 43% |

另外，有 230 个套件每个不到 1 秒，删掉也省不了时间，**不建议按数量删套件**。

## 方案

### A. 删除 docs 下的一次性脚本（推荐）

- 删除 `docs/` 下所有 `.gd`、`.sh`、`.py`（清单见附录一），截图、表格和报告正文保留。
- 报告里指向这些脚本的约 99 个链接，改成指向本次删除前那个提交的 GitHub 永久链接，证据仍可点开。
- 以后的走查改用 `.claude/skills/verify-packsoudc/` 的 5 个专项脚本；新的一次性走查脚本仍可随测试报告提交，但**只留到下一次精简**。

### B. 删除只服务过一份报告的 tools 脚本（推荐）

判断标准：除了它自己和某一份报告，仓库里没有任何地方引用它（测试、其他工具、技能、架构文档都没有）。

要删的（21 个）：
- `tools/ascension_affix_shot.gd`
- `tools/bench_enemy_each.gd`
- `tools/bench_hunter_chase.gd`
- `tools/bench_hunter_mods.gd`
- `tools/bench_hunter_ramp.gd`
- `tools/bench_normal_enemies.gd`
- `tools/bless_rate_probe.gd`
- `tools/blessed_fusion_matrix.gd`
- `tools/codex_shots.gd`
- `tools/pact_board_mock_shot.gd`
- `tools/probe_body_panel.gd`
- `tools/probe_eat_line_tip.gd`
- `tools/probe_fletching.gd`
- `tools/probe_focus_ring.gd`
- `tools/probe_go_button.gd`
- `tools/probe_loose_stall.gd`
- `tools/probe_map_preview.gd`
- `tools/probe_market_qty.gd`
- `tools/probe_rest_fletch.gd`
- `tools/probe_shelf_encyclopedia.gd`
- `tools/slice_reward_bench.gd`

保留的（虽然引用也少）：`cli_tool`（所有工具的基类）、`warnings_collector`（警告检查要用）、`font_coverage`（架构文档在用）、`text_color_check`（状态文档在用）、`bake_tooltip_frames`（生成美术资源）、`probe_food_tip` / `probe_poison_tip`（验证 skill 的物品悬浮窗专项在用）。

### C. 测试分快慢两档，慢套件减种子

1. **分档**：把下表 23 个慢套件标成「慢档」。`bash tools/test.sh` 默认只跑快档（预计约 570 秒，少四成多）；`bash tools/test.sh --full` 跑全部。
   - 线程改代码、修 bug 时跑快档，或只跑相关套件。
   - 合并前、每日测试巡检跑全量，覆盖率不变。
2. **减种子**：逐个看慢档套件，多种子循环的减到能覆盖分支的最少数量（11-02 那次同样做法把 558 秒降到 458 秒）。每改一个都要说明删掉的种子没有覆盖独有情况。
3. **不删套件本身**：断言数和覆盖面不减少。

慢档（每个 ≥10 秒，单位秒）：

| 套件 | 秒 |
|---|---|
| `tests/enemies/test_builds_211.gd` | 51 |
| `tests/meta/test_cartographers_342b3.gd` | 34 |
| `tests/run/test_events_303.gd` | 30 |
| `tests/map/test_ring_map_generator.gd` | 27 |
| `tests/run/test_chest_154.gd` | 23 |
| `tests/battle/test_balance_statistics.gd` | 23 |
| `tests/run/test_game_flow.gd` | 20 |
| `tests/run/test_rare_nodes_414.gd` | 20 |
| `tests/inventory/test_ground_tilt_198.gd` | 20 |
| `tests/run/test_author_087.gd` | 19 |
| `tests/enemies/test_staff_mages_247.gd` | 18 |
| `tests/run/test_ten_ascensions_320.gd` | 16 |
| `tests/battle/test_balance_242.gd` | 16 |
| `tests/map/test_ring_type_assigner.gd` | 14 |
| `tests/run/test_card_gifts.gd` | 13 |
| `tests/run/test_node_events.gd` | 12 |
| `tests/run/test_search_session.gd` | 12 |
| `tests/meta/test_pantheon_377.gd` | 11 |
| `tests/run/test_characters_256.gd` | 11 |
| `tests/battle/test_battle_trace.gd` | 11 |
| `tests/run/test_event_layer.gd` | 11 |
| `tests/enemies/test_carry.gd` | 11 |
| `tests/run/test_unified_resource_node_456.gd` | 11 |

## 风险

- A、B 只删没人运行的文件，不影响游戏和测试；git 历史里都还在，需要时可以从永久链接找回。
- C 的快档会漏掉慢套件抓的问题，所以合并前必须跑全量。这条要写进 `tools/test.sh` 的说明和测试线程的规矩。

## 实施结果（2026-12-12）

- **A**：删除 docs 下 316 个文件（297 个脚本和它们的 `.uid`），空目录一并删掉；报告里 29 个指向它们的链接改成 `d5a61481` 的 GitHub 永久链接。截图、表格和报告正文都保留。
- **B**：删除上面列出的 21 个 tools 脚本（连同 `.uid`）；1 个链接改成永久链接。删除前查过，测试、其他工具、技能、架构和状态文档都没有用到它们。
- **C1 分档**：新增 `tests/slow_suites.txt`，列出 23 个慢套件；`tests/run_tests.gd` 在 `PACKSDC_TEST_TIER=fast` 且没给过滤词时跳过它们。`bash tools/test.sh` 默认跑快档，`bash tools/test.sh --full` 跑全量；`docs/status.md` 的命令表已同步更新。带过滤词时照旧，慢套件也能单独跑。
- **C2 减种子：没有做。** 看了最慢的 6 个用例（211 全套路摆放、342b3 倾向节点、303 事件分布、平衡统计实验、414 稀有点频率、247 法师摆放），它们的循环次数都是给统计断言用的，比如「40 张图里每种事件都出现过」「频率对得上表」「每套路 2 个种子都摆得上」。11-02 和 11-30 已经减过两轮，再减会让这些断言靠运气通过。而且分档之后，这些套件平时已经不跑了，减种子只能让合并前的全量快一点，不值得冒这个险。
- **验证（同一台云机，先后各跑一次）**：快档 392 个套件、46,458 项断言全部通过，套件耗时 508 秒，静态警告 0；全量 415 个套件、55,416 项断言全部通过，套件耗时 807 秒。快档比全量少 37%。

## 附录一：docs 下删除的脚本，按目录

| 目录 | 脚本数 |
|---|---|
| `docs/diagrams/src` | 2 |
| `docs/plans/background-repaint/market-new/source` | 13 |
| `docs/plans/background-repaint/smithy` | 1 |
| `docs/reports/340-shots` | 1 |
| `docs/reports/343-noncombat-items` | 2 |
| `docs/reports/430-shots` | 2 |
| `docs/reports/435-shots` | 1 |
| `docs/reports/441-shots` | 1 |
| `docs/reports/balance` | 1 |
| `docs/reports/testing/evidence/2026-11-11-game-experience` | 1 |
| `docs/reports/testing/evidence/2026-11-18-unified-tutorial` | 8 |
| `docs/reports/testing/evidence/2026-11-19-commissions` | 3 |
| `docs/reports/testing/evidence/2026-11-19-faith-ui` | 12 |
| `docs/reports/testing/evidence/2026-11-19-run-ui-layout` | 2 |
| `docs/reports/testing/evidence/2026-11-20-base-nav-b1` | 1 |
| `docs/reports/testing/evidence/2026-11-20-base-tech-tab` | 2 |
| `docs/reports/testing/evidence/2026-11-20-commission-board` | 1 |
| `docs/reports/testing/evidence/2026-11-20-commissions-b2` | 10 |
| `docs/reports/testing/evidence/2026-11-20-damage-popups` | 2 |
| `docs/reports/testing/evidence/2026-11-20-map-society-nursery` | 6 |
| `docs/reports/testing/evidence/2026-11-20-notice-board` | 3 |
| `docs/reports/testing/evidence/2026-11-21-commission-letter` | 1 |
| `docs/reports/testing/evidence/2026-11-21-trays-nursery-alchemy` | 17 |
| `docs/reports/testing/evidence/2026-11-21-v702-alchemy-fit-v9-save` | 3 |
| `docs/reports/testing/evidence/2026-11-21-v704-devnav-import-scan` | 1 |
| `docs/reports/testing/evidence/2026-11-21-v714-v730-legend-exits-canteen-difficulty` | 6 |
| `docs/reports/testing/evidence/2026-11-21-v731-v754` | 11 |
| `docs/reports/testing/evidence/2026-11-21-v763-v764` | 1 |
| `docs/reports/testing/evidence/2026-11-22-v766-v769` | 2 |
| `docs/reports/testing/evidence/2026-11-22-v772-levels` | 1 |
| `docs/reports/testing/evidence/2026-11-22-v774-level-fixes` | 1 |
| `docs/reports/testing/evidence/2026-11-22-v776-legacy-backfill` | 2 |
| `docs/reports/testing/evidence/2026-11-22-v786-pick-card-art` | 1 |
| `docs/reports/testing/evidence/2026-11-22-v791-v793-pantheon` | 2 |
| `docs/reports/testing/evidence/2026-11-23-v799-v803-a12-pantheon2-map` | 3 |
| `docs/reports/testing/evidence/2026-11-23-v804-v807-departure-canteen` | 3 |
| `docs/reports/testing/evidence/2026-11-23-v810-v812` | 1 |
| `docs/reports/testing/evidence/2026-11-23-v816` | 1 |
| `docs/reports/testing/evidence/2026-11-23-v821` | 2 |
| `docs/reports/testing/evidence/2026-11-24-v823` | 1 |
| `docs/reports/testing/evidence/2026-11-24-v828-v830` | 2 |
| `docs/reports/testing/evidence/2026-11-24-v832-v842` | 9 |
| `docs/reports/testing/evidence/2026-11-24-v844-v845` | 1 |
| `docs/reports/testing/evidence/2026-11-24-v847-v850` | 3 |
| `docs/reports/testing/evidence/2026-11-24-v852` | 1 |
| `docs/reports/testing/evidence/2026-11-25-v855-v860` | 9 |
| `docs/reports/testing/evidence/2026-11-25-v862` | 4 |
| `docs/reports/testing/evidence/2026-11-25-v865` | 2 |
| `docs/reports/testing/evidence/2026-11-25-v869-v872` | 7 |
| `docs/reports/testing/evidence/2026-11-25-v874` | 4 |
| `docs/reports/testing/evidence/2026-11-25-v876-v879` | 4 |
| `docs/reports/testing/evidence/2026-11-25-v881-v882` | 3 |
| `docs/reports/testing/evidence/2026-11-25-v885-v886` | 3 |
| `docs/reports/testing/evidence/2026-11-26-god-power` | 2 |
| `docs/reports/testing/evidence/2026-11-26-v895-v898` | 3 |
| `docs/reports/testing/evidence/2026-11-26-v904` | 1 |
| `docs/reports/testing/evidence/2026-11-26-v906` | 1 |
| `docs/reports/testing/evidence/2026-11-26-v912` | 1 |
| `docs/reports/testing/evidence/2026-11-26-v915` | 2 |
| `docs/reports/testing/evidence/2026-11-26-v917` | 1 |
| `docs/reports/testing/evidence/2026-11-27-hand-in-pick` | 2 |
| `docs/reports/testing/evidence/2026-11-27-v921-v924` | 3 |
| `docs/reports/testing/evidence/2026-11-27-v930-v939` | 5 |
| `docs/reports/testing/evidence/2026-11-27-v940-v947` | 8 |
| `docs/reports/testing/evidence/2026-11-28-412-grant-range` | 1 |
| `docs/reports/testing/evidence/2026-11-28-comm-subtabs` | 1 |
| `docs/reports/testing/evidence/2026-11-28-earth-jade` | 1 |
| `docs/reports/testing/evidence/2026-11-28-god-item-dependence` | 2 |
| `docs/reports/testing/evidence/2026-11-28-ticket-wallet` | 1 |
| `docs/reports/testing/evidence/2026-11-28-ui-audit` | 2 |
| `docs/reports/testing/evidence/2026-11-28-v955-earth-jade` | 6 |
| `docs/reports/testing/evidence/2026-11-28-v958-brute-exert` | 4 |
| `docs/reports/testing/evidence/2026-11-28-v963-v965` | 4 |
| `docs/reports/testing/evidence/2026-11-28-v971-v974` | 3 |
| `docs/reports/testing/evidence/2026-11-28-v976-v981` | 5 |
| `docs/reports/testing/evidence/2026-11-28-v983-v1003` | 7 |
| `docs/reports/testing/evidence/2026-11-29-v1005-v1011` | 5 |
| `docs/reports/testing/evidence/2026-11-30-barks` | 2 |
| `docs/reports/testing/evidence/2026-11-30-erosion-dial` | 1 |
| `docs/reports/testing/evidence/2026-11-30-erosion-fog` | 1 |
| `docs/reports/testing/evidence/2026-11-30-hover-trail` | 1 |
| `docs/reports/testing/evidence/2026-11-30-ui-fixes` | 2 |
| `docs/reports/testing/evidence/2026-11-30-v1013-v1035` | 3 |
| `docs/reports/testing/evidence/2026-11-30-v1037-v1038` | 4 |
| `docs/reports/testing/evidence/2026-11-30-v1043` | 3 |
| `docs/reports/testing/evidence/2026-12-02-cloud` | 4 |
| `docs/reports/testing/evidence/2026-12-02-v1049` | 1 |
| `docs/reports/testing/evidence/2026-12-02-v1051-v1052` | 6 |
| `docs/reports/testing/evidence/2026-12-03-commission-cards` | 1 |
| `docs/reports/testing/evidence/2026-12-03-fold-bar-height` | 1 |
| `docs/reports/testing/evidence/2026-12-03-hover-trail-junction` | 1 |
| `docs/reports/testing/evidence/2026-12-03-v1059` | 2 |
| `docs/reports/testing/evidence/2026-12-03-v1062` | 1 |
| `docs/reports/testing/evidence/2026-12-04-reach-dashes-junction` | 1 |
| `docs/reports/testing/evidence/2026-12-04-v1067` | 5 |
| `docs/reports/testing/evidence/2026-12-04-v1069` | 1 |
| `docs/reports/testing/evidence/2026-12-04-v1071` | 1 |
| `docs/reports/testing/evidence/2026-12-04-v1073` | 1 |
| `docs/reports/testing/evidence/2026-12-05-battle-log` | 1 |
| `docs/reports/testing/evidence/2026-12-05-card-text-wrap` | 1 |
| `docs/reports/testing/evidence/2026-12-05-close-x` | 1 |
| `docs/reports/testing/evidence/2026-12-05-commission-done-mark` | 1 |
| `docs/reports/testing/evidence/2026-12-05-map-walk` | 1 |
| `docs/reports/testing/evidence/2026-12-05-rarity-tint` | 1 |
| `docs/reports/testing/evidence/2026-12-05-shop-auto-settle` | 1 |
| `docs/reports/testing/evidence/2026-12-05-stamina-tag` | 1 |
| `docs/reports/testing/evidence/2026-12-06-ux` | 2 |
