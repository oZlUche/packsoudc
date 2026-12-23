# QA-Action-Menu · L1-16 窄版面夹具 · 证据

- `results.txt`：修前原夹具图形大字号失败 1 项（取不到「行动」）；修后图形与无头都 78 项通过；去掉「建场后设窗口」的变异 6 项失败（有效宽 1422 的前提断言先报）；截图工具各组的视口与判窄。
- 截图：`zh_large_1_prebattle.jpg` / `en_large_1_prebattle.jpg`（大字号收进「行动 3/3」、逃跑常驻），`zh_medium_1_prebattle.jpg`（中字号分列）。
- `warnings.txt`：只剩基线 3 条 bake.gd。

命令：`PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /test_p07_encounter_actions_flow.gd`
