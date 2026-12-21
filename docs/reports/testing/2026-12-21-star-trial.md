# 云端 03 · 星轨仪固定试摆桌

基线 `62d7ffb743529cc171629f05134a2a4c26d9a8a6`，分支 `codex/cloud-star-board-03`。按 [P08 线路](../../plans/2026-12-15-p08-packs.md)、[04 试摆](../../plans/2026-12-17-astrologer.md)及[修订效果](../../plans/2026-12-17-astrologer-mutations.md)实现。使用独立试件和试战参数，配方默认在试摆桌开放。没有改动正式掉落、角色解锁、存档、战斗或公共接线。

## 体验与验证

用 Godot 4.7.1 打开 [star_trial.tscn](../../../ui/game/star_trial.tscn) 按 F6。初始三岔盘点试战，三条线路分别提供 12、8、8 护甲。选旋转后点击编号 5 的交点，地变水，横线地水地触发负重前行，竖斜两线失效。36 / 48 试验负重得到 10.8 护甲，停用该配方后变成 0。可切换经尺、十字盘，选元素或长件后点空格放置，先移除再换件。试战展示开场和首次治疗、直击、付费攻击，不模拟完整战斗。

断网、清空环境变量的隔离副本执行以下命令。

```bash
godot --headless --import
godot --headless res://ui/game/star_trial.tscn --quit-after 3
godot --headless --script res://tests/run_tests.gd -- star_trial
godot --headless --script res://tests/run_tests.gd -- star_trial sale_rates shop_quote
```

场景启动成功，单独 45 项通过，无错误或警告。联合 70 项通过，退出有 9474 个 ObjectDB 实例与 4193 个资源未释放，原因未定位。未发现本套件单跑异常，无预期负向报错。未做全量回归、人工视觉验收或正式出征验证。

## 并行模块

| 工作 | 请求秒 | 输入 / 输出 token | 估算美元 | 首稿审查 |
|---|---:|---:|---:|---|
| [Opus 5.5](2026-12-21-star-trial/claude.json) · [盘面](../../../core/inventory/star_board.gd) | 30.936 | 582 / 3899 | 0.080308 | 0/1。先校验后替换，旋转和交点去重清晰。原稿省略空线，主 Codex 保留线路序号 |
| [DeepSeek V4 Pro](2026-12-21-star-trial/deepseek.json) · [配方](../../../core/inventory/star_match.gd) | 9.866 | 241 / 882 | 0.00381084 | 0/1。优先级正确，漏基类，强化遇无关元素提前停止，局部变量跨作用域。主 Codex 重写匹配循环并加类型校验 |

共用分支同时占位，按上述文件独立分工，仅依赖统一的线路文本和实物编号列表。复杂可变盘面用 Opus，独立规则用 DeepSeek。两家均在限定范围内，正常结束，各修订一次，无付费重试，用户人工修改 0 分钟。官方模型列表确认可用，按 [LiteLLM](https://github.com/BerriAI/litellm/blob/main/model_prices_and_context_window.json) 每百万输入输出 4/20、1.32/3.96 美元估算共 0.08411884 美元，实际以供应商账单为准。主 Codex 负责试战、界面、接线、测试。单批不同任务不能直接比较模型优劣。
