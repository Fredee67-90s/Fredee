// bundle once, render many stills: node sheet.mjs <outdir> <frame,frame,...>
import {bundle} from '@remotion/bundler';
import {renderStill, selectComposition} from '@remotion/renderer';
import path from 'path'; import fs from 'fs'; import webpack from 'webpack';
const [out, frames] = process.argv.slice(2);
const dir = process.cwd(), video = process.env.VIDEO || '02_the_nine', full = process.env.REMOTION_LOOK === 'full';
fs.mkdirSync(out, {recursive: true});
const serveUrl = await bundle({entryPoint: path.join(dir, 'src/index.ts'), webpackOverride: (c) => ({
  ...c,
  plugins: full ? [...(c.plugins ?? []), new webpack.NormalModuleReplacementPlugin(/(^|\/)chars\/(rig|charparts|faceLight)$/, (r) => { r.request = r.request.replace(/chars\/(rig|charparts|faceLight)$/, 'chars_full/$1'); })] : c.plugins,
  resolve: {...c.resolve, alias: {...(c.resolve?.alias ?? {}), '@story': path.resolve(dir, 'src/videos', video)}},
})});
const opts = {browserExecutable: '/opt/pw-browsers/chromium', chromiumOptions: {gl: 'swangle'}, timeoutInMilliseconds: 600000};
const composition = await selectComposition({serveUrl, id: 'Preview', ...opts});
for (const f of frames.split(',').map(Number)) {
  const t = Date.now();
  await renderStill({composition, serveUrl, output: path.join(out, `f${String(f).padStart(4, '0')}.png`), frame: f, ...opts});
  console.log('frame', f, ((Date.now() - t) / 1000).toFixed(1) + 's');
}
