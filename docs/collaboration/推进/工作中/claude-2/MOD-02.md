# MOD-02 · 背包预设与敌情适配（claude-2 认领）

- 卡：[MOD-02](../../发布/功能开关与背包决策.md#m02)，r1
- 线：claude-2
- 会话标记：`98b76aad5031`
- 认领时间：2026-12-17T10:59Z
- 基线：`40243912981b`（L1-23）
- 分支：`collab/mod-02-bag-plan-r1`，草稿 PR 回 `collab/p07-l1-23-marcus-practice-r1`，候选，勿合并
- 目标：独立背包面板和纯判定。A1 按本趟已解锁能力、玩家保存的意向、当前摆放与可见敌情给出可用计划、无效原因与来源；A2 遇敌按「本场覆盖 → 背包有效意向 → 原规则」取值并逐场重验。一线 MOD-03 接实局。
- 写入范围：本记录、同级 `MOD-02-evidence/`、新增 `core/run/p07/p07_bag_plan*.gd`、`ui/game/p07_bag_plan*.gd`、`tests/{run,ui}/test_p07_bag_plan*.gd`、`tools/p07/p07_bag_plan*.gd` 及对应 UID。不改公共入口、神明规则、存档或战斗。
- 交件点：A1 可测（纯判定 + 表）→ A2 可测（遇敌重验、面板、工具、UI 测试与截图），交一线可取文件、接口与 SHA。
- 余量：之后 MOD-05 → MOD-08 → MOD-11 → T30 → T32。
