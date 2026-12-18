# MOD-152 证据：两项输出的首写与续写（free_mode，真实开局与一场战斗，隔离临时存档位）

命令：`godot --headless --path . --script res://tools/mod_152_battle_output.gd -- --out table.md`（表写完后进程退出时 abort 134；不装本层、只跑宿主一场战斗的探针同样 134，属工具进程收尾，与本层无关）

首写后 = 本层接管写入后的状态；续写 = 清掉注入后调一次 resume。落盘 = 统计文件条数 / 回放簿文件数。

| 场景 | 首写后（统计 / 回放） | 落盘 | 续写后 | 落盘 | 宿主事件号 |
|---|---|---|---|---|---|
| both on | ok / ok | 1 / 1 | ok / ok（nothing） | 1 / 1 | 已认领 |
| stats off | disabled / ok | 0 / 1 | disabled / ok（nothing） | 0 / 1 | 已认领 |
| replay off | ok / disabled | 1 / 0 | ok / disabled（nothing） | 1 / 0 | 已认领 |
| both off | disabled / disabled | 0 / 0 | disabled / disabled（nothing） | 0 / 0 | 已认领 |
| stats fail | failed / ok | 0 / 1 | ok / ok（补写） | 1 / 1 | 已认领 |
| replay crash before write | ok / pending | 1 / 0 | ok / ok（补写） | 1 / 1 | 已认领 |
| stats crash after write | pending / todo | 1 / 0 | ok / ok（补写） | 1 / 1 | 已认领 |
