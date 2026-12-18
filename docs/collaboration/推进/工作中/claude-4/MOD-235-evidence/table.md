# MOD-235 调用型道具：配对与实际出手链

测试配置：驱动每 1 秒自主一下、效果是调用左边紧挨的那件；被调物自己 0.5 秒一下、打 1 点。跑 3 秒（连带 / 附魔 1 秒），种子 7。计划取原编译，账取原 BattleContext.calls 与出手事件。

| 情形 | 计划 | 按件合计（uid：发动类型次数…） | 调用账（逐次） |
|---|---|---|---|
| 被调在左（耐力 20，被调每次 2） | target（左 1 → 调 1，停自主） | 1：call 3、扣耐力 6；2：auto 3、驱动成功 3 | called called called |
| 换位：驱动在左 | left_empty（左 0 → 调 0） | 3：auto 3、无目标 3；4：auto 6 | no_target:no_callee no_target:no_callee no_target:no_callee |
| 左边不参战 | left_out（左 5 → 调 0） | 6：auto 3、无目标 3 | no_target:no_callee no_target:no_callee no_target:no_callee |
| 同一下两个调用效果 | target（左 7 → 调 7，停自主） | 7：call 3；8：auto 3、驱动成功 3、拒 already_called 3 | called refused:already_called called refused:already_called called refused:already_called |
| 被调每次 8、耐力 20 | target（左 9 → 调 9，停自主） | 9：call 2、扣耐力 16；10：auto 3、驱动成功 2、拒 cost 1 | called called refused:cost |
| 连带来的驱动 | target（左 11 → 调 11，停自主） | 12：chain 1、拒 not_auto 1；13：auto 1 | refused:not_auto |
| 被调出手旁有听出手的件 | target（左 14 → 调 14，停自主） | 14：call 1；15：auto 1、驱动成功 1；16：chain 1 | called |
| 附魔类调用 | target（左 17 → 调 17，停自主） | 18：auto 1、拒 not_auto 1 | refused:not_auto |

被调物停了自主，只在被调时出手；同一下第二个调用效果、连带 / 附魔来的驱动都被原规则拒绝，不扣费。听同侧出手的件在同一串里只响应一次（原 292），听到的是驱动那一下。「连带来的驱动」「附魔类调用」两行：左邻照样被停掉自主，又永远调不成，整场不出手（原 resolve_calls 只看有没有调用效果、不看能不能被自主驱动）。
