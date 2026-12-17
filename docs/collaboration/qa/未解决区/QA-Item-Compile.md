# QA-Item-Compile · MOD-08 编译和走步资格

[队列](README.md) · [规则](../../推进/acceptance.md#item-views-08) · [主线核验](../../../reports/testing/2026-12-17-mod08-views.md) · [#1806](https://github.com/oZlUche/packsoudc/pull/1806) · `collab/mod-08-items-r1` · `52186128591c2e305bc75c2ea5c1722bd134547f`

主线从候选差异发现两处需对照的路径。仅交检验线一次，未在正式游戏复现。二线继续原卡设计，检验线先核其交件头和在途变更，再按差集安排验证或返修，避免同时改写在手文件。

1. **独行层的声明与编译结果。** [旧表第 14 行](https://github.com/oZlUche/packsoudc/blob/52186128591c2e305bc75c2ea5c1722bd134547f/core/inventory/mod_08/mod08_item_rules.gd#L14)用词条键控制 solo_bags，[测试第 48 行](https://github.com/oZlUche/packsoudc/blob/52186128591c2e305bc75c2ea5c1722bd134547f/tests/run/test_mod_08_items.gd#L48)只核返回值。[候选宿主](https://github.com/oZlUche/packsoudc/blob/52186128591c2e305bc75c2ea5c1722bd134547f/core/inventory/mod_08/mod08_item_host.gd#L32-L49)删词条后仍交[编译器两层](https://github.com/oZlUche/packsoudc/blob/52186128591c2e305bc75c2ea5c1722bd134547f/core/battle/compiler.gd#L102-L103)，[独行取物品定义](https://github.com/oZlUche/packsoudc/blob/52186128591c2e305bc75c2ea5c1722bd134547f/core/battle/build_layers.gd#L88-L121)。风险为表显关闭而实际加成仍在。按新裁决核独行与词条独立四组合，对照实际数值、悬浮提示、试算与原实例，含拥挤和跨包。原版同键预期不能直接套到新键。
2. **走步输入是否保留资格。** [规则](https://github.com/oZlUche/packsoudc/blob/52186128591c2e305bc75c2ea5c1722bd134547f/core/inventory/mod_08/mod08_item_rules.gd#L52-L58)读取 dormant，[候选 apply_steps](https://github.com/oZlUche/packsoudc/blob/52186128591c2e305bc75c2ea5c1722bd134547f/core/inventory/mod_08/mod08_item_host.gd#L93-L101)只传编号和 fuel。与[指定版本 growing](https://github.com/oZlUche/packsoudc/blob/df2d6ca138275d45968c9062003f9a6664679746/core/run/modules/growth_module.gd#L61-L91)对照休眠、未完整入包、正常与加速样本，防止不合资格道具长步。区分替身简化和真实提交，只有实际缺口才派修。预期暂停期间不累计、不补算。

仅影响这些组合的接入结论。回填实际头、基线、命令和对照，后续修复与复测沿本单。
