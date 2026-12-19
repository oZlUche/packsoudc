# QA-Entrust-Coverage MOD-418 反应缩放上限类型 r1（fix-03）

单：[qa418-394](../qa/未解决区/QA-Entrust-Coverage.md#qa418-394) P2（移交 [main418](../qa/未解决区/QA-Entrust-Coverage.md#main418)）。
分支 `fix/QA-Entrust-Coverage-MOD418-Reaction-Max-r1` → `collab/mod-10-settle-r1`（基线 `be986b0e5`，交件时目标头未变）。认领 `419d8cf95`，代码 `0cb8a3ab5` + `d717d53d7`，测试补 `0248a8d0c`。只改 `core/authoring/content_importer.gd` 的 `_pull_reaction_scaling` 与新测试；不叠加 #2422，不改平衡。

## 原因

`_pull_reaction_scaling` 对 `per_stack` 查了类型，对 `max` 直接 `float(spec["max"])`。字符串 "abc" 得 0，而 0 = 不封顶，于是爆燃 N = 3 从 2 变 9；导入不报错，批量导入照常写出并覆盖旧资源。

## 修复

`max` 不是 int / float 时报 `effects[i].<字段>.max`（字段可以是 amount、stacks、duration_sec），这一行不记进缩放表；字段仍换成占位数，免得 `_fill` 再连带报一条。批量导入本就全有或全无，一条错误即整批不写，不覆盖已有输出。合法写法不变。

## 测试

`tests/battle/test_qa_reaction_max_418.gd` 51 项：
- "abc"、"2"、true、null、数组、字典六种错型都报错，指到 `effects[0].amount.max`，写错的行不进缩放表；stacks: n、按秒两种写法同样拦下。
- 合法对照：2 / 2.0 封顶为 2；0、−1、省略不封顶为 9；导出时是否带 max 照原样，重读值不变；按秒缺 max 仍报错；整数层数 per_stack 0.5 × 3 四舍五入为 2；n/2 在 N = 3 为 1，N = 1 跳过。

真实批量导入对照：原版退出 0 并覆盖资源；修复后退出 1、只报一条、哈希不变；合法原文退出 0。放回原版时同套件失败 20 / 51。16 个相关套件通过，变异 4/4，警告 0。证据见 [evidence/2026-12-19-qa-entrust-coverage-mod418-reaction-max](../../reports/testing/evidence/2026-12-19-qa-entrust-coverage-mod418-reaction-max/)。

## 未测

- 编辑器内导入、网页编辑器保存路径（同走 import_of，未单独走界面）。
- 其他字段的错误类型（本单只限反应缩放 max）。非法输入的整体提示另记建议。
- 图形、真人。
