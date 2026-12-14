/* ============================================================
   Inline SVG art: the motion-study poster and empty states only.
   Photos are licensed public assets, never drawings.
   ============================================================ */
const C = {
  paper: 'var(--surface-card, #FCF9F3)',
  cream: 'var(--surface-canvas, #F5F0E6)',
  sand: 'var(--surface-wash, #ECE5D8)',
  deep: 'var(--accent-sage-deep, #394C3C)',
  forest: 'var(--accent-sage, #4E6451)',
  moss: 'var(--moss, #6B7E68)',
  sage: 'var(--accent-sage-border, #C9D6C3)',
  sageSoft: 'var(--accent-sage-wash, #E4ECE0)',
  clay: 'var(--accent-clay, #9A6449)',
  clayDeep: 'var(--accent-clay-deep, #754933)',
  claySoft: 'var(--accent-clay-wash, #EFE0D6)',
  ochre: 'var(--accent-ochre, #BA8D44)',
  butter: 'var(--accent-ochre-wash, #F1E2BB)',
  sky: 'var(--accent-sky-wash, #DFEAE7)',
  skyDeep: 'var(--accent-sky-deep, #3F6360)',
  ink: 'var(--ink, #273028)',
  wood: '#B88961',
  woodDeep: '#8A6040',
  soil: '#7B5E48',
  stone: '#CCC5B5',
  stoneDark: '#B5AE9E',
  skin1: '#B97D58',
  skin2: '#D9A77F',
  skin3: '#8C5A3C',
  skin4: '#E6BE9C'
};

const sceneWrap = (vb, body, label = '') =>
  `<svg viewBox="${vb}" preserveAspectRatio="xMidYMid slice" ${label ? `role="img" aria-label="${esc(label)}"` : 'aria-hidden="true"'} focusable="false">${body}</svg>`;

const vase = (x, y, s, c, neck = 1) => `<g transform="translate(${x} ${y}) scale(${s})">
  <path d="M-6-46h12c1 8 0 13-3 17 12 5 19 15 19 27 0 15-8 22-22 22s-22-7-22-22c0-12 7-22 19-27-3-4-4-9-3-17z" fill="${c}" stroke="${C.ink}" stroke-opacity=".16" stroke-width="2" transform="scale(${neck} 1)"/>
</g>`;

function motionScene() {
  return sceneWrap('0 0 960 540', `
  <rect width="960" height="540" fill="${C.deep}"/>
  <circle cx="480" cy="270" r="250" fill="${C.forest}" opacity=".5"/>
  <circle cx="480" cy="270" r="190" fill="${C.forest}" opacity=".5"/>
  <g opacity=".35" stroke="${C.sage}" stroke-width="1.5" fill="none">
    <circle cx="480" cy="286" r="300"/>
    <circle cx="480" cy="286" r="350"/>
  </g>
  <g>
    <ellipse cx="480" cy="402" rx="250" ry="66" fill="${C.ink}"/>
    <ellipse cx="480" cy="390" rx="238" ry="60" fill="${C.sage}"/>
    <ellipse cx="480" cy="382" rx="170" ry="42" fill="${C.paper}"/>
    <ellipse cx="480" cy="378" rx="132" ry="30" fill="${C.stone}" opacity=".5"/>
    <g class="motion-wheel">
      <ellipse cx="480" cy="376" rx="104" ry="24" fill="none" stroke="${C.woodDeep}" stroke-width="5" opacity=".5"/>
      <path d="M480 352v48M432 364l96 24M528 364l-96 24M400 376h160M424 356l112 40M536 356l-112 40" stroke="${C.woodDeep}" stroke-width="4" opacity=".45"/>
    </g>
    <ellipse cx="480" cy="374" rx="74" ry="16" fill="${C.claySoft}"/>
    <g class="motion-clay">
      <path d="M434 374c-4-72 12-120 46-120 33 0 49 46 46 118-1 18-20 28-46 28s-45-10-46-26z" fill="${C.clay}"/>
      <path d="M456 278c10-18 38-18 48 0-8-6-18-8-24-8s-16 2-24 8z" fill="${C.clayDeep}" opacity=".3"/>
      <path d="M438 344c26-8 58-8 84 0" stroke="${C.clayDeep}" stroke-width="4" opacity=".26" fill="none"/>
    </g>
  </g>
  <g class="motion-spark" fill="${C.butter}">
    <circle cx="330" cy="210" r="7"/>
    <circle cx="660" cy="180" r="5"/>
    <circle cx="700" cy="330" r="6"/>
    <circle cx="300" cy="360" r="4"/>
  </g>
  <g class="motion-spark" fill="${C.sage}" opacity=".8">
    <circle cx="370" cy="130" r="4"/>
    <circle cx="620" cy="250" r="4"/>
    <circle cx="270" cy="280" r="3"/>
  </g>
  <path d="M0 500c180-22 330-22 480 0s300 22 480 0v40H0z" fill="${C.forest}" opacity=".5"/>`);
}

