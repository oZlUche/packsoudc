# 开发版设置中的模块开关

2026-12-17，代码 03add4eab，Linux，Godot 4.7.1，独立用户目录。

## 复现及结果

- 执行 `godot --headless --script res://tests/run_tests.gd -- test_module_settings test_pause_layers_1022 test_dev_gate_186 test_settings_export_1022 test_ui_audit_fixes`。最终 5 套件 246 项断言通过，含面板 45 项。早一轮设置和界面回归 7 套件 414 项通过，覆盖有重叠。
- 强制玩家模式并打开调试标记，设置页无模块入口，也不创建面板。开发模式关闭地图调试显示，仍能看到 16 项及双语说明。未出征时切换追猎并从磁盘读回成功。
- 地图暂停 → 设置 → 模块开关，关闭磨损，磁盘值立即为 false，军功继续运行。重新开启后磁盘值为 true，恢复原磨损实例。连续两次 Esc 依次返回常规设置和暂停菜单。
- Xvfb、Mesa llvmpipe 下运行自由模式，三档字号依次用鼠标点击模块页与 safe。大、中、小分别显示已暂停、运行中、已暂停，运行数依次为 13、14、13，均提示已保存。

## 问题与边界

- 初测地图提示层抢先处理 Esc，已调整设置页优先级，并修正标签键盘焦点，复测通过。
- 预期负向用例使用不存在的目录模拟写入失败，开关回滚并显示失败提示。
- 无头测试退出仍报告资源、ObjectDB、RID 和 PagedAllocator 残留，来源未定位。图形环境不支持切换垂直同步，未阻断点击验证。
- 玩家版使用 DevGate.force_player 模拟，未实测导出包。未做全量回归或逐项鼠标操作全部模块。
- 共享目录未挂载到 /mnt/project-files，本次截图与日志保存在工作区 `/workspace/shared/testing/2026-12-17-module-panel/`，含 panel-{large,medium,small}.png、panelcheck、panelreg、modshotlog。
