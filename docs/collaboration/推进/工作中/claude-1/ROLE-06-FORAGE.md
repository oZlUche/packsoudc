# ROLE-06-FORAGE · 园丁就地取材

- 任务：ROLE-06-FORAGE（发布/ROLE-06-FORAGE.md，Claude Desktop 指定 claude-1）
- 轮次：r1
- 线程：claude-1
- 会话标签：b0b78e430bd8
- 认领时间：2026-12-23T11:38Z
- 基线：b333a6a27a01dba382322c2d6ffff798ffed5d93
- 分支：collab/role-06-forage-r1，草稿 → main（候选，勿合并）
- 写域：core/run/roles/gardener_forage.gd、tests/run/test_gardener_forage*.gd、对应 UID、本卡记录。原搜索、掉落池、存档、角色注册只读。

## 交件 A1 记录

- 代码 83fd3dcb9 + 测试修正 d833306dd：`core/run/roles/gardener_forage.gd`（class GardenerForage）、`tests/run/test_gardener_forage.gd` 58 项。原搜索、掉落池、存档、角色注册未改。

### 规则（GardenerForage.settle，纯判定）

入参 `settle(ledger: Dictionary, node_id: int, got: Array, ctx: Dictionary)`。ctx 包含：
- `character`：角色 id，须为 `gardener`
- `kind`：搜索种类，只认 `SearchSession.KIND_SEARCH`
- `encounter`：遇到的敌人；非空表示这次搜索被中断
- `items`、`rules`、`extra`
- `seed`：可选。不传时按节点编号派生

返回 `{status, grant, pool}`。status 按以下顺序判定：

| status | 条件 | 记账 |
|---|---|---|
| `not_gardener` | 非园丁 | 不记 |
| `not_search` | 宝箱、挖掘、detached，或 search() 返回空 | 不记 |
| `already` | 该节点已记 done（深搜、回访、读档） | 不变 |
| `interrupted` | 遇敌中断 | 不记，不消耗保底 |
| `natural` | 这一批已有合法作物 | 记 done，granted 为空 |
| `granted` | 补一件 | 记 done，batch 含补件 |
| `empty_pool` | 当地池和园丁池都空（配置缺陷） | 记 done，避免反复重试 |

- **合法作物** `legal()`：苗圃 `Nursery.crop_for_seed` 有映射，排除唯一物和金银，共 17 种。按组分：药材 2、主食 5、蔬菜 6、水果 4，与设计表一致。默认作物的产物（麻绳、酸麦等）不算。
- **当地池** `local_pool()`：`SearchSession.candidates(rules, items, -1, extra)` 和合法作物的交集。这里已经排除了禁出标签、包、金银。交集为空时改用园丁池（17 种全集）。
- **抽取** `pick()`：先按组抽，权重为药材 20、主食 25、蔬菜 25、水果 30，只计池里有的组；组内等权。2 万次抽样各组偏差都小于 2%。随机数独立派生，不消耗搜索主随机数。

### 接线契约（GardenerForage.apply，供集成方挂在搜索提交点）

- 调用方式：`apply(session: SearchSession, run: RunState, result: Dictionary)`，在每次 `session.search()` 之后调用，result 传 search() 的返回值。
- 账本放在 `run.map.layout_meta["gardener_forage"]`，键为节点编号字符串，值为 `{"done", "batch", "granted"}`。它随地图存读，测试里 `RunSave.to_text → from_text` 后状态仍是 `already`。
- 补件用 `LootPacker.add` 放进同一个 `haul_box`，同时并入 `session.found`、`session.last_new` 和 `result.found`。不改 `searches_done`，不发经验，不触发额外抽奖。
- 派生种子：`hash([session.rng.state, node.id, "gardener_forage"])`。
- 角色 id 暂按 `&"gardener"`；角色注册和数据归集成方。测试里用【直接置位】`run.character_id`。

### 正负样本（真搜索）

- 首次成功搜索后，收获盒里至少有 1 件作物。补件并入本批 found 和 last_new，searches_done 不变。
- 同一节点深搜返回 `already`。读档后回到同一节点返回 `already`。另一个节点各算一次。
- 首搜遇敌（【构造】search_curve 1.0 加假遭遇）返回 `interrupted`，不记账，收获盒里没有补件。之后同一节点首次成功搜索才发。
- 非园丁不补、不记账，正常掉落照旧。
- 园丁这一批已有作物时返回 `natural`，收获盒不加件。样本用 search() 原有的 `fixed_finds` 让首搜附带一件黑豆（【构造】），不依赖掉率。
- 当地池全被排除（【构造】把作物标签全部加入 exclude_tags）时改用园丁池，照样补一件。
- 六局走查（Preview._run 种子 1～6，每个搜索点都用真随机遭遇）：首次成功搜索共 86 批，每批都有作物。其中 5 批自然带作物，81 批靠补发；遇敌中断 9 次，中断后重搜才发。补件分组为水果 32、药材 19、蔬菜 17、主食 13。

### 发现，供设计参考

- 标准搜索池里作物的权重只占约 3.6%，一批里自然带作物约 6%（86 批中 5 批）。设计稿估的是「12 点里 3 批原本就有、补 9 件」（约 25%），实际几乎每个点都要补，地面堆积会比设计稿估得多。设计要求的是「优先调品种分布，不取消保底」，所以这里只报告，不改。

### 未覆盖

- 搜索屏 UI 的显示和拖取、撤离入仓、苗圃首次播种解锁、出征和续玩的整条正式链路，都归集成方（API调动分配）。
- 林地移栽的独立收获规则不在本卡。

### 自测

- `test_gardener_forage` 58/58 通过。字符集无新字。warnings 与基线相同（基线 b333a6a27 已有 84 条，本卡新增 0）。
- 全量：本卡 70971 项中 19 项失败，与同环境跑的基线 b333a6a27 全量（70913 项中 19 项失败）是同一组 19 个套件，本卡没有新增失败。基线自带的这 19 项包括内容管线 JSON/.tres 不一致、字集缺字、裸数字、add_theme 棘轮、依赖方向、静态审计（test_buckle_77）等。
- 自查中修掉一处：第一版测试浅拷贝了共享的 standard 搜索规则，并改了它的 exclude_tags，导致后续 94 项失败；改为深拷贝赋新数组，并断言原规则未变。
