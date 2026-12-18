# qa-2050 教程奖励证据

- `suites.txt`：新套件与相关 19 个套件结果（均 0 失败）。
- `mutate.py` / `mutations.txt`：11 个变异（020027ee8 起加「补领不管带回抵扣」），逐个回退修复点后跑 `test_qa_tutorial_claim`，11/11 被抓到。脚本会 `git checkout` 被改文件，修复须先提交。
- `warnings.txt`：`tools/warnings.sh`（临时副本把 sleep 3 改 25，未提交），共 0 条。
- `fast.txt`：快速层全量结果（见文件内 EXIT）。

命令：`godot --headless --path . --script res://tests/run_tests.gd -- /test_qa_tutorial_claim.gd`
