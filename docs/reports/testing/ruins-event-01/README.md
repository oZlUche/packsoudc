# RUINS-EVENT-01 自测证据

- `walk.gd` / `walk-output.txt`：废墟图上把三则事件挂到出生点旁的事件点，按事件屏的拼法打印标题、正文、选项（中英文）和灰掉原因，再逐个选项各选一次，记下体力、金钱、行动点、获得和结果句（走查后把「深洞边的桶」第一项结果句改成「用油布包得好好的」，输出里已同步）。
- `tests.txt`：`bash tools/test.sh --related test_ruins_events test_events_303 test_event_book_232 test_event_constructs test_fonts_168` 的完整输出（921 项通过，非预期 ERROR 0，EXIT 0）。另跑过含 test_hour_events、test_map03_events 的 7 套件 1581 项，断言全过。
- 静态警告：`tools/warnings.sh`（等待放宽到 25 秒的临时副本）共 0 条。
