# QA-Gardener-Eligibility 06P4 r1 · 普通点仅靠嫁接不再得尝鲜经验（fix-06）

2026-12-17 · [原单#taste-1817](../qa/未解决区/QA-Gardener-Eligibility.md#taste-1817) · [裁定第六条](acceptance.md#garden-a2) · [认领记录](../qa/工作中/fix-06/QA-Gardener-Eligibility-06P4-r1.md) · 基线 L2-11 #1626 `81592b7c5` → `fix/QA-Gardener-Eligibility-06P4-r1` → `collab/p07-l2-11-gardener-seed-r1`

## 承载分支

规则在 `core/run/faith/p07_gardener_seed.gd`。T36 #1809（8e812ae49）的该文件与 `p07_gardener_seed_practice.gd` 与 L2-11 `81592b7c5` 无差异，缺陷源自 L2-11 代码 e00fab63e。修在 L2-11，不接管 T36；T36 合流时取用。

## 原因

`taste()` 只看持 06P4、该件计入囊中（`counted`）、来源属 OWN_HAND（自然 / 普通）。第六条要求同时看原始亲采资格：普通点须满足本章移栽，借土、嫁接只给入囊。普通点件没走移栽、只经嫁接（06S4）计入时，三项都满足，得 3。

## 改动（代码 `e6175f7d1`）

- 新增 `own_pick(rec, held, p, ch)`：自然件 = 本章，或持 06S2 且为上章交出的那一件（`s2.uid`、`from = ch-1`）；普通件 = 持 06P3、本章、本章前两种（`plain_first`）；其他来源 false。不读在手（进食先离手，`counted` 在离手前取）。
- `taste()` 在原条件后加 `own_pick`。嫁接、借土入囊规则、来源历史、熬汤、四种上限均不动。

## 自测

- 新增 `tests/run/test_qa_gardener_taste.gd` 19 项：持 06P4+06S4 无移栽嫁接后 0；加 06P3 但前两种已满（o2）嫁接后 0；合格移栽 3（再被嫁接仍 3）；赠品、购买件嫁接 0；06S2 跨章自然 3；旧章自然件只靠嫁接 0；本章自然 3；`own_pick` 不读在手、四种非亲手来源 false。
- `HOME=TMPDIR=/tmp/gga bash tools/test.sh --related qa_gardener_taste gardener_seed`：4 套件 2105 项 EXIT 0（[输出](../../reports/testing/evidence/2026-12-17-qa-gardener-taste/tests_after.txt)）；变异（跳过 own_pick）3/19 失败（[输出](../../reports/testing/evidence/2026-12-17-qa-gardener-taste/mutation_no_own_pick.txt)）。
- 检验线 [pool.gd](../../reports/testing/evidence/2026-12-17-qa-exit-garden/pool.gd.txt) 原样重跑：absent / third 0、valid 3、gift / shop 0、跨章 3，failures=0，EXIT 0（[输出](../../reports/testing/evidence/2026-12-17-qa-gardener-taste/qa_pool_rerun.txt)）。
- 演练回放中英各 36 步 0 不符；`bash tools/warnings.sh` 共 3 条，均为基线 bake.gd。

## 未测 · 交检验线

真实借土成交后生吃、旧章普通件、完整同名替身路径（原单列）；T36 合流后同版复测；全量 --full。
