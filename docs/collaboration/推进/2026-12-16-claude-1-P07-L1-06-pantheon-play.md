# P07-L1-06 r1 · 万神院多神演练与出征合流（claude-1 简报，阶段节点）

- 卡：[P07-L1-06](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-06.md)。
- 分支：`collab/p07-l1-06-pantheon-play-r1`，父版 1F `5a9e80cba`。PR [#1551](https://github.com/oZlUche/packsoudc/pull/1551) → `collab/p07-1f-earth-memory-r1`，候选，勿合并。
- 认领：`d61f0ea3a`（会话标识 `7400530c`），首提交只加认领文件。
- **可测 SHA = `3c2bc9731`**。
- **A2 已交：见 [A2 简报](2026-12-16-claude-1-P07-L1-06-pantheon-play-a2.md)（可测 `bfc7766d3`，狩猎正式入口按裁定 B 接上）。** 以下为 A1 当时的记录。
- **本次是阶段节点，不是整卡完成。** 缺的一项：狩猎正式入口（万神院就绪判定、拜访、出征）。理由与请 Codex 定的点见末节。

## 合流顺序与实际版本

全部按「只引入增量 diff，不合并分支历史，不带认领 / QA / 文档文件」做，每个模块只留一份。

| 顺序 | 提交 | 引入 | 冲突与处理 |
|---|---|---|---|
| 1 | `2e7c7ef9e` | 1S `e99b51927`（相对 1F，含 1K） | 无 |
| 2 | `87134e123` + `74a005e7b` | 1O #1509 `690fecb9e`（相对 1K `376914564`） | 无；挑战目标只在入口窗口显示：`P07EarthDemoWindow.allow_goal`，本局试摆（`EarthTrialBox.open_try`）关掉，换到非免费路线时收起目标 |
| 3 | `a9591cce0` | L1-02 `d82b3d9e5`（相对 1R，已含 1U `7c3270e22`，不再单叠 1U） | `earth_trial_box.gd` 一处：保留 1F 的「再次」那一行，格挡行加在逐行循环里 |
| 4 | `211f27904` | L1-01 `083649ef1` | 无 |
| 5 | `8dc0bc714` | L1-03 `4075f86cc` | `game_flow` / `run_state` 三处与 L1-01 并列，两边都留 |
| 6 | `c32d6133a` | L1-04 `d4cfdcd8c`（相对 1J `9c4e7170c`） | `level_pick_panel` 跳过：保留 1R「试摆窗开着不响应」，跳过走 `P07FaithlessRun.skip`；专属牌同样在试摆窗开着时不响应 |
| 7 | `7eeacce68` | L1-05 `4ee4858d9`（含 L2-02 `7b1ec6ed6` 的判定与战斗效果） | 七处与 L1-01/03 并列：开战锁定两条并存（狩猎、日神各自 arm/disarm）；`hunt_run_*` 与 `sun_run_*` 的 offer/answer/submit 各留自己的存档尾巴；万神院借明一行放进 `EarthPrefs` 竖排 |
| 8 | `8e22ac3ae` | 日神演练 ee903d303（只补 `P07SunCarryPractice`、演练窗、工具、测试与 UID；判定与效果已在第 7 步，同一份）；狩猎演练 #1532 `5e1957b67`（只补 `P07HuntSplitEffect` 演练替换器、`P07HuntSplitPractice`、演练窗、工具、测试与 UID；`P07HuntSplit` 已在第 5 步） | 借明演练窗英文标题与列名统一为「Borrowed Light」 |
| 9 | `0786efbd9` + `3c2bc9731`（测试） | 1T 无信者演练窗（#1530 head `03eb6b266`；核心与 L1-04 引入的同一份）；1J 改信演练窗（`9c4e7170c`，1T 工具依赖它的工具） | 无；未带 `test_qa_*` 与 QA 工具 |

未引入（修复线 PR，合流时以修复版为准）：1N 神坛预览返修 #1553（改 `p07_altar_preview.gd`，与 1S 同处，再补 1S 两行）；借明同名装备辨认 #1555（`P07SunRun.label_of / plan_label`；本卡目录不显示借明装备名，不受影响）；#1549 借明预览测试。

## 做了什么

### 万神院「免费演练」目录

- 入口：营地万神院页底下深石板多一个「免费演练 / Free practice」键（`PlayKey`）。只有营地那一页（`VIEW`）、候选开关（`settings.earth_trial`）开着、至少一个身份能演练时才有。出发页选神那一排（`PICK`）、普通和质变选牌期间都没有。大地原来的「免费试摆」键照留（1C 已验入口）。
- 目录窗 `P07PantheonPlayWindow`：每个身份一行：名字、标签、一句玩法、【演练】。底下【返回】。
  - 大地之神 · 可出征 ·（已发现）·（已选用）——【分担防护】：大盾与背包摆法 → 双盾免费试摆 `EarthTrialWindow`（万神院双盾可自选挑战，按 1S 入口裁定）
  - 狩猎之神 · 仅演练 ——【分标】：拆解的第二档改拆另一样本领 → `P07HuntSplitWindow`
  - 日神 · 可出征 ·（已发现）·（已选用）——【借明】：白昼让出，黑夜取回 → `P07SunCarryWindow`
  - 无信者 · 角色演练 —— 安德烈乌斯的门道：专属牌与求饶天平 → `P07FaithlessChoiceWindow`
  - 无信者 · 角色演练 —— 安德烈乌斯的先手与假退：绕路还是抢攻、真打还是假退 → L2-03 `P07AndreusOpenerWindow.open(host, "a1_side")`（增补，见末节）
- 标签只读账号：狩猎没有专属牌、神殿不能拜访，只标「仅演练」，不写可出征、不写解锁。日神 / 大地的发现与选用照账号写，偏好仍在万神院原来那一行改（另一次明确操作才存），目录不碰。
- 缺件不列（不放点不了的键）：没有神的定义不列神；没有安德烈乌斯或样本的货不列无信者；没有盾不列大地；一个都没有就没有入口。
- 点【演练】：目录先让出独占并藏起来，该身份自己的演练窗挂在万神院页上（不叠在目录里）。演练窗关掉，目录回来，焦点回到刚才那一行的【演练】，滚动回原位。一次只开一扇演练。【返回】连同开着的演练一起关，焦点回到「免费演练」键。
- 隔离：每次点开都是新的一扇窗、默认样本；无信者每次新开一份样本局（`P07PantheonPlay.faithless_sample`：免费模式章节、真实安德烈乌斯、种子 7、300 金、三件货，同 1T 工具的样本）。样本不碰账号，物品编号计数器原样还回。
- 模块：`core/run/p07/p07_pantheon_play.gd`（`P07PantheonPlay`：`open/rows/ready/name_of/tags/faithless_sample`）、`ui/game/p07_pantheon_play_window.gd`；万神院页只加 `play_open/open_play` 与一个键。

## 逐身份实测表（A2）

| 身份 | 可练 | 可实战（候选开关下） | 发现 | 偏好 | 已接 SHA | 未接原因 / 回退 |
|---|---|---|---|---|---|---|
| 大地 | 双盾免费试摆（含自选挑战）；1C 模拟、本局试摆、质变试摆三处不出题 | 是（1E 借盾、1F 选用、1R 质变试摆、1U 拖放、L1-01 暂避、L1-02 格挡） | 账号 `earth_share`，实战才记 | 万神院「奉大地时在选牌处给出」 | 1S `e99b51927`、1O `690fecb9e`、L1-02 `d82b3d9e5`、L1-01 `083649ef1` | — |
| 狩猎 | 分标演练（八名对手、原版 / 分标对照、重放） | 否：狩猎无专属牌，`Pantheon.temple_ready` 为假，不能拜访或选；L1-03 实战只在测试里切到狩猎 | 本局（L1-03），跨局收藏未做 | 无 | L1-03 `4075f86cc`、L2-01 `5e1957b67` | 正式入口见末节；回退 = 原样不可选 |
| 日神 | 借明演练（两组样本、原样 / 借明对照） | 是（L1-05：线索、选牌附借明、战前选件、取回与作废） | 账号 `sun_share`，实战才记 | 万神院「奉日神时可选用」 | L1-05 `4ee4858d9`、L2-02 ee903d303 | — |
| 无信者 | 1T 专属门道演练；1J 改信对照（工具 / 测试，入口仍是神坛） | 是（L1-04：专属牌、求饶天平两牌） | 不适用 | 不适用 | L1-04 `d4cfdcd8c`、1T #1530 `03eb6b266`、1J `9c4e7170c` | 1V 的首次掉血预测未引入（未修订，不作引导） |

## 自测

- 单项（本次新写）：`test_p07_pantheon_play`（run）25 项；`test_p07_pantheon_play_flow`（ui，中英）91 项：入口、四行、开演练让开、关掉回来回焦点与滚动、样本隔离、【返回】、全程账号 / 存档文件 / 设置 / 物品编号不动；演练后奉日神照常出征、本趟借明从头开始、无信者选择标记不动。
- 合流后跑过的相关套件（全过）：借明 135、分标实战 121、无信者 118、暂避 95、格挡 78、1U 101、1R 40、1S 41、挑战 331、分层 12、存档 311、万神院 226、狩猎 121、神坛 102、分标演练 855、借明演练 812、无信者演练 499、改信演练 585。
- 全量：`GODOT=/usr/local/bin/godot bash tools/test.sh --full`（独立工作树、`3c2bc9731`）：在 `0786efbd9`（之后只加了一个界面测试）上通过 67052 项断言 / 482 个套件，SCRIPT ERROR 0，耗时 1277 s；EXIT=1 只来自基线：5 条独占窗口 ERROR（#1395）与 3 条 bake.gd 告警。
- 告警：`bash tools/warnings.sh` 共 3 条（`tools/field_kit/bake.gd` 三处，基线 #1364），本卡 0。
- 截图：`tools/p07/p07_pantheon_play_shot.gd`，中英 × 小中大 54 张（960 宽 JPG）：[evidence/2026-12-16-p07-l1-06](../../reports/testing/evidence/2026-12-16-p07-l1-06/)。每套 9 张：页面 → 目录 → 大地 → 回目录 → 狩猎 → 日神 → 无信者 → 先手与假退 → 返回后的页面。
  ```
  PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_play_shot.gd -- <outdir> zh
  ```
- 待统一验证：真机鼠标 / 键盘焦点手感、Esc 关目录（目录跟其他演练窗一样走窗口关闭键）、真机多显示器下窗口位置。

## 缺口与请 Codex 定的事

1. **狩猎正式入口未接（本阶段只开演练）。** `Pantheon.temple_ready` 是静态判定，只看牌表，拿不到候选开关。要让狩猎在开关开着时「就绪」，需要选一个地方放这份开关：
   - A：`Pantheon` 加一个由 `GameFlow` 在读设置 / 改设置时写的静态开关（改动最小；测试要各自还原）。
   - B：`temple_ready / god_open / can_unlock / choice / access` 都加一个可选参数，由 `GameFlow` 传（改动面大，但没有全局状态）。
   另外请定：拜访狩猎途中关掉开关时怎么办（现状会让 `choice` 回到无信者、那一趟不奉狩猎，结束照样 `finish_visit` 解锁）。卡上要求「已有拜访要能照原承诺完成」，A / B 都需要一条规则：开关关着时，已在拜访的狩猎仍算就绪直到这次拜访结算？
2. 目录与标签措辞（「免费演练」「演练随时重来，不影响存档、发现与出征」「仅演练 / 可出征 / 角色演练 / 已发现 / 已选用」与四句玩法）为本卡暂写，请定稿。
3. 1V 首次掉血预测按卡未引入；无信者目录给 1T 门道演练与 L2-03 先手与假退演练两行（后者为增补，见下）。

## 增补：无信者第二行（L2-03 先手与假退演练）

- 来源：二线 L2-03 `collab/p07-l2-03-andreus-opener-r1` 的 `010b3c92c`（交付说明 `8bdae2ce9` 写明给 L1-06 的接口 `P07AndreusOpenerWindow.open(host, at="a1_side")`）。按新文件原样取：`core/run/faith/p07_andreus_opener.gd`、`_effect.gd`、`_practice.gd`、`ui/game/p07_andreus_opener_window.gd` 与两份测试。
- 没取：`p07_andreus_opener_trip.gd` 与它的测试、`tools/p07/p07_andreus_opener.gd`（都要 1V 的 `P07FaithlessScout`，本卡不引入 1V）；L2-03 自带的 `p07_faithless_choice.gd` 与本分支的不同，保留本分支（1T #1530 头）。
- 目录：`P07PantheonPlay.OPENER`（第五行，标「角色演练」、名字同无信者）；演练自带对手与地图，只要安德烈乌斯在就列（物品表空也列）。每次从 `a1_side` 开，换组后关掉再开回到第一组。
- 自测：`test_p07_pantheon_play` + `test_p07_pantheon_play_flow` 136 项（+20：五行顺序、两行无信者标签与玩法各写、缺件规则、先手演练开出 / 让开 / 回焦点 / 样本隔离）；`test_p07_andreus_opener`（run + ui）791 项全过；告警共 3 条（基线）。
- 截图：重拍 54 张（每套多一张「8_opener」，原「8_closed」改为「9_closed」）。
- 全量：本增补只加演练窗与目录一行，未另跑全量（上次全量见「自测」）。
- 请 Codex 定：第五行措辞「安德烈乌斯的先手与假退：绕路还是抢攻、真打还是假退」为暂写。
