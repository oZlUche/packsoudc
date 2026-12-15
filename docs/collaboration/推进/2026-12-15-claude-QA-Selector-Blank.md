# QA-Selector-Blank · 遗失筛选的空白定义 ID

修复线程，2026-12-15。缺陷记录：main `qa/未解决区/QA-Selector-Blank.md`，裁决原文见 #1393 评论 7732454039。被测分支 `collab/p06-3a-selector-r1`，提交 `c4d7c74c5` / `557edd023`。

- 原因：`P06LossSelector._valid` 对实物键做了去空白，但对行内 `def_id` 和 `eligible_ids` 只检查 `is_empty()`。所以纯空格或制表符的定义 ID 会被当成有效身份，空白行可能被选中。
- 改法：这两处都先 `strip_edges()`，结果为空就按身份缺失处理，返回 `invalid` 和空实物键。已有行囊时仍先返回 `pending`。不改输入，也不把名单静默裁短。
- 测试：新增 `run_blank_ids`，空白值用 `" "`、`"\t"`、`" \t "` 三种：
  - 只有行异常、只有名单异常、两侧同时异常，都返回 invalid；
  - 两侧都异常但已有行囊时，返回 pending；
  - 定义 ID 是 StringName 的空白行，也返回 invalid；
  - 对照组输入都干净时，选中 other。
  - 每次调用都核对输入没被改动。
- 结果：`-- p06_loss_selector` 236 项通过。在 `557edd023` 上跑同一组测试有 24 项失败，见 `evidence/2026-12-15-qa-selector-blank/mutation_557edd023.txt`。
- 未跑全量：只改了这个独立模块和它的测试。

待统一验证：无界面改动。
