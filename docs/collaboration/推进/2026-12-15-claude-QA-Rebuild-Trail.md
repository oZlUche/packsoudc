# QA-Rebuild-Trail（修复线）

- **来源**：排查 Codex 在 #1418 的评论 7739319215，以及 #1428 的评论 7739323720。一线已转回 P06-4 正式 4B，这一单没接，由修复线接手。
- **分支**：`fix/QA-Rebuild-Trail`，从 `collab/p06-5-rebuild` 48aa5d950（e0fc7c49b 的后继）拉出，PR 指回 `collab/p06-5-rebuild`。勿合并。

## 原因

`P06Rebuild.loss_state` 判 expired 时只比了 `charged_runs` 的条数和 `chances`。三条扣次记录哪怕是 `["a","a","a"]`、`["","",""]` 或 `[1,2,3]`，也会判成 expired。之后 5A 给出 eligible，冒充的记录就拿到了重建资格。

## 修复

改动只在 `core/run/p06/rebuild.gd`，新增 `trail_ok(record)`。expired 的条件是：remaining 为 0、没有进行中的一趟，并且扣次记录满足下面五条：

- 条数等于初始机会数，且大于 0。
- 每条都是字符串，并且形如远征编号：以 `run-` 开头，前缀后面还有内容（`ExperimentManifest.new_id("run")`）。
- 没有首尾空白。
- 互不相同。
- 都不是丢失那一局本身的 `run_id`。

不满足就判 `unconfirmed`，5A 给出 `not_final`。整个判定只读，不写账。

一线测试 `test_p06_rebuild.gd` 只改了一行夹具：五种状态那段的 `["r1","r2","r3"]` 改成 `["run-r1","run-r2","run-r3"]`，因为真实扣次记录都是远征编号。代码文件没有改。

## 测试

新套件 `tests/run/test_qa_rebuild_trail.gd`，37 项：

- 正例：三条不同的远征编号判 expired。存读当前行囊后给出 eligible，局外档一字不变。
- 冒充记录共 11 类：a/a/a、空串、1/2/3、三条相同、两条相同、含丢失那一局本身、不是远征编号、只有前缀、带首尾空白、混进字典、混进 null。
  - 每一类都判 unconfirmed。
  - 放进当前行囊和遗失登记簿各一次，`MetaSave.write`、新读回后，快照判定都是 not_final，局外档一字不变。
- 资格说明：登记簿里那份真到期的给资格，当前那份冒充的不给。
- 条数和机会数对不上：判 unconfirmed。

结果：

- 对照：新套件放在 48aa5d950 的 rebuild.gd 上，37 项里 34 项失败，见 `evidence/2026-12-15-qa-rebuild-trail/mutation_48aa5d950.txt`。
- 当前代码：test_qa_rebuild_trail 37 项通过；p06 九个套件 941 项通过。
- 警告：新增 0 条，只有 bake.gd 原有的 3 条（#1364）。

**待统一验证**：全量测试没跑。只构造了损坏记录，没有证实真实交易。存疑键的交易照旧暂停。
