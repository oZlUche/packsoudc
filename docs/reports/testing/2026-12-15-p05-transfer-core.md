# 2026-12-15 · P05-6 词条转移核心验收

**同一存档的正常转移通过开发交接，进入 [P05-7](../../collaboration/推进/P05-7.md) 汇总。** 同名装备确认区需补身份信息。跨档报价和异常档仍有限制。未放行阶段或开发 PR。

## 版本和方法

- [#1388](https://github.com/oZlUche/packsoudc/pull/1388) 的代码 [6117448fd](https://github.com/oZlUche/packsoudc/commit/6117448fd59cdd52e78ed8eddd227f294756b135)，父版 7f1f9ac2d。已核对从父版到候选的服务、计数、保存、界面和测试差异。分支头 7597e2d1e 相对代码仅增[开发简报及证据](https://github.com/oZlUche/packsoudc/blob/7597e2d1e41514e8fdc60bda3413904d5df9b4a9/docs/collaboration/推进/2026-12-15-claude-P05-6-transfer.md)和领单请求，未包含之后的父分支修复。
- 主 Codex 独立从 Git 导出该 SHA 的 assets、core、data、tests、tools、ui、project.godot 和 export_presets.cfg，在隔离 HOME、XDG 目录下使用 Godot 4.7.1.stable.official.a13da4feb。下列 godot 指该版本。导入及两套件退出码均为 0。[定向日志](evidence/2026-12-15-p05-transfer-core/headless.txt)记录核心 98、界面 126，共 224 项断言，跳过 0。统计范围仅限两套件。
- Xvfb 1920×1080，OpenGL 3 兼容渲染、Mesa llvmpipe，游戏窗口 1600×900。[探针日志](evidence/2026-12-15-p05-transfer-core/frames.txt)两次均退出 0，各生成五帧。查看了两种配置的确认及完成帧。探针由程序驱动控件，不覆盖真人操作。日志仅去掉临时目录和行尾空格。当前环境未挂载共享截图目录，实帧仅临时核对，仓库保留复跑命令与文本证据。

```sh
godot --headless --import --path .
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_transfer
PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1080x24 -nolisten tcp" godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p05/transfer_shot.gd -- /tmp/p05-shots zh
PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1080x24 -nolisten tcp" godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p05/transfer_shot.gd -- /tmp/p05-shots en
```

## 亲测与边界

| 范围 | 实测结果 |
|---|---|
| B8 正常消耗 | 从 1000 金和 1000 尘开始，鸢盾第二位贴边 1 换为钢圆盾留白 2。余额 980/990，第一条、原来源和出生槽数保留，第二位锁定。仅指定的钢圆盾消失，同款另一面仍在。重读相同，原请求和改指同款重交均不再扣款 |
| B8 拒绝与共用锁 | 选第一位会与保留的贴边冲突。该例、同物、跨品类、异档、余额不足、锁件、待选及挪位旧报价均按用例拒绝。刷新锁第二位后只可同位转移，转移后刷新仍锁第二位 |
| B9 部分 | 只读档、主动阻断临时文件写入均撤回，恢复后原报价只成交一次。插入转移后刷新和补槽的对照结果未变。这些是预期负例，无非预期脚本错误 |
| B11 界面部分 | 中英文三档字号通过控件测试。中文中号、英文大号实帧可见费用、不可撤销提示和两种操作，确认后金币为 980、鸢盾第二条为留白。发现下述辨识问题 |

**游戏界面问题。** [QA-Transfer-Confirm](../../collaboration/qa/未解决区/QA-Transfer-Confirm.md) 记录最终确认无法按仓库位置复核同名来源。未观察到正常路线误扣另一件。**环境提示。** 两次实帧运行各有一条虚拟显示驱动不支持切换垂直同步的警告，均输出完成帧。未发现本轮工具故障。

**引用检验线，未在此重复复现。** [跨档确认](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730787621)已在服务入口复现，未确认界面可触发。[归属冲突](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730680763)和[原条异常](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730717831)来自人为预置的异常档，尚无正常流程生成证据。相应路线暂缓放行。

**未验证。** B8 全库配对差集、B9 全部中断点、B10 实际经济循环、B11 自然掉落至再战及其他字号实帧、B12 合流候选全量由检验线接续。B1～B7 没有在本次重新全验。Claude 的全量对应 9f71ffcaf，不能替代最终候选报告。真人体验与实机待统一验证。
