# MOD-77 · 喘息减损与硬撑跨场结算（claude-2 认领）

- 卡：[MOD-77](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m77)，r1
- 线：claude-2
- 会话标记：`5058ba72269c`
- 认领时间：2026-12-18T01:46Z
- 基线：`b66bcfd863cb6a3e44c94223ef5e17d41704bf97`（MOD-20 #1831）
- 分支：`collab/mod-77-breather-endure-r1`，草稿 PR 回 `collab/mod-20-brutus-load-r1`，候选，勿合并
- 临时配测：无（独立起步）。
- 写入范围：本记录、同级 `MOD-77-evidence/`、新增 `core/run/mod_77/`、`tests/**/test_mod_77_*`、`tools/mod_77_*` 与对应 UID。
- 接线人：一线（正式宿主、共享存档、双语）。
- 交件点：03S3 喘息预约与 03P3 硬撑分开（背包预设、开战锁资格、战后结算、下一场生效）→ 损失、减免、层数与 40% 回复核对。
- 余量：本卡后 MOD-85 → MOD-97（待接 2）。

## 交件记录

- 代码：`core/run/mod_77/`（Mod77Keys、Mod77Config、Mod77Settle）；测试 `tests/run/test_mod_77_breather_endure.gd`；工具 `tools/mod_77_breather_endure.gd --table`；证据 [MOD-77-evidence/](MOD-77-evidence/)（table.md、calls.md）。
- 做法：新增两键 `loss.breather`（03S3）、`loss.endure`（03P3），写法同 MOD-20。喘息在背包预设，开战按种类锁资格（普通、精英可用，核心 not_fight），战中不能改预设、不能另开一场。战后 loss_of 一次，硬撑开着才 layers_after，层数下一场开战才装。关硬撑：旧层冻结，这一场不带层、不回血、不新积；重开照旧层。不屈科技照原值传入，战败保险不经本层。
- 验收：损失 0/1/4 × 科技 0/1/2 × 预约 → 0、1、4/3/3/3/2/2（取高、正损最低 1）；未存活不加层、耐力尽不再开战；封顶 5；重复战果回原结果不再扣；两层恰好 40% 不回、首次低于 40% 回 10、致死不回；关硬撑同场景不回。
- 测试：`test_mod_77 test_mod_20 test_p07_brutus_load test_layering` 1477 项通过（含两键交叉关闭），退出 0；工具退出 0。全量（e57e08f35）62100 项全部通过，只多一条本卡测试的未用变量警告，已在后续提交修掉（静态警告复查只剩 bake.gd 3 条基线）。
- 未测：正式宿主与存档未接；核心战原损失按调用方给（表里用 3）。

### 给 Codex 的问题

1. 新增两键名 `loss.breather` / `loss.endure` 是否可以？还是要并入 MOD-20 的键表？
2. 关硬撑那一场：本层把 03P3 从这一场的持牌里拿掉并带 0 层（不回血）。硬撑在关着时打输存活，也不加层（冻结）。是否认可？
3. 核心战的原损失按调用方给（演练默认普通 1、精英 2），核心战没有默认值。正式接线由宿主传入是否可以？
4. 耐力已尽后本层拒绝再开战（`mod77:down`），这是不是应交给宿主判？

余量：本卡后 MOD-85 → MOD-97（待接 2）。
