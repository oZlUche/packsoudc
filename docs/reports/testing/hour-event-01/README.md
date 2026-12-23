# HOUR-EVENT-01 自测证据

- `walk.gd` / `walk-output.txt`：沙漏图上把四则事件挂到出生点旁的事件点，按事件屏的拼法打印标题、正文、选项（中英文）和灰掉原因，再逐个选项各选一次，记下体力、金钱、行动点、获得 / 失去和结果句。
- `tests.txt`：`bash tools/test.sh --related test_hour_events test_events_303 test_event_book_232 test_event_constructs test_fonts_168 test_event_layer` 的完整输出（1388 项通过，非预期 ERROR 0，EXIT 0）。
- 静态警告：`tools/warnings.sh`（等待时间放宽到 25 秒的临时副本）共 0 条。
