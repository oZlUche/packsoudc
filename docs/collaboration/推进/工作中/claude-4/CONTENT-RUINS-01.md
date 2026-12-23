# CONTENT-RUINS-01 · 魔法废墟新增一名普通敌人

- 线程：claude-4
- 会话：c4-72ec7b51
- 领取：2026-12-23 11:59 UTC
- 基线：5c345be3aa2c6a6c582d70ca06e3c6360bfe8745
- 分支：collab/content-ruins-01-r1
- 写域：data/authoring/enemies/ 下一个新 JSON、docs/plans/content-ruins-01.md、新敌人专属用例与 UID、本记录与证据
- 状态：已交件（r1），等 API 接入正式敌池

## 交件（r1）

新增普通敌人 **冲阵枪兵**（`spear_charger`）：开战那一刻两杆枪一起刺，头三秒最凶，刺完一轮就喘。只用现有装备和规则，没有新道具、没有配套地图。

- 设计稿：[content-ruins-01.md](../../../../plans/content-ruins-01.md)（定位、对照、配装、对策、投放、结算、美术与台词建议）
- 可测代码：`074ae979e`
- 数据：`data/authoring/enemies/spear_charger.json`
- 用例：`tests/enemies/test_content_ruins_01_spear_charger.gd`，从作者 JSON 导入到内存，敌池也只在内存加一行
- 原始读数：[table.md](CONTENT-RUINS-01-evidence/table.md)

### 命令与结果

| 命令 | 结果 |
|---|---|
| `run_tests.gd -- test_content_ruins_01` | 36 项通过 |
| `run_tests.gd -- test_builds_211` 等 6 个相关套件 | 2790 项里 8 项失败，去掉本卡敌人再跑仍是同样 8 项，是基线原有的 |
| `tools/warnings.sh` | 本卡文件 0 条（其余是基线原有） |
| `tools/check_content.gd` | 56 处，其中本卡 1 处：`spear_charger` 还没有生成资产，等 API 接入 |

快速层（12-23 补跑，头 `4ee19471a`）：70952 项里 20 项未过，另有 1 项未覆盖，SCRIPT ERROR 0，非预期 ERROR 0，EXIT 1。把这 14 个失败套件拿掉本卡文件再跑一遍，18 项照样失败，是基线自带；由本卡引起的 1 项是还没有 `spear_charger.tres`；另 1 项（Q119 补给散货定位）整套跑时失败、单跑套件时通过，与本卡文件无关联的证据只到这里。

### 接线前要先处理的（不在本卡写域）

1. **基线 `5c345be3a` 上 `tools/import_content.gd` 整个导不出东西**：`help_pages/encumbrance.json` 的中英文说明被判「写死的数字」，2 条错误，未产出任何资产。所以新敌人的 `.tres` 现在生成不出来，得先修这条。到 `origin/main` 读取时这个文件没有变化。
2. `test_barks_423` 要求每个敌人都有台词，接线时需一并加 `barks/spear_charger.json`，建议稿在设计稿里。`pendulum_foreman` 现在也缺台词，基线已因此失败。
3. `tests/fixtures/content_snapshot.json` 接线时按原流程更新。

### 未覆盖

- 正式出征、遇敌告知、开战、胜败、撤离的实走：要等敌池和资产接入。
- 掉落只核对了原掉落规则的结果都来自它身上，没有走真实结算。
- 3 档没有和同批敌人对照。档位 3 的配装偶尔会因为包满少带一件补给（40 份里 1 件），枪不会少。
- 玩家看得懂与否是推断，没有真人试玩。

### 想请 Codex 定

1. 建议投放：权重 1.0，废墟、深处两环，只进普通战点。是否同意？
2. 0 档只有一杆短矛、行为不明显，所以没有建议投到外缘。要不要外缘也见到它？
