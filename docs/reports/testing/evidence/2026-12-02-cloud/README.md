# v10.46 复测方法

在 Godot 4.7.1 已导入的项目根目录执行。以下命令使用新建的独立数据目录。切片启动语言对照使用正式档中文、切片档英文的设置组合。

```bash
qa_root=$(mktemp -d)
export XDG_DATA_HOME="$qa_root/qa-test-run"
export XDG_CACHE_HOME="$qa_root/cache"
export XDG_CONFIG_HOME="$qa_root/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
e=docs/reports/testing/evidence/2026-12-02-cloud
godot --headless --path . --script "$e/slot_recovery.gd"
godot --headless --path . --script "$e/container_hint.gd"
godot --headless --path . --script "$e/save_bench.gd"
godot --headless --path . --script "$e/restart.gd" -- write cash
godot --headless --path . --script "$e/restart.gd" -- read cash
```

正式模式健康对照：另用全新的 `qa-test-*` 数据目录，最后两行分别加 `save`。用于重现中止的 write 调用只退出进程，健康对照先走游戏的保存退出路径。切片语言与恢复对照：再换一个全新专用目录，以游戏生成的设置或有效的版本 1 设置分别将 `user://settings.json` 设为 zh、`user://slice/settings.json` 设为 en，再运行 `-- --profile=slice write save` 及 `-- --profile=slice read save`。先完成写入轮再执行读取轮。

全量门禁用 `GODOT=/path/to/godot bash tools/test.sh`。原生整局用项目的 `tools/perf_probe.gd`，局数 1，软件 OpenGL，细节见报告。布局沿用 [布局检查](https://github.com/oZlUche/packsoudc/blob/d5a61481e1bdaa9a67ee386c099c47af3ad7aa7d/docs/reports/testing/evidence/2026-11-30-ui-fixes/check_layout.gd) 与 [样本生成器](https://github.com/oZlUche/packsoudc/blob/d5a61481e1bdaa9a67ee386c099c47af3ad7aa7d/docs/reports/testing/evidence/2026-11-28-ui-audit/prepare_fixture.py)，在原检查的 medium、large 上加入 small。截图按项目约定保存在云端归档。

[本次测量与校验值](results.json) · [完整报告](../../2026-12-02-v1046-cloud.md)
