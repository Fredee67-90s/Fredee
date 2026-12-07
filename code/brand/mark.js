// The channel mark: the kit's own stickman, drawn flat so it survives a 24 px avatar.
// Boater hat + round head + dot eyes is the silhouette the videos actually use.
const INK = '#0d0b14', CREAM = '#fff2dd', AMBER = '#f5a524', SKY = '#4a86d8';
// head centred at (cx, cy) with head radius r; stroke width scales with r so it reads at any size
function stickman(cx, cy, r, {hat = true, shoulders = true, stroke = INK, fill = CREAM} = {}) {
  const sw = r * 0.14;
  const brim = r * 1.62, crown = r * 0.78;
  return `
  <g stroke="${stroke}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round">
    ${shoulders ? `<path d="M ${cx - r * 1.5} ${cy + r * 2.5} q ${r * 1.5} ${-r * 1.15} ${r * 3} 0 Z" fill="${fill}"/>` : ''}
    <circle cx="${cx}" cy="${cy}" r="${r}" fill="${fill}"/>
    <circle cx="${cx - r * 0.34}" cy="${cy - r * 0.05}" r="${r * 0.125}" fill="${stroke}" stroke="none"/>
    <circle cx="${cx + r * 0.34}" cy="${cy - r * 0.05}" r="${r * 0.125}" fill="${stroke}" stroke="none"/>
    ${hat ? `
    <path d="M ${cx - crown} ${cy - r * 0.72} l ${r * 0.1} ${-r * 0.5} h ${crown * 2 - r * 0.2} l ${r * 0.1} ${r * 0.5} Z" fill="${fill}"/>
    <ellipse cx="${cx}" cy="${cy - r * 0.72}" rx="${brim}" ry="${r * 0.2}" fill="${fill}"/>
    <path d="M ${cx - crown + r * 0.04} ${cy - r * 0.86} h ${crown * 2 - r * 0.08}" stroke="${AMBER}" stroke-width="${sw * 1.5}"/>` : ''}
  </g>`;
}
module.exports = {INK, CREAM, AMBER, SKY, stickman};
