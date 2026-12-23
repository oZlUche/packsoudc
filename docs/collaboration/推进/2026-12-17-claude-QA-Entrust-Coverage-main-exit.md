# QA-Entrust-Coverage · main 模块与面板测试收尾 r1 修复简报（fix-05）

2026-12-17 · [原单 #qa-1799](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1799) · [检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-module-input.md) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-main-exit-r1.md) · 分支 `fix/QA-Entrust-Coverage-main-exit-r1` → PR 目标 `main`（勿合并）· MOD-01 部分另见 `collab/mod-01-protection-r1` 上的 `2026-12-17-claude-QA-Entrust-Coverage-mod01-exit.md`

## 1. 原因

- **test_run_modules 每轮 9 个局**：一局 `RunState` 与模块、hook、信号 lambda 成环，要 `dispose()` 解环。`run_install_and_save`、`run_safe_module`、`run_module_roster`、`run_config_restart` 开的局（含读回的 `back`、`second` / `third` 重启后的局）用完没放；`run_switches`、`run_pause`、`run_shared_chapter`、`run_follow_config` 原本已放。
- **test_module_settings 退出纹理、RID 错误**：不是每轮增长（三轮对象 12906 / 12918 / 12920）。拆开看，只来自 `frame_pause_panel`（`Setup._game` 进地图）；未改动、同样进地图的 `test_pawn_184` 也报同类错误（纹理 196），不进游戏屏的 `test_stone_chips` 没有。在运行器收尾前清掉 `UiTheme` / `ItemPainter` / `EffectIcons` 的静态缓存，`test_pawn_184` 的纹理泄漏 196 → 136。结论：这批是界面脚本静态缓存（贴图、主题、字体，几十处 `static var`）在进程退出时晚于渲染服务器释放的收尾顺序问题，每个进游戏屏的套件都有，不随轮次增长。

## 2. 修法（只改测试）

- `tests/run/test_run_modules.gd` 新增 `_drop(runs)`（传局或流程，同一局只放一次），上述四个用例末尾与提前返回处放掉本段开的局。原断言、写失败与重复结算检查都没动。
- `tests/ui/test_module_settings.gd` `frame_pause_panel` 收尾放掉流程手上的局（与释放界面一起）。
- 代码 `6f85fdbf9`。

## 3. 自测

见 [results.txt](../../reports/testing/evidence/2026-12-17-qa-entrust-main-exit/results.txt)、[full.txt](../../reports/testing/evidence/2026-12-17-qa-entrust-main-exit/full.txt)。

| 筛选（图形） | 修前 59f2529e5 | 修后 |
|---|---|---|
| `/test_run_modules.gd` 三轮对象数 | 28168 → 50067 → 71966；退出 ObjectDB 69485、资源 3785 | 2616 稳定；退出无残留行；786 项通过 |
| `/test_module_settings.gd` | 三轮 12906 / 12918 / 12920；退出纹理 210 等 | 45 项通过；退出仍有纹理 202 等（见 §1，静态缓存） |

`--full`：60679 项 / 440 套件，SCRIPT ERROR 0；6 项失败与 13 条警告都在本分支没改的生产文件里（main 原样：`module_settings_panel.gd` 的「餐」字集 ×4 与「行动点」、add_theme_ 棘轮 82 > 75、警告 13 条），详见 full.txt。

## 4. 待 Codex 定与交接

- **静态缓存退出错误要不要清**（设计/范围选择，未改）：A 在测试运行器收尾时统一清各界面静态缓存（只动 `tests/run_tests.gd`，要逐个登记几十处缓存，漏一处仍报）；B 认定为进程退出顺序的已知噪声，登记进退出错误白名单，只盯「每轮增长」；C 生产代码加统一的缓存释放入口供运行器调用。建议 B，加多轮增长检查守住真正的泄漏。
- MOD-03、06、09 候选的单轮退出数（24319 / 42765 / 25664 对象）与不进局的 `test_stone_chips` 单轮 14805 同量级，属同类退出收尾；各候选自己开局的用例可照本单 `_drop` 写法在各自分支补，未派单本线不动。
- main 现有 6 项失败（字集「餐」、「行动点」、棘轮）不在本单范围，转主线。
- 接收人：检验线按原 repeat.py / observe.py 复测。
