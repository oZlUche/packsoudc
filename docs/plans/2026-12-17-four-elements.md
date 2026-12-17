# 地水火风 · 二至六枚有序星轨候选

> 本轮修订见[占星师十张质变与星轨来源](2026-12-17-astrologer-mutations.md)。保留配方、读取和正反关系。普通星轨效果统一从其他角色已定机制弱化，未配对的效果留空。以下旧数值、配方赠送与演示仅供对照，不作为当前投放表。

配合 [P08 星轨仪](2026-12-15-p08-packs.md)和[占星师](2026-12-17-astrologer.md)。地水火风共 72 种规律配方，长度 2～6 分别为 4、4、16、24、24 项。首批 48 项，包括[二至四枚的 24 项](2026-12-17-star-abilities.md)和[五、六枚 24 项能力表](2026-12-17-star-advanced.md)中的五枚 16 项、六枚 8 项。其余 200 条六枚排列留给扩展。

## 正反方向与主题

按固定方向读取，线尾不会自动反读。二、三枚共 8 项都是回文，各算一次。四枚全部 16 项反读均不在库中，保持独立。例如 ABCB 反读 BCBA，不自动获得第二种配方。五、六枚各 12 对，同一主题下各有两种独立效果、单独匹配与强化。合计 48 个主题、72 种效果。只有将每对合并为同一效果才会减到 48 种。同对一起解锁，避免反过来摆却无法体验另一半。

|五枚正反对|六枚正反对|
|---|---|
|ABCDA ↔ ADCBA|ABCABC ↔ CBACBA|
|ABDCA ↔ ACDBA|ABDABD ↔ DBADBA|
|ACBDA ↔ ADBCA|ACBACB ↔ BCABCA|
|BACDB ↔ BDCAB|ACDACD ↔ DCADCA|
|BADCB ↔ BCDAB|ADBADB ↔ BDABDA|
|BCADB ↔ BDACB|ADCADC ↔ CDACDA|
|CABDC ↔ CDBAC|BACBAC ↔ CABCAB|
|CADBC ↔ CBDAC|BADBAD ↔ DABDAB|
|CBADC ↔ CDABC|BCDBCD ↔ DCBDCB|
|DABCD ↔ DCBAD|BDCBDC ↔ CDBCDB|
|DACBD ↔ DBCAD|CADCAD ↔ DACDAC|
|DBACD ↔ DCABD|CBDCBD ↔ DBCDBC|

六枚使用 XYZXYZ，X、Y、Z 各不相同。例如 ABCABC 可用六格高级包直接摆，也可以在五格 ABCAB 后借火，或让猎户座补火。四格 ABCA 借水再补火也成立。入匣前先判当前线路，已有组合只强化。配方最长六枚，超过六枚的线路仍可用多出的元素强化。

## 计数条件

A 地、B 水、C 火、D 风。空格和同件重复覆盖先按 P08 去除，再从线头连续读取，正反不同。禁用范围是整本配方库，含未解锁配方。任何长配方的任意连续片段都不能等于更短配方。允许强化产生重复，例如 AAA 仍能激活 AA。若可跳过其他元素，ABA 已含 AA，三枚示例就不成立。

|长度|全部排列|排除已选短配方后|本层取法|纳入候选|
|---|---:|---:|---|---:|
|2|16|16|只收双同色|4|
|3|64|36|只收指定的两对往返|4|
|4|256|88|三色，第二、四位相同，排除禁串|16|
|5|1024|152|前四位全异，第五位回到首色|24|
|6|4096|224|保留所有剩余串供挑选|224|

逐层枚举共 5456 个串。每层先对所有更短已收录项做连续片段检查，再筛本层形状，不把同层其他备选当成禁串。最终 272 种，两两复核无短串内含。不能累加第三列。正式六枚限定前三枚各异、后三枚原样重复，六枚有 24 种，全表 72 种。

三枚若开放所有 ABA 变体，四枚 ABCB 的尾段 BCB 必被排除。现在三枚只收四项，四枚有 4×3×2 种三色形状，每个第二位有一个配对色不能当第三位，剔除 4×1×2 后剩 16。若四枚另限开头必须是 AB、BA、CD、DC，则只取 8 项，此时五枚仍取 24 项，六枚放开有 400 项，共 440 项。可见 272 取决于取法。

