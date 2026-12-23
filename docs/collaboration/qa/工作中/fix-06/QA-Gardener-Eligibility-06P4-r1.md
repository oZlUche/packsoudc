# QA-Gardener-Eligibility · 06P4 普通点仅靠嫁接多得 3 经验 · r1 · fix-06

- 任务：[QA-Gardener-Eligibility#taste-1817](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Gardener-Eligibility.md#taste-1817) P2：第一章持 06P4（+06S4，可加 06P3），普通点亲搜可生吃物未经移栽，只靠嫁接入囊后生吃得 3，按[裁定第六条](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#garden-a2)应为 0。
- 承载分支核实：规则在 `core/run/faith/p07_gardener_seed.gd`，T36 #1809（8e812ae49）该文件与演练与 L2-11 `81592b7c5`（代码 e00fab63e）无差异，缺陷源自 L2-11。修在 L2-11，不接管 T36；T36 合流时取用。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-17T15:00Z
- 基线：L2-11 #1626 `81592b7c5` → 唯一分支 `fix/QA-Gardener-Eligibility-06P4-r1` → PR 目标 `collab/p07-l2-11-gardener-seed-r1`
- 写入范围：`p07_gardener_seed.gd` 尝鲜资格判断、新测试与本单证据。不改嫁接入囊规则、来源历史、熬汤与其他牌。
- 状态：已交待复测。认领 `b0deff0db`，代码 `e6175f7d1`，[简报](../../../推进/2026-12-17-claude-QA-Gardener-Eligibility-06P4.md)。
- 下一交接点：两组构造样本（持 06P4+06S4；再加 06P3 占满前两种）嫁接后生吃得 0；合格移栽首种、自然收种跨章各 3，赠品与购买件 0 保持。
