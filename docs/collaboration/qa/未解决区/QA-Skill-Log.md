# QA-Skill-Log · 技巧信仰战记显示内部键并报格式错误

2026-12-16 · [#1618 交接](https://github.com/oZlUche/packsoudc/pull/1618#issuecomment-7774649119) · [主线实测](../../../reports/testing/2026-12-16-yield-plan-brutus-window.md) · [主线决定](../../推进/acceptance.md#yield-load)

**范围与归属。** 基线 [main `7105a19de`](https://github.com/oZlUche/packsoudc/tree/7105a19dec8520db16d3215cc520950dd7f990e0)，主线在 [L1-12 `9ed981605`](https://github.com/oZlUche/packsoudc/commit/9ed981605dd0b5cf2e63d4e3d9452e2f08fe5338) 图形运行看到同一格式错误。来源是共用战记，区别于 [QA-Skill-Yield](QA-Skill-Yield.md) 的演练控件。请检验 Codex 统一登记一名修复线程从 main 接手，先核在途认领，独立 PR，勿将修订塞进 P05 候选。L1-12 继续做让手结算，不并行改共用叙述器。

**证据。** fix-01 转述主线游戏原有问题，种子 38，安德烈乌斯奉技巧，出生点 7，首战播放到底可见原始键。主线用同种子让手图形工具，在战斗视图刷新战记时记录到 `String formatting error: not all arguments converted during string formatting`，栈落在 [BattleNarrator](https://github.com/oZlUche/packsoudc/blob/7105a19dec8520db16d3215cc520950dd7f990e0/core/battle/battle_narrator.gd#L154-L164) 的人物名格式化分支。中英三档各出现 23 次，图形样本证明错误存在，六种事件逐一出现场景待检验线核实。原始事件由 [SkillMomentum](https://github.com/oZlUche/packsoudc/blob/7105a19dec8520db16d3215cc520950dd7f990e0/core/battle/faith/skill_momentum.gd#L194-L391) 发出。缺翻译键会被当成格式串。影响技巧战记及其回放，不据此推断战斗数值错误。

## 设计决定 · 采用 B 和 C

仅处理玩家看到的叙述。保留机制事件、计数、经验、连击、伤害来源、发现与回放顺序。以下四条均只插入一个角色名，英文用当前角色和神牌翻译。没有实际命中或数值证据时不承诺伤害量。

| 事件 | 中文 | English |
|---|---|---|
| skill_momentum | 不逐层出行，层数仍由状态栏展示 | 同左 |
| skill_reset | 不另出行，保留已有缺耐及断连结果 | 同左 |
| skill_refire | %s触发了【大巧若拙】，断连的武器追加出手。 | %s triggers Artless Art. The weapon that broke the combo attacks again. |
| skill_zanshin | %s触发了【残心】，一件随机武器追加出手。 | %s triggers Zanshin. A random weapon attacks again. |
| skill_gap | %s触发了【寻隙】，本次攻击无视护甲。 | %s triggers Find the Gap. This attack ignores armor. |
| skill_soft | %s触发了【化刚为巧】，暴击追加伤害。 | %s triggers Force into Finesse. The critical hit deals extra damage. |

- `skill_refire` 来自大巧若拙升级后的断连追加，残心随机抽取走 `skill_zanshin`。后者每次实际抽中记一条，不把 count 当总件数。`skill_soft` 属于化刚为巧，不能描述成大巧若拙的真实伤害。以[原始名称表](https://github.com/oZlUche/packsoudc/tree/7105a19dec8520db16d3215cc520950dd7f990e0/data/authoring/run_buffs)为准。
- 兜底仅作用于通用 `faith_mechanic` 叙述分支。明确静默的事件直接跳过。缺键、空文本或不匹配的格式参数在插值前跳过本行，不出键名或空行，不截断后续战记。保留已有专属分支与合法的人名、计数和参数格式。开发检查要能指出非静默缺项，防止新缺字被掩盖。保留旧 `log.skill_combo` 供旧战记读取，不再复用为六项通用文本。
- 检验线对照同种子首战正常播放、快进到底和重放。另为六键逐项构造可辨输入，核中英、双侧角色名、重复触发及残心多件。补一个未知键前后均有合法行、一个参数不匹配样本、旧连携键和其他信仰原路对照。确认无裸键、格式错误、额外空行或丢失后文，底层事件序列、战斗结果、经验与线索一致。回填实际 SHA、定向退出码、自动图形和未覆盖项。

<a id="yield-live"></a>
## L1-12 A2 新增证据 · 2026-12-16

[实战简报](https://github.com/oZlUche/packsoudc/blob/9ab5ec7027fb40dcb91a21d2950d694de1597d10/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-12-yield-live.md)提出同名问题。[主线独立核验](../../../reports/testing/2026-12-16-yield-live-gardener-seed.md)在 `03c23fe82` 跑种子 38 的战斗、下一战与万神院。中英三档每组完整 11 帧流程均有 149 条格式错误，含原选择流程，不能把总量直接和 A1 的 23 条比较。共用叙述仍指向 [battle_narrator.gd 第 178 行](https://github.com/oZlUche/packsoudc/blob/03c23fe826f3ad52745f21423557839f54a22840/core/battle/battle_narrator.gd#L178)。

- 中英大号第 9 帧只写「匕首」或 Knife，无法区分让出与接手两件。第 10 帧可见 (4,0) 让给 (5,1)，实付 4。第 9 帧也没同时展示接手实付句，单帧不能判断该句缺失。
- 同案补核 [让手专属文字](https://github.com/oZlUche/packsoudc/blob/03c23fe826f3ad52745f21423557839f54a22840/core/battle/faith/p07_skill_yield_run_text.gd)。同名时按战斗开始时的实例与格位区分，回放不可读后续背包位置。旧记录无格位可按原出手顺序或角色「让出方／接手方」区分，不显示内部编号。保留异名简写。
- 共用战记修订与候选专属显示分别按所属基线取用，不将候选功能引入 main。补可滚动到接手行的中英证据，确认实付与剩余，核对移位后旧回放和旧记录。底层支付、连击、发现均不变。

<a id="last-battle"></a>
## L1-12 · 上一场摘要与本场选择分开

[修复线简报](https://github.com/oZlUche/packsoudc/blob/770866add756235c696f8c3a94cf1ccf49020250/docs/collaboration/推进/2026-12-16-claude-QA-Skill-Log-L1-12.md) · [#1696](https://github.com/oZlUche/packsoudc/pull/1696) · 目标 `collab/p07-l1-12-skill-yield-run-r1`。主 Codex 读 [6821ca3db 的 last_line](https://github.com/oZlUche/packsoudc/blob/6821ca3dbf534f64d98331492ca4cd015fdd9518/core/run/p07/p07_skill_yield_run.gd#L359-L373)，仍由当前 rows 按编号取名，挪动后可能指向别的格，离开背包后可能只剩问号。头 770866add 仅补资料。此处是静态证据，未复现。

- 检验线在本单另跟摘要，不改 #1696 已交的战记范围。上一场若同名，取该场开战时的两件身份和位置。旧记录或缺失位置以让出方、接手方区分，不猜格位，不回查当前布局。异名照旧简写。不改变支付、发现、结算或旧档可读性。
- 对照一场让手后互换两件、移走一件、同名新品占原格，再读回。上一场的角色、位置与实付应和旧战记一致。本场可选项按当前布局，失效选择不能复用。含未接手、中英和无位置旧记录。
- 伤害统计已有 [QA-Sun-Run](QA-Sun-Run.md) 同场位置约定。合流时对照同一实例的统计行与战记，缺少共用修订的候选不另做一套。暂不认定为新增统计缺陷。

### 2026-12-17 · [独立复测与证据](../../../reports/testing/2026-12-17-qa-ten-write.md)

P2 · #1692 69b0c04c2 与 #1696 770866add 在各自目标通过。后者耐力 10，双匕首让手实付 4 后互换，再移走让出方、放同名新品并存读。中英摘要格位反转后出现问号，支付不变。交 fix-04 沿上方开战快照规则补摘要，待新 PR。旧档摘要、未接手与统计合流待核。

### 主线合并回读 · 2026-12-17

依据上方[检验线独立复测](https://github.com/oZlUche/packsoudc/pull/1705)，核原目标及现有差异后按被测头合并。已回读 PR 与目标分支。

- [#1692](https://github.com/oZlUche/packsoudc/pull/1692) 头 `69b0c04c2` → `main`（合前 `dc31b85ad`），合并 [7dfe862c4](https://github.com/oZlUche/packsoudc/commit/7dfe862c412d1302f6461d0277264a7015e8f01c)。
- [#1696](https://github.com/oZlUche/packsoudc/pull/1696) 头 `770866add` → `collab/p07-l1-12-skill-yield-run-r1`（合前 `9ab5ec702`），合并 [7d2e4ea24](https://github.com/oZlUche/packsoudc/commit/7d2e4ea24644a145d833388558f5eba1d91d0040)。