## 判定边界

严禁内含不排除相邻片段重叠。例如 AAB 已有 AA，追加 A 得 AABA，后段 ABA 比 AA 长。为免虚星抢走已有组合，按[星辰入匣](2026-12-17-astrologer.md)先判实物，已有组合只强化，空闲线路才补位。普通道具仍按最长、同长最靠前判定。

## 有序候选全集（含 200 条扩展备用）

### 2 枚 · 4 项

- A 起头　AA
- B 起头　BB
- C 起头　CC
- D 起头　DD

### 3 枚 · 4 项

- A 起头　ABA
- B 起头　BAB
- C 起头　CDC
- D 起头　DCD

### 4 枚 · 16 项

- A 起头　ABCB、ABDB、ACBC、ADBD
- B 起头　BACA、BADA、BCAC、BDAD
- C 起头　CADA、CBDB、CDAD、CDBD
- D 起头　DACA、DBCB、DCAC、DCBC

### 5 枚 · 24 项

- A 起头　ABCDA、ABDCA、ACBDA、ACDBA、ADBCA、ADCBA
- B 起头　BACDB、BADCB、BCADB、BCDAB、BDACB、BDCAB
- C 起头　CABDC、CADBC、CBADC、CBDAC、CDABC、CDBAC
- D 起头　DABCD、DACBD、DBACD、DBCAD、DCABD、DCBAD

### 6 枚 · 224 项

- A 起头　ABCABC、ABCABD、ABCADC、ABCDBA、ABCDBC、ABDABC、ABDABD、ABDACD、ABDCBA、ABDCBD、ACABCA、ACABCD、ACABDA、ACACAB、ACACAC、ACACAD、ACACBA、ACACBD、ACACDA、ACACDB、ACADBA、ACADCA、ACADCB、ACBACB、ACBACD、ACBADB、ACBDCA、ACBDCB、ACDABD、ACDACB、ACDACD、ACDBCA、ACDBCD、ADABCA、ADABDA、ADABDC、ADACBA、ADACDA、ADACDB、ADADAB、ADADAC、ADADAD、ADADBA、ADADBC、ADADCA、ADADCB、ADBACB、ADBADB、ADBADC、ADBCDA、ADBCDB、ADCABC、ADCADB、ADCADC、ADCBDA、ADCBDC
- B 起头　BACBAC、BACBAD、BACBDC、BACDAB、BACDAC、BADBAC、BADBAD、BADBCD、BADCAB、BADCAD、BCABCA、BCABCD、BCABDA、BCADCA、BCADCB、BCBACB、BCBACD、BCBADB、BCBCAB、BCBCAD、BCBCBA、BCBCBC、BCBCBD、BCBCDA、BCBCDB、BCBDAB、BCBDCA、BCBDCB、BCDACB、BCDACD、BCDBAD、BCDBCA、BCDBCD、BDABCA、BDABDA、BDABDC、BDACDA、BDACDB、BDBACB、BDBADB、BDBADC、BDBCAB、BDBCDA、BDBCDB、BDBDAB、BDBDAC、BDBDBA、BDBDBC、BDBDBD、BDBDCA、BDBDCB、BDCADB、BDCADC、BDCBAC、BDCBDA、BDCBDC
- C 起头　CABCAB、CABCAD、CABCDB、CABDAB、CABDAC、CACABC、CACABD、CACACA、CACACB、CACACD、CACADB、CACADC、CACBAC、CACBAD、CACBDC、CACDAB、CACDAC、CACDBC、CADBAC、CADBAD、CADCAB、CADCAD、CADCBD、CBACBA、CBACBD、CBACDA、CBADBA、CBADBC、CBCABC、CBCABD、CBCADC、CBCBAC、CBCBAD、CBCBCA、CBCBCB、CBCBCD、CBCBDA、CBCBDC、CBCDAC、CBCDBA、CBCDBC、CBDABC、CBDABD、CBDCAD、CBDCBA、CBDCBD、CDABDA、CDABDC、CDACBA、CDACDA、CDACDB、CDBADB、CDBADC、CDBCAB、CDBCDA、CDBCDB
- D 起头　DABCAB、DABCAD、DABDAB、DABDAC、DABDCB、DACBAC、DACBAD、DACDAB、DACDAC、DACDBC、DADABC、DADABD、DADACB、DADACD、DADADA、DADADB、DADADC、DADBAC、DADBAD、DADBCD、DADCAB、DADCAD、DADCBD、DBACBA、DBACBD、DBADBA、DBADBC、DBADCA、DBCABC、DBCABD、DBCDAC、DBCDBA、DBCDBC、DBDABC、DBDABD、DBDACD、DBDBAC、DBDBAD、DBDBCA、DBDBCD、DBDBDA、DBDBDB、DBDBDC、DBDCAD、DBDCBA、DBDCBD、DCABCA、DCABCD、DCADBA、DCADCA、DCADCB、DCBACB、DCBACD、DCBDAB、DCBDCA、DCBDCB

