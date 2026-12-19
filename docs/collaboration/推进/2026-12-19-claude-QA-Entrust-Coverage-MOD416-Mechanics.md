# QA-Entrust-Coverage MOD-416 难度机制下拉 r1（fix-03）

单：[main416](../qa/未解决区/QA-Entrust-Coverage.md#main416) P2；复现 [qa413-416](../qa/未解决区/QA-Entrust-Coverage.md#qa413-416)。
分支 `fix/QA-Entrust-Coverage-MOD416-Mechanics-r1` → `collab/mod-10-settle-r1`（基线 `72018fa6c`，交件时目标头未变）。认领 `649b23e73`，代码 `7d38f315d`。只改 `core/authoring/content_schema.gd` + 新测试；不叠加 #2392，不改存档、导入、难度玩法，不裁全局注册表。

## 原因

`DifficultyDef.mechanics` 是 `Array[RunMechanic]`。`ContentSchema.available_types(&"RunMechanic")` 查 `run_mechanic` 表，而它是 `run_module` 的旧别名（RunRegistry 第 243 行），列出全部 12 个模块。只有 erosion、hunters 继承 RunMechanic，其余十个塞进类型化数组时在 `property_form.gd:861` 报类型错误，数组仍空。

## 修复

- 新增 `ContentSchema.fits(table, type_name, class_id)`：顺着注册脚本的继承链比全局类名，是声明类或它的子类才算兼容；声明类没有脚本时不筛。
- `available_types` 只列兼容类型；`make` 遇到不兼容类型返回 null。
- 编辑器下拉（property_form）和网页编辑器的类型表（tools/editor_app/schema.gd）都走这两个函数，一起生效。没有写死名单，`run_mechanic` 别名表原样保留。

## 测试

`tests/authoring/test_qa_mechanics_416.gd` 49 项：
- 候选 = 注册表里实例为 RunMechanic 的那些（按实例判定，不写死）。erosion、hunters 在列；safe、node_storage、countdown、crafting、altar、buff、belt、wear、growth、honor 不列，按 RunMechanic 也造不出来。
- RunModule 字段照旧列全部模块并都能造；多表共用的 Effect 候选数不变；别名表未裁。
- 真实 PropertyForm 下拉：逐项选择、按「+ 添加」，数组 0 → 1，元素是 RunMechanic 且就是选的那一种，赋给另一份定义仍为 1。

放回原版时同套件失败 31 / 69（20 次 property_form.gd:861 报错）。17 个相关套件通过，变异 4/4，警告 0。证据见 [evidence/2026-12-19-qa-entrust-coverage-mod416-mechanics](../../reports/testing/evidence/2026-12-19-qa-entrust-coverage-mod416-mechanics/)。

## 未测

- 图形界面（真实鼠标点击、下拉展开）、网页编辑器界面、真人。
- safe 批量导入的拒绝路径未改，沿用原有校验；本 PR 未复测。
