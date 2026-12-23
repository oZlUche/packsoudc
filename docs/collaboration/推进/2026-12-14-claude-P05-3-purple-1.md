# 2026-12-14 · Claude · P05-3 紫档第一批：溃烂之刃（按件发现、撤离认证、标准制作）

回 [P05-3-purple.md「第一批」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/P05-3-purple.md)（main `1a761a5ef`），按 [成功带出裁决](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#p05-3-紫档准备裁决)。分支 `collab/p05-3-purple`，基线 `8570552b8`（蓝档分支头），开发 PR [#1354](https://github.com/oZlUche/packsoudc/pull/1354) 指向 `collab/p05-3-blue`，只含紫档增量。被测代码 `4db94d94d`（功能 `18f9de43c` + 对照补两例）。金档、P05-4、P06-1 关着。

## 做了什么

1. **局内按件记发现。** `RunState.found_marks`：编号 → 记下时的定义 id。和蓝档的按定义发现记在同一处 `note_found`（普通搜索 `last_new`、正常战利品 `fresh` 提交）。局中存读往返（没有不写键）。读档重挂（`fresh = false`）不补记也不抹。卖给商人成交（`_trade_committed` 的 gave）这一件作废，回购不恢复；没成交的拖动、撤单不走这条路，不影响。按定义的蓝档发现（`found_ids`）、来源记录、价格都不变。
2. **撤离结算认证。** `RunResult.certify` 只在 `settle()` 的撤离里跑（`estimate()` 不跑）：带出清单 `carried` 里的每一件，要这一局按件记过、记下时的定义 = 现在的定义、去向 `carried`、来源是 search 或 loot 且来源记录的定义一致；有一条对不上就不认。结果 `RunResult.extracted_found`（定义 id，去重排序）。托付（`entrusted`，撤离时也一样）、寄存没取回（不在 carried）、战败都进不了。
3. **局外。** `MetaState.extracted_defs`，`absorb` 只在撤离时并入 `extracted_found`，重复结算（`settled_runs`）直接返回不记。存档只在非空时写 `extracted_defs`（排好序），老档读出来是空，不按图鉴、发现、首制猜。原 forge 与补缺权益不动。
4. **门槛。** `StandardCraft.gate_why` 的 `extracted` 分支查 `extracted_defs`；没带出给「还没带出过它：搜索或战利品获得，随身撤离后解锁（托付不算）」（中英文）。报价、`GameFlow.standard_craft` 提交、`Smithy.can_forge(standard)` 都走 `why_closed`，同一门槛。
5. **配置（只在紫档分支）。** `craft_rules.json` 紫档 `{"on": true, "gate": "extracted", "recipes": ["smith_festering_blade"]}`；金档关。溃烂之刃铺 3 级、不要配方科技、没有材料格，三样点名材料按原补缺规则。关掉紫档 → 回到「这一档还没开」，`extracted_defs` 不抹，重开照旧能做。

## 测试

新套件 `tests/run/test_p05_purple.gd`（6 个方法）、`tests/ui/test_p05_purple_ui.gd`（1 帧，中英各一遍）。`test_p05_blue.run_rules`、`test_p05_craft.run_rules` 的「稀有度 3 关着」改成只断言金档关着（紫档见新套件）。

- `run_rules`：紫档开 / extracted / 只有溃烂之刃；金档关；魔导杖、秘银长剑、秘银锭、钟摆刃不进；铺 2 级给「要 3 级」；铺 3 级没带出给「还没带出过」；发现、图鉴、旧首制都不顶替；带出能做；关档回退、不抹、重开能做。
- `run_marks`：种子 472（`RunState.start`）受控搜索翻出的每件按件记；新战利品记；读档重挂、商店、仓库带入、对账不记；局中存读一条不少；读回后重挂不补不抹；卖出作废、回购不恢复；按定义发现不受影响。
- `run_certify`（对照，直接置结局）13 例：同一件随身撤离 → 认；仅发现（留在地上）、战败、托付后撤离、卖出回购、寄存未取回、甲发现只带出同定义乙（商店 / 读档重挂 / 仓库带入 / 局内合成）、定义变化、来源歧义 → 不认；寄存后取回 → 认；估算 → 不认。
- `run_absorb`：撤离收、战败不收（就算结果里有也不收）、同一局重复结算不记、存读逐字节、老档为空。
- `run_route`（真实撤离）：铺 3 级没带出 → 提交给原因、零变化 → `GameFlow.begin` 种子 271、标准套装（`data/loadouts/standard.tres`）、构筑小样 → 受控搜索翻出溃烂之刃（直接开首个普通搜索点、关遇敌搜三次）→ 从待拾取拿出放进背包（开局棋盘是空的，先摆一个包）→ 选付得起、没关的最近撤离点 **走过去**（路上照常结算）→ `GameFlow.extract()` → 认证 `["festering_blade"]`、局外记上 → 存盘、重载 → 尘制（扣工钱 150、尘 = 报价、无词条）→ 全真料（不扣尘、送一次词条）→ 混料（只有钢锭，尘补缺的、不送词条）→ 仓库 3 把 + 带回的原件在带回背包里 → 清进仓库，带尘制那把再出发（来源记仓库编号、不按件记发现）。种子 139 走 GameFlow 开局时路上力竭倒下，所以取 271（325、513 也走得到）。
- `run_guards`：没带出时直接调铁匠铺（standard）做不出、零变化；锁住的钢锭不自动用（报价写「锁住的 1 件」、尘补）、全真料不算它；仓库变了旧报价提交不了；差一块钱做不了；都零变化。
- `frame_festering_lock_and_quote`（zh、en）：铁匠铺 3 级没带出 → 说明「还没带出过」、打造灰着；带出过 → 尘制说明、能按、卷轴报价 = 现算报价；提交做出一把。

经济：溃烂之刃配方一直在 EconomyCheck / SpreadCheck 的全量配方里，导入照旧通过（1234 份资产、39 条警告，和蓝档一样），本批没有改任何价格、尘值、工钱。实卖、实炼分资源核对留给排查线按 QA-Blue-Gem 的做法复核。

命令（隔离 XDG 与 TMPDIR，Godot 4.7.1.stable.official.a13da4feb）：

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple     # 含 UI 帧，108 项，退出 0
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple /test_p05_blue /test_p05_craft /test_p05_blue_gem
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple_ui /test_p05_blue_ui /test_p05_smithy_ui /test_fonts_168   # 181 项，退出 0
bash tools/warnings.sh                                                     # 共 0 条
godot --headless --path . --script res://tools/import_content.gd          # 导入成功 1234 份，39 条警告
GODOT=/usr/local/bin/godot bash tools/test.sh --full
```

- 全量（被测代码 `4db94d94d`）：453 套件 61931 项通过，跳过 0，SCRIPT ERROR 0，非预期 ERROR 0，退出 0。日志 `docs/reports/testing/evidence/2026-12-14-p05-3-purple-1/full.txt`。
- 逐方法对照蓝档（二）全量（`1624a257b`，451 / 2111）：新增 7 个方法（上面两个新套件）；断言数变了 3 个：`test_p05_blue.run_rules` 23 → 22（「稀有度 3、4 关着」两条并成「金档关着」一条）、`test_buff_editor.run_ui_text` 2532 → 2533（一条新提示的中英文）、`test_p05_blue_gem.run_mage_route` 26 → 41（修复线程 QA-Blue-Gem 证据返修 `e71b14803`，在基线 `8570552b8` 里，不是本批改的）；删除 0。对 P04（`d69ef4011`）见 `methods.tsv`：新增 107、变了 2、删除 0。

## 未测与下一步

- 真实撤离路线用了受控搜索（直接开搜索点、关遇敌）和手动把收获放进背包，不是默认遇敌下的自然游玩；敌人掉率没测。
- 中英文只测了默认字号的文字和按键状态；三档字号、真人与实机待统一验证。
- 第二批（魔导杖、秘银附魔长剑，宝石格 real_only）等第一批核心验收后再做。
