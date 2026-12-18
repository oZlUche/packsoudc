# MOD-166 独立进程读回（两轮）

- 可测 SHA：本提交；Godot 4.7.1；隔离数据目录（XDG_DATA_HOME/HOME 指向临时目录），每条命令是一次单独开机。
- 写进程跑真实战斗后退出 134（与 MOD-152 同一宿主问题，档已写完）；读进程不打仗，退出 0。工具 134 不计全过。
- 读进程只凭盘上回放簿与统计核对，读前读后统计文件 md5 相同（只读）。缺 when、chapter 与缺增益定义列在 missing，不进 diff。

```
$ godot --headless --path . --script res://tools/mod_166_readback.gd -- --write
写进程 第 1 轮：{"replays":1,"round":1,"run_id":"run-1a288144e02-1ffc5099","stats_md5":"a27aacd68d80cd0f84546d451d173dae"}
退出码 134

$ godot --headless --path . --script res://tools/mod_166_readback.gd -- --read
读进程 第 1 轮：run=run-1a288144e02-1ffc5099 可还原=true 原因= 回放=1 统计=1 写时回放=1
  第 1 场：eligible=true why= diff=[] missing=["when", "chapter", "buff:bleed", "buff:decay"]
  统计文件 md5 读前=a27aacd68d80cd0f84546d451d173dae 读后=a27aacd68d80cd0f84546d451d173dae
退出码 0

$ godot --headless --path . --script res://tools/mod_166_readback.gd -- --continue
续玩走到 22（search）
续玩走到 32（battle）
写进程 第 2 轮：{"replays":2,"round":2,"run_id":"run-1a288144e02-1ffc5099","stats_md5":"c0c16854bf79fa2726f7446f30f800e4"}
退出码 134

$ godot --headless --path . --script res://tools/mod_166_readback.gd -- --read
读进程 第 2 轮：run=run-1a288144e02-1ffc5099 可还原=true 原因= 回放=2 统计=2 写时回放=2
  第 1 场：eligible=true why= diff=[] missing=["when", "chapter", "buff:bleed", "buff:decay"]
  第 2 场：eligible=true why= diff=[] missing=["when", "chapter", "buff:decay"]
  统计文件 md5 读前=c0c16854bf79fa2726f7446f30f800e4 读后=c0c16854bf79fa2726f7446f30f800e4
退出码 0

```
