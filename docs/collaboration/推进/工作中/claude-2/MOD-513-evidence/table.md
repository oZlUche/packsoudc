
# MOD-513 预设地图文件的保存失败与载入判定

每个样例在独立子进程里跑，隔离目录在系统临时目录下（表里路径换成 `<隔离>`）。

| 样例 | 写入 | 文件在 | 旧文件原样 | 建图 | 节点 | 公共校验 | 读回是 | 引擎错误 | 一致 |
|---|---|---|---|---|---:|---|---|---|---|
| 新建多层目录 | OK | 是 | — | 是 | 3 | 通过 | core | — | 是 |
| 目录位置被文件占用 | Can't open file | 否 | 是 | 否 | — | — | — | MapPreset: 找不到预设地图 <隔离>/blocker/preset.json | 是 |
| 目标路径是目录 | Can't open file | 否 | 是 | 否 | — | — | — | MapPreset: 找不到预设地图 <隔离>/preset.json | 是 |
| 空引用 | Invalid parameter | 否 | — | 否 | — | — | — | MapPreset: 找不到预设地图 <隔离>/preset.json | 是 |
| 空图对象 | OK | 是 | — | 是 | 0 | nodes | — | — | 是 |
| 缺文件 | （不写） | 否 | — | 否 | — | — | — | MapPreset: 找不到预设地图 <隔离>/preset.json | 是 |
| 截断文本 | （不写） | 是 | — | 否 | — | — | — | Parse JSON failed. Error at line 35: Expected value, got 'EOF'；MapPreset: <隔离>/preset.json 不是一张地图（要一个带 nodes 的 JSON 对象） | 是 |
| 数组根 | （不写） | 是 | — | 否 | — | — | — | MapPreset: <隔离>/preset.json 不是一张地图（要一个带 nodes 的 JSON 对象） | 是 |
| 缺 nodes | （不写） | 是 | — | 否 | — | — | — | MapPreset: <隔离>/preset.json 不是一张地图（要一个带 nodes 的 JSON 对象） | 是 |
| 空 nodes | （不写） | 是 | — | 是 | 0 | nodes | — | — | 是 |
| 正常图覆盖读回 | OK | 是 | — | 是 | 3 | 通过 | elite | — | 是 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对照 一致
