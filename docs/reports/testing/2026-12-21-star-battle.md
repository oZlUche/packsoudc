# 云端 05 · 星轨战斗快照和硬撑

基线 main `3e8a5e674b31f769925a2661bfa96c75a016946a`，分支 `codex/cloud-star-battle-05`。按[04 修订效果](../../plans/2026-12-17-astrologer-mutations.md)接续 #2778，主 Codex 负责试摆接线和验收。使用独立 CombatantSpec、BattleContext、ResourcePool 与 DamageResolver，固定短剑标签、直击 100、消耗 5、敌伤 75。试战脚本驱动一轮交锋，未接正式出征、完整 BattleSim 调度、装备编译和存档。

## 体验和验证

在 Godot 4.7.1 中打开 [试摆桌](../../../ui/game/star_trial.tscn) 按 F6，选经尺，首行依次放纱布、磨刀石、纱布，再试战。100 生命扣 75 后硬撑恢复 11.25，随后普通治疗 5。再试战可重新触发。硬撑每战一次，多线重复只取首条有效 BAB，不额外叠加。额外水提高回复比例，额外地按实回量给甲。开场按摆法锁定，战中不再读盘。

断网且清空环境变量的隔离副本执行

```bash
godot --headless --import
godot --headless --script res://tests/run_tests.gd -- star_trial damage_pipeline
```

星轨 120 项（增加 24 项），伤害管线 68 项，合计 188 项通过。覆盖真实扣血、护甲、治疗溢出、持续伤害、免费出手、付费返耐、满四成、低于四成、死亡、下一战重置与战斗日志。伤害管线的 typo_here 和两次嵌套上限警告来自原有负向用例，未观察到其他错误。未做全量回归、人工视觉验收或正式出征验证。

## 云端并行开发

| 模型与独立模块 | 秒 | 输入 / 输出 token | 估算美元 | 首稿审查 |
|---|---:|---:|---:|---|
| [Opus 5.5](2026-12-21-star-battle/claude.json) · [战斗状态和资源触发](../../../core/battle/star_encounter.gd) | 20.912 | 730 / 2578 | 0.05448 | 0/1。触发门槛分离清楚，使用了不存在的 target_side，改为校验实际受击对象 |
| [DeepSeek V4 Pro](2026-12-21-star-battle/deepseek.json) · [硬撑](../../../core/battle/star_endurance.gd) | 5.538 | 300 / 560 | 0.00261360 | 0/1。只读首槽、过早消耗次数及错误预加载已修订。改为逐线查找、满足条件后消耗，并接入首次有效治疗 |

主 Codex 题面错误另记：DamageResolver 以负值记录扣血，题面误写为正，集成时已纠正，不归入模型缺陷。各一次修订，用户人工修改 0 分钟，无接口故障、截断或付费重试。双方均限于指定文件。按两家认证模型列表和 [LiteLLM 价格表](https://github.com/BerriAI/litellm/blob/main/model_prices_and_context_window.json) 每百万输入/输出 4/20、1.32/3.96 美元估算合计 0.05709360 美元，以账单为准。
