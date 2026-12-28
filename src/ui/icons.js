// Small drawn icons, as SVG text. Pure: no page needed. Colours follow the tape ribbons.

export const RIBBON = { crimson: '#b3202c', amber: '#d98a24', verdigris: '#3f9a86', bone: '#d3c8a8' };

const svg = (w, h, cls, body) => `<svg class="${cls}" viewBox="0 0 ${w} ${h}" aria-hidden="true">${body}</svg>`;

const reel = (x) => {
  const spokes = [0, 60, 120].map((a) => `<rect x="${x - 6}" y="41" width="12" height="2.4" fill="#17130f" transform="rotate(${a} ${x} 42.2)"/>`).join('');
  return `<g class="reel"><circle cx="${x}" cy="42.2" r="8.6" fill="#e8e0ca"/>${spokes}<circle cx="${x}" cy="42.2" r="2.6" fill="#17130f"/></g>`;
};

/** A microcassette with its ribbon colour across the label. `spin` turns the reels. */
export function cassetteIcon(ribbon, { spin = false, number = '' } = {}) {
  const c = RIBBON[ribbon];
  return svg(108, 72, `cassette${spin ? ' spin' : ''}`, [
    '<path d="M6 4h96a4 4 0 0 1 4 4v56a4 4 0 0 1-4 4H88l-5-9H25l-5 9H6a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4z" fill="#26242a" stroke="#0c0b0e" stroke-width="2"/>',
    `<rect x="11" y="9" width="86" height="46" fill="#ddd2b2"/><rect x="11" y="9" width="86" height="10" fill="${c}"/><rect x="11" y="21.5" width="86" height="2" fill="${c}"/>`,
    `<text x="15" y="17" font-family="Courier New, monospace" font-size="8" font-weight="700" fill="#17130f">LEDGER ${number}</text>`,
    '<rect x="21" y="29" width="66" height="26" rx="13" fill="#3a2a1e"/><rect x="45" y="34" width="18" height="16" fill="#120d0a"/>',
    reel(35), reel(73),
    ...[[7, 9], [101, 9], [7, 62], [101, 62]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="1.9" fill="#8d8a80"/>`),
  ].join(''));
}

/** The empty slot a missing tape leaves in the case. */
export const emptySlot = () => svg(108, 72, 'cassette empty', '<path d="M6 4h96a4 4 0 0 1 4 4v56a4 4 0 0 1-4 4H88l-5-9H25l-5 9H6a4 4 0 0 1-4-4V8a4 4 0 0 1 4-4z" fill="none" stroke="#2a2622" stroke-width="1.6" stroke-dasharray="5 4"/>');

/** A full-size video cassette, label up. */
export const videoIcon = () => svg(108, 72, 'cassette video', [
  '<rect x="2" y="5" width="104" height="62" rx="3" fill="#1b1a1e" stroke="#0c0b0e" stroke-width="2"/><rect x="24" y="11" width="60" height="30" fill="#e9e2cc"/><rect x="24" y="11" width="60" height="5" fill="#3f9a86"/>',
  '<text x="28" y="26" font-family="Courier New, monospace" font-size="8" font-weight="700" fill="#2f6a4c">DEC 25</text><text x="28" y="36" font-family="Courier New, monospace" font-size="7" fill="#2f6a4c">MULBERRY ST.</text>',
  '<rect x="14" y="46" width="26" height="15" rx="2" fill="#4a4a50"/><rect x="68" y="46" width="26" height="15" rx="2" fill="#4a4a50"/><circle cx="27" cy="53.5" r="5" fill="#d8d4c8"/><circle cx="81" cy="53.5" r="5" fill="#d8d4c8"/>',
].join(''));

const KEEPSAKE = {
  // NJ turnpike token: brass, holed, an M scratched into it.
  token: '<circle cx="32" cy="32" r="25" fill="#b8892f" stroke="#5a3d10" stroke-width="3"/><circle cx="32" cy="32" r="19" fill="none" stroke="#5a3d10" stroke-width="1.6" stroke-dasharray="3 2.4"/><path d="M22 41V23l10 11 10-11v18" fill="none" stroke="#3c280a" stroke-width="3.6" stroke-linejoin="round"/>',
  // St. Christopher with a bite out of the rim.
  medal: '<path d="M32 4v7" stroke="#6f7680" stroke-width="3"/><circle cx="32" cy="9" r="4" fill="none" stroke="#6f7680" stroke-width="2.4"/><path d="M32 13a22 22 0 1 0 19.6 12l-6.4 1.2-1.8-6.6A22 22 0 0 0 32 13z" fill="#a9b0b8" stroke="#4d535b" stroke-width="2.6" stroke-linejoin="round"/><path d="M29 22a4 4 0 1 1 .1 0M24 48l4-20 8 1 3 19M39 21v28M20 45q12-5 24 1" fill="none" stroke="#4d535b" stroke-width="2.6" stroke-linecap="round"/>',
  // One brass die, one face shaved.
  die: '<path d="M32 6 56 18v27L32 58 8 45V18z" fill="#c79a3c" stroke="#5a3d10" stroke-width="3" stroke-linejoin="round"/><path d="M8 18l24 12 24-12M32 30v28" fill="none" stroke="#5a3d10" stroke-width="2.4"/><path d="M8 18 32 6l24 12-24 12z" fill="#e4bf67"/><g fill="#33230a"><circle cx="24" cy="15" r="2.5"/><circle cx="32" cy="19" r="2.5"/><circle cx="40" cy="22" r="2.5"/><circle cx="15" cy="30" r="2.5"/><circle cx="25" cy="45" r="2.5"/><circle cx="39" cy="33" r="2.3"/><circle cx="49" cy="28" r="2.3"/><circle cx="39" cy="42" r="2.3"/><circle cx="49" cy="37" r="2.3"/><circle cx="39" cy="50" r="2.3"/><circle cx="49" cy="45" r="2.3"/></g>',
};
export const keepsakeIcon = (id) => svg(64, 64, 'keepsake', KEEPSAKE[id]);
