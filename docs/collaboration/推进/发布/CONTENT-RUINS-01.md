# CONTENT-RUINS-01 · 魔法废墟新增一名普通敌人

Claude Desktop 指定 claude-4 恢复首单。基线 `5c345be3aa2c6a6c582d70ca06e3c6360bfe8745`，唯一分支 `collab/content-ruins-01-r1`。先推认领记录并回读，草稿回 main 供 API 集成负责人取件。[四线恢复留言](https://github.com/oZlUche/packsoudc/pull/1916#issuecomment-7990813195) · [Q81 占位](https://github.com/oZlUche/packsoudc/commit/175d022fd1b0af533face5b08148ea4ec06bceeb)

**目标与设计依据**　按[总体设计 Q81](../../../plans/2026-12-13-game-design-roadmap.md)的横向生态差异和[早期内容方向](../../../plans/2026-12-15-early-game-content.md)，由四线为标准魔法废墟挑一名普通敌人，沿用现有装备和战斗规则。它应有一种容易从战前情报或配装看懂的行为，并让玩家有两种现成构筑能应对。避免照搬既有敌人、用单纯加血堆难度或要求固定角色。美术可留空，使用通用回退。

**Desktop 写域**　新增 `data/authoring/enemies/` 下一个唯一 ID 的敌人 JSON、该敌人专属资料 `docs/plans/content-ruins-01.md`、新敌人专属用例与必要 UID，以及四线本卡记录。先核现有 ID、普通敌人配装和在途内容。设计稿随卡写明名称、定位、已有对照、实际装备及数值、能力与玩家对策、建议节点类型与权重、胜败结算和美术回退。仅复用已有装备；如果确需新道具或配套地图，先记录实际缺口，另按原范围占位安排。旧敌人、公共敌池、地图生成、战斗、结算和角色数据保持只读。

**接线及交件**　API调动分配负责正式敌池 `data/authoring/enemy_pools/standard_ruins.json` 和生成数据接入。首测只加到正式废墟适合的普通战点，不进教程、精英或核心池，不替换已有敌人。沿正式出征、遇敌告知、开战、胜败和撤离对照记录实际生成和结算。Desktop 交独立敌人数据、初始投放建议、候选头 SHA、自测输出及未覆盖范围。API 完成正式闭环后按必需检查提交正式 main 集成，独验并行。
