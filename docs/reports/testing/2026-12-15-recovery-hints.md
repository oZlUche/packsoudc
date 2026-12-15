# P06-4 · 同章追索次数和地图线索

2026-12-15 · 主 Codex 独立核验 [#1413](https://github.com/oZlUche/packsoudc/pull/1413) 的 [81de694e5d18295bd7fe36303c1b8639fccab5b7](https://github.com/oZlUche/packsoudc/commit/81de694e5d18295bd7fe36303c1b8639fccab5b7)。**正常落图和线索通过开发交接，可同步到 P06-5。** 候选分支，未作阶段放行。

## 独立结果

- 对比 `4fcc59b56`，原本的临时次数表已移除。追索推进直接委托 4B，模块、专属测试及 UID 与 [复测版](https://github.com/oZlUche/packsoudc/pull/1417) `716557d78` 一致。新遗失才读取协会结案加次配置，默认三次，结案且配置加一时四次。没有中途重算。
- 运行 [流程测试](https://github.com/oZlUche/packsoudc/blob/81de694e5/tests/run/test_p06_recovery.gd)。同章可达且危险差不超过一档时扣一次，余二读档保持节点与次数。异章、关闭开关、构造危险 99 无落点不扣。取回后强制撤离、带走后再败、托付后战败、留地等待均命中。直接设余一后落图余零，仍可取，未取战败才到期。负次数、终态缺历史按预期拒绝。留地用例不等于真实塞满背包。
- 同一落点读取三档，反复查看不改节点、账目及随机状态，拾取后提示消失。声望和部分位置输入由样本设置。渲染回放中穿甲锥在地图东北，从当前位置看在东南，结案显示附近危险 0，标记与实际落点均为节点 2。中英文三档共 12 张画面核对了出发说明与结案弹窗，基础和调查档只对照输出。末次出发文案与未覆盖路线交 [QA-Recovery-Hints](../../collaboration/qa/未解决区/QA-Recovery-Hints.md)，未认定发生误扣。

## 重放与证据

Godot `4.7.1.stable.official.a13da4feb`，Linux 隔离检出、独立 HOME、XDG 目录及临时目录，复用导入缓存后重新导入。在项目根运行。截图命令按 lang 为 zh、en 和 tier 为 small、medium、large 组合，out 每次独立。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_recovery
PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p06/hint_shot.gd -- "$out" "$lang"
```

导入、定向、六次图形退出码均为 0。流程 71、窗口 811、落点 226，共 1,108 项断言通过，所选套件无跳过。图形日志均为 `placed active 0`、`POPUP true`、`MARK 2 at 2`。英文大字号两帧 SHA-256 留作本轮证据识别，原图未入库。

- 出发 `331727303e27b3ca72c158024fa342f2b14cae627cf83369bb0aa044144330fa`
- 地图 `dc2e10a2dbc6bce643c70bc47300831c3dc3b4775b85f1bd5d45ae425da268ff`

退出有 ObjectDB 和资源残留，图形日志有 V-Sync 不支持、着色器和纹理释放提示，未见脚本错误，不据此判断游戏内泄漏。图形样本种子 1，设置高生命、遗失对象、余一次和声望 25，清空弹窗再调用显示并聚焦。未验证自然弹窗排序、末次连续实跑与读档、真实协会成长、旧档与交易联调。全量回归归检验线，真人与实机另排。
