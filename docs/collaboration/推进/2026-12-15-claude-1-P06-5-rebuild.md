# P06-5 基础版重建 · 第一步：占用扫描与资格快照 · claude-1 简报

2026-12-15 · [发布卡](发布/P06-5.md) · [P06 规则与 C1～C12](P06.md) · 认领记录 [工作中/claude-1/P06-5.md](工作中/claude-1/P06-5.md)

## 交接信息

| 项 | 内容 |
|---|---|
| 任务与轮次 | P06-5 r1 第一步，线程 `claude-1`，会话 `11b33520` |
| 分支与父版 | `collab/p06-5-rebuild`，父版 `9d505ca00`（P06-4 可玩代码） |
| 代码 | `6b01b44b6` |
| PR | [#1418](https://github.com/oZlUche/packsoudc/pull/1418) → `collab/p06-4-recovery`，候选，勿合并 |
| 本步交什么 | 资格证据：真实占用扫描和给二线 5A 的输入快照。**不宣称资格接通，也没有重建交易** |
| 还缺 | 二线 5A `P06RebuildEligibility.evaluate`（未交出）；P05 制造服务的稳定接口与可测 SHA（交易、铁匠铺入口） |
| 下一项 | 按[一线顺序](发布/README.md#claude-1)接 P06-3B（战败逐件去向）→ P06-2A → P07-1D；5A 或 P05 到了回本卡原分支 |

## 落地

- **可重建名单**：`data/authoring/balance/p06_rebuild.json` 的 `allowed`，初试为遗失行囊名单里传说及以上的装备，17 个，含 8 把独一红武。
- **占用扫描**（`core/run/p06/rebuild.gd`，`P06Rebuild.scan`）：只读，返回去重排序的占用类型和扫描是否完整。
  - 原件按行囊 key 认：局内带 `p06_pack` 标记的那件。在托付格里记 `entrusted`，在生效的匣里记 `sacrifice`，在棋盘、地上或走开后留在点上记 `run`。
  - 独一定义按定义 id 认任何一件：仓库、包架、带回的棋盘记 `warehouse`；待领记 `pending`；局内同上。别处还有（市场货架、敌人身上、待开战斗等，经 `UniqueItems`）记 `other_unique`，这份登记本身不算。
  - 非独一定义取回后就是普通物品，不再有键，所以只认局内原件。
  - 没有局外或定义库时 `complete = false`。
- **快照**（`snapshot`）：按 5A 卡的字段给 `def_id`、`item_key`、`allowed`、`registered`（记录读得懂）、`consumed`（记录的 `rebuilt`，交易阶段才写，现在都是 false）、`scan_complete`、`loss_state`（记录状态）、`occupancy`。
- **判定**（`evaluate`）：有 `res://core/meta/p06_rebuild_eligibility.gd` 就调它；没有只返回 `{eligible: false, reason: "module_missing"}`，不能当资格用。
- 铁匠铺入口、资格展示：没做。这个分支的铁匠铺页还是 P05 之前的版本，P05 的加工页改了同一个面板，等制造服务和 P06-6 整合时一起接，避免两边冲突。

## 同一件独一装备五种状态的快照

| 状态 | 怎么到 | `loss_state` | `occupancy` |
|---|---|---|---|
| 遗失中 | 地上放一件红武、战败 | `waiting` | 空 |
| 末趟可取 | 剩 1 次，同章再出发，走到点上原件落地 | `active`（0 次） | `run` |
| 已取回 | 拿进背包、撤离 | `recovered` | `warehouse` |
| 待领 | 从仓库挪到待领 | `recovered` | `pending` |
| 到期 | 末趟没取 | `expired` | 空，扫描完整 |

另有对照：市场货架上有一件同名独一物 → `other_unique`；只有登记 → 空；没有局外 → 扫描不完整。快照前后局外存档逐字相同。

## 自测

| 范围 | 命令 | 结果 |
|---|---|---|
| 本步 `tests/run/test_p06_rebuild.gd` | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_rebuild.gd` | 17 项通过 |
| P06 全部与相邻 | `/test_p06_`、`test_fusion_reform_c`、`test_fonts_168` | 10 个套件 839 项通过 |
| 全量 | `GODOT=/usr/local/bin/godot bash tools/test.sh --full` | 通过 60680 项断言，445 个套件；SCRIPT ERROR 0、非预期 ERROR 0；EXIT=1 只因静态警告门的 3 条旧 bake.gd INTEGER_DIVISION（#1364），本卡 0 条 |
| 静态检查 | `bash tools/warnings.sh` | 本分支新代码 0 条（只有 main 原有 `bake.gd` 3 条，修复在 #1364） |

## 没做和待定

- 5A 判定、真实交易（扣料扣费、新身份、旧索引失效、领取与恢复）、铁匠铺入口与资格展示：等上面两个接口。
- `loss_state` 的 `unconfirmed` / `permanent` 现在不会出现：P06-4 的记录只有 waiting / active / recovered / expired。
- 借用（`loan`）占用：试摆借用的东西不进局外，也没有带持久键，现在不扫。

## 第二步：接入 5A，资格说明（代码 `e0fc7c49b`）

- **5A 引入**：按代码 SHA `57c011f45` 只取 `core/meta/p06_rebuild_eligibility.gd`、`tests/meta/test_p06_rebuild_eligibility.gd` 和两个 UID，未改。`P06Rebuild.evaluate` 现在调真模块；`module_missing` 只在模块文件不在时出现。
- **遗失登记簿**（`MetaState.lost_book`）：新的一份遗失行囊进来时，终态（取回 / 到期）的旧一份先挪进登记簿（`archive_lost_pack`，同键不重复），下一次遗失不再冲掉已确认的损失。还在等追索的不挪。没有登记簿不写键，旧档逐字节不变；存读往返一致；读不懂的条目原样留着。
- **依据不全按未确认**（`P06Rebuild.loss_state`）：
  - waiting / active / recovered：记录完整就照报；recovered 在 5A 里算占用，取回过的旧键不能重建。
  - expired：还要机会用光（remaining 0）、没有进行中的一趟、扣过的趟数等于初始机会数，才报 expired；否则 `unconfirmed`（5A 判 not_final）。
  - 旧试验档没有窗口字段、读不懂、状态不认识：`unconfirmed`。
  - 「登记」另看原件字段（key / def / item / run_id / chapter / lost_at / chances / status），缺了就是 unregistered。
  - 重建标记 `rebuilt` 是 true 或读不懂都按用过算（already_rebuilt）。交易阶段写这个标记。
- **资格说明**：`P06Rebuild.report(meta, items, allowed, run)` 对登记簿里每份和当前一份各给一行 `{key, def_id, eligible, reason, text, snapshot}`，只读、可重放；`explain` 出中英一句话，有占用时括号里列出在哪（本局里 / 仓库 / 待领 / 已托付 / 牺牲匣里 / 追索点 / 借出 / 别处还有一件）。文案键 `rebuild.why.*`、`rebuild.where.*`。和面板解耦，铁匠铺入口随制造服务联调。
- **QA 存疑键**：QA-Recovery-Identity（取回后又卖掉，旧代码按「没取」记成到期）的修复在修复线 #1428（`6feea4699`），没并到本分支；在它合入前，本分支上这类记录仍可能被写成 expired。这里只能保证字段不全的不放行。

| 自测 | 命令 | 结果 |
|---|---|---|
| P06 全部 + 5A + 字体 + 不进随机来源计数 | `-- /test_p06_ /test_fonts_168 /test_fusion_reform_c` | 11 个套件 1004 项通过（含 5A 原测试 138 项；本卡新增 run_trust / run_book / run_explain） |
| 静态警告 | `bash tools/warnings.sh` | 3 条，都是旧的 bake.gd，本卡 0 条 |
| 全量 | `GODOT=/usr/local/bin/godot bash tools/test.sh --full` | `e0fc7c49b`：通过 60864 项断言，446 个套件；SCRIPT ERROR 0、非预期 ERROR 0；EXIT=1 只因 3 条旧 bake.gd 警告（#1364），本卡 0 条 |
