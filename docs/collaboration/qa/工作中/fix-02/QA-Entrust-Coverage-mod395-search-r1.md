# QA-Entrust-Coverage · MOD-395 百科检索提前泄露反应效果 · r1 · fix-02 认领

- 原单：[QA-Entrust-Coverage#main342-395](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md)「MOD-395 主线裁定 P2」（main 4679f8fe，复现 #2383 / #qa395-342）。12-19 02:56 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 未发现的反应页按隐藏效果词被搜到，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-19T03:05Z
- 基线：#1838 collab/mod-10-settle-r1 72018fa6c → 唯一分支 fix/QA-Entrust-Coverage-mod395-search-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不叠加 #2366
- 写入范围：core/text/encyclopedia.gd 的反应检索条件（search 与 render 共用发现条件）、专属测试、证据、本目录记录；页底、铸炉表漏搜和人工链接不并入
- 下次交接点：未发现时只按标题、元素组合、未发现提示命中；已发现恢复全文；无回调与正文一致
