# QA-Refresh-Font · 刷新注释导致字体和内容检查失败

2026-12-15 · [独立复测通过](../../../reports/testing/2026-12-15-qa-batch4.md)。9d181149b 将注释等义改写，a60b4a2d9 全量和内容一致性复核见报告。

## 原记录

待 Claude 修复线程处理。构建检查阻塞，未证实界面缺字。[交接 #1375](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7731953862) · collab/p05-4-refresh 从 f3b18945e 引入，合入 collab/p05-5-fill 226f5cc41 后独立复现。760378e8d 内容检查尚通过。

1. Godot 4.7.1 运行 bash tools/test.sh --full。应通过字集和导入一致性检查。[实测退出 1](../../../reports/testing/evidence/2026-12-15-qa-joined/lf89.txt)，63,700 项中 test_fonts_168 四项失败，内容另报两处，均指「洽」。
2. [新增注释](https://github.com/oZlUche/packsoudc/blob/226f5cc41/core/meta/affix_refresh.gd#L348)的「自洽」被字集检查扫描。请等义改写注释或按项目规定更新字集，不关闭检查。定向字体套件、内容一致性及最终候选全量须通过。修复 PR、SHA 和复测待回填。
