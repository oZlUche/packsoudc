# QA-Skill-Log r1 · fix-04 · 技巧战记键名与格式错误

- 单：[QA-Skill-Log](../qa/未解决区/QA-Skill-Log.md)「设计决定 · 采用 B 和 C」（#1618 评论 7774649119）
- 分支：`fix/QA-Skill-Log-r1`（基线 main `86f7f1ef0`，认领 `bd87c8863`）→ PR 目标 main，**勿合并**
- 不含：同单「L1-12 A2 新增证据」的让手同名格位（属候选 `collab/p07-l1-12-skill-yield-run-r1`，另行认领）

## 原因

`SkillMomentum` 发六个 `faith_mechanic` 键，`ui_text` 只有已无人发出的 `log.skill_combo`。`UiText.t` 缺键原样返回键名，`键名 % 人名` 报 `not all arguments converted`，玩家战记出现 `log.skill_momentum`。

## 改动

- `core/battle/battle_narrator.gd`：`SILENT_MECHANICS = [skill_momentum, skill_reset]`；`mechanic_line(key, args)` 在插值前查静默、缺键、空文本、占位数（`format_slots`，%% 不计，单个 % 写坏记 -1）与参数个数，不合就返回空、不出这一行，并记入 `missing_mechanics`（开发检查用）。通用 `faith_mechanic` 分支改走它；人名、`arg`、`count`（字里有 %d 才填）三种填法不变。其余专属分支未动。
- `core/text/ui_text.gd`：按裁定表新增 `log.skill_refire / skill_zanshin / skill_gap / skill_soft` 中英四行，各一个 %s。`log.skill_combo` 保留供旧战记。新字均在字集内。
- 事件、计数、经验、连击、伤害来源与回放顺序未改（SkillMomentum 未动）。

## 自测

- 新套件 `tests/battle/test_qa_skill_log.gd`（47 项）：六键中英逐句（含对手侧人名、残心两件两行）；未知键与参数不匹配夹在合法行之间不出行、不截断；`format_slots` 边界；旧连携键与狩猎 arg、蛮神 count、以血还血、自然、大地原样；开发检查扫 `core/**/*.gd` 全部发出的机制键（含拼接键）中英都有可用文字或明确静默；真实 BattleSim（残心 2、大巧若拙升级、寻隙、化刚为巧，种子 3）中英无裸键、无空行、四句各等于事件次数、`missing_mechanics` 为空、日志长度与同种子重跑一致。
- 变异：[mutations.txt](../../reports/testing/evidence/2026-12-16-qa-skill-log/mutations.txt) 三个变异全部测出。
- `bash tools/warnings.sh`：本改动 0 条（共 11 条均为 main 既有 `tools/field_kit/*`）。
- `bash tools/test.sh --full`：59907 项中 4 项失败，SCRIPT ERROR 0、非预期 ERROR 0，EXIT=1；4 项全是 168 字集覆盖（main 既有）。内容检查的 6 处字集缺字（奶、酪、俯，`tools/field_kit/alchemy.gd`）是 main 既有，与本单无关。

## 未覆盖 · 待检验线

图形运行（种子 38 安德烈乌斯首战正常播放、快进、重放）未在本线跑；回放簿按 BattleNarrator 同一路径生成。
