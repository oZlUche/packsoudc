# QA-Entrust-Coverage · MOD-266 回退后存档保护 r1 修复简报（fix-05）

2026-12-18 · [原单 #decision-266-295](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#decision-266-295) · [独立复现 #qa-266-295](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-266-295) · [检验线报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-18-qa-map-295.md) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-MOD10-Prev-Guard-r1.md) · 分支 `fix/QA-Entrust-Coverage-MOD10-Prev-Guard-r1` → PR 目标 `collab/mod-10-settle-r1`（[#1838](https://github.com/oZlUche/packsoudc/pull/1838)，勿合并）

## 1. 原因

主档坏、`.prev` 是唯一能读的一份时，`MetaSave.read` 用 `.prev` 读进来并记 `prev_used`，但这只进修复报告，GameFlow 不知道。之后每一次写局外档都走 `AtomicFile.write` 的常规轮换：先把现有主档（那份坏档）改名成 `.prev`。于是 `use_slot` 里的万神院迁移、回菜单或其他首次保存，都会把唯一能读的 `.prev` 换成坏档。新主档虽然可读，但在它落盘之前最后一份可读副本已经没了。

## 2. 修法

- `core/save/atomic_file.gd`：`write(path, text, keep_prev = false)`。`keep_prev` 时不轮换：`.tmp` 写好后直接换掉主档，`.prev` 原样留着；途中断电只剩 `.prev` 也照样可读。不传参的调用方（局内档、设置、修复报告等）行为不变。
- `core/meta/meta_save.gd`：`write(..., keep_prev)` 保护写完后把主档读回来，逐字等于这次写的内容且是 JSON 对象才算 OK（新 `verified`），否则回 `ERR_FILE_CORRUPT`。
- `core/settings/save_slots.gd`：`open` 多交一项 `prev_used`。
- `core/run/game_flow.gd`：`prev_guard` 由 `use_slot` 按这一位的 `prev_used` 重判；`save_meta` 和结算那一处写局外档都走新 `_write_meta`，保护在时带 `keep_prev`，写成并核对成功才放开，写失败、`writable()` 为假或只改内存都不放开。之后的保存恢复常规轮换。
- 槽位创建删除、存档格式、局内档、券整理、切槽候选都没动；不带入 #2221、#2225。代码 `7a668e825`。

## 3. 测试（新 `tests/run/test_qa_mod10_prev_guard.gd`）

照检验线 q266 的构造（999 金、匕首、仓库三张券 + 券袋一张；迁移标记缺全部 / 仅 MIGRATED / 仅 TEMPLES / 齐全）：

- 正常：读入后、回菜单后常规轮换与原来一致。
- 回退：读入后原 `.prev` 哈希不变；需要迁移的三组迁移写出可读主档并放开保护，标记齐全的一组不经迁移、回菜单首存时保住 `.prev` 再放开；之后的保存才轮换，`.prev` 一直可读。
- 阻写（目录占住 `.tmp`）：迁移与回菜单都写不成，主档、`.prev`、`.tmp` 原样，保护不放开；解阻后第一次冷启动写回时仍保住旧 `.prev`，第二次冷启动主档可读、恢复常规。
- 每次读入核资产（999 金、匕首、券共四张）、迁移标记各一次、`migration_log` 0。
- 切位隔离：第 1 位挂保护时切到正常的第 2 位不受影响、轮换照常，第 1 位 `.prev` 不被动；切回第 1 位重新挂保护，首存后 `.prev` 保留、放开。
- `AtomicFile` 本身：默认轮换、`keep_prev` 只换主档不留 `.tmp`；`verified` 只认逐字相等的 JSON 对象。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-18-qa-mod10-prev-guard/tests.txt)。

## 5. 并行与交接

- 交件时目标 `collab/mod-10-settle-r1` 仍是 `c986f411a`；并行 [#2250](https://github.com/oZlUche/packsoudc/pull/2250)（fix-02 MOD-276）不改本单任何文件。
- 未模拟断电和二次损坏；未测图形、实机。
- 接收人：检验线独立复测。
