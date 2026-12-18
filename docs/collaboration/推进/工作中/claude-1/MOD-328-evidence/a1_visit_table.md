# MOD-328 A1 · 按声望的神殿拜访账本（tools/mod_328_visit_table.gd 输出）

| rep | sources | earned | occupied | chances | unlocked | earliest |
|---|---|---|---|---|---|---|
| -1 |  | 0 | 0 | 0 |  |  |
| 5 | node:temple_1 | 1 | 0 | 1 |  |  |
| 25 | node:temple_1 commission:pantheon_temple_25 | 2 | 0 | 2 |  | pantheon_temple_25 |
| 50 | node:temple_1 commission:pantheon_temple_25 commission:pantheon_temple_50 | 3 | 0 | 3 |  | pantheon_temple_25 |
| 100 | node:temple_1 commission:pantheon_temple_25 commission:pantheon_temple_50 commission:pantheon_temple_100 | 4 | 0 | 4 |  | pantheon_temple_25 |
| 125 | node:temple_1 commission:pantheon_temple_25 commission:pantheon_temple_50 commission:pantheon_temple_100 commission:pantheon_temple_125 | 5 | 0 | 5 |  | pantheon_temple_25 |
| 150 | node:temple_1 commission:pantheon_temple_25 commission:pantheon_temple_50 commission:pantheon_temple_100 commission:pantheon_temple_125 commission:pantheon_temple_150 | 6 | 0 | 6 |  | pantheon_temple_25 |

150 点时在副本上各走一次（同一座 brute）：

- direct brute: ok=true credit=（无） diff=chances,temples
- player brute: ok=true credit=pantheon_temple_25 diff=chances,choice,pick,receipts,states,temples
