# MAP04-E 自测证据

- `walk.gd` / `walk-output.txt`：矿井图上把三则事件挂到出生点旁的事件点，按事件屏的拼法打印标题、正文、选项（中英文）和灰掉原因，再逐个选项各选一次，记下体力、金钱、行动点、获得和结果句（塌巷道第二项的结果句后来改成不点名木头的写法，输出里已同步）。
- `tests.txt`：`bash tools/test.sh --related test_map04_events test_events_303 test_event_book_232 test_event_constructs test_fonts_168 test_map04_sunken_mine` 的完整输出（694 项通过，非预期 ERROR 0，EXIT 0）。
- 静态警告：只有 1 条，在 MAP04-A 的 `tests/map/test_map04_sunken_mine.gd:23`（INTEGER_DIVISION），不是本卡的文件，已转告。
