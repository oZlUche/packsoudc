# QA-Action-Ledger#escape-13dd 修复证据（fix-03 r1）

- `suites.txt`：相关套件结果。
- `mutate.py` + `mutations.txt`：7 个变异（不看写档结果、失败不放回、不放回技能次数、不放回待战、回放只认请求号、不核页版本、失败后键不重开）都被两套新测试之一抓到。
- `warnings.txt`：只剩基线 3 条 bake.gd。

写失败的构造与检验线报告相同：在局内档的 `AtomicFile.tmp_path` 建空目录。
