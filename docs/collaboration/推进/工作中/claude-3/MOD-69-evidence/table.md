种子 12，路线 [1, 4, 5, 4, 1, 0, 4, 5, 9, 8, 9]，持 07P4

| 发现 | 步 | 到 | 资格 | 原规则 | 闸门 | 显示 | 调判定 | 成功 前→后 | 用时 | 返程盾 |
|---|---|---|---|---|---|---|---|---|---|---|
| 开 | 1 | 1 | first | first | open | first | 否 | 0→0 | 1 | 0 |
| 开 | 2 | 4 | first | first | open | first | 否 | 0→0 | 1 | 0 |
| 开 | 3 | 5 | first | first | open | first | 否 | 0→0 | 1 | 0 |
| 开 | 4 | 4 | 有 | 判 | open | 判 | 是 | 0→1 | 1 | 2 |
| 开 | 5 | 1 | 有 | 判 | open | 判 | 是 | 1→2 | 1 | 4 |
| 开 | 6 | 0 | start | start | open | start | 否 | 2→2 | 1 | 4 |
| 开 | 7 | 4 | judged | judged | open | judged | 否 | 2→2 | 1 | 4 |
| 开 | 8 | 5 | 有 | 判 | open | 判 | 是 | 2→3 | 1 | 6 |
| 开 | 9 | 9 | first | first | open | first | 否 | 3→3 | 1 | 6 |
| 开 | 10 | 8 | first | first | open | first | 否 | 3→3 | 1 | 6 |
| 开 | 11 | 9 | 有 | full | open | full | 否 | 3→3 | 1 | 8 |
| 关 | 1 | 1 | first | first | closed | first | 否 | 0→0 | 1 | 0 |
| 关 | 2 | 4 | first | first | closed | first | 否 | 0→0 | 1 | 0 |
| 关 | 3 | 5 | first | first | closed | first | 否 | 0→0 | 1 | 0 |
| 关 | 4 | 4 | 有 | 判 | closed | off | 否 | 0→0 | 1 | 2 |
| 关 | 5 | 1 | 有 | 判 | closed | off | 否 | 0→0 | 1 | 4 |
| 关 | 6 | 0 | start | start | closed | start | 否 | 0→0 | 1 | 4 |
| 关 | 7 | 4 | 有 | 判 | closed | off | 否 | 0→0 | 1 | 4 |
| 关 | 8 | 5 | 有 | 判 | closed | off | 否 | 0→0 | 1 | 6 |
| 关 | 9 | 9 | first | first | closed | first | 否 | 0→0 | 1 | 6 |
| 关 | 10 | 8 | first | first | closed | first | 否 | 0→0 | 1 | 6 |
| 关 | 11 | 9 | 有 | 判 | closed | off | 否 | 0→0 | 1 | 8 |
