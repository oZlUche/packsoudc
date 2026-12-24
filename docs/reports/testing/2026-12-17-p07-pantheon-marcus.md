# P07-L1-23 A1 · 万神院协防入口

[候选 #1737](https://github.com/oZlUche/packsoudc/pull/1737) · [代码 4d90cabf8](https://github.com/oZlUche/packsoudc/commit/4d90cabf8ff08716b82ef749d9460fcd52b5dce3) · [任务](../../collaboration/推进/发布/P07-L1-23.md) · [退出码、日志节选和九帧哈希](evidence/2026-12-17-p07-pantheon-marcus/results.txt)

**主线独立验证通过 A1 的目录往返与协防计算。** A2 的军功牌入口尚未在本次版本接通。保留候选，未放行正式入口。

## 走查

从 371016350 核差异。c81c4de03 引入的 16 个文件逐份对照 [L2-19](https://github.com/oZlUche/packsoudc/commit/0cd1ce06dafa385b9cdf28a08f2a638df8bf8ab4)，到本次被测提交内容一致。检查分组目录的行来源和开窗适配，再从目录实开窗口。

| 操作 | 实测 |
|---|---|
| 中英文切到角色组，点「马库斯 · 多一面盾能多挡多少」 | 原十项 ID 和顺序不动，仅追加协防。无神明定义也可进入。开出 P07MarcusGuardWindow 的 add_up 路线，重复触发仍一窗 |
| 中文大字窄版按序加圆盾 2、3、4 | 从 5 到 7、9、11。第 5 帧显示主盾 5 加三面副盾合计 15 的 40%，格挡 11 |
| 同盘换安德烈乌斯，再切回马库斯，取掉圆盾 4 | 5 → 11 → 9，逐步回执与定向测试一致 |
| Esc 返回 | 角色组、滚动位置及原行焦点恢复。首帧与第 9 帧哈希相同，演练窗引用清空 |
| 另测天生格挡与身份不明的装备 | 天生 14 独立胜出。第三面身份不明时盾组从 9 降到 7，编号 103 保留为独立来源 |
| 角色缺失、候选关闭与旧回调 | 退回拾荒者或仅保留返回键。旧回调不重开。样本内全局随机、物品编号、账号、设置和存档文件检查通过 |

## 复现与范围

独立 Linux 副本，隔离 HOME，Godot 4.7.1.stable.official.a13da4feb，图形用 Mesa llvmpipe。三步退出码均为 0。核心 40、界面 56，共 96 项断言，两套件跳过及套件内未覆盖均为 0。共享截图目录未挂载，留步骤和哈希。

```sh
godot --headless --import
godot --headless -s res://tests/run_tests.gd -- /test_p07_pantheon_marcus
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1280x1000x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_pantheon_marcus_shot.gd -- "$HOME/shots274d90cabf8" zh narrow
```

- 运行结束时有资源释放错误，见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md#marcus-exit)。未据此判定实际游戏持续泄漏。角色缺失等为主动构造的负例。
- 本轮图形只走中文大字窄版。其余字号与英文图形、两项连续练习后同种子出发、正式出征、完整回归未验。真人和实机另列后测。下一步按 A2 提交核对军功牌入口与跨窗隔离。
