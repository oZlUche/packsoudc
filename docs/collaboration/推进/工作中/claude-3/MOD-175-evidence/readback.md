# MOD-175 独立进程两轮续玩（可测 8aa8de536，Godot 4.7.1，隔离数据目录，每条命令单独开机）

```
$ godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --write
写进程 第 1 轮：局 run-1a288275588-cd832b1c 场次 1 收据 1 胜负 [true] 本局随机数 81bd2798
退出码 0

$ godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --read
读进程：局 run-1a288275588-cd832b1c 场次 1 收据 1 本局随机数 81bd2798
  序号 1：步 2 点 13 种子 45031334 胜 true
  旧收据：认领 { "battle:run-1a288275588-cd832b1c:2:": 1 } 歧义 0 冲突 0 开账前 0 未对应 0
  读回后再结算成功 0 次（应为 0）
退出码 0

$ godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --continue
写进程 第 2 轮：局 run-1a288275588-cd832b1c 场次 2 收据 2 胜负 [true, true] 本局随机数 81bd2798
退出码 0

$ godot --headless --path . --script res://tools/mod_175_battle_identity.gd -- --read
读进程：局 run-1a288275588-cd832b1c 场次 2 收据 2 本局随机数 81bd2798
  序号 1：步 2 点 13 种子 45031334 胜 true
  序号 2：步 4 点 32 种子 4267629749 胜 true
  旧收据：认领 { "battle:run-1a288275588-cd832b1c:2:": 1, "battle:run-1a288275588-cd832b1c:4:": 2 } 歧义 0 冲突 0 开账前 0 未对应 0
  读回后再结算成功 0 次（应为 0）
退出码 0

```
