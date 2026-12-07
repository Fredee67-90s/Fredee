import pw from '/opt/node-tools/node_modules/playwright/index.js';
const {chromium} = pw;
import fs from 'fs';
const b = await chromium.launch({args: ['--no-sandbox']});
for (const [svg, out, w, h] of [['pfp.svg', 'pfp.png', 800, 800], ['banner.svg', 'banner.png', 2560, 1440]]) {
  const p = await b.newPage({viewport: {width: w, height: h}, deviceScaleFactor: 1});
  await p.setContent(`<style>html,body{margin:0;padding:0;background:#000}svg{display:block}</style>${fs.readFileSync(svg, 'utf8')}`);
  await p.evaluate(() => document.fonts.ready);
  await p.waitForTimeout(300);
  await p.screenshot({path: out, clip: {x: 0, y: 0, width: w, height: h}});
  await p.close();
  console.log(out);
}
// avatar legibility: the real test is the 24 px circle in a comment thread
const p = await b.newPage({viewport: {width: 420, height: 160}, deviceScaleFactor: 2});
await p.setContent(`<style>html,body{margin:0;background:#181818;display:flex;align-items:center;gap:22px;padding:28px}
img{border-radius:50%}</style>
${[24, 32, 48, 88].map((s) => `<img src="data:image/png;base64,${fs.readFileSync('pfp.png').toString('base64')}" width="${s}" height="${s}">`).join('')}`);
await p.waitForTimeout(200);
await p.screenshot({path: 'pfp_sizes.png'});
await b.close();
console.log('pfp_sizes.png');
