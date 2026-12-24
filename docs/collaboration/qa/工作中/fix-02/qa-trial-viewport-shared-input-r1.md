# QA-Trial-Viewport · 共用送键辅助 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport#shared-input](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md#shared-input)，依 #1799 指定 fix-02；规范 [推进/验证方式.md#window-input](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/%E6%8E%A8%E8%BF%9B/%E9%AA%8C%E8%AF%81%E6%96%B9%E5%BC%8F.md#window-input)。T27 #1796 已合回，无返修占用；main 核对时无同范围持有人、无在途分支或 PR
- 分项：共用送键辅助，r1（不含 MOD-02，MOD-02 另见 #1805）
- 线程：fix-02（修复验收返修(二)）· 会话 e34ae2fe · 认领 2026-12-17T13:09Z
- 基线：main c9d6cf186f69e4b38ba20488f83ab79cc6cc33d2 → 唯一分支 fix/qa-trial-viewport-shared-input-r1 → 草稿 PR 目标 main
- 写入范围：新增 tests/support/headless_window.gd 及 UID、专属测试与回放样例、本目录交件记录；不改游戏窗口、正式输入和导出；不回改 T12/T16/T21/T27
- 已有等价辅助核对：main 的 tests/、tools/ 无 get_final_transform / determinant 用法，无现成辅助
- 下次交接点：辅助 + 专属测试（无头退化恢复、正常窄窗保持、无效变换拒绝、关闭重开、焦点、禁用恢复的负例）+ 回放样例，给出依赖清单与固定提交

## r1 交件（2026-12-17）

固定提交：`3626579e9240476ead16f123a212d44e11d0a4b2`

### 依赖清单（其他分支按需取用）

| 文件 | 用途 | 依赖 |
|---|---|---|
| `tests/support/headless_window.gd` + `.uid` | 共用送键辅助（preload 引用，无 class_name，不进全局） | 仅引擎 API（Window、DisplayServer、Logger/OS.add_logger，Godot 4.7.1） |
| `tests/ui/test_headless_window.gd` + `.uid` | 辅助自身的测试（可不取） | 上一行 |
| `tools/headless_window_replay.gd` + `.uid` | 回放样例（可不取） | 上两行 + `tools/cli_tool.gd`（main 已有） |

取用：`git checkout 3626579e9240476ead16f123a212d44e11d0a4b2 -- tests/support/headless_window.gd tests/support/headless_window.gd.uid`

### 接口

- `HW.ready(w, DESIGN) -> String`：开窗后调一次；返回 "" 可送键，否则返回窗口、尺寸、最终变换和显示服务，直接放进断言信息
- `HW.key(w, action) -> bool`：真实按下 + 释放；窗不可送键（未恢复、已关、变换不可逆）时不调 push_input、返回 false
- `HW.fit(w, design)`：只在显示服务为 headless 且窗口退化时，按 `open()` 公式（DESIGN × min(1, 可用 / DESIGN × 0.94)）补回并居中；已有实际尺寸（含窄窗）或图形模式一律不动，不放大
- `HW.keys_ok(w)` / `HW.why(w)` / `HW.wanted(w, design)`；参数不带类型，可安全传入已释放的窗
- `HW.ErrorTap`：Logger，`OS.add_logger(tap)` 后用 `tap.det_errors()` 断言过程中没有变换求逆错误

### 覆盖（按 推进/验证方式.md#window-input）

- 无头退化恢复：刚打开 1×1 判为不可送键、原因写明尺寸和变换、拒绝送键且不触发求逆；恢复到 open() 尺寸后可送键
- 正常窄窗保持：400×260 可送键且尺寸不变
- 无效拒绝：不在树里、没有内容缩放尺寸可依的 1×1 窗（不猜尺寸）、已关的窗
- 关闭重开：重开后再恢复，焦点从首键起
- 焦点与真实按下释放：Tab、回车（释放后触发一次）、Shift+Tab
- 全程变换求逆错误为 0（ErrorTap 断言）

### 结果

| 命令 | 结果 |
|---|---|
| 无头 `--script res://tests/run_tests.gd -- /test_headless_window` | 19 项，exit 0，det 0 条 |
| 图形 xvfb opengl3 同上 | 13 项（无头专属的 6 项跳过），exit 0，det 0 条 |
| 无头 `--script res://tools/headless_window_replay.gd -- --replay` | 7 步 0 差异，exit 0，det 0 条 |
| 图形 xvfb opengl3 同上 | 7 步 0 差异，exit 0，det 0 条 |

负例（改辅助后重跑测试）：

| 改动 | 结果 |
|---|---|
| 去掉恢复 | 7 项失败 |
| keys_ok 恒真 | 8 项失败，ErrorTap 抓到 10 条 det == 0 |
| 只送按下不送释放 | 1 项失败 |
| 图形模式也恢复 | 无头下测不出，要靠图形运行：窄窗不放大、图形窗本身已有实际尺寸 |

- warnings：本次新增 0 条（main c9d6cf186 基线已有 13 条，field_kit / run_module 等，非本单）
- test_font：基线已红 4 项（module_settings_panel.gd 的「餐」），非本单，本单文件无缺字
- 未做：按派单要求，没有回改 T12、T16、T21、T27、MOD-02（#1805 用的是等价的局部实现），这些在下次改到相关文件时再迁移
- 证据：[docs/reports/testing/evidence/2026-12-17-fix02-shared-input/](../../../../reports/testing/evidence/2026-12-17-fix02-shared-input/)
- 下次交接点：检验线独立复测；采纳后在开发线规范中指向本文件
