# MOD-475 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 四槽 | `RulePartDef` 的 `trigger / cadence / cost / effect` | 四个字段各声明一个基类，`SLOTS` 定了固定槽序 |
| 计数 | `RulePartDef.filled` | 按 `SLOTS` 数非空的槽 |
| 首项 | `RulePartDef.part / root` | 按 `SLOTS` 顺序取第一个非空槽与它的基类；与赋值次序、JSON 键序无关 |
| 预览 | `RulePartDef.preview` | 只看首项：扳机走 `Glossary.trigger_text`，冷却（含轮读）写「每 N 秒」，其他节奏写类型名，费用与检查走 `describe`，效果走 `Glossary.effects_text` |
| 导入 | `ContentImporter.import_rule_part` | `_fill` 填字段（构件里引用构件、放错基类、未知类型都报错并把那一槽留空）→ 缺 id 报错 → `filled() != 1` 报错 → **照样** `register_rule_part`（有 id 就进登记表） |
| 引用 | `_resolve_part` | 找到登记的构件后只比 `root()`（首项基类），再 `ContentLibrary.instance_of` 复制首项 |
| 编辑器下拉 | `ContentLibrary.parts_for` | 取 `parts()` 的键 `sort()` 后按 `root()` 过滤；键是 StringName |
| 本卡 | `core/run/mod_475/` `Mod475PartSlots` | 独立按自己的槽表数已填槽、取首项、判基类，用只留首项的副本算预览，与上面逐项比；导入用临时上下文，真实库只读 |
