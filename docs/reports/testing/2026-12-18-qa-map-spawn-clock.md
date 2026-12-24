# QA-Entrust-Coverage · 选点后搜索与关门提醒

2026-12-18，承接 [#2002](https://github.com/oZlUche/packsoudc/pull/2002) 的[两项观察](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-2002)。两项在 MOD-06 已存在。前者违反关闭搜索的过路约定，后者需要主线确认提醒时机。没有修复候选或阶段放行。

| PR | 目标分支 | 实测 SHA | 探针 |
|---|---|---|---|
| #1790 | collab/mod-06-map-r1 | b858c92e951c3484fa54a5bf9a73ae5c5ad6bda8 | live、map、clock |
| #1825 | collab/mod-07-run-r1 | c1a17b51e241e810627debeaeb3d0ee30341a60b | 同上及 flowqa、routeqa |
| #1999 | collab/mod-121-search-resume-r1 | f7d8a5df37cff9a62cc1279199469f911b526db6 | live、map |
| #2000 | collab/mod-126-budget-clock-r1 | d1a7033f3ba919cd98c2a0d66f85938dfdcac6a3 | live、map、clock |

#1999 相对移交引用的 f4341d85d 已更新续搜实现、测试及记录，取新头。只测各 SHA 共用接口，未把四个分支合到一起。

## 1 · 选点后关项失效（P1）

用 Mod06Run.start，种子 7，map.search 分别 false、true。预期关项可通行、无搜索命令、抵达与直接处理均不抽池。live 使用新局，map 在 pick_spawn 后经 RunState.to_dict/from_dict 恢复，分别按日志路线逐步 step_to，再查 current_search 并调用 search()。另起局定位目标再 events.handle 直调。命令取 Mod06Actions.row，非屏幕截图。

- free_mode 选 3 前，6、10 为 spawn。选后两点均变 search。关项仍列 search，风险为 0。3→4→5→6 取得 steel_axe、oak_log，3→2→1→11→10 取得 magic_staff、bonesplit_claw。开项对照风险 0.1，可搜。
- clockwork_hourglass 从 3 出发看 31、1、5，从 31 出发看 3、29、33。未选入口和同侧撤离点都变 search。对侧 29、33 或 1、5 仍有图路径，未实际逐个撤离。四版各自关闭时 8/8 目标完整走到，新局 8/8 有物品，裸恢复 7/8 有物品。恢复后 5 号首次返回空数组，存在会话，不能算关项成功。开启对照新局和裸恢复均为 7/8 有物品。直调结果见各日志。裸恢复关闭时命令行数据与恢复前不全相等，不据此判断正式存档丢配置。
- #1825 再用 GameFlow 保存设置、begin、pick_spawn、save，分别当局和 continue_run。flowqa 直接连走在 4 或 2 后被拒，未解决途中交互，不能证明全程。routeqa 过滤战斗等点后无合适路径，故用 travel.start_at 定位 5 或 11，仅最后一边经 GameFlow.step_to。关项当局和续玩均成功到达并能从会话搜出 spiked_club、oak_log 或 mage_staff、boneiron_club。开项亦可搜。确认正式入口条件下有实际产出，未证明全程玩家操作或撤离入库。
- 建议在 demote_entries 和双端重标后重新应用关闭策略，覆盖直接交互及续玩。未发现本轮证据可证明存档损坏或物品复制。

## 2 · 跨过门槛的提醒（P2，待裁定）

free_mode 种子 7 选首入口，60 步，22 号门槛 30。先原地耗 28，剩 32 且门开。移动组临时设置首边 action_cost 为 2 或 4，step_to(2) 实扣后还原。原地组用 travel.wait 加 waited 信号。监听 notice 和 phase_changed，读档后再走一步，耗至零后追加一步耗时。

| 三版共同结果 | 关门 | 提醒数 | 恢复再走 | time_out 次数 |
|---|---|---|---|---|
| 移动或原地 32→30 | 是 | 1 | 29，仍关，无重播 | 1 |
| 移动或原地 32→28 | 是 | 0 | 27，仍关，无补播 | 1 |

三版开局关闭 map.countdown 后模块为空，耗 100 仍在图上。运行中请求暂停仅 #1825 接受，耗 2/4 后保持 32、门开、无提醒，恢复后再耗 70 仍在图上。#1790、#2000 返回 false，模块继续工作，未当作暂停通过。#2000 现有测试以跨过不提醒为预期。请主 Codex 裁定是否按首次开转关提醒一次，保留原关闭规则与读档防重。未验证自然负重组合或最终结算物品明细。

## 环境与证据

Godot 4.7.1.stable.official.a13da4feb，隔离副本，每次独立 HOME 和 XDG 数据、配置、缓存目录。[探针与日志](2026-12-18-qa-map-spawn-clock-evidence/) 按表中编号和探针名对应，flowqa 对应 flow，routeqa 对应 route。将脚本去掉 .txt 放到副本根目录。四次导入和 13 次探针进程退出码均为 0，无跳过或超时。探针输出观测值，退出码不代表规则通过。

```bash
h=$(mktemp -d)
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
timeout 135 godot --path "$copy" --headless --import
timeout 135 godot --path "$copy" --headless -s "res://$probe.gd"
```

日志尾部有 ObjectDB 泄漏警告及资源未释放错误，保留为退出清理现象，未定位归因。连走被拒和暂停请求返回 false 分列如上。仅无头定向验证，未跑阶段回归、图形走查、真人或实机。
