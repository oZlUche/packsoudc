# MOD-519 独立进程对照

每例一行参数；每步：返回、主文件 / 上一份 / 临时文件、宿主读到（退 / 丢 / 合计）、独立账（退 / 丢 / 合计）。

| 参数 | 退出 | 步骤 |
|---|---|---|
| `--steps=a,b,read,read,consume,consume` | 0 | a err=0 文件100 账2/0/20；b err=0 文件110 账3/1/50；read 文件110 宿主3/1/50 账3/1/50；read 文件110 宿主3/1/50 账3/1/50；consume 文件000 宿主3/1/50 账空；consume 文件000 宿主空 账空 |
| `--steps=empty,retype,read` | 0 | empty err=0 文件000 账空；retype err=0 文件000 账空；read 文件000 宿主空 账空 |
| `--steps=bad,read,a,read` | 0 | bad 文件100 账空；read 文件100 宿主空 账空；a err=0 文件110 账2/0/20；read 文件110 宿主2/0/20 账2/0/20 |
| `--steps=a,block,b,read,consume` | 0 | a err=0 文件100 账2/0/20；block 文件101 账2/0/20；b err=12 文件100 账2/0/20；read 文件100 宿主2/0/20 账2/0/20；consume 文件000 宿主2/0/20 账空 |
| `--steps=a,b,read --off` | 0 | a err=0 文件100 账关；b err=0 文件110 账关；read 文件110 宿主3/1/50 账关 |
| `--steps=x` | 2 | bad_arg |
| `(空)` | 2 | bad_arg |
