# P07-L1-05 · 日神借明在出征中取回与作废

2026-12-16 · 主 Codex 核心验收 · [交接决定](../../collaboration/推进/acceptance.md#sun-live) · [#1540](https://github.com/oZlUche/packsoudc/pull/1540) [`4ee4858d9727b5c861be11460ff7742151ff07bf`](https://github.com/oZlUche/packsoudc/commit/4ee4858d9727b5c861be11460ff7742151ff07bf)

**本局两条主路径通过开发交接。** 对照[预览首段](2026-12-16-sun-run-preview.md) `080dbeb15`，[差异](https://github.com/oZlUche/packsoudc/compare/080dbeb15fe6549ccea19ee6028f48b7d703f10a...4ee4858d9727b5c861be11460ff7742151ff07bf)为实战 LIVE 从 false 改为 true，场景测试更新，新增图形工具与 UID。原候选入口仍需开启。未合并游戏代码，未确认正式开放。

## 独立实测

分别导出候选的游戏、表格和文档，使用隔离用户目录。Godot 4.7.1.stable.official.a13da4feb，Linux，Xvfb 1920×1200、OpenGL 3、Mesa llvmpipe。GODOT 指向上述可执行文件。先跑定向脚本，图形命令分别以 zh、en 和各自独立的 out 目录执行。

```bash
bash tools/test.sh --focus /test_p07_sun_run
PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_sun_run_shot.gd -- "$out" "$lang"
```

[核心 74 项](https://github.com/oZlUche/packsoudc/blob/4ee4858d9727b5c861be11460ff7742151ff07bf/tests/run/test_p07_sun_run.gd)和[场景 61 项](https://github.com/oZlUche/packsoudc/blob/4ee4858d9727b5c861be11460ff7742151ff07bf/tests/ui/test_p07_sun_run_flow.gd)，共 135 项断言，退出 0。脚本错误和运行器非预期错误统计均为 0。[图形工具](https://github.com/oZlUche/packsoudc/blob/4ee4858d9727b5c861be11460ff7742151ff07bf/tools/p07/p07_sun_run_shot.gd)两次退出均为 0，各 8 帧，日志均无脚本错误。抽看中文邀约、夜击取回、英文上一场与短战结束画面，截图仅用于本轮核对。

- 安德烈乌斯，种子 38，出生点 7。工具开启候选、预设日神资格和引导已读，调生命上限至 10000 让首战跨夜，控制经验进入普通选牌。通过场景方法操作。首战匕首在 0.6 秒和 6.6 秒分别命中，战记出现线索。普通选牌先跳过，再接受，战前确认受光件并核对存盘实例。
- A1 兑现。节点 26 狂战士，匕首 UID 7 在白昼让出 0.6，原始伤害从 5.6 降至 5。6.1122 秒同一匕首先命中，未取走。6.1256 秒指定制式短剑 UID 3 取回，原始值从 8 变 8.6。读出目标实际多损失 0.6，整笔净变化 0，本局记发现。
- A2 战终失效。节点 27 学徒法师，战前可回看上一场。6.0 秒战斗结束时没有合格夜击，0.6 全部作废。本场没有新增发现，本趟之前的发现仍保留。两场结束均清掉预约和锁定。未用这条先成功后失败的路线证明单独失败能否解锁。

| 双语运行日志摘录，伤害按万分位原值 | 让出 | 取回 | 作废 | 实际多损失 | 本场 discovered | dry |
|---|---:|---:|---:|---:|---|---|
| 26 cash | 6000 | 6000 | 0 | 6000 | true | false |
| 27 lapse | 6000 | 0 | 6000 | 0 | false | false |

## 缺口及交接

- 实际界面问题。英文大字第 7 帧两把制式短剑都写作 Issue Shortsword，缺少位置区分。未见扣错或套用到另一件。[QA-Sun-Run](../../collaboration/qa/未解决区/QA-Sun-Run.md) 已列证据和预览隔离待核范围。
- 退出诊断。定向退出报告 10717 个 ObjectDB 实例和 5205 个资源残留。图形退出有着色器、纹理等清理日志，虚拟显示不支持 V-Sync。尚未判定运行期影响，沿用原单。无另列预期负例错误。
- 引用。[二线简报](https://github.com/oZlUche/packsoudc/blob/3335a55729b255d51e511208669b3e71066a3487/docs/collaboration/推进/工作中/claude-2/P07-L2-02.md) 只增证据与记录，代码仍为 `ee903d303`。沿用[上次独立演练](2026-12-16-sun-run-preview.md)，不重复计数。二线报告快档 61450 项、443 套件、退出 1，归因为既有窗口错误与告警。主线未独立核实该归因或完整回归。
- 未验同种子同敌不选对照、全自然数值、跨局自然发现与偏好、实战全套边界、不同装备类型和护甲对照。中小字号、真人与实机待统一验证。下一步一线补交对照及完整简报，整合入口按 [L1-06](../../collaboration/推进/发布/P07-L1-06.md) 接续。
