# Q41 神坛失火 · 改信回调与补选

核至 #2884 8ea485d02。[原卡第 4 项](../../collaboration/推进/主线交接.md#q41-shrine-fire)要求先核改信提交。未接入失火玩法，未修改公共服务。

## 复现方法

把[探针](2026-12-22-q41-shrine-boundary.gd.txt)放入断网副本 tests/run/test_q41_shrine_fire_boundary.gd。游戏源码与 #2882 一致。Godot 4.7.1 stable 独立用户目录，导入后运行 `godot --headless --script res://tests/run_tests.gd -- test_q41_shrine_fire_boundary`。[退出 0，13 项断言](2026-12-22-q41-shrine-boundary.log)验证复现与对照。

用万神院测试开局夹具，魔法废墟种子 51，设置到访、60 声望及 25 点委托完成，解锁日神和自然神。奉自然神，旧牌取一张 god_nature_decay，先保存。调用 AltarModule.convert_faith 改奉日神，在 faith_changed 同步回调里用 RunSave.write 另存。外层完成后以不存在的父目录测试拒写，最后恢复正常写入。三份存档各读两次，结果一致。

| 观察点 | 主神 | 已改信 | 旧牌 | 待补选 |
|---|---|---|---:|---:|
| 原档及拒写后磁盘 | nature | 否 | 1 | 0 |
| 回调档 | sun | 否 | 1 | 0 |
| 拒写后内存、正常提交后读回 | sun | 是 | 0 | 1 |

另取原档副本，在改奉日神的回调里仅回入一次改奉自然神。内外两次调用都返回成功，最后为 nature，已改信、旧牌 0、待补选 1。原改信函数先调用 RunState.select_faith，同步通知后才登记次数和调用 LevelModule.convert_faith，单纯在动作返回后保存不能保护这个窗口。

拒写为预期负例，未见工具异常。同步保存和二次改信由探针主动触发，未证明日常操作自然触发。未手造失火点，未验正式三路、物资、回营或神坛回归。需要原服务提供统一提交结果，回调只能观察完整前态或后态，失败不得变更神牌、补选、次数和事件选择权。
