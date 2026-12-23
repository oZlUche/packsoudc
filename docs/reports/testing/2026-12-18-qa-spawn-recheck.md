# MOD-07 选点后搜索开关 · P1 独立复测

**通过，待主线合回。** [#2016](https://github.com/oZlUche/packsoudc/pull/2016) fix-04，`fix/QA-Entrust-Coverage-MOD07-Spawn-Search-r1` → `collab/mod-07-run-r1`。基线 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `c1a17b51e241e810627debeaeb3d0ee30341a60b`，代码 58ac2f63f，测试 8a1f9c3f3，实测头 `959641e4935f5b187723b5c4df8bec59e7035d14`。原问题与修前独立对照见 [#2007](2026-12-18-qa-map-spawn-clock.md)。仅验[原单 P1](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#map-ruling-2007)。

## 结果

种子 7，map.search 开、关两组。free_mode 选 3 看 6、10。clockwork_hourglass 选 3 看 31、1、5，选 31 看 3、29、33。

- 独立重跑候选专测，1 套件 131 项通过，跳过 0，套件报告未覆盖 0。修复方修前 36 项失败、快速档和其他自测仅作参考。
- 复用原先 live 和 map 两支探针，分别新局与 RunState 字典恢复。每支 16 条路线均从出生点逐边走到，无定位补走。关项 8 点均为 junction，命令空，抵达及另局直接 handle 无会话。开启均为 search，可建会话。两端对侧目标均有路径。此处使用 RunState，不含画面交互。
- GameFlow 正式开局和两轮 save / continue_run 后，对 8 个目标分别开关共 32 组。定位至相邻点，实际走最后一边。关项 16 组均无搜索命令、无会话，抵达前后及再调用 handle 时随机流、搜索次数、搜索记账、地面和背包件数一致。开项 16 组均有搜索命令、能建会话。未把定位计为全程实走。
- 实际跨版存读。用原版关搜索，选 3，分别在 3、6、10 存档，后两档已建会话。修复版连续两轮续玩，位置保留，6 和 10 均无命令、无会话。另两档在 6 或 10 各抽一次未拾取，续玩两轮后补查待拾取，再全拿、保存、续玩。6 号 spiked_club / oak_log 和 10 号 mage_staff / boneiron_club 各自 UID 1、2 从待拾取进入背包或地面，分别仍各一件。没有再开搜索或重复发物。

## 执行记录

Godot 4.7.1.stable.official.a13da4feb，隔离工程与测试档。[脚本和原始日志](evidence/2026-12-18-qa-spawn-recheck/) 中脚本去掉 .txt 放在对应副本根目录。每组新建 h，跨版同组沿用 h，先旧后新。

```bash
h=$(mktemp -d)
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
timeout 135 godot --path "$copy" --headless --import
timeout 135 godot --path "$copy" --headless -s res://tests/run_tests.gd -- test_qa_mod07_spawn
timeout 135 godot --path "$copy" --headless -s "res://$probe.gd"
```

| 探针或步骤 | 日志 | 退出码 |
|---|---|---|
| 候选导入、专测 | 导入正常，专测 fixsuite | 0、0 |
| live、map | fixlive、fixmap | 0、0 |
| verify16 | verify16，前 8 组完整输出后测试档未解锁双向图，探针未处理开局拒绝而报错，超时 | 124 |
| both16 | 测试档授予 main:clockwork_hourglass，补齐双向图 24 组，失败 0 | 0 |
| cross16 | 原版加 `-- make` 写 old16，候选不带参数写 cross16 | 0、0 |
| loot16、take16 | 原版 loot16 加 `-- make` 写 oldloot16，候选 loot16 写 backloot16，追加 take16 核待拾取及全拿写 loot16 | 0、0、0 |

verify16 仅采用锁图前已输出的 free_mode 逐条记录，未将该进程记为通过。章节拒绝符合前置条件，探针错误已由补测覆盖。原始退出日志保留 ObjectDB 与资源未释放信息，未定位归因。未测图形、真人、实机、撤离入库、全阶段回归和其他候选合流。P2 关门提醒另排。
