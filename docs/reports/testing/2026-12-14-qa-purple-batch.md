# P05-3 紫档合批 · 交易认证、配方覆盖与 B10

[开发 #1354](https://github.com/oZlUche/packsoudc/pull/1354) · [主线核心](2026-12-14-p05-purple-batch-core.md) · [上轮存读](2026-12-14-qa-purple-cross.md) · [证据目录](evidence/2026-12-14-qa-purple-batch/)

2026-12-14，验收依据 main `894657a25`。蓝档父版 `8570552b8`，首批 `4db94d94d`，合批核心 `62df4619e`。复核撤单与扣料 `a4b3ed683`、经济 `751217e92` 和金档准备测试合并后的 `2ddaf548d`。后者相对合批核心的 core、data、ui 无差异。仅确认本批实测范围，阶段放行交主 Codex。

## 覆盖对照

| 机制 | 独立核对及旧证据 | 结论 |
|---|---|---|
| 溃烂之刃撤单与回购 | 复核 test_p05_purple.run_shop 的种子 271 配对存档，真实 ShopSession、双向订单 UID、双方余额、撤单、存档撤单和成交回购，重载后走到撤离点结算。界面操作沿用 #1356，交易及认证代码未变 | 两种撤单保留资格，成交回购不恢复 |
| 逐笔制作 | run_route / _submit 比较消失 UID、剩余件、单件新增、金尘和词条。原件按局外 UID 和完整字典核对到重载。与 #1356 独立手算的工钱各 150、尘 102 / 0 / 42 对照 | 仅全真料带初始词条，保留旧合计断言 |
| 双宝石与单宝石加金属 | test_p05_purple_batch 逐张走授权、纯尘拒绝、混料、真料、材料争用、旧报价和回退。沿用主线 125 魔导杖代表路线，长剑另验金属差异 | 科技分别为 staffcraft 3、mithril_smelting 1。两者实物宝石最低稀有度 2 |
| 旧覆盖 | 白绿 8、蓝 4 名单及法师杖 slot:0 保留。魔导杖在本批改成要求真宝石，原“不需要实物”对照移到未声明的大魔导杖。紫档名单从一张变三张，金档准备使用隔离提案 | 正式金档仍关，未验收提案 |
| 目录与导入 | [35 张逐行](evidence/2026-12-14-qa-purple-batch/catalog.tsv)和[隔离负例](evidence/2026-12-14-qa-purple-batch/negative.txt) | 正式集合一致，排除原因空白校验待修 |

独立枚举 data/authoring 的 items、smith_recipes 与 Godot 实载 data/items、SmithRecipeDef.load_all。426 个物品 ID、稀有度、材质及 35 张配方 ID、产物、点名输入、材料格、科技、费用、铺级和分组相符，双向差集均空。ItemDatabase.ids(true) 排除 commission_letter、douxing、forge_token、legion_phalera、spyglass，故核对导入时直接装载全部资源。按专属 forge、smelt、钟摆刃与关闭档独立排除，实际开放 1 / 7 / 4 / 3 / 0，共 15 张，排除 20 张。只覆盖上述字段和标准制作范围。

内存规则副本逐次只改一处。漏魔导杖和未知门槛均触发错误。把紫档改为合法但不符设计的 discovered，目录接受，紫档专测失败。删除魔导杖实物约束也由专测拦截。空串及纯空格的钟摆刃排除原因未被任何一组拦截，见 [QA-Catalog-Reason](../../collaboration/qa/未解决区/QA-Catalog-Reason.md)。负例日志中四行测试依次为 test_p05_catalog 的 run_library、run_old_coverage，test_p05_purple_batch.run_library 和 test_p05_purple.run_rules。故意触发的失败不计正式套件失败。

## 八组真实兑现与重载

[每步余额和实物 UID](evidence/2026-12-14-qa-purple-batch/ledger.txt)。隔离局外档各从 10000 金、10000 尘开始，设已带出、铺和科技达标，开启炼金及三级集市。手工放入下表材料，GameFlow.standard_craft 成功后仅有一把新成品。分别调用 sell_item 或 dissolve_items，每个 UID 再提交一次。卖出重复返回 -1，炼化重复为 0 件 0 尘，余额不再变化。每组终点重读均一致。

| 配方 | 实物消耗 | 卖出净变（金，尘） | 炼化净变（金，尘） |
|---|---|---|---|
| 魔导杖混料 | 棱晶 2 | −88，−210 | −200，−75 |
| 魔导杖真料 | 上述另加铁木枝、秘银锭各 1 | −88，0 | −200，+135 |
| 长剑混料 | 棱晶 1 | +25，−354 | −200，−84 |
| 长剑真料 | 上述另加秘银锭 2、火焰腺和铜锭各 1 | +25，0 | −200，+270 |

手算每件工钱 200，杖补料 60 + 150，剑补料 30 + 300 + 24。基础值 225、450，半价向下取整得 112、225，按四成损耗炼化得 135、270。全真料虽有词条，这批实收相同。

- 长剑两组卖出后，从 remedy 固定摊实付 5 金购纱布，炼得 3 尘。重载为 10020 金及 9649 / 10003 尘。真料组两种货币都增加，但五件材料均已消耗，未恢复库存。
- 真料炼化后，杖、剑各用 48 尘和 30 金制作 cleaver，再卖 18 金。两组重载各剩 9788 金，分别 10087、10222 尘。未复原投入。以上为实际兑换样本，另由 run_b10 估算补回货币与实物的成本，不把金尘直接相加。
- [价差汇总](evidence/2026-12-14-qa-purple-batch/spread_summary.tsv)共 8614 行交易组合，未出现等价、倒挂或超限。买价 100、卖价 90 / 91 / 100 的隔离判级分别通过、超标、等价。固定供给 612 条路线最高 89.55%。有限散货模型最高 96.77%，超过 90% 且净亏 20 金，仍按[既有库存与刷新证据](2026-12-14-p05-3-white-green-review.md)单列。loops.tsv、forge_recipes.tsv 与开发树 3b4 证据逐字节相同。价差表相比 3b4 增加离店再买回渠道。未发现可重复无风险增殖。

## 金档准备的隔离对照

按 main `df3967685` 的[金档裁决](../../collaboration/推进/acceptance.md#p05-3-金档准备裁决)，在 `2ddaf548d` 调用 test_p05_gold_prep._proposal，再用 test_p05_catalog._audit 枚举。提案只列大魔导杖，15 张专属配方逐 ID 均给「专属 forge」。每次从原提案深拷贝，单独将其中一张追加到 tiers["4"].recipes，15 次均变成 listed 且 errors 为空。[逐张结果](evidence/2026-12-14-qa-purple-batch/gold-probe.txt)供 Claude 补误列负例时对照。此为已下发的准备项，尚未验证后续实现。未改正式规则，金档仍关、名单为空。

## 复跑与限制

Godot 4.7.1 stable a13da4feb，独立 HOME 和临时存档。12 月 14 日开始，15 日 UTC 完成。以下探针只在临时目录调用项目接口，未提交脚本。[检查摘要及输出校验值](evidence/2026-12-14-qa-purple-batch/checks.txt)。

- `godot --headless -s res://tools/p05/spread_check.gd -- <输出目录>` 与同目录 economy_check.gd 均退出 0。以 `godot --headless -s <临时探针>` 分别执行上文的全库导入、隔离负例、卖炼重载和金档提案，均退出 0。负例以逐条诊断判定，退出码仅表示采集完成。
- `xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s <临时探针> -- small` 及 large 各退出 0。1600×900 设置 UiTheme.pinned_text_size、set_text_size 并 install，调用 test_p05_purple_ui 的 frame_festering_lock_and_quote、frame_gem_lock_and_quote。中英小、大各档合计各 50 项，无失败、缺口或跳过。中档沿用主线证据。虚拟显示不支持切换 V-Sync。只检查程序断言，未做截图评审、真人体验或实机验证。

## 全量未通过

`bash tools/test.sh --full` 退出 1。[全量摘要](evidence/2026-12-14-qa-purple-batch/full.txt)共 456 套件、2137 个方法、62422 项，失败 1，跳过和未覆盖各 0。38 类内容一致，静态警告、脚本错误和非预期 ERROR 均 0。地图耗尽重试、空池等为预期负例，退出资源日志沿用 [QA-Blue-Exit](../../collaboration/qa/未解决区/QA-Blue-Exit.md) 分类，不作为故障消失的证明。

[逐方法比较](evidence/2026-12-14-qa-purple-batch/methods.tsv)列出 P05 和全部差异。以首批 2118 方法、61931 项为基线，新增 19 方法，无移除或计数下降。旧 run_route 从 31 到 51，run_rules 从 20 到 22。数量包含失败及被审计拦下的固定检查，不能据此认定全部有效。

另以独立 HOME 运行 `godot --headless --script res://tests/run_tests.gd -- test_runner_health test_p05_purple_batch`，[定向 245 项](evidence/2026-12-14-qa-purple-batch/focus.txt)同样仅固定通过审计失败，退出 1。撤单与逐笔扣料原单复测通过。[QA-Purple-B10](../../collaboration/qa/未解决区/QA-Purple-B10.md) 退回 Claude，暂不签署 B10 自动化及候选全量通过。独立卖炼样本仍有效，目录空白原因另单并行。
