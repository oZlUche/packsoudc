# MOD-647 种子 7 退出复核

复跑日期 2026-12-23。工具同一版本 `5ec209e0d`（交件版），之后修正版 `(本提交)`。表格内容逐字节对照已提交的 seed_7.md / seed_23.md。

## 同一版本复跑

| 运行 | 退出码 | 表与已交一致 | 对不上的行 |
|---|---|---|---|
| 种子 7 第 1 次 | 134 | 是 | 0 |
| 种子 7 第 2 次 | 134 | 是 | 0 |
| 种子 7 第 3 次 | 134 | 是 | 0 |
| 种子 23 | 0 | 是 | 0 |

种子 7 第 1 次的收尾日志（去掉表格行与章节标题，全文如下）：

```
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org
对不上的行：0
（进程收到 SIGABRT，shell 报 Aborted，退出码 134；引擎的泄漏统计没来得及打印）
```

种子 23 的收尾日志：

```
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org
对不上的行：0
WARNING: 11296 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2536)
ERROR: 4869 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

## 拆开定位（种子 7，每次只跑一个场景再退出）

| 只跑 | 退出码 |
|---|---|
| 只开局 | 0 |
| A 包对照 | 0 |
| B 同类两份先后吃（中间真走 1 步） | 134 |
| C 翻倍取得前后 | 0 |
| D 轴层数 | 0 |
| E 到期（真走图） | 134 |
| F 预览不消耗 | 0 |
| G 拒绝不吞件 | 0 |
| 只真走 1 步 | 134 |
| 走进战斗点、停在战前（不开打） | 0 |
| 走进战斗点并开打 | 134 |
| 开打后在退出前调 `BattleTraceWriter.flush()` | 0 |

种子 7 开局第一步走到的点是战斗点（节点 2）。驱动替玩家开打以后，宿主把这场的战斗存档交给工作线程去写（`BattleTraceWriter.write` → `WorkerThreadPool.add_task`）。工具紧接着 `quit()`，引擎收尾时这件任务还挂着，于是在锁上崩溃（gdb 栈顶 `pthread_mutex_lock`，SIGSEGV 后转 SIGABRT）。种子 23 的第一步没有碰上开打，所以正常退出。测试套件退出前会等存档写完，所以退出码 0。

**结论：是工具退出的问题，不是计算差异。** 三次退出码 134 的表都和已交的逐字节一致，对不上的行都是 0。

## 修正后

工具在 `quit()` 前加一行 `BattleTraceWriter.flush()`（宿主自带的「等手上那一份写完」）。

| 运行 | 退出码 | 表与已交一致 |
|---|---|---|
| 种子 7 | 0 | 是 |
| 种子 23 | 0 | 是 |

种子 7 修正后的收尾日志：

```
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org
对不上的行：0
WARNING: 11419 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2536)
ERROR: 4809 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```
