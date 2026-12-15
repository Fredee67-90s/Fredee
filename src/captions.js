// Captions are a DOM overlay composited over the canvas, which is how the
// reference's captions behave: flat 2D text, unaffected by the 3D camera.
// Style follows the measurements in analysis/STYLE_SPEC.md section 7:
// heavy sans, white, hard outline plus soft drop shadow, centred, with the
// hook's second line in amber, fading in and out over ~0.25s.
import { RENDER } from './config.js';

const AMBER = '#f5b73c';

export function installCaptionStyles() {
  const s = document.createElement('style');
  s.textContent = `
    #caps {
      position: absolute; left: 0; right: 0;
      top: 64.5%;
      display: flex; flex-direction: column; align-items: center;
      font-family: Inter, "DejaVu Sans", sans-serif;
      font-weight: 800;
      font-size: ${Math.round(RENDER.height * 0.0475)}px;
      line-height: 1.17;
      letter-spacing: -0.01em;
      text-align: center;
      pointer-events: none;
      white-space: pre;
    }
    #caps .l {
      color: #ffffff;
      text-shadow:
        -4px -4px 0 #000, 0 -4px 0 #000, 4px -4px 0 #000,
        -4px  0   0 #000,                4px  0   0 #000,
        -4px  4px 0 #000, 0  4px 0 #000, 4px  4px 0 #000,
        -5px  0   0 #000, 5px 0 0 #000, 0 -5px 0 #000, 0 5px 0 #000,
         0    6px 14px rgba(0,0,0,0.55);
    }
    #caps .l.accent { color: ${AMBER}; }
  `;
  document.head.appendChild(s);

  const d = document.createElement('div');
  d.id = 'caps';
  (document.getElementById('stage') || document.body).appendChild(d);
  return d;
}

export function updateCaptions(el, captions, t) {
  let active = null;
  let alpha = 0;
  for (const c of captions) {
    if (t >= c.in - c.fade && t <= c.out + c.fade) {
      const fIn  = Math.min(1, Math.max(0, (t - c.in) / c.fade + 1));
      const fOut = Math.min(1, Math.max(0, (c.out - t) / c.fade + 1));
      const a = Math.min(fIn, fOut);
      if (a > alpha) { alpha = a; active = c; }
    }
  }
  if (!active || alpha <= 0.001) { el.style.opacity = '0'; el.textContent = ''; return; }

  const key = active.lines.map((l) => l.text).join('\u0000');
  if (el.dataset.key !== key) {
    el.dataset.key = key;
    el.textContent = '';
    for (const line of active.lines) {
      const span = document.createElement('div');
      span.className = 'l' + (line.accent ? ' accent' : '');
      span.textContent = line.text;
      el.appendChild(span);
    }
  }
  // ease the fade so it does not pop
  el.style.opacity = String(alpha * alpha * (3 - 2 * alpha));
}
