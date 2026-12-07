const fs = require('fs'), path = require('path');
const {INK, CREAM, AMBER, SKY, stickman} = require('./mark.js');
const font = fs.readFileSync(path.join(__dirname, '../node_modules/@fontsource/archivo-black/files/archivo-black-latin-400-normal.woff2')).toString('base64');
const FACE = `@font-face{font-family:'Archivo Black';src:url(data:font/woff2;base64,${font}) format('woff2');font-weight:400}`;

// ---- profile picture: 800x800, must survive being shown as a 24 px circle ----
const PFP = `<svg xmlns="http://www.w3.org/2000/svg" width="800" height="800" viewBox="0 0 800 800">
  <defs><radialGradient id="g" cx="50%" cy="38%" r="72%">
    <stop offset="0" stop-color="#1b1830"/><stop offset="1" stop-color="${INK}"/></radialGradient></defs>
  <rect width="800" height="800" fill="url(#g)"/>
  <circle cx="400" cy="400" r="352" fill="none" stroke="${AMBER}" stroke-width="26"/>
  ${stickman(400, 418, 178, {shoulders: false})}
</svg>`;

// ---- banner: 2560x1440. Every device crops to the centre 1546x423, so all type lives there. ----
const W = 2560, H = 1440, SW = 1546, SH = 423, sx = (W - SW) / 2, sy = (H - SH) / 2;
const BANNER = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
  <defs>
    <style>${FACE}</style>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#171430"/><stop offset="0.55" stop-color="${INK}"/><stop offset="1" stop-color="#0a0812"/>
    </linearGradient>
    <radialGradient id="glow" cx="50%" cy="50%" r="50%">
      <stop offset="0" stop-color="${AMBER}" stop-opacity="0.26"/><stop offset="1" stop-color="${AMBER}" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect width="${W}" height="${H}" fill="url(#bg)"/>
  <ellipse cx="${W / 2}" cy="${H / 2}" rx="1180" ry="470" fill="url(#glow)"/>
  <!-- price tags drifting outside the safe area: seen on TV, harmlessly cropped everywhere else -->
  ${[[300, 300, 0.5, -14], [2230, 320, 0.44, 11], [430, 1150, 0.42, 9], [2120, 1130, 0.5, -8]].map(([x, y, s, r]) => `
  <g transform="translate(${x} ${y}) rotate(${r}) scale(${s})" opacity="0.5">
    <rect x="-150" y="-100" width="300" height="200" rx="26" fill="#1d1a33" stroke="${AMBER}" stroke-width="7"/>
    <circle cx="0" cy="-66" r="16" fill="none" stroke="${AMBER}" stroke-width="7"/>
    <text x="0" y="52" font-family="Archivo Black" font-size="118" fill="${CREAM}" text-anchor="middle">.99</text>
  </g>`).join('')}
  <!-- safe area: every device crops to this 1546x423 box, so all type lives inside it -->
  <g transform="translate(${sx} ${sy})">
    ${stickman(196, 200, 94, {shoulders: false})}
    <text x="320" y="170" font-family="Archivo Black" font-size="110" fill="${CREAM}" letter-spacing="-2">ROUNDING</text>
    <text x="320" y="284" font-family="Archivo Black" font-size="110" fill="${AMBER}" letter-spacing="-2">ERROR</text>
    <text x="326" y="352" font-family="Archivo Black" font-size="31" fill="#a7a2c4" letter-spacing="2.4">WHY EVERYDAY THINGS ARE THE WAY THEY ARE</text>
    <rect x="1106" y="164" width="400" height="72" rx="36" fill="none" stroke="${SKY}" stroke-width="6"/>
    <text x="1306" y="211" font-family="Archivo Black" font-size="30" fill="${SKY}" text-anchor="middle" letter-spacing="1.6" textLength="300" lengthAdjust="spacingAndGlyphs">NEW SHORT FRIDAYS</text>
  </g>
</svg>`;
fs.writeFileSync(path.join(__dirname, 'pfp.svg'), PFP);
fs.writeFileSync(path.join(__dirname, 'banner.svg'), BANNER);
console.log('wrote svg');
