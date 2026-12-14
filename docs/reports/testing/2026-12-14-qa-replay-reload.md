# 2026-12-14 · 铸牌重复提交与跨读档引用

[QA-Enchant-Replay](../../collaboration/qa/已复测/QA-Enchant-Replay.md) 在 [#1351](https://github.com/oZlUche/packsoudc/pull/1351) 分支通过。基线 main `415bffb94`，修复 `de37b458c`，实测 `639709c8e`。修复直接父提交为 `eea0bff35`。本轮仅核显式来源，未合并修复。紫档分支仍为蓝档 `8570552b8`，沿用 [#1349 证据](2026-12-14-qa-use-preview.md)。

## 同编号旧引用

Godot 4.7.1 stable a13da4feb，Linux。隔离 HOME，用临时 SceneTree 探针运行 `godot --headless -s <探针> -- own`，两版均退出 0。[逐步记录](evidence/2026-12-14-qa-replay-reload/observations.txt)中 snapshot 依次记轮次、双方余额、待买、待卖、是否持牌、是否同一实例、19 和 24 是否附魔。

1. 自由模式标准装备，种子 1，出生 6 到商店 17，测试钱包 1000。背包放匕首 19、铸牌 23（匕首、鹿角、匕首）、匕首 24。保存牌的旧对象引用，离店存盘退出，继续并走 17 → 6 → 17。
2. 取当前棋盘 b 及当前对象 b.get_item(23)。确认编号相同、对象不同。记录 RunSave.to_text，直接调用 InventoryService.enchant(旧对象, b, b, 24)，比对存档文本。
3. 用当前对象向 19 提交，再向 24 提交。再次存盘退出、继续、重访。预期仅当前对象首次生效，读档后只有 19 附魔。

| 实测 | 旧对象提交 | 当前对象首次 / 重复 | 第二次重访 |
|---|---|---|---|
| main | 成功，误摘当前牌，存档文本变化 | 成功 / 成功 | 两件都有附魔 |
| 修复分支 | 拒绝，当前牌仍在，存档文本相同 | 成功 / 拒绝 | 仅 19 附魔 |

两版两次重访均为 1000 / 133、空订单，最后均无铸牌。旧引用由探针保留，玩家界面可达性未确认。归入同一历史服务缺陷。

## 原场景与边界

按[旧证据](evidence/2026-12-14-qa-use-preview/replay.txt)在修复分支重跑 own、token、knife，退出 0。自有物一次成功，重交失败，存读后 24 无附魔。卖牌或卖刀再取回未付，绕过界面直接调服务时，首次仍能写入，第二次均拒绝。卖牌组重访 19 有附魔、23 在店，卖刀组自有牌已消耗、19 在店无附魔，钱包均 1003。该服务没有交易上下文，商店玩家路径仍依赖 [#1345](https://github.com/oZlUche/packsoudc/pull/1345)，不能据本单解除未集成版本的交易限制。

## 检查

[定向运行](evidence/2026-12-14-qa-replay-reload/related.txt)用 `bash tools/test.sh --related test_qa_enchant_replay test_forge_175`，26 + 131 项通过，跳过、缺口、脚本错误与非预期错误均 0，退出 0。初次误用双参数 --focus 退出 2，未执行测试。错源、同编号替身和地面重复提交为预期拒绝。退出资源清理沿用 [QA-Blue-Exit](../../collaboration/qa/未解决区/QA-Blue-Exit.md) 分类。未重跑全量，[Claude 简报](https://github.com/oZlUche/packsoudc/blob/639709c8e/docs/collaboration/推进/2026-12-14-claude-QA-Enchant-Replay.md)记录全量因 bake.gd 静态警告退出 1，另见 #1346。组合分支、真人、实机待验。
