# qa-416 难度机制下拉证据

- `original.txt`：放回 72018fa6c 原版 content_schema.gd 跑新套件：失败 31 / 69，20 次类型错误在 ui/editor/property_form.gd:861（经 1186 的添加按钮），数组不涨。
- `suites.txt`：新套件 49 项 + 17 个相关套件（编辑器、网页编辑器、难度、侵蚀、模块、内容管线等），0 失败。
- `mutate.py` / `mutations.txt`：4 个变异全抓到（脚本会 git checkout 被改文件，修复须先提交）。
- `warnings.txt`：tools/warnings.sh 临时副本（sleep 25，未提交），共 0 条。
- `fast.txt`：快速层全量。

命令：`godot --headless --path . --script res://tests/run_tests.gd -- /test_qa_mechanics_416.gd`
