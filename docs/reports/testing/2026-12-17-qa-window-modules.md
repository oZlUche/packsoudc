# MOD-02 与共用送键复测、四组模块退出对照

检验基线 `c9d6cf186`，Linux Godot `4.7.1.stable.official.a13da4feb`。六份隔离副本均无头导入成功，退出 0，各进程独立 HOME。图形使用 Xvfb 1920×1200、gl_compatibility、Dummy 音频和大字号，V-Sync 不可切换提示单列。[命令输出摘录](evidence/2026-12-17-qa-window-modules/results.txt)。除明列的工具误用和负例外，下述已通过套件均退出 0、跳过 0、框架未覆盖 0。重复对照不累计。

## QA-Trial-Viewport

**[MOD-02 #1805](https://github.com/oZlUche/packsoudc/pull/1805) 两入口独立通过。** 基线 e5b4731a2，代码 7fa224bf7，检验头 dd73e2f46。除证据与记录外只改测试及回放，局部恢复仅在无头退化时执行。对照[修复前记录](2026-12-17-qa-module-input.md)。

- `godot --headless -s res://tests/run_tests.gd -- test_p07_bag_plan`，图形改用上述渲染与音频参数。各 3 套 1327 项，含中英文按键、焦点和 A2。回放 `godot --headless -s res://tools/p07/p07_bag_plan.gd -- --replay --lang=zh`，图形改英文加 --size=1280x1000，各 24 步零差异。上述运行均无变换错误。
- [观察与负例脚本](evidence/2026-12-17-qa-window-modules/check.py.txt) 在 g1805 副本外运行。筛选 test_qa_trace 和以 trace.gd 替代回放入口，无头分别通过 1258 项和 24 步，8、4 次实际送键均为 1180×740、行列式 1。仅在副本禁用恢复，改用 test_qa_negative 和 negative.gd，分别失败 4/1258 项和 2/24 步，退出 1，重现 8、4 条 det == 0。原断言与按下、释放均保留。

**[共用辅助 #1808](https://github.com/oZlUche/packsoudc/pull/1808) 独立通过。** 起点 c9d6cf186，固定提交 3626579e9，检验头 de65ac5cb。仅新增开发验证文件、UID 和记录。未迁移旧窗口。按上面相同运行方式筛选 test_headless_window，无头 19 项、图形 13 项，覆盖未恢复时拒绝输入、有效窄窗保持、无效窗口、焦点与关闭重开。以 `-s res://tools/headless_window_replay.gd -- --replay` 跑两环境，各 7 步零差异，无变换错误。

- 另用 [监听副本](evidence/2026-12-17-qa-window-modules/listener.gd.txt) 作为 -s 入口，无头 1×1 恢复到 1180×740，图形保持原尺寸。缩至 512×360 后未放大或移位。两边子节点 _input 均收到 Tab、确认的按下与释放共四个动作，按钮触发一次，释放窗口后拒绝送键。
- 工具问题单列。最初两次样例漏传 --replay，均输出用法、退出 1，补参后通过。[首版观察](evidence/2026-12-17-qa-window-modules/focus.gd.txt) 监听 window_input 没有捕获 push_input，虽按钮命中仍退出 1，改用子节点后验证如上。图形监听脚本立即退出时有 4 个对象、2 个资源残留，quit 前多等待两个 process_frame 后消失。原候选套件及样例未见该残留。

## QA-Entrust-Coverage

四个候选的原测试和 core 与主线记录的代码版一致。仅在隔离测试副本中记录临时局弱引用，原断言执行后第 3 帧统计存活引用，清理组再调用 dispose()，第 5 帧读取 Performance.OBJECT_COUNT。每组在同一进程连跑两轮，比对轮末对象数。这个指标与进程退出时的 ObjectDB 残留数分开记录。

| 候选头与代码 | 观察组两轮 | 清理组两轮 | 每组断言 |
|---|---:|---:|---:|
| [MOD-03 #1793](https://github.com/oZlUche/packsoudc/pull/1793) b3ff89499 / ef8196881 | 20049 → 33814 | 2574 → 2574 | 48 |
| [MOD-09 #1800](https://github.com/oZlUche/packsoudc/pull/1800) 970720c8b / 105653463 | 28010 → 49890 | 2470 → 2470 | 116 |
| [MOD-12 #1802](https://github.com/oZlUche/packsoudc/pull/1802) 489ee7e8a / 6f7a010e6 | 45504 → 83802 | 2610 → 2610 | 160 |
| [MOD-06 #1790](https://github.com/oZlUche/packsoudc/pull/1790) b858c92e9 / 3510e8195 | 45096 → 84050 | 2469 → 2469 | 1188 |

- MOD-03 仅选 test_mod03_faith，22 次记录中 20 个引用在检查点仍有效，原第 54、67、76、105 行。MOD-09 仅选 test_mod_09_progress，第 21 行 8 个引用均有效。两组清理后均未见退出错误。
- MOD-12 仅选 test_mod_12_encounter。第一组只释放 12 个存活引用，22983 → 38759，仍报 4829 份资源。追加第 115、203 行两组对照局和第 254 行旧档读回，15 个引用一并释放后结果见表，无退出错误。两组均保留原来的 80 项每轮。
- MOD-06 同时选 test_mod_06_policy 和 test_mod_06_switches。观察组记录 7 个引用，清理组还覆盖 run_scene 的 72 个基准局和 68 个候选局，首轮方案 11194 → 16309，退出仍有 ObjectDB 13943、资源 3711。再将 policy 第 164 行内联开局保留到断言完成后释放，policy 单独两轮均 2453，134 项，无退出错误。最终筛选 test_qa_line164 test_qa_exit_mod_06_switches，148 个引用纳入收尾，合跑见表，无退出错误（combined.log）。

### 对照复现与范围

在临时目录以 g1793、g1790、g1800、g1802 放置四个交件头的隔离副本。依次运行 [repeat.py](evidence/2026-12-17-qa-window-modules/repeat.py.txt) 和 [observe.py](evidence/2026-12-17-qa-window-modules/observe.py.txt)。用 `godot --headless --path g编号 -s 绝对路径/loop编号.gd -- test_qa_exit_`，QA_CLEAN 设为 0 观察、1 释放，日志 exit 后四位是 PR 号，末位对应开关。MOD-06 在释放组前执行 [more.py](evidence/2026-12-17-qa-window-modules/more.py.txt) 增补矩阵，后续用 [policy.py](evidence/2026-12-17-qa-window-modules/policy.py.txt) 生成 test_qa_line164。MOD-12 再执行 [extra.py](evidence/2026-12-17-qa-window-modules/extra.py.txt) 做增补对照。仅测试副本调整，未修改候选。

上述数据定位测试收尾，未证明正式游戏长局增长或候选已修复。未重跑 MOD-03 其他旧套件、MOD-06 制表、MOD-09 移植及 MOD-12 另一借包宿主。MOD-04 #1804 仍为认领 323a0d3a9，配置迁移和存档待交件。P05-7 #1601 仍为 360af4397，未收到新最终候选。未跑全量、真人或实机，不作阶段放行。
