# 金档正式配置复核 · 旧档迁移和重复兑现

[开发 #1367](https://github.com/oZlUche/packsoudc/pull/1367) · [主线核心](2026-12-15-p05-gold-core.md) · [证据](evidence/2026-12-15-qa-gold-live/)

基线 main `777db6eb6`，交付时对照 `75a97eb57`。实际测试 `2e144f48b`。与分支头 `b67523908` 仅差开发文档和证据。相对紫档 `ae7416a2b` 玩法差异只在 craft_rules.json。保留主线对种子 86、再出发及中档字号的验收。

**覆盖迁移待补一项。** [QA-Gold-Off](../../collaboration/qa/未解决区/QA-Gold-Off.md) 限制旧关档负例的完整迁移结论。未复现游戏物品或经济异常。按[主线裁决](../../collaboration/推进/acceptance.md)暂不放行金档整体，刷新仍限只读准备。

## 名单与旧断言

- [逐行核对](evidence/2026-12-15-qa-gold-live/catalog.tsv)按作者 JSON 与实载资源比对 426 件物品的 ID、稀有度、材质及 35 张配方的产物、点名输入、材料位、科技、工钱、铺级与分组，集合双向差集均空。独立排除 forge_、冶炼组和钟摆刃。按白绿蓝紫金各开 1、7、4、3、1 张。金档 15 张专属均排除，大魔导杖 extracted，实物格 slot:1。法师杖、魔导杖与秘银长剑仍为 slot:0。
- craft、blue、purple 的关闭断言现检查唯一金配方，关档限制由 run_off 检查。catalog 从金 0 到 1，原目录关档原因仍检查。blue_gem 未声明对照换为确有宝石格且未声明的 forge_flame_meteor_maul。金档 UI 留有关档隐藏、恢复重现的对照。
- [两种关档](evidence/2026-12-15-qa-gold-live/off.txt)在同一份带出、设施、科技和实物齐备的档上交替读紫档规则、正式版 _off()、正式规则。旧版空名单返回 not_listed，现有测试关档但保留名单返回 tier_off。均三种提交拒绝，状态不变，恢复后允许。旧 run_config 的第一种组合未保留金档自动断言。

## 旧档跨版

[实录](evidence/2026-12-15-qa-gold-live/migration.txt)按金、尘、首制、图鉴、铺级、发现、带出、仓库排列。紫档造四个局外档，各起始 10000 金和尘，smithy 科技 2，staffcraft 3，派生铺 3 级。各另放紫晶柱一件。金档每轮新建 GameFlow，用 MetaSave.read 传入实际科技表，每档读写三轮。

| 紫档控制项 | 金档操作与终态 |
|---|---|
| first 实物首制，原件在仓 | 原 forge 用紫晶柱，补秘银锭和木头各二，扣 400 金、420 尘。重交缺料。新件 UID 8 售 300，重售 −1。余 9500 金、9580 尘，原件 UID 6 在 |
| sold 首制后卖掉原件 | 同样仅补制一次，新件仅售一次。余 9800 金、9580 尘，仓空 |
| lit 仅点亮图鉴 | 旧补料拒绝，紫晶柱和两种余额未变 |
| earned 直接预置带出资格 | 标准混料成功一次，余额 9600 金、9580 尘。再交两次都缺实物，成品 UID 2 唯一，混料不记实物首制 |

四档紫档时均不在名单。升级后前三档九次纯尘提交都因未带出拒绝，末档三次因必须实物拒绝，账本均不变。预置资格只用于迁移对照。

## B10 与反向兑换

[四份实账](evidence/2026-12-15-qa-gold-live/ledger.txt)用正式规则，未注入名单。各 10000 金和尘起步，已认证、科技和铺级达标。混料只放紫晶柱，全真料另放铁木枝和秘银锭各二。standard_craft 后存盘，在首次兑现前、重交前和终点分别重读，比较金尘、UID、定义、数量和完整实例状态。测试替身读回后补设炼金权限及集市等级，不验证这两项持久化。

| 原料 | 售出净变（金，尘） | 炼化净变（金，尘） |
|---|---|---|
| 混料，UID 2 无词条 | −100，−420 | −400，−60 |
| 真料，UID 6 带词条 | −100，0 | −400，+360 |

材料均耗尽。工钱 400，混料尘补 2 × 150 + 2 × 60。成品价值 600，半价卖出 300，四成损耗炼得 360。实走 sell_item 和 dissolve_items 重复请求分别返回 −1 与 0 件 0 尘。全真料炼化后再花 30 金、48 尘造 cleaver 售 18，读回 9588 金、10312 尘，未补回原投入。

[模型边界](evidence/2026-12-15-qa-gold-live/checks.txt)按 EconomyCheck 固定供给 612 条路线枚举。最优每尘约换 0.92593 金，360 尘最多约 333.33 金，仅补工钱就需 432 尘，且此模型没有紫晶柱的无限供给。价差和有限散货沿用[既有证据](2026-12-14-qa-purple-batch.md)，不推断所有交易组合。以混料卖出手账作预期，在临时函数原样执行 test_p05_gold.gd 第 366–368、374–377 行。[隔离负例](evidence/2026-12-15-qa-gold-live/negative.txt)中多一成品、漏扣宝石、少扣一金和尘转正均由总账拒绝，两种新增资源还触发增项检查。此处失败是预期结果。

## 运行环境

Godot 4.7.1 stable a13da4feb，独立 HOME 和 TMPDIR。上述写档、读档、目录枚举、关档、卖炼、负例各用 `godot --headless -s <临时探针>` 退出 0，未提交脚本。首次图形命令未找到 xvfb-run，退出 127。加入本地工具目录后以 `xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s <临时探针> -- small` 及 large，1600×900 固定字号，调用 frame_grand_lock_and_quote。中英每档共 22 项，均退出 0，无跳过或缺口。虚拟显示不支持切换垂直同步。未做截图评审、真人、实机或正常血量难度测试。

## 独立全量与方法差异

`WARN_PORT=6187 bash tools/test.sh --full` [退出 0](evidence/2026-12-15-qa-gold-live/full.txt)，457 套件、2144 方法、62566 项，失败、跳过、未覆盖均 0。38 类内容一致，静态警告、脚本错误与非预期 ERROR 均 0。地图重试耗尽、空池为预期负例，退出资源清理沿用 [QA-Blue-Exit](../../collaboration/qa/未解决区/QA-Blue-Exit.md) 分类。

[方法对照](evidence/2026-12-15-qa-gold-live/delta.tsv)将 run 和 ui 两处 test_p05_gold_prep 文件名映射到 test_p05_gold，列出全部变化及金档方法。相对紫档新增 run_off、run_contention，无方法删除，净增 51 项。三处计数减少逐一核查如下。

- catalog.run_library 25 → 24，少一张排除原因检查，对应 craft.run_rules 22 → 23 新增一张实际开放配方归档检查。
- gold.run_shared 41 → 40，原来恢复提案后查金档关。现在直接用正式规则，六组检查保留，关档再恢复由 run_off 验证。
- gold.run_differences 9 → 7，提案审计转为正式 run_config 和 run_catalog，宝石格仍查 slot:1。旧规则 real_keys 为空这一条应与旧空名单一并补回。已归入 QA-Gold-Off。全量通过不能证明缺失用例已迁移。
