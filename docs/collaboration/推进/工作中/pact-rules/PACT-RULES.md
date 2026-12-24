# PACT-RULES 工作记录

- 任务：[PACT-RULES](../../发布/2026-12-23-契约难度.md#pact-rules)，第 1 轮（r1）
- 线程：pact-rules（开发契约式难度的规则）
- 认领：2026-12-23 16:45 UTC，认领提交 867407925（同时把报告 466 开头的标注改成「已认领，开发中」），基线 main 16006e433。本记录在认领提交里漏提，第三批补上
- 写入范围：data/authoring/pact_options/、data/authoring/base_rules/pact.json 及导入产物、core/run/pact/、DifficultyDef、内容管线登记、meta_state / meta_migrations（存档 v10→v11）、game_flow 解锁与战绩、item_erosion、supply_race、notice_board、run_result 计分、meta_screen 开发开关、run_records_window、对应测试
- 不碰：setup_screen.gd 的难度块和铜板控件（PACT-UI）
- 草稿 PR #3037，不单独合：等 PACT-UI 贴截图、作者点头后由整合线程一起合

## 进度

- d73e1ee5f 第一批：选项数据、PactOptionDef、Pact 接口（已交 PACT-UI，界面分支已并入）。
- aa38c5fcf 第二批：存档 v10→v11、认旧编号的地方改成契约。
- 2fd1d320b 第三批：修 1 条静态警告、契约局读档续局拿回合成难度（快照里的级数整回 int）、四份旧期望测试改成铜板语义。
- 自测：全量分三份并行（tests/run、tests/ui、其余），共 71337 项断言；失败项修后复跑通过。剩 1 项 `221 F5c scrap_launcher 没英文` 是 main 原有的，不在本卡范围。静态警告 0，内容一致。
