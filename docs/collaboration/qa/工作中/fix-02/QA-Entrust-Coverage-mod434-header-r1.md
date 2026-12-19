# QA-Entrust-Coverage · MOD-434 导表表头映射 · r1 · fix-02 认领

- 原单：main 277da616 推进区 acceptance.md「五项复核后的修复范围」/ [QA-Entrust-Coverage](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md) MOD-434 P2（检验 #2484，临时工作簿两次脚本错误、进程返回 0）。12-19 07:57 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 XlsxReader 表头映射，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-19T08:05Z
- 基线：#1838 collab/mod-10-settle-r1 be986b0e5 → 唯一分支 fix/QA-Entrust-Coverage-mod434-header-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不带开发核查模块（#2454）
- 写入范围：core/authoring/xlsx_reader.gd 的 rows_as_dicts 表头校验、专属测试、证据、本目录记录；布尔正文、超界数字、注音、缺坐标另记不并入
- 下次交接点：先验证再映射；数字 / 布尔 / 重名表头、有数据无列名的列报文件 + 表 + 列位置，非法表不出部分字典；真正空白的间隔列保留；六张实表副本行数与内容不变