/* ---------- soft motion poster for the feed ---------- */
function motionPoster() {
  return `<svg viewBox="0 0 960 620" preserveAspectRatio="xMidYMid slice" aria-hidden="true" focusable="false">
    <rect width="960" height="620" fill="#EFE5D4"/>
    <circle cx="480" cy="300" r="252" fill="#E4D7C3"/>
    <circle cx="480" cy="300" r="184" fill="#DCCCB4" opacity=".55"/>
    <path d="M0 470c180-30 326-26 480 0s300 28 480 0v150H0z" fill="#D8C7AE"/>
    <g class="mp-spin" opacity=".8">
      <ellipse cx="480" cy="420" rx="206" ry="54" fill="none" stroke="#8A7A65" stroke-width="3"/>
      <path d="M480 388v64M398 404l164 32M562 404l-164 32M370 420h220M404 396l152 48M556 396l-152 48" stroke="#8A7A65" stroke-width="3" fill="none" opacity=".55"/>
    </g>
    <ellipse cx="480" cy="416" rx="138" ry="32" fill="#C98D70" opacity=".55"/>
    <g class="mp-clay">
      <path d="M418 416c-6-104 18-172 62-172 43 0 67 66 61 169-2 26-28 40-62 40s-59-14-61-37z" fill="#B9785C"/>
      <path d="M450 280c13-24 47-24 62 0-12-8-23-11-31-11s-19 3-31 11z" fill="#8F5543" opacity=".35"/>
      <path d="M424 368c34-11 74-11 108 0" stroke="#8F5543" stroke-width="4" opacity=".25" fill="none"/>
      <path d="M446 246c-8-20 8-32 2-50M514 246c10-18-4-30 4-48" stroke="#8A7A65" stroke-width="3" fill="none" opacity=".35" stroke-linecap="round"/>
    </g>
    <g class="mp-dust" fill="#D9B87A">
      <circle cx="310" cy="220" r="5"/>
      <circle cx="674" cy="196" r="4"/>
      <circle cx="708" cy="342" r="5"/>
      <circle cx="290" cy="376" r="3"/>
      <circle cx="370" cy="150" r="3"/>
    </g>
    <g fill="#7F8A72" opacity=".45">
      <circle cx="640" cy="126" r="3"/>
      <circle cx="250" cy="280" r="3"/>
      <circle cx="610" cy="470" r="2.5"/>
    </g>
  </svg>`;
}

/* ---------- marks ---------- */
function tenantMark(key, px, deco = false) {
  const label = deco ? '' : `role="img" aria-label="Tanda ${key === 'sela' ? 'Studio Sela' : 'Ruang Warga Cempaka'} (contoh)"`;
  const inner = key === 'sela'
    ? `<circle cx="32" cy="32" r="32" fill="${C.forest}"/>
       <path d="M24 18h16c0 7-2 11-5 14 6 3 10 8 10 14 0 8-5 13-13 13s-13-5-13-13c0-6 4-11 10-14-3-3-5-7-5-14z" fill="${C.paper}"/>
       <path d="M24 31h16" stroke="${C.sage}" stroke-width="2.5"/>
       <path d="M27 20c1 4 3 6 5 7 2-1 4-3 5-7" fill="${C.clay}" opacity=".8"/>
       <circle cx="32" cy="52" r="4" fill="${C.butter}"/>`
    : `<circle cx="32" cy="32" r="32" fill="${C.forest}"/>
       <path d="M16 46V32a16 16 0 0 1 32 0v14z" fill="${C.paper}"/>
       <path d="M26 46V36a6 6 0 0 1 12 0v10z" fill="${C.clay}"/>
       <path d="M32 20c6-7 13-6 16-4-1 8-8 11-16 4z" fill="${C.sage}"/>
       <path d="M32 22c2 4 2 7 1 10" stroke="${C.forest}" stroke-width="1.6" fill="none"/>`;
  return `<svg class="tenant-mark" width="${px}" height="${px}" viewBox="0 0 64 64" ${label} focusable="false" aria-hidden="${deco ? 'true' : 'false'}">${inner}</svg>`;
}
function lokalakuMark(px, deco = true) {
  return `<svg width="${px}" height="${px}" viewBox="0 0 64 64" ${deco ? 'aria-hidden="true"' : 'role="img" aria-label="Lokalaku"'} focusable="false">
    <circle cx="32" cy="32" r="32" fill="${C.forest}"/>
    <path d="M32 50V30" stroke="${C.paper}" stroke-width="4" stroke-linecap="round"/>
    <path d="M32 36c-12 0-16-10-16-18 10-1 17 5 18 14" fill="${C.sage}"/>
    <path d="M32 32c2-9 9-15 19-14-1 10-8 16-19 14z" fill="${C.butter}"/>
    <circle cx="32" cy="52" r="3" fill="${C.claySoft}"/>
  </svg>`;
}
function emptyArt(key) {
  const body = key === 'sela'
    ? `<circle cx="80" cy="58" r="30" fill="${C.sageSoft}"/>
       ${vase(80, 92, .8, C.clay)}
       <path d="M28 96h104" stroke="${C.woodDeep}" stroke-width="5" stroke-linecap="round"/>`
    : `<rect x="34" y="44" width="92" height="48" rx="4" fill="${C.paper}" stroke="${C.forest}" stroke-width="4"/>
       <path d="M34 44l46 30 46-30" fill="none" stroke="${C.forest}" stroke-width="4"/>
       <path d="M80 40c8-10 18-10 24-8-2 10-10 14-24 8z" fill="${C.sage}"/>
       <path d="M28 96h104" stroke="${C.woodDeep}" stroke-width="5" stroke-linecap="round"/>`;
  return sceneWrap('0 0 160 120', body);
}
