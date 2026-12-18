# 同步两战记录、关门提醒与战后退出

2026-12-18 · [原单与分项状态](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-2067) · [脚本与日志](evidence/2026-12-18-qa-close-battle-id/)。Godot 4.7.1.stable.official.a13da4feb，Linux 无头，隔离工程及存档。

## MOD-175 · 自然路径漏记精英战

对照 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c26bccbeba6293a0fb0361b7a7066acdd4849a8a` 和 [#2064](https://github.com/oZlUche/packsoudc/pull/2064) `4cd57a11b8fc935e3b44c83dd9997a4faa9fb4f9`。候选另存 Mod175Desk 序号、收据，仅验证去重能力。原 GameFlow 写点仍在。每组从开局到保存后重启两次，每次重新加载再保存。

free_mode，测试档解锁进阶三，标准装具，FlowSupport 生命 10000，种子 5。选 2，逐步走 12→13→4→5→6→16→26→34。按原测试辅助逐屏结算，事件选第一项。没有移动猎手、定位玩家或手调第二战。34 号实际挂起进点，先猎手后精英。按 travel.history.size() 计为 9，含出生点。

| 对照 | 两版实测 | #2064 另存账本 |
|---|---|---|
| 连续走 12、13 | 2 胜、回放和统计各 2，35 金币 | 2 个序号和收据 |
| 上述第二场原结果人工重报一次 | 仍各 2、35 金币、13 件，胜数从 2 变 3，重启保留 | 仍 2，重报不再结算 |
| 34 号两战，battle_trace 关 / 开 | 均为 5 胜、回放和统计各 4，重启仍缺精英 | 均为 5 个序号和收据 |
| 神罚秒杀单列 | 赋予神罚牌后正式使用一次，原胜数 1、12 金币，回放和统计各 0 | 1 个 smite 序号，未增加奖励 |

关闭追踪时旧键尾段为空。开启时两战尾段同为本局 ID 加种子 2087931894。回放与统计文件均只有 12 普通、13 精英、4 普通、34 猎手。补查原版实际钱包和战利品信号，34 号前余额 45、16 件，猎手实增 30、掉落 UID 56/57，精英实增 60、掉落 UID 65，最后 135、19 件。未见少发或重发。人工重报导致胜数多计另留证据，未见正常路线自然重报。秒杀未配魔晶石，未验其耗用。

建议将每场稳定序号与原局档同次保存，重报复用原序号。正式接线还需验证 5 场均进统计和回放、不重复增加胜数，以及中断重试。当前不能据候选账本或开发自测放行。

## MOD-07 · P2 独立通过

原目标 #1825 `15489e4e17ec6a8eca4ceb48d1b72c7e7f57ee63` 对照 [#2056](https://github.com/oZlUche/packsoudc/pull/2056) `0cc41ac0ee6847cd605d15f42dd2819098c8513b`，代码 e6b26ede4。free_mode 种子 7 选 3，60 步、22 号门槛 30。clock 探针设首边费用并实际移动，等待用 wait 与 waited。edge56 另做暂停耗 5 再恢复、行动前两轮 JSON 存读、同一步额外发 stepped、未结束时再存读两轮走一步。

- 32→30 首次均提醒一次，人工重复通知原版累计 2 次，修后仍 1 次。
- 32→28 移动与原地均正常关门，原版 0 次，修后 1 次。恢复后不补播。
- 一次耗 32 或 35 至零，原版无提醒，修后 1 次，两版 time_out 均 1 次。暂停时不扣倒计时，恢复可提醒。关闭模块耗 100 仍在图上。
- 两版探针均退出 0，候选专测 94 项通过，退出 0，跳过 0。待主线合回，未合并任何修复候选。

## MOD-166 与执行边界

[#2053](https://github.com/oZlUche/packsoudc/pull/2053) `20f3d58dc3b0900dbe3dd5b9af5362065ba6b894`。原战斗探针 frames clean 完成两轮读档后退出 134。mod_166_replay_source 输出表后 134。mod_166_readback 按 write、read、continue、read 分进程执行，退出 134、0、134、0；读回 1、2 场，可比项无差异，统计摘要读前后相同，时间、章节及部分增益定义缺失。沿 MOD-152 保留，尚未判同因。

```bash
ulimit -c 0
h=$(mktemp -d)
export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache"
timeout 135 godot --path "$copy" --headless -s "res://$probe.gd" -- "$@"
```

探针去掉 .txt 放在副本根目录。每组独立 h，组内读写沿用。原测试入口 tests/run_tests 参数分别为 test_qa_mod07_close_notice、test_mod_175_battle_identity。后者 60 项通过、跳过 0、退出 0。multi 参数首项 route / repeat / smite，第二项 off，route 另跑 on，第三项 host / candidate，末项 write 后两次 read。pay 使用 route off host write。audit.py 读取各组 hx 开头的隔离目录核文件。MOD-166 两工具在 tools 下，readback 参数带双横线。

- battle.txt 中 24 次独立启动，追踪开启的两次路线写进程完成保存后退出 134，另 22 次退出 0。pay 退出 0。134 尚未归因，不能算全过。
- setup.txt 保留准备失败。复用类缓存缺新类，前两次 MOD-175 专测均退出 1，MOD-166 工具均有脚本错误并退出 134。两副本重新 --import 均退出 0，采用其后 actual 日志。初筛未解锁进阶三未开局，寻路时临时盘不足，退出 134。清理隔离缓存后以独立固定路线重验。资源未释放日志保留，不作玩法结论。
- 未测真人、实机、图形、全阶段、开发候选正式合流及跨版本补发。