## 历史对照 · 两至五枚无序配比

下表只看各元素数量，不参与当前判定。

|元素枚数 n|按顺序排列 4ⁿ|一种元素|两种|三种|四种|无序配比 C(n+3,3)|
|---|---:|---:|---:|---:|---:|---:|
|2|16|4|6|0|0|10|
|3|64|4|12|4|0|20|
|4|256|4|18|12|1|35|
|5|1024|4|24|24|4|56|
|合计|1360|16|60|40|5|121|

每个配比对应四个非负整数之和等于 n。把 n 枚元素用三道隔板分为四组，得到上述组合数。已逐一枚举 1360 种排列并按地水火风排序去重。四格线合计 65 种，五格线再加 56 种。若只看哪些元素出现过，共 15 种集合。

### 旧配比明细

数字表示相同元素各有几枚。例如 2+1 是一对加一枚异色，谁占两枚会改变配比。

### 2 枚

- **2（4 种）**　地地、水水、火火、风风
- **1+1（6 种）**　地水、地火、地风、水火、水风、火风

### 3 枚

- **3（4 种）**　地地地、水水水、火火火、风风风
- **2+1（12 种）**　地地水、地地火、地地风、地水水、地火火、地风风、水水火、水水风、水火火、水风风、火火风、火风风
- **1+1+1（4 种）**　地水火、地水风、地火风、水火风

### 4 枚

- **4（4 种）**　地地地地、水水水水、火火火火、风风风风
- **3+1（12 种）**　地地地水、地地地火、地地地风、地水水水、地火火火、地风风风、水水水火、水水水风、水火火火、水风风风、火火火风、火风风风
- **2+2（6 种）**　地地水水、地地火火、地地风风、水水火火、水水风风、火火风风
- **2+1+1（12 种）**　地地水火、地地水风、地地火风、地水水火、地水水风、地水火火、地水风风、地火火风、地火风风、水水火风、水火火风、水火风风
- **1+1+1+1（1 种）**　地水火风

### 5 枚

- **5（4 种）**　地地地地地、水水水水水、火火火火火、风风风风风
- **4+1（12 种）**　地地地地水、地地地地火、地地地地风、地水水水水、地火火火火、地风风风风、水水水水火、水水水水风、水火火火火、水风风风风、火火火火风、火风风风风
- **3+2（12 种）**　地地地水水、地地地火火、地地地风风、地地水水水、地地火火火、地地风风风、水水水火火、水水水风风、水水火火火、水水风风风、火火火风风、火火风风风
- **3+1+1（12 种）**　地地地水火、地地地水风、地地地火风、地水水水火、地水水水风、地水火火火、地水风风风、地火火火风、地火风风风、水水水火风、水火火火风、水火风风风
- **2+2+1（12 种）**　地地水水火、地地水水风、地地水火火、地地水风风、地地火火风、地地火风风、地水水火火、地水水风风、地火火风风、水水火火风、水水火风风、水火火风风
- **2+1+1+1（4 种）**　地地水火风、地水水火风、地水火火风、地水火风风
