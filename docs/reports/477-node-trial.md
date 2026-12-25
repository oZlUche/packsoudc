# 477 试用台：只试一个环节

作者 2026-12-23：「将地图制作器和事件试用场景做出来，以及其他任何有必要的工具，好让测试环节可以直接通过这些独立的部分进行，不需要再跑整局游戏」。

已实施。事件、战斗、精英战斗、搜索点、商店、宝箱、休息区、撤离结算都能直接进。

![试用台](evidence/477/bench.jpg)

## 界面

双击根目录 `试用台.bat`，或在入口页点「试用台」。左边选环节，中间选具体的事件或敌人（双击直接进），右边可写章节、角色、难度、信仰、带什么、金币、体力和种子，空着就按正常规则。按 F1 回来，刚才选的都还在。

进去之后是正式游戏的界面和规则，只省掉前面的路。存档是试用自己的，不碰正式存档；打过的战斗照常进「战斗日志」，能回放。

## 命令行

不开界面跑一个环节，打印每一屏发生了什么：

```
godot --headless --path . --script res://tools/trial.gd -- --kind=event --id=event_clock_vendor --coins=50 --pick=0
godot --headless --path . --script res://tools/trial.gd -- --kind=battle --id=raider --items=shortsword,knife --runs=20
godot --headless --path . --script res://tools/trial.gd -- --kind=search --finds=shortsword,knife/salve --reload
godot --headless --path . --script res://tools/trial.gd -- --kind=search --spot=den
godot --headless --path . --script res://tools/trial.gd -- --list=events
```

| 写法 | 意思 |
|---|---|
| `--kind` | event、battle、elite、search、shop、chest、rest、extract、walk（走图：连着六处搜索点） |
| `--id` | 事件或敌人 id，不写就随机 |
| `--shop` | 配 `--kind=shop`：weigh 论斤、slab 一板一板、guess 猜价，不写是普通商店 |
| `--pick=0,1` | 事件依次选第几项，从 0 数；选不了就挑第一个能选的 |
| `--runs=20` | 种子依次加一，连跑 20 次，最后给输赢合计 |
| `--reload` | 站到点上后先读一次档再走，看存档续玩 |
| `--json` | 每次一行 JSON |

其余键见 `core/run/node_trial.gd` 的 `DEFAULTS`。写错的键会报错，不会悄悄忽略。跑完退出码 0，写错或走不下去退出码 1。

## 测试代码

```gdscript
var f := NodeTrial.new_flow("user://my_test")
t.eq(NodeTrial.enter(f, {"kind": "event", "id": "event_clock_vendor", "coins": 50}), "", "进得去")
f.choose_event(0)
NodeTrial.leave(f)          # 必须调，不调进程退出时会崩
NodeTrial.remove_saves(f)
```

同一个 `f` 可以接着 `enter` 下一个环节，不用重新载入内容。

## 要知道的

- 小地图只有三个点：出生点、要试的点、撤离点。依赖周围地形的内容（传送、相邻点、侵蚀推进）请用[地图制作器](476-map-maker.md)画。
- 猎手默认不来，开局那次选牌默认跳过，要猎手就写 `--hunters=true`。
- 自动走时商店只看货，不买；求饶一律拒绝。

## 测试

全量 941 个套件、123575 项断言，1 项失败，是 main 上原有的 `221 F5c`（废铁发射器缺英文说明）；静态警告 0。

全部事件和全部敌人各进过一次，都进得去、走得完。新套件 `tests/run/test_node_trial.gd`，96 项。

`试用台.bat` 还没在 Windows 上试过。
