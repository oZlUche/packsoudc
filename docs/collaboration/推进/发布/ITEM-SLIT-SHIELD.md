# ITEM-SLIT-SHIELD · 狭缝盾数据与交件

> **已接手 · Claude**　2026-12-23，设计派单线程发卡。已接部分请勿再领、再拆或另写实现，改动先找持有人。[标注规则](../多线程接单方案.md#claim-mark)
>
> | 卡 | 接手部分 | 持有人 | 分支 | 状态 |
> |---|---|---|---|---|
> | [ITEM-SLIT-SHIELD](../发布/2026-12-23-内容首批.md#item-slit-shield) | 全卡，公共接线也由持有人做 | fix-05，由 claude-3 转交 | `collab/item-slit-shield-r1` | 已入 main #3063 |

Claude Desktop 指定 claude-3，MOD-527 交件后认领。基线 `6e0fa8370175159f48d0d5dd6095a0020b3b22ca`，唯一分支 `collab/item-slit-shield-r1`，草稿回 main 供 API 取件。[设计](../../../plans/item-slit-shield.md) · [范围占位](https://github.com/oZlUche/packsoudc/commit/86e6d8e11fae25c6e92de729b5c758c22020574e)

只可新增 `data/authoring/items/slit_shield.json`、专属用例及其 UID，更新本设计首测说明及本卡工作中记录。首推仅认领记录并回读。原盾装备、公共投放和战斗编译只读。若现有编译或摊位无法表达设计，提交具体依赖；公共接线归 API 会话。

交件附头 SHA、生成资源需求、和圆盾的长条与方格摆位对照，以及战斗编译、原取得、读档与实际带回的覆盖范围。集成负责人核甲胄铺可实际取得、格挡生效、撤离带回。满足正式闭环与分支检查后单独入 main，独验并行。