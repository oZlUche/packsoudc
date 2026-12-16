# P07-L1-01 r1 · 万神院暂避与真实出征（claude-1 简报）

- 卡：[P07-L1-01](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-01.md)。
- 分支：`collab/p07-l1-01-earth-avoid-r1`，父版为 1F `5a9e80cba`。PR [#1525](https://github.com/oZlUche/packsoudc/pull/1525) → `collab/p07-1f-earth-memory-r1`，候选，勿合并。
- 认领：`4042b5554`（会话标识 `f5f422b4`），首提交只加认领文件。
- 引入：`1de4f9516`，取自 1Q #1512 `713b71b94`：`core/run/faith/p07_earth_pool_plan.gd`（校验与逐批判定）、只读依赖 1H `p07_earth_pool_preview.gd` 及其测试和 UID。没带演练窗口、演练工具、1Q 认领文件，也没带演练里临时改 `removed` 的做法。
- 代码：`b3ad45fab`（接线 + 核心测试）、`866bd27bf`（万神院排布、流程测试、截图工具、24 张图）。另有文档提交（简报、变更记录、改名 `shun` 与测试警告修正）。**可测 SHA = `083649ef1`**。

## 做了什么

新模块 `core/run/p07/p07_earth_avoid.gd`（`P07EarthAvoid`）。资格、保护和逐批判定全部交 1Q 的 `P07EarthPoolPlan`，本卡只接线。

### 1. 账号偏好（万神院大地页）

- `MetaState.earth_avoid = {earth: [牌 id]}`，最多一张。旧档缺字段或坏值一律当不暂避（`P07EarthAvoid.prefs_of`）。
- 大地页「已发现【分担防护】」下面多一块「下次暂避」：大地普通牌每张一个石签，停上去看真实牌说明，并写「本趟尽量避开这张牌，其他选项也可能变化」。受保护的牌灰着，停上去写原因，例如「不能暂避：【提炼】还要先拿到它」。
- 点一张就选上，点另一张就替换，再点同一张就取消；【恢复默认】清空。
- 保存成功才改账号。写盘失败时账号退回原样，页上写「没能保存，账号没有改动」并给【重试】，不碰「推荐分担」那一项。
- 只在候选开关 `settings.earth_trial` 开着、大地神殿已开时出现（`GameFlow.earth_avoid_open`）。非大地牌、质变牌、牌表里没有的牌、受保护的牌都拒收，原因码沿用 1Q 的 `N_*`。

### 2. 出征固化

- `GameFlow` 出发时（开关开、不是教程章、紧跟 `P07EarthTrial.start`）调用 `P07EarthAvoid.start(state, meta)`：开局奉大地且账号有偏好，才把 `RunState.earth_avoid = {v, god, ban, notes, left, last}` 写进本趟。没有偏好就不写这个键。
- 本趟之后改账号不影响本趟；续局读本趟快照，不读账号。已发的三张不动。旧局没有字段，走原路。
- 读档：`P07EarthAvoid.load_state` 复用 1Q 的 `Trip.restore`。牌表里已经没有那张牌、或者是坏值，本趟就按默认走。

### 3. 发牌与重选

- `LevelModule.offer()` 普通路径和 `reroll()` 先调 `P07EarthAvoid.exclude(self, for_reroll)`。它按当前状态交 1Q `verdict` 判一次，并记下 `last = {at: draws, state, reason}`。只有判定是「避开」时，才返回一次性排除 `[ban]`。
- `_draw(n, avoid, qual, god_only, shun)` 新增 `shun`，在原抽法里把它从池和备选里都滤掉，再按原权重抽一次。不写 `removed`，不加重抽器，也不改牌表、权重或旧禁用计数。用完即丢，拒绝时也是空的。
- 判定是「质变位」「甄选」「本批原本就不可选」「短池暂停」「离开大地」时都不排除。改信离开大地后记 `left`，本趟停用。
- 选牌说明：`LevelPickPanel` 在 `offer()` 之后接一行 `P07EarthAvoid.note(level)`，只写本批：
  - 「本趟尽量避开【厚实】，其他选项也可能变化」
  - 「本批暂不避开【厚实】，保留足够选项」
  - 「【提炼】本批原本就不可选」

## 自测

命令前缀：`XDG_*` 与 `TMPDIR` 指向临时目录，`godot` 为 4.7.1。

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_earth_avoid`（核心 + 流程两个套件） | 通过 95 项断言，2 个套件，EXIT 0 |
| `… -- /test_p07_earth_pool_preview`（1Q 引入的只读依赖） | 通过 113 项，EXIT 0 |
| `… -- /test_p07_1f_memory`（1F 原套件，同页） | 通过 100 项，2 个套件，EXIT 0 |
| `… -- /test_pantheon_377`（万神院原套件） | 通过 226 项，EXIT 0 |
| `GODOT=/usr/local/bin/godot bash tools/test.sh --full`（SHA `866bd27bf`） | 通过 61431 项断言，450 个套件，0 失败，SCRIPT ERROR 0；EXIT=1 来自基线：5 条独占窗口 ERROR（QA-Earth-Window #1395）、bake.gd 3 条警告（#1364），以及本卡 6 条静态警告（`skip` 与 `LevelModule.skip()` 同名、测试三元式），已在本提交改名为 `shun` 并修好测试 |
| `bash tools/warnings.sh`（本提交） | 共 3 条，只剩 bake.gd 基线 |
| `… -- /test_p07_earth_avoid`（本提交） | 通过 95 项，EXIT 0 |

### A1 三路对照（`tests/run/test_p07_earth_avoid.gd` run_three_routes）

种子 301，同一个起点，奉大地出发，三路分别是：不暂避、暂避【厚实】、暂避尚无资格的【提炼】。开局质变位三路相同，暂避不管它。之后真实发牌、拿牌、再升级，对照两批非空普通批和一次重选：

```
L1-01 第 1 批 · 第 2 级 · 资格 25 张（厚实 true，提炼 false）· 不暂避 ["god_earth_strive", "card_hp_flat", "god_earth_jade"] · 暂避厚实 ["god_earth_sisyphus", "card_hp_flat", "god_earth_heavy"]（applied）· 暂避提炼 ["god_earth_strive", "card_hp_flat", "god_earth_jade"]（miss）· 计数 2/2/2
L1-01 第 2 批 · 第 3 级 · 资格 24 张（厚实 true，提炼 false）· 不暂避 ["god_earth_compress", "god_earth_grounded", "card_stamina_flat"] · 暂避厚实 ["god_earth_camp", "god_earth_gem", "card_stamina_flat"]（applied）· 暂避提炼 ["god_earth_compress", "god_earth_grounded", "card_stamina_flat"]（miss）· 计数 3/3/3
```

- 暂避厚实那一路：两批都没有【厚实】，判定为 applied，张数相同，抽取计数和原局相同（没有额外抽取），也没写进 `removed`。
- 暂避提炼那一路：判定为 miss，和原局逐张相同。
- 重选：三路各重选一次，计数和次数相同，提炼那一路和原局相同，厚实那一路仍没有【厚实】。
- 局内随机流三路一样，移除列表和移除次数不受影响。

### A2

- 短池暂停、改信离开、存读往返：核心套件 run_paused_and_left / run_save_and_load。读回已出牌的局，途中改了下趟偏好，本趟仍是出发时那张，已发三张不动；下一趟出发才换成新偏好。旧档和坏值走原路。
- 流程（`tests/ui/test_p07_earth_avoid_flow.gd`）：
  1. 万神院页写盘失败（`newer_slot`），账号和盘都不变，【重试】后写成。
  2. 真实出发（种子 38，1E 正式路线），普通选牌里没有【厚实】，说明一行在。
  3. 存盘后在新流程里继续，三张和说明都不变。
  4. 【恢复默认】，下一趟不写字段。
  5. 关掉开关：页上没有这一块，出征不复制，账号里的偏好留着。
- 实局日志：第 2 级发牌 `[card_weapon_cost, god_earth_compress, god_earth_ram]`，判定 applied，计数 2。

### 图形

`tools/p07/p07_earth_avoid_shot.gd`，中英 × 小中大，各 4 张，共 24 张：1 万神院默认、2 选上【厚实】、3 写盘失败并给【重试】、4 真实普通选牌和说明。存放在 [evidence/2026-12-16-p07-l1-01-earth-avoid/](../../reports/testing/evidence/2026-12-16-p07-l1-01-earth-avoid/)。英文大字号下，「下次暂避」折成 4 行，说明和【重试】同一行，页高 900 放得下。

## 给 L1-06：排除接口与缺省字段清单

| 项 | 内容 |
|---|---|
| 一次性排除 | `P07EarthAvoid.exclude(lv: LevelModule, for_reroll: bool) -> Array[String]`：返回空表即原路。调用点在 `LevelModule.offer()` 普通路径与 `reroll()`（在 `rerolls_used += 1` 之前） |
| 抽法入口 | `LevelModule._draw(n, avoid, qual, god_only, shun: Array[String] = [])`：`shun` 同时滤池和备选，不进 `removed` |
| 本批说明 | `P07EarthAvoid.note(lv) -> String`：只在 `last.at == draws - 1` 且状态为 applied、paused 或 miss 时有字 |
| 本趟快照 | `RunState.earth_avoid = {v: 1, god: "earth", ban: String, notes: [], left: bool, last: {at, state, reason}}`；没暂避时不写键，读档缺键得 `{}` |
| 账号偏好 | `MetaState.earth_avoid = {earth: [String]}`；`to_dict` 总写这个键（空字典），读档用 `prefs_of` 清洗 |
| 判定来源 | 1Q `P07EarthPoolPlan.verdict` / `Trip.begin` / `Trip.restore`，本卡不改 |
| 开关 | `settings.earth_trial`；关着时出征不复制，账号字段保留 |

## 未覆盖与留给统一验证

- 甄选批、初种、补选的真实触发没走实局，只靠 1Q 判定的单元覆盖（V_KIND 分支）；开局质变位走过实局。
- 局内主动移除后的补抽（`remove()` 补牌）仍走原抽法，不排除，和移除次数各自独立。这是按卡面「局内主动移除…独立」的理解，请 Codex 确认。
- 万神院重选次数没另做实局对照，只验证了局内重选。
- 「分担发现 / 当前选用不受影响」没有单独断言：两项各自写盘，失败也各自回退。
- 一次结算没走：本卡不碰结算，快照随局内存档走。
- 真人与实机留待统一验证，不计已过。

## 请 Codex 定的文案

1. 页上的标题「下次暂避」、预告「本趟尽量避开这张牌，其他选项也可能变化」、失败提示「没能保存，账号没有改动」。
2. 选牌说明三句（本趟尽量避开 / 本批暂不避开、保留足够选项 / 本批原本就不可选）。是否都要显示，还是只显示「暂不避开」？
3. 受保护牌的原因「不能暂避：%s还要先拿到它」。

## 下一张

P07-L1-02 看懂双盾的有效格挡。
