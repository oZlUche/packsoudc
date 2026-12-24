# TRACE-01 修好了就一直在：走查

`walk.gd` 复制到 `tools/` 下用 `xvfb-run godot -s` 运行（参数：存图目录、可选 `en`）。中英各一遍，大字档。

| 图 | 看什么 |
|---|---|
| 1-broken / 2-handed-in | 坏着的通风井：选项写着现在交什么、还差什么；结果页写着还差什么 |
| 3-last / 4-mended | 交齐，接着弹修好的那一则 |
| 4b-longest | 最长的一行：几种木料混着交，加上还差的铁钉桶 |
| 5-free_mode | 废墟：出生点附近多一条铺着桥板的路，图例多一行「木桥」 |
| 6-clockwork_hourglass | 沙漏：图例「报时钟」，倒计时多 2 点 |
| 7、8-thunder_ridge | 山径：上了一层，顶栏露出「放绳梯」；放下以后脚下三条路都能往回走 |
| 9-sunken_mine | 矿井：最深的那处休息点旁边画着井架 |
| 10-frozen_ford | 渡口：出生点旁边的灯塔 |
| 11-tangled_wood | 林海：「？」点和事件点下面写着是什么 |
| 12-plaque | 陈列室的木牌（英文那张侧栏仍是中文，是走查脚本先搭好界面再换语言，不是游戏问题） |

自测：`tests/run/test_trace_01.gd`、`tests/ui/test_trace_01_ui.gd`。山径用固定地图 `ridge_one_way`，其余用各主图的固定种子。
