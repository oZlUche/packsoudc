# 2026-11-30 UI 修复证据

运行引擎为官方 Godot 4.7.1（`a13da4feb`），原生操作使用云桌面 Sky。运行目录均隔离，未使用普通玩家存档。成熟样本沿用 [首轮样本生成器](https://github.com/oZlUche/packsoudc/blob/d5a61481e1bdaa9a67ee386c099c47af3ad7aa7d/docs/reports/testing/evidence/2026-11-28-ui-audit/prepare_fixture.py)，包含解锁设施、历史记录与末列物品；样本不证明正常解锁流程。

本环境没有 `/mnt/project-files`。截图、原始走查日志保存在 `/workspace/ui-fix-evidence/2026-11-30/`，归档为 `/workspace/ui-fix-evidence/2026-11-30-ui-fixes.zip`。按报告 387 约定，图片和原始走查日志不提交 Git；这里保存脚本、摘要与 SHA-256。工作区路径不是永久外部共享链接。

- `screenshots.json`：原图哈希；包括开发诊断、过程截图和验收候选。**文件名不是通过判据**，具体有效证据以报告列出的文件为准。
- `fold-comparisons.json`：三组导航各三次折叠与展开，共 18 对。整图有变化，内容区 `(265,152)-(1322,872)` 的差异像素均为 0，验证独立箭头不切换当前页面。此区域未包含左侧导航，不能单独证明导航子项显示正确；须结合整图审查。
- `contrast.json`：特定前景与实测平坦背景的 WCAG 反差计算，非全游戏颜色认证。
- `layout.json`：112 个真实容器布局结果；`failures` 为空。
- `validation.json`、`logs.json`：测试范围、退出状态和外部日志哈希。全量、初轮 UI 与最终集成 UI 回归均 EXIT=0；个别独立套件虽断言通过，仍因既有 PagedAllocator 退出错误 EXIT=1，未将它们标成脚本通过。

复现布局检查：用首轮生成器准备独立成熟样本后，以官方 Godot 运行：

```sh
/path/to/Godot_v4.7.1-stable_linux.x86_64 --headless --path /path/to/packsoudc \
  --script res://docs/reports/testing/evidence/2026-11-30-ui-fixes/check_layout.gd \
  -- /absolute/path/to/isolated/meta.json /absolute/path/to/output.json
```

重新计算截图摘要（需要 Pillow，不修改原图）：

```sh
python3 docs/reports/testing/evidence/2026-11-30-ui-fixes/summarize_evidence.py \
  /workspace/ui-fix-evidence/2026-11-30 \
  docs/reports/testing/evidence/2026-11-30-ui-fixes
```
