# P07-1F r1 · 战败后仍记得发现，由玩家选择下次是否加入（claude-1 简报）

- 卡：[P07-1F](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-1F.md)。
- 分支：`collab/p07-1f-earth-memory-r1`，父版为 1E `77cf03179`。PR [#1502](https://github.com/oZlUche/packsoudc/pull/1502) → `collab/p07-1e-earth-trial-r1`，候选，勿合并。
- 认领：`7ff4084da`，首提交只加认领文件。
- 代码：`510ef4f48`（账号、开局快照、结算、万神院开关、选用、测试、截图工具与 18 张截图），全量后两处小改与文档同一次提交。简报、变更记录 v11.95、开发页指针、认领状态在本简报这次提交。

## 做了什么

规则仍交二线 1B（`P07EarthDiscovery`，只调用不改）。新代码在 `core/run/p07/earth_memory.gd`（`P07EarthMemory`）。

### 1. 账号记录

- `MetaState.earth_share = {discovered, prefer}`。旧档缺字段、坏值一律当未发现、未加入（`MetaState.earth_share_of`）。只看不补写。
- 没发现不能开偏好：开关交 1B `set_prefer`（局外，`run_key` 空），1B 说 `not_discovered` 就不改。
- 不发物品、货币、带出资格或永久属性。

### 2. 结算

- `_settle_run` 里和 `absorb` 同一次落盘：`absorb` 不是重复结算，本局 1B 状态 `discovered` 为真、账号还没有，才记 `{discovered: true, prefer: false}`（`P07EarthMemory.commit`）。
- 战败、撤离都记。只接受了试用、没在实战生效就结束，1B 不给发现，不记。
- 已发现的账号不再被结算覆盖，偏好也不动。
- 重复结算：`absorb` 按 `settled_runs` 先挡掉，不再走到记录这一步。
- 写失败：沿用原机制，局内档留着，重启继续后再结算，只记一次。

### 3. 开局快照与防回放

- 出发（候选开关开着、不是教程章）时建本局 1B 状态，带上账号的 `discovered` / `prefer`。
- 给 1B 的 `past_runs` 取 `MetaState.settled_runs`（沿用 `SETTLED_MAX` = 64），去空、去重，先排除本局。不另存历史。
- 只有 `GameFlow.begin` 真正出发才交 `run_start`。继续存档直接恢复在途快照，不再交。
- 过期局内档：继续游戏时原有两道对照照旧生效，不按局号大小推断先后。
  - 已在 `settled_runs` 的丢掉。
  - 与 `departed_run`（每次出发写的本档最新局号）不符的丢掉。
  - 所以窗口外的旧局也不能恢复。
- 开了偏好的局拍一份 `RunState.earth_pref`（`{prefer, offer, skipped, joined}`），随局内档写读。没开偏好的局为空，不写键。
- 开局后在万神院改偏好，不追改在途远征。

### 4. 下一趟再给「选用」

- 1B 的自然入口对已发现的账号不再给试用（`pick_window` → `no_offer`）。发现过且开了偏好，普通选牌窗口（同 1E：第几次普通选牌）在附加区给「选用」，不用先见普通传递。
- 跳过的同一时机不重弹。选用后本趟生效，编译沿用 1E（1A 整份替换支柱来源一次）。
- 选用之后不再给。改信离开大地：选用失效，给着的时机作废，和 1B 对试用的处理一样。
- 关掉偏好：下一趟不给，发现留着。未发现的账号照旧走 1E 的自然入口。
- 不改正式抽牌权重、基础牌、重选、禁用。

### 5. 界面与文案

万神院页在免费试摆那一栏下面加一行，只在候选开关开着、账号已发现时显示（`PantheonPanel._memory_row`）：

| 键 | 中文 | 英文 |
|---|---|---|
| `share.known` | 已发现【分担防护】 | Discovered [Share the Guard] |
| `share.join`（开关，默认关） | 奉大地时在选牌处给出 | Offer it at card picks on earth runs |

开关写局外档；写不成就退回原值（`GameFlow.earth_memory_prefer`）。

选牌附加区沿用 1E 的 `EarthTrialBox`，选用时换三处文字：

| 键 | 中文 | 英文 |
|---|---|---|
| `share.again_title` | 选用【分担防护】 | Use [Share the Guard] |
| `share.again_note` | 选用后本趟有效；跳过不影响这次选牌。 | Lasts for this run once chosen. Skipping doesn't affect this pick. |
| `share.again_accept` | 选用 | Use it |

战后首次那一行按卡面改为「已发现【分担防护】：另一面盾多得了【格挡】」（`fact.earth_found`，英文 "Discovered [Share the Guard]: the other shield got extra Block"）。

候选开关关掉：万神院不显示这一行，出发不建状态，按原流程，账号记录不删。

## 测试

| 套件 | 项数 | 内容 |
|---|---|---|
| `tests/run/test_p07_1f_memory.gd` | 58 | 账号旧档 / 坏值 / 存读往返、没发现开不了、结算只记一次不动偏好；开了偏好的下一趟选用全程（跳过不重弹、旧窗口拒绝、连点、甲 0 乙 2、实战不再算发现、存读、改信失效）；关了不给；past_runs 封顶与重放 |
| `tests/ui/test_p07_1f_memory_flow.gd` | 42 | 1E 正式路线（安德烈乌斯 7×6，种子 38）的三条流程，见下 |

正式流程三条：

- A：首次生效后战败 → 重启读盘已发现、未加入 → 万神院点开关写盘 → 下一趟普通选牌给「选用」、选用生效 → 撤离两项都留 → 关掉 → 下一趟不给 → 候选开关关：不显示、不建状态、记录不删。
- B：首次生效后撤离，局外写入被挡 → 盘上未发现、局内档留着 → 重启继续再结算，只记一次 → 把过期局内档放回去，继续被拒，账号不变。
- C：接受了试用、没生效就战败 → 不记。

重放（卡面第 4 点）：

- 已结算列表灌满 70 局，`past_runs` 封顶 64、排除本局。
- 刚结束那局的事件被拒（`other_run`），另一存档同名事件被拒（`other_save`）。
- 当前局重复开局与同一战报再交都只生效一次。
- 窗口内已结算的局不能重开（`stale_run`）。

1E 两套（82 + 38）、P07-0、1A、1B、1D 照过。

## 证据

- 截图：`tools/p07/earth_memory_shot.gd`，中英 × 小 / 中 / 大三档共 18 张，在 [evidence/2026-12-15-p07-1f-earth-memory/](../../reports/testing/evidence/2026-12-15-p07-1f-earth-memory/)。
  - `1_pantheon`：已发现，默认不加入。
  - `2_pantheon_on`：开着。
  - `3_again`：下一趟普通选牌下面的「选用」。
- 截图工具直接把账号写成已发现，实战发现见流程测试。
- 地图上「挑一个出生点」小条和右下「试试留空」提示是工具直接选点、既有功能留下的，不是本卡内容。
- 全量（510ef4f48）：61223 项断言 4 项失败，SCRIPT ERROR 0，全是同一原因。
  - 字体覆盖：注释里的「悟」不在字集里（168），已改掉注释。`test_fonts_168` 42 项重跑全过。
  - 1F 测试一处同名变量的静态警告，已改名。1F 两套 100 项重跑全过。
  - 静态警告：除 `tools/field_kit/bake.gd` 三条旧的（#1364）外 0 条。
  - 日志里 P07-0 试摆界面测试的 5 行窗口 ERROR 是基线旧账（QA-Earth-Window，#1395），本卡没动那些文件。

## 请 Codex 定

1. 文案：万神院那一行（「已发现【分担防护】」+ 开关「奉大地时在选牌处给出」）、选用块三处、首次那一行改成「已发现【分担防护】：…」。
2. 选用和试用一样，一趟只给到选用为止，跳过的时机不重弹，下一次普通选牌再给。要不要开局就直接加入、不再问？
3. 开关放在万神院页底下一行（没有单独的大地页）。可以吗？

## 未测 / 待统一验证

- 真人在 Godot 里点万神院开关、两趟出发对照（本轮是脚本加自动截图）。
- 手柄 / 触屏焦点。
- 修复线 #1499（战后大地反馈移到 `earth_box()`）进 1D 后，首次那一行随之换位。本卡没合它。
