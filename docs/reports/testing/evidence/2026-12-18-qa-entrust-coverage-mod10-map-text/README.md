# qa-295 网格文本往返证据

- `original.txt`：把 c986f411a 原版 map_grid_text.gd 放回（只补一个 render_error 变量让新测试能编译）跑新套件：失败 10 / 35，长边、弧、显式 P、出生点四类都复现。
- `suites.txt`：新套件与 8 个相关套件结果，0 失败。
- `mutate.py` / `mutations.txt`：4 个变异全抓到（脚本会 git checkout 被改文件，修复须先提交）。
- `warnings.txt`：tools/warnings.sh 临时副本（sleep 25，未提交），共 0 条。
- `fast.txt`：快速层全量。

命令：`godot --headless --path . --script res://tests/run_tests.gd -- /test_qa_map_text_295.gd`
