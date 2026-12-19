# MOD-513 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 存 | `MapPreset.save(graph, path)` | null → `ERR_INVALID_PARAMETER`；`make_dir_recursive_absolute`（**不看结果**）；`FileAccess.open(WRITE)` 打不开 → `get_open_error()`；直接写整份 `to_dict()` 的 JSON（先截断再写，不经临时文件） |
| 读 | `MapPreset.load_graph(path)` | 文件不在 → push_error「找不到」；`JSON.parse_string`（解析失败时引擎另打一条 Parse JSON failed）；不是字典或没有 `nodes` → push_error「不是一张地图」；否则 `MapGraph.from_dict`（`nodes` 为空也照建） |
| 调用方 | 地图编辑器 `map_editor.gd` 保存 / 载入；`MapSource._resolve_preset` 载入后跑 `validate_common` | 只读核过 |
| 本卡 | `core/run/mod_513/` `Mod513PresetFile` + 子进程 `tools/mod_513_probe.gd` | 每个样例起一个子进程，在系统临时目录下的隔离目录里存、读、校验，用完删；父进程收结果行与引擎错误行，与本卡手写的期望比 |
