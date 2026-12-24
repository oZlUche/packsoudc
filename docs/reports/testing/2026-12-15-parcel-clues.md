# P06-4 r2 · 地图协会如何提示遗失包裹

2026-12-15，主 Codex。[一线 #1466](https://github.com/oZlUche/packsoudc/pull/1466) `085ff70457e6e19faea019321af407e5fdb6e3fc`，相对[上次开包验证](2026-12-15-parcel-open.md)的 `98877242d` 增加协会线索、地图标记、双语说明和取图工具。当前提交没有二线的 4B 模块。本轮只确认 [C6、C7、C11](../../collaboration/推进/P06.md) 的线索与提示部分。

## 可复现步骤

Linux，Godot 4.7.1.stable.official.a13da4feb。取该 SHA 的独立项目归档，复用导入缓存，隔离 HOME、TMPDIR 和 XDG 目录。每组画面另用独立用户目录。以下命令里的 tier 取 small、medium、large，lang 取 zh、en，out 为该组截图目录。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_parcel_trip
PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p06/parcel_trip_shot.gd -- "$out" "$lang"
```

导入与定向均退出 0。远征 87、界面 32，共 119 项断言，跳过 0。包含上次两套中的 93 项，本轮新增 26 项。图形进程六次均退出 0，未见脚本错误。逐组核对日志与五帧画面，共 30 张，实际输出 1600×900。共享目录未挂载，本轮原图与日志临时保存在 `/dev/shm/parcels-7eNCQAkx/085ff7045/`，不保证跨会话留存。[开发分支另附同场景截图](https://github.com/oZlUche/packsoudc/tree/085ff70457e6e19faea019321af407e5fdb6e3fc/docs/reports/testing/evidence/2026-12-15-p06-4-r2-trip)，与本轮取图分开。

## 实测结果

[图形工具](https://github.com/oZlUche/packsoudc/blob/085ff70457e6e19faea019321af407e5fdb6e3fc/tools/p06/parcel_trip_shot.gd#L53-L111) 构造三件遗失物，种子 1，出生后直接切换协会声望，六组均落在 11 号节点。

| 状态 | 画面与数据 |
|---|---|
| 未达调查 | 线索为空，地图无包裹圈和纸签。 |
| 调查 | 显示偏离目标中心的虚线范围，圈内有多个点。悬停不点名，不报风险。 |
| 结案 | 11 号点显示实线圈和双语对应纸签。悬停提示附近未见战斗，本例战斗和精英均为 0。 |
| 到点询问 | 显示开启后果和两个选择，未看到包内物品名称、件数、品质、价格或物品图标。 |
| 确认后 | 进入拾取界面，容器内三件。独立逻辑样本另验开启后线索为空。 |

[远征测试](https://github.com/oZlUche/packsoudc/blob/085ff70457e6e19faea019321af407e5fdb6e3fc/tests/run/test_p06_parcel_trip.gd#L234) 用种子 40 调整邻点类型与访问状态，对照未访问精英、已访问战斗和随机点，检验读取前后局外、局内及随机状态一致，替换原事件后无提示。种子 41 开启后清除线索。[界面测试](https://github.com/oZlUche/packsoudc/blob/085ff70457e6e19faea019321af407e5fdb6e3fc/tests/ui/test_p06_parcel_trip_ui.gd#L90) 核对默认、调查与结案时的悬停差异。没有独立证明所有地图和遮蔽条件。

## 异常与缺口

- **画面待核**。工具已进入地图阶段，结案画面上方仍显示挑选出生点的短提示。已交 [QA-Recovery-Hints](../../collaboration/qa/未解决区/QA-Recovery-Hints.md) 区分快速回放与实际游玩。未据此判定正常出发故障。
- **运行日志**。定向退出提示 ObjectDB 49154、资源 5403 及 PagedAllocator、RID 清理信息。图形退出有 GLES3 着色器、资源和 RID 清理信息，成因未判定。预期负例包括原事件被替换、开包时写入路径不存在，均按原用例拒绝。
- **未验证**。截图通过直接定位和调用确认触发，未证明真实走图、正常声望成长、鼠标命中、两种不同内容包裹的盲测、开包返图后首帧、4B 合流、完整回归或真人实机。下一交接按 [4 发布卡](../../collaboration/推进/发布/P06-4.md) 继续。
