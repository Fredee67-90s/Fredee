// Renders frames by driving the page deterministically in headless Chromium,
// then encodes with ffmpeg. Frame N is a pure function of N.
//
//   node render.js --out ../renders/motion-test-v1.mp4
//   node render.js --out ../renders/preview.mp4 --scale 0.5    (fast preview)
//
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import url from 'node:url';
import { spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';
// Playwright is installed globally in this environment and is resolvable by CJS
// (via NODE_PATH) but not by bare ESM import, so resolve it through createRequire.
const { chromium } = createRequire(import.meta.url)('playwright');

const HERE = path.dirname(url.fileURLToPath(import.meta.url));

function arg(name, def) {
  const i = process.argv.indexOf('--' + name);
  return i >= 0 ? process.argv[i + 1] : def;
}
const OUT    = path.resolve(HERE, arg('out', '../renders/motion-test-v1.mp4'));
const SCALE  = parseFloat(arg('scale', '1'));
const FRAMEDIR = path.resolve(HERE, arg('framedir', '../renders/frames'));
const KEEP   = process.argv.includes('--keep-frames');
const PAGE   = arg('page', 'index.html');   // index-film.html renders the full video

const MIME = { '.html':'text/html', '.js':'text/javascript', '.mjs':'text/javascript',
               '.css':'text/css', '.json':'application/json' };

function serve(root) {
  return new Promise((resolve) => {
    const srv = http.createServer((req, res) => {
      const p = decodeURIComponent(req.url.split('?')[0]);
      const f = path.join(root, p === '/' ? '/index.html' : p);
      if (!f.startsWith(root) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) {
        res.writeHead(404); res.end('not found'); return;
      }
      res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream' });
      fs.createReadStream(f).pipe(res);
    });
    srv.listen(0, '127.0.0.1', () => resolve({ srv, port: srv.address().port }));
  });
}

const ms = () => Number(process.hrtime.bigint() / 1000000n);

(async () => {
  fs.mkdirSync(FRAMEDIR, { recursive: true });
  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  for (const f of fs.readdirSync(FRAMEDIR)) if (f.endsWith('.png')) fs.unlinkSync(path.join(FRAMEDIR, f));

  const { srv, port } = await serve(HERE);
  const browser = await chromium.launch({
    args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox',
           '--hide-scrollbars', '--force-device-scale-factor=1'],
  });

  const tSetup0 = ms();
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });

  await page.goto(`http://127.0.0.1:${port}/${PAGE}`, { waitUntil: 'load' });
  await page.waitForFunction('window.__ready === true', null, { timeout: 60000 });
  const meta = await page.evaluate(() => window.__meta);
  const tSetup = ms() - tSetup0;

  if (errors.length) { console.error('PAGE ERRORS:\n' + errors.join('\n')); }
  console.log(`scene ready in ${(tSetup/1000).toFixed(1)}s | ` +
              `${meta.width}x${meta.height} @${meta.fps}fps | ${meta.supersample}x supersample | ` +
              `${meta.frames} frames | ${meta.triangles.toLocaleString()} triangles drawn`);

  const N = meta.frames;
  const tRender0 = ms();
  const times = [];
  for (let i = 0; i < N; i++) {
    const t0 = ms();
    await page.evaluate((n) => window.__renderFrame(n), i);
    await page.screenshot({ path: path.join(FRAMEDIR, String(i).padStart(5, '0') + '.png') });
    times.push(ms() - t0);
    if (i % 30 === 0 || i === N - 1) {
      const done = i + 1, avg = times.reduce((a, b) => a + b, 0) / done;
      process.stdout.write(`\r  frame ${done}/${N}  ${avg.toFixed(0)} ms/frame  ` +
        `eta ${(((N - done) * avg) / 1000).toFixed(0)}s   `);
    }
  }
  const tRender = ms() - tRender0;
  process.stdout.write('\n');

  await browser.close();
  srv.close();

  const vf = SCALE !== 1 ? `scale=iw*${SCALE}:ih*${SCALE}:flags=lanczos,` : '';
  const t0enc = ms();
  const r = spawnSync('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-y',
    '-framerate', String(meta.fps), '-i', path.join(FRAMEDIR, '%05d.png'),
    '-vf', `${vf}format=yuv420p`, '-c:v', 'libx264', '-preset', 'slow', '-crf', '18',
    '-movflags', '+faststart', '-r', String(meta.fps), OUT], { stdio: 'inherit' });
  const tEnc = ms() - t0enc;
  if (r.status !== 0) { console.error('ffmpeg failed'); process.exit(1); }

  if (!KEEP) for (const f of fs.readdirSync(FRAMEDIR)) if (f.endsWith('.png')) fs.unlinkSync(path.join(FRAMEDIR, f));

  const sorted = [...times].sort((a, b) => a - b);
  console.log(`\nMEASURED render times`);
  console.log(`  setup        ${(tSetup / 1000).toFixed(1)} s`);
  console.log(`  frames       ${(tRender / 1000).toFixed(1)} s for ${N} frames`);
  console.log(`  per frame    mean ${(tRender / N).toFixed(0)} ms | median ${sorted[N >> 1]} ms | ` +
              `min ${sorted[0]} ms | max ${sorted[N - 1]} ms`);
  console.log(`  encode       ${(tEnc / 1000).toFixed(1)} s`);
  console.log(`  total        ${((tSetup + tRender + tEnc) / 1000).toFixed(1)} s`);
  console.log(`  output       ${OUT}`);
})();
