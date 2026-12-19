# QA-Entrust-Coverage · MOD-395 百科检索提前泄露反应效果 · r1 · fix-02 认领

- 原单：[QA-Entrust-Coverage#main342-395](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md)「MOD-395 主线裁定 P2」（main 4679f8fe，复现 #2383 / #qa395-342）。12-19 02:56 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 未发现的反应页按隐藏效果词被搜到，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-19T03:05Z
- 基线：#1838 collab/mod-10-settle-r1 72018fa6c → 唯一分支 fix/QA-Entrust-Coverage-mod395-search-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不叠加 #2366
- 写入范围：core/text/encyclopedia.gd 的反应检索条件（search 与 render 共用发现条件）、专属测试、证据、本目录记录；页底、铸炉表漏搜和人工链接不并入
- 下次交接点：未发现时只按标题、元素组合、未发现提示命中；已发现恢复全文；无回调与正文一致

## r1 交件（2026-12-19）

- 代码 `2e1fa555a`：只改 `core/text/encyclopedia.gd`；新增 `tests/ui/test_qa_codex_search_395.gd`（+ uid）
- 原因：`search` 检索页的原文，反应页原文含效果；是否已发现只在 `render` 时判断并隐藏效果。没引发时，搜「削减的护甲」或「Deals no damage」仍能命中淬裂
- 修法：新增 `_shown_text(id, p)`，由 `search` 和 `render` 共用
  - 没引发：只给元素组合和未触发提示，标题照常可搜
  - 已引发或无发现回调：照旧全文
  - 排序、解锁、存档不动
- 用例（74 项）：
  - frame_new_and_found：中英 × 三档字号，经 GameFlow 百科和真实百科屏检索框
    - 新档：原文含效果词，正文不写；搜效果词，书和屏都不命中
    - 标题、元素组合、未触发提示命中；空查询无结果
    - 同会话 `note_reactions` 后，正文写效果，书和屏都命中
  - frame_found_save：中英
    - 已发现档写盘、读回重开后命中
    - 别的未引发反应（爆燃）按说明搜不到
    - 新档重开仍搜不到
  - run_plain_pages：无回调全文命中且与正文一致；非反应页照旧按正文命中；标题命中排前
- 修前：原代码 22 项失败，exit 1（复现）
- 修后：74 项 exit 0
- 邻近：引用百科的 15 个套件共 2623 项，exit 0
  - test_base_five_264 test_battle_coach test_codex_link_220 test_encyclopedia test_english_ui_221 test_forge_coach_459 test_help_editor_467 test_help_pages test_main_menu_197 test_no_bare_text_226 test_pantheon_377 test_qa_codex_search_395 test_reactions_ui_175 test_run_records_261 test_screens_157
- 全套 run_tests：63079 项 / 466 套件通过，SCRIPT ERROR 0，EXIT 0，耗时 1834 秒
  - 首次 `tools/test.sh` 在 1800 秒上限处被截断，缺结束摘要；已跑部分的 ✗ 只有已知负例日志
  - 本机重启后变慢，用同一命令把时限放宽到 3500 秒重跑，结果见 run-tests-summary.txt
- warnings：0 条
- 未覆盖：
  - 页底、铸炉表漏搜和人工链接（按裁定另列）
  - 「显示全部名字」设置下的检索（回调恒真，照旧全文）
  - 实机图形与真人
  - #2366 未叠加
- 证据：[docs/reports/testing/evidence/2026-12-19-fix02-mod395-search/](../../../../reports/testing/evidence/2026-12-19-fix02-mod395-search/)
- 下次交接点：检验线独立复测
