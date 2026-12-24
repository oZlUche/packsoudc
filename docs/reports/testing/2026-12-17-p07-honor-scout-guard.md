# 军功牌换位、侦察抢先手和守卫留位

2026-12-17 · P07 主线独立定向验证 · [原始输出摘录及退出码](evidence/2026-12-17-p07-honor-scout-guard/results.txt) · [交接决定](../../collaboration/推进/acceptance.md#honor-scout-guard)

三个候选分别检出，未叠加合并。4 套共 1479 项断言通过，各选择器报告跳过 0。两项演练的自动回放与脚本一致，但 T09 的对照判词与设计不一致。仅确认下列范围，未执行全量回归或阶段放行。

| 任务与候选 | 检出提交 | 选择器 | 实测 |
|---|---|---|---|
| [L1-21 #1724](https://github.com/oZlUche/packsoudc/pull/1724) | `6fa09d786c425b8b2d2033846e72d660aa5f339b` | `/test_p07_marcus_honor_run_flow` | 30 项，地图背包 |
| [T08 #1723](https://github.com/oZlUche/packsoudc/pull/1723) | `d1f2f8d76a4302c89f6d7e82205b5c1fd2abccca` | `/ui/test_p07_trial_scout` | 249 项，界面、路线表和中英各 17 步 |
| [T09 #1722](https://github.com/oZlUche/packsoudc/pull/1722) | `0bff3159183021bbb4dd1db1b680f6644a2875af` | `/test_p07_trial_guard` | 1200 项，规则、界面、基准表和中英各 27 步 |

## 如何复核

Linux，Godot 4.7.1.stable.official.a13da4feb，每版独立 HOME。在对应提交先运行 `godot --headless --import`，再运行 `godot --headless -s res://tests/run_tests.gd -- <选择器>`。演练另执行以下命令，脚本分别取 `res://tools/p07/p07_trial_scout.gd` 和 `res://tools/p07/p07_trial_guard.gd`。末行尺寸参数依次用 `--narrow`（900 宽可用区）和 `--size=1280x1000`。

```sh
godot --headless -s "$script" -- --table
PACKSDC_TEXT_SIZE=large godot --headless -s "$script" -- --replay --lang=zh
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s "$script" -- --replay --lang=en "$size" --shot="$out"
```

初测 12 个进程和下述补测 4 个进程均退出 0。中文为无头大字回放，英文为虚拟显示大字回放。抽看英文侦察与留位、切角色、同值和失效画面，帧名见输出。两套演练回放均核了实例编号、全局随机流、隔离目录文件无变化。未用自动回放代替实际鼠标或键盘整局操作。

## L1-21 · 换位前先看收益

核对地图背包、拖放层、设置开关和换位比较，再走游戏地图打开的背包。构造 3 点银阶牌在 (3,2)，同名匕首竖放 (2,0)、(4,0)。悬停 (3,1) 预计空格 9 → 8、受益新增两件，改到 (2,2) 只增一件。原位、覆盖匕首和越界清掉预测。取消后棋盘、编号、随机流、点数和存档不变，重新放到 (3,1) 后两把匕首未动且空格为 8。拖动中移除匕首或改点数时旧预测失效。关开关仍可移动，布鲁图斯没有军功牌。

退出记录有 ObjectDB 11256、资源 5535、PagedAllocator 与 RID 清理信息，见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md#honor-exit)。未据此推断持续泄漏。未实测借包 17 → 16 → 17、精英后 7 → 10、读档、键盘及图形外观，这些留在后续交件。

## T08 · 同秒不算抢先

发布前追加 [32ad55e2c](https://github.com/oZlUche/packsoudc/commit/32ad55e2c8efa88ff7264ff81484b65ddc7a75b2)，仅把支付控件的三元表达式改为条件返回，并更名棋盘局部容器变量。重新导入、重跑同一界面套件和两种回放，249 项通过，两遍各 17 步均无偏差，11 帧英文截图的 SHA-256 与前版逐帧相同。断言只计一次。路线表沿用未变的核心。

本次新增界面及回放，沿用原核心，不重复计入上一轮规则套件。构造双路图，直达不探头时敌方 1.6 秒先动。报价不扣，支付 2 后双方同为 2.4 秒，不满足严格先动，撤回后能改付 3，敌方 2.8 秒，满足。绕行到 B 再付 2，额外用时 4，剩余 120，仍可抢先。改付 3 或先付 3 再绕路均为 5，超预算。错误入口同时列余量 140 与同秒，不相邻的 E 拒绝进入。撤销、非法移动、重进清空、关闭交还焦点符合回放期望。只验证演练，不外推正式战斗同秒调度。

## T09 · 空一位与格挡来源

复核规则、挑战窗及工具。三盾全装为 13，无空位。取下一面圆盾为 11，位置对调后按原编号追踪。失效鸢盾仍占位，剩 7，恢复后回到 13。先到的临时层为 11 时与留位盾组同值，格挡归临时层，降至 10 后盾组胜。铆钉挎包中锁子甲的 2 点不进盾组。A1 表 9 行无偏差。

第 14 步切其他角色，原规则 9、马库斯 11 正确，但仍以「还没达成」提示没有协防的角色。[QA-Trial-Guard-Contrast](../../collaboration/qa/未解决区/QA-Trial-Guard-Contrast.md) 跟进，暂缓此项判词。两种语言回放均为零不符，说明脚本期望也需对照规则。

英文图形启动均提示驱动不支持切换垂直同步，未中断回放。未验证全部语言字号组合、真实目录接线、不同候选合流、真人体验及实机表现。真人和实机统一后测。
