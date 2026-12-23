# QA-Entrust-Coverage · MOD-364 战斗归档选名与保留 · r1（fix-06）

- 来源：[QA-Entrust-Coverage#decision-364](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#decision-364) P2（检验来自 #2339，[报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-19-qa-archive-calibration.md)）。
- 分支：`0c8123e0a`（#1838 `collab/mod-10-settle-r1`）→ `fix/QA-Entrust-Coverage-MOD364-Archive-r1`，认领 `c2cb66b76`，代码 `6436ef0c8`。

## 原因

BattleTraceWriter 写完调 `BattleArchive.prune`，选名用 `BattleArchive.new_stem`，问题都在这两处：
1. 清理按文件名字母序认新旧，同一秒 `-10` 排在 `-9` 前，第 10 场被当成旧的删掉。
2. 选名同一秒先用无后缀主干；逐场清理时第 1 场删了，第 3 场复用无后缀名，字母序排在 `-2` 前又被删。
3. 清理把目录里任何 `.txt` / `.jsonl` / `.replay.json` 都算场次（`0000_notes.txt` 被删）；选名只避让两种 JSON，只有同名 `.txt` 时被覆盖。

## 改动（只改 `core/battle/battle_archive.gd`）

- 新 `archives(dir)`：只认名字以 `yyyymmdd-hhmmss_` 开头且三份齐全的主干，按 `[时间, 同秒后缀数字（无后缀 = 1）]` 排，即写入次序。
- `prune` 改用 `archives`：只数、只删认得出的归档；来源不明、缺件的文件不计场次、不删。
- `new_stem`：同一秒的序号接着已有归档里最大的往上数（腾空的名字不复用）；三种后缀的同名文件或同名目录都避开。
- `stems()`、`list()`、BattleTraceWriter 的异步写入与回调约定、默认上限 200、目录、三件套格式不变。写入失败的那份缺件，不算场次，挤不掉上一份完整归档。

## 测试

新套件 `tests/battle/test_qa_mod364_archive.gd` 109 项，全在 `user://test_qa364/` 临时目录：真实写入（三场留二留第 2、3 场；同秒十场先留十再清至一留第 10 场；逐场留一每次留最新、不复用主干、回调一次、三件套齐）与构造命名（排序键、模拟 `stamp-N.txt` 不计不删）分列；混放笔记、单独同名文本、同名目录、写入失败、目录位置被文件占（零回调、阻挡文件字节不变）；默认 200 上限到 200 不删、再一场删最旧、笔记不动。撤回改动 45/109 失败。检验线原探针各组按预期（十场与逐场都留第 10 场，笔记、同名文本哈希不变，模拟文本清理 0）。相关 6 套件 578 项通过，警告 0。日志见 [evidence](../../reports/testing/evidence/2026-12-19-qa-mod364-archive/tests.txt)。

## 未测与交接

- 仅无头、临时目录；未在默认目录或真实档上跑，未测自然对局频率。
- `stems()` / `list()` 仍按字母序列出（同秒 `-10` 在 `-9` 前），只影响开发工具列表顺序，不在本单范围。
- 敌人或章节 id 若以 `-数字` 结尾，同一秒内的排序会被误读成后缀，现有内容没有这种 id。
- MOD-364 候选 #2321 只改 `core/run/mod_364/` 与自身测试、工具，不碰 `battle_archive.gd`，合流无文件冲突；它若按文件名字母序取最新场次，需改用 `BattleArchive.archives()`。

## r2 · 归属再收紧（检验线退回后续修，代码 `5b6c94074`）

- 退回：隔离目录里主干 `20200101-010101_notes` 的三种同名扩展文件（内容 QA-364-only）在写一场留一后被清理。r1 只看「时间开头 + 三份齐」，这三份正好满足。
- 改动（`core/battle/battle_archive.gd`）：归档 = 名字是完整的 `yyyymmdd-hhmmss_<种子>_n<点>_<章节>_<对手>[-N]`，三份齐，且回放文件以 `"version":1,"when":"…"}` 结尾（BattleTraceWriter 用 JSON.stringify 写、键按字母排，最后两个键固定；只读末尾 64 字节，不整份解析）。不符合的不计场次、不删、不覆盖。
- 测试：新套件增至 127 项，补三份笔记例、内容不对的合格名、改名副本、可读旧归档对照；默认上限用例改用有效归档。`tests/battle/test_balance_242.gd` 的上限用例原用空文件当归档，改为回放文件写本版结尾（其余断言不变）。r1 代码对照 9/127 失败；两层判定分别去掉 2/127、1/127 失败。相关 6 套件 596 项通过，警告 0。日志见 [evidence r2](../../reports/testing/evidence/2026-12-19-qa-mod364-archive/tests-r2.txt)。
- 不扩修：列表排序、注入部分写失败的回调。BattleTraceWriter 仍未改。

## r3 · 与 load_replay 同一标准（检验线第二轮退回后续修，代码 `afd36b77b`）

- 退回：主干 `20200101-010103_7_n1_free_mode_raider` 三件，replay.json 为 `{"notes":"meeting","version":1,"when":"today"}`。末尾正好是 `"version":1,"when":"…"}`，r2 计为归档；`load_replay` 却读不出，写一场留一后三件被删。
- 原因：r2 用「末尾格式」代替「读得出」，两处标准不一致。
- 改动（`core/battle/battle_archive.gd`）：
  - `_is_replay`：末尾检查只作快速排除，过了再用 `load_replay` 整份读，读得出才算归档。算不算场次、删不删，和开发工具列不列（`list()`）同一标准。
  - `load_replay`：`result` 不是 `JSON.from_native` 写出的字典（带 `type`）就直接返回空，不再往下转（原先会往控制台报 `float is not JSON-compliant`）。
  - `new_stem` 改用只看名字和三份齐全的 `_ordered(dir, false)`：它在主线程上跑，整份读两百份回放要 0.6 秒；名字合格的外来文件只会让序号往后跳，不影响次序，也不会被删。
- 测试：套件增至 207 项。新增 `run_same_tail_unreadable`：五种同尾读不出的回放（QA 原样本、result 是数字、result 是数组、前面夹文字、坏 JSON），各自不计、上限零也不删，连写两场留一后外来三件字节不变，开发工具列表不列；对照组同一主干放有效旧回放，照常计数、读得回来、写一场留一时三件一起清理。`test_balance_242` 上限用例的回放改为真正读得出的本版回放（`JSON.from_native({})` 作 result）。r2 代码对照 40/207 失败。相关 6 套件 676 项通过，无非预期 ERROR，警告 0。日志见 [evidence r3](../../reports/testing/evidence/2026-12-19-qa-mod364-archive/tests-r3.txt)。
- 代价：每写一场，工作线程上清理时整份读现有回放；200 份 53 KB 约 0.6 秒。主线程选名 3.6 毫秒。
- 不扩修：默认 200、回调、同秒次序、列表排序、注入部分写失败的回调、BattleTraceWriter 均未改。
