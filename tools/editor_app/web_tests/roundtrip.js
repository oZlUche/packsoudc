// 468：「不改直接存」—— 把盘上每件道具、每个事件按页面自己的规范化（form.js 的 canon）原样发给后台再存一遍。
// 跑完看 git diff data/authoring：事件一个都不该变；道具里有几十件盘上的文件不是导出器的规范格式（键的先后、10.0 写成 10），
// 会被重排 —— Godot 窗口版存出来也一样，内容不变（拿 Godot 自己导出的那一份逐字节比过）。别的变化 = 页面把值弄丢了。
// .tres 每次存 Godot 都会换内部 id，不用看。跑完 git checkout -- data/ 放回。
// 先起后台（见 items_flow.js），再：NODE_PATH=$(npm root -g) node tools/editor_app/web_tests/roundtrip.js
const { chromium } = require('playwright');
const URL = process.env.EDITOR_URL || 'http://127.0.0.1:47800';
const TOKEN = process.env.EDITOR_TOKEN || 'abc';
(async () => {
  const browser = await chromium.launch({ args: ['--no-proxy-server'] });
  const page = await browser.newPage({ viewport: { width: 1600, height: 1000 } });
  const logs = [];
  page.on('pageerror', (e) => logs.push('pageerror: ' + e.message));
  for (const [html, hook, kind, key] of [['items.html', '__items', 'items', 'item'], ['events.html', '__events', 'events', 'event']]) {
    await page.goto(`${URL}/${html}?t=${TOKEN}`);
    await page.waitForFunction((h) => window[h] && window[h].S.cur, hook, { timeout: 30000 });
    const res = await page.evaluate(async ([hook, kind, key, token]) => {
      const { S, norm } = window[hook];
      const bad = [];
      for (const id of Object.keys(S.saved)) {
        const r = await fetch(`/api/${kind}/save`, { method: 'POST', headers: { 'X-Token': token, 'Content-Type': 'application/json' }, body: JSON.stringify({ [key]: norm(S.saved[id]) }) }).then((x) => x.json());
        if (!r.ok) bad.push(id);
      }
      return { n: Object.keys(S.saved).length, bad };
    }, [hook, kind, key, TOKEN]);
    console.log(kind, JSON.stringify(res));
    if (res.bad.length) process.exitCode = 1;
  }
  console.log(logs.join('\n') || 'no page errors');
  await browser.close();
})();
