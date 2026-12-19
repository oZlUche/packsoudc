# QA-Entrust-Coverage · MOD-434 导表表头映射 · r1 · fix-02 认领

- 原单：main 277da616 推进区 acceptance.md「五项复核后的修复范围」/ [QA-Entrust-Coverage](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md) MOD-434 P2（检验 #2484，临时工作簿两次脚本错误、进程返回 0）。12-19 07:57 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 XlsxReader 表头映射，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-19T08:05Z
- 基线：#1838 collab/mod-10-settle-r1 be986b0e5 → 唯一分支 fix/QA-Entrust-Coverage-mod434-header-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不带开发核查模块（#2454）
- 写入范围：core/authoring/xlsx_reader.gd 的 rows_as_dicts 表头校验、专属测试、证据、本目录记录；布尔正文、超界数字、注音、缺坐标另记不并入
- 下次交接点：先验证再映射；数字 / 布尔 / 重名表头、有数据无列名的列报文件 + 表 + 列位置，非法表不出部分字典；真正空白的间隔列保留；六张实表副本行数与内容不变

## r1 交件（2026-12-19）

- 代码 `327a6c0c4`：只改 `core/authoring/xlsx_reader.gd`；新增 `tests/meta/test_qa_xlsx_header_434.gd`（+ uid）
- 原因：`rows_as_dicts` 把表头直接当键用，不做检查。
  - 数字或布尔表头会在 `String(值)` 处报脚本错误，这张表静默返回空，问题清单为空，导表进程返回 0
  - 重名表头会覆盖前一列
  - 空名列的数据挂到空键上；超出表头宽度的数据被丢弃
- 修法：`_header_keys` 先按全表最宽的一行验表头
  - 数字或布尔表头、重名、有数据却无列名（含越过表头的数据）：各记一条，写明文件、表名和列位置（`col_name`，跨 Z）
  - 有问题的表一行都不出。两个导表工具见问题即不写文件、以 1 退出，原资产不被覆盖
  - 真正空白的间隔列（空、null 或全空白，且下方无数据）保留；列名两边去空格
- 用例（40 项）：
  - run_qa_book：按检验线临时工作簿原样重造，走真实 `read`。keys 表重名 B、空名有数据 C、越过表头的数据 D，正好三条且不出行；number、bool 表各报 A 列表头不是文字
  - run_spacers：空白间隔列保留；短行只含已有列；缺表照旧报；表头行空而下方有数据时报 A 列
  - run_past_z：`col_name` 覆盖 A、Z、AA、AB、ZZ、AAA；28 列全部读进；表头止于 Z 而 AA、AB 有数据时报这两列；真实 xlsx 跨 Z 时各值归入对应列
  - run_real_tables：gods 四张、techs 两张的副本，行数和内容均同修前映射，无问题，原文件哈希不变；神明表「名称」改成数字后一位神都不出并报 B 列；科技表末尾重名报出
- 修前：原映射跑新用例，40 项中 13 项失败，另有 3 次脚本错误，exit 1（复现）
- 修后：40 项 exit 0
- 负例：4 个变异全部被抓，见 mutations.txt
- 邻近：test_characters_149 test_gods_104 test_qa_xlsx_header_434 test_techs_table 共 293 项，exit 0
- 实表：两个导表工具在本分支跑，均改 0 份、exit 0，工作簿未写回
- 全套 run_tests：63241 项 / 470 套件通过，SCRIPT ERROR 0，EXIT 0，耗时 1656 秒
- warnings：0 条
- 未覆盖（按裁定另记）：布尔正文、超界数字、注音段、缺坐标顺排；开发核查模块（#2454）未带入
- 证据：[docs/reports/testing/evidence/2026-12-19-fix02-mod434-header/](../../../../reports/testing/evidence/2026-12-19-fix02-mod434-header/)
- 下次交接点：检验线独立复测
