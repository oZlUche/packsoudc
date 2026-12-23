# P07-L1-13 A1 · 万神院分组与原位返回

2026-12-16 · [任务卡](../../collaboration/推进/发布/P07-L1-13.md) · [#1630](https://github.com/oZlUche/packsoudc/pull/1630) · [Claude-1 简报](https://github.com/oZlUche/packsoudc/blob/6f6c87c72212686cba8e2f393043d313256cb813/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-13-groups.md)

**接收原五项的分组、演练返回及资格失效回退。** 仅限默认关闭的候选。独立运行的是[代码 1d0d9738c](https://github.com/oZlUche/packsoudc/commit/1d0d9738c5927c889b223e9fb23e46dd735db6d5)。从 `bfc7766d3` 起核对分组规则、子窗、原面板入口、测试与取帧工具，未改出征战斗或存档格式。`e6010ed8d` 仅追加[开发侧截图](https://github.com/oZlUche/packsoudc/tree/e6010ed8d4abf5b9d2af49cee24626e3e6a9d7b5/docs/reports/testing/evidence/2026-12-16-p07-l1-13-groups)，`6f6c87c72` 为交件记录。

## 独立复跑

隔离项目与用户目录。Godot 4.7.1.stable.official.a13da4feb，Linux、Xvfb 1920×1200、OpenGL 3 兼容渲染、Mesa llvmpipe、Dummy 音频。导入退出 0。在项目根目录按下列参数运行，第二条对 zh、en 分别取 small、medium、large，输出目录逐组隔离。

```bash
xvfb-run -a -s "-screen 0 1920x1200x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /test_p07_pantheon_groups
PACKSDC_TEXT_SIZE="$size" xvfb-run -a -s "-screen 0 1920x1200x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_groups_shot.gd -- "$out" "$lang"
```

| 路线 | 观察与范围 |
|---|---|
| 目录规则 | 15 项。神明 earth、hunt、sun 与无信角色 faithless、opener 合并恰为原五项，每项只属一组。 |
| 窗口 | 69 项。换组回顶，狩猎、先手与假退、日神打开对应窗，关闭后回原组原行。返回营地焦点回免费演练。两套共 84 项，跳过 0，退出 0。 |
| 构造负例 | 移除日神定义后回狩猎，移除角色后空组消失，全空只留返回。恢复后重开五项可见，缺狩猎定义重开只列另两神，关候选无目录。用定义变化模拟，未实际跨存档。 |
| 1600×1000 自动图形 | 六组各 7 帧，退出均 0。神明 → 无信角色 → 先手与假退 → 返回 → 狩猎 → 返回 → 日神失效。六组都记录两次 BACK 焦点为真，GONE 剩 earth、hunt 且狩猎有焦点。目视抽核中英大号第 1、4、6、7 帧和组签。 |

## 问题与未测边界

- 当前组选中后深底深字，红色标记仍可辨。开发侧也提出未选中组对比度疑问。已并入 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md#groups-a1)，不影响已测切换。独立日志无脚本异常，退出有纹理、RenderingServer、ObjectDB 和资源残留，未测持续增长。未发现取帧中断。
- 按钮由信号触发。测试写入滚动值 24 后比较控件实际保留值，可能被夹到零。英文大号首屏下方有未完整显示的行，尚未证明键盘可到末行或长列表中段非零位置恢复。A2 接新演练后单验。未核真实跨档、扩展目录连续三项、演练后出征及阶段全量。真人体验与实机留待统一进行。
- 开发简报另报全量 68088 项、490 套件，进程退出 1。开发者归因于既有独占窗错误与静态警告，本轮未复核归因，不据此放行。共享路径 `/mnt/project-files` 未挂载，独立日志和原图仅暂存本机 `/workspace/scratch/p07-check-1637/` 下的 `tests.log`、`results`、`shots/`，未入库。
