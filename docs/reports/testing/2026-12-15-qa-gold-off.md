# QA-Gold-Off · 关档旧负例与报价重交复测

[原单](../../collaboration/qa/已复测/QA-Gold-Off.md) · [上轮对照](2026-12-15-qa-gold-live.md) · [开发 #1367](https://github.com/oZlUche/packsoudc/pull/1367)

**复测通过，解除旧配置覆盖限制。** main `5cc80f808`，独立导出 `cdba50f43`，包含 `ca8a0cb08` 和 `32535cff4`。相对上轮 `2e144f48b` 增量为金档测试、只读样本工具及文档证据，无游戏逻辑或配置差异。未放行阶段，未验证刷新写入。

## 定向回归

Godot 4.7.1 stable a13da4feb，隔离 HOME 与 TMPDIR。运行 `bash tools/test.sh --related test_p05_gold test_p05_catalog test_runner_health`，[4 套件 266 项](evidence/2026-12-15-qa-gold-off/related.txt)退出 0。零跳过、未覆盖、脚本错误和非预期错误。38 类内容一致。退出资源日志按 [QA-Blue-Exit](../../collaboration/qa/未解决区/QA-Blue-Exit.md) 保留分类。

按上轮全量和本轮定向的 godot_suite_stats.json 对这四个套件逐方法比较，唯一变化为 [run_off_legacy](https://github.com/oZlUche/packsoudc/blob/cdba50f43/tests/run/test_p05_gold.gd#L75-L102) 新增 11 项，无原方法删除或计数下降。原 run_off 保留。空名单、未声明实物格、三种提交拒绝、账本与逐件状态、资格和恢复后 slot:1 均有检查。沿用原版独立全量 62566 项。开发方在 `32535cff4` 报告的 62577 项属自测，本次未再跑全量或静态警告收集。

## 同一报价跨关档和存读

[独立记录](evidence/2026-12-15-qa-gold-off/quote.txt)依次列金、尘、制作次数、带出、首制和仓库实例。通过 `godot --headless -s <临时探针>` 运行，退出 0。未修改仓库脚本。

1. 正式配置下预置大魔导杖带出资格、铺级及法杖工艺 3 级，各 10000 金尘和一颗紫晶柱 UID 1。保留混料报价指纹，保存局外档。
2. 从 `ae7416a2b` 导出原 craft_rules.json，再对照仅关开关的 _off()。每次新建 GameFlow，带科技表重读。旧版空名单、实物格为空返回不在清单。保留名单、实物格 slot:1 返回档未开。两者尘制、真料、混料均拒绝。带原报价重交均提示报价刷新，逐次账本不变，保存成功。
3. 恢复正式规则再读，资格仍在，实物格 slot:1。原条件恢复后报价成功一次，扣 400 金、420 尘和一颗紫晶柱，仅得 UID 2 成品。再独立重读两次重交，均拒绝，余额 9600 金、9580 尘，制作次数 1，混料未记真料首制。未复现重复扣款或复制。

首次将多关键词传给单词参数 --focus，退出 2，未运行套件。临时探针初版常量别名解析失败，退出 1。改用 --related 和直接引用类名后取得上述结果。两项均为排查工具调用问题。真人和实机后置。
