// Icons and placeholder character art for the SillyTavern-iOS mockup.
// Icons are hand-drawn stand-ins for SF Symbols. Portraits are simple generated illustrations
// authored for this mockup; they stand in for real character cards and expression sprites.

const ICONS = {
    chevL: '<path d="M15 5l-7 7 7 7"/>',
    chevR: '<path d="M9 5l7 7-7 7"/>',
    chevD: '<path d="M5 9l7 7 7-7"/>',
    target: '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="4.5"/><circle cx="12" cy="12" r=".6"/>',
    clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.2 2"/>',
    chevU: '<path d="M5 15l7-7 7 7"/>',
    sliders: '<path d="M4 7h9M19 7h1M4 17h1M11 17h9"/><circle cx="16" cy="7" r="2.6"/><circle cx="8" cy="17" r="2.6"/>',
    sparkle: '<path d="M11 3.5l1.9 5.1L18 10.5l-5.1 1.9L11 17.5l-1.9-5.1L4 10.5l5.1-1.9z"/><path d="M18.5 15l.8 2.2 2.2.8-2.2.8-.8 2.2-.8-2.2-2.2-.8 2.2-.8z"/>',
    stop: '<rect x="7" y="7" width="10" height="10" rx="2.2" fill="currentColor" stroke="none"/>',
    up: '<path d="M12 19V5M6 11l6-6 6 6"/>',
    grid: '<rect x="4" y="4" width="6.5" height="6.5" rx="1.8"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.8"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.8"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.8"/>',
    recap: '<path d="M5 6h14M5 11h14M5 16h7"/><path d="M17.5 14l.9 2.1 2.1.9-2.1.9-.9 2.1-.9-2.1-2.1-.9 2.1-.9z"/>',
    undo: '<path d="M8 6l-4 4 4 4"/><path d="M4 10h10a5 5 0 010 10h-3"/>',
    search: '<circle cx="11" cy="11" r="6"/><path d="M20 20l-4.6-4.6"/>',
    portrait: '<rect x="5" y="3" width="14" height="18" rx="3.2"/><circle cx="12" cy="10" r="2.6"/><path d="M8 17.2c1-2.6 7-2.6 8 0"/>',
    sidebar: '<rect x="3" y="5" width="18" height="14" rx="3.2"/><path d="M9.5 5v14"/>',
    wide: '<path d="M4 12h16M8 8l-4 4 4 4M16 8l4 4-4 4"/>',
    plus: '<path d="M12 5v14M5 12h14"/>',
    check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    kbdDown: '<rect x="3" y="4" width="18" height="11" rx="2.4"/><path d="M9 19l3 2 3-2"/>',
    pencil: '<path d="M4 20l4.2-1L19 8.2 15.8 5 5 15.8z"/>',
    copy: '<rect x="8" y="8" width="12" height="12" rx="2.6"/><path d="M16 8V6.5A2.5 2.5 0 0013.5 4h-7A2.5 2.5 0 004 6.5v7A2.5 2.5 0 006.5 16H8"/>',
    branch: '<circle cx="7" cy="5.5" r="2"/><circle cx="7" cy="18.5" r="2"/><circle cx="17" cy="9" r="2"/><path d="M7 7.5v9M17 11c0 3-4 3-7 4"/>',
    flag: '<path d="M6 21V4M6 5h11l-2.5 4L17 13H6"/>',
    eyeOff: '<path d="M4 4l16 16M9.5 6.3A8.6 8.6 0 0112 6c5 0 8 6 8 6a14 14 0 01-2.7 3.3M6.4 8.2A14 14 0 004 12s3 6 8 6c1 0 1.9-.2 2.7-.5"/>',
    trash: '<path d="M5 7h14M10 7V4.8h4V7M7 7l.8 12.2h8.4L17 7"/>',
    note: '<path d="M6 4h9l4 4v12H6z"/><path d="M9 12h7M9 16h5"/>',
    book: '<path d="M5 5.5A2.5 2.5 0 017.5 3H19v15H7.5A2.5 2.5 0 005 20.5zM5 20.5A2.5 2.5 0 007.5 23H19"/>',
    globe: '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c3 3 3 14 0 17M12 3.5c-3 3-3 14 0 17"/>',
    clip: '<path d="M19 11.5l-7 7a4.5 4.5 0 01-6.4-6.4l8-8a3 3 0 014.3 4.3l-8 8a1.5 1.5 0 01-2.1-2.1l7-7"/>',
    image: '<rect x="3.5" y="5" width="17" height="14" rx="3"/><circle cx="9" cy="10" r="1.6"/><path d="M4 17l5-4 4 3 3-2.5 4 3.5"/>',
    run: '<path d="M8 5.5l10 6.5-10 6.5z"/>',
    dice: '<rect x="4" y="4" width="16" height="16" rx="3.6"/><circle cx="9" cy="9" r="1.1" fill="currentColor"/><circle cx="15" cy="15" r="1.1" fill="currentColor"/><circle cx="15" cy="9" r="1.1" fill="currentColor"/><circle cx="9" cy="15" r="1.1" fill="currentColor"/>',
    bubble: '<path d="M5 6.5A2.5 2.5 0 017.5 4h9A2.5 2.5 0 0119 6.5v7a2.5 2.5 0 01-2.5 2.5H11l-4.5 3.5V16A2.5 2.5 0 015 13.5z"/>',
    books: '<rect x="4" y="4" width="4.4" height="16" rx="1.2"/><rect x="10" y="4" width="4.4" height="16" rx="1.2"/><path d="M16.2 7.2l2.9-.8 2.5 11.4-2.9.8z"/>',
    star: '<path d="M12 3.8l2.5 5.2 5.7.8-4.1 4 1 5.7-5.1-2.7-5.1 2.7 1-5.7-4.1-4 5.7-.8z"/>',
    gear: '<circle cx="12" cy="12" r="3.2"/><path d="M12 3v2.4M12 18.6V21M3 12h2.4M18.6 12H21M5.6 5.6l1.7 1.7M16.7 16.7l1.7 1.7M5.6 18.4l1.7-1.7M16.7 7.3l1.7-1.7"/>',
    bell: '<path d="M6.5 16.5v-5.2a5.5 5.5 0 0111 0v5.2l1.5 1.5H5z"/><path d="M10 20.5a2.2 2.2 0 004 0"/>',
    server: '<rect x="4" y="4.5" width="16" height="6" rx="2"/><rect x="4" y="13.5" width="16" height="6" rx="2"/><path d="M7.5 7.5h.01M7.5 16.5h.01"/>',
    camera: '<path d="M4 8.5A2.5 2.5 0 016.5 6H8l1.6-2h4.8L16 6h1.5A2.5 2.5 0 0120 8.5v8a2.5 2.5 0 01-2.5 2.5h-11A2.5 2.5 0 014 16.5z"/><circle cx="12" cy="12.5" r="3.4"/>',
    checks: '<path d="M3.5 7l2 2 3.5-4M3.5 16l2 2 3.5-4M12.5 7.5H20M12.5 16.5H20"/>',
    heartFill: '<path d="M12 19.5s-7-4.3-7-9.4A3.9 3.9 0 0112 7.6a3.9 3.9 0 017 2.5c0 5.1-7 9.4-7 9.4z" fill="currentColor"/>',
    heart: '<path d="M12 19.5s-7-4.3-7-9.4A3.9 3.9 0 0112 7.6a3.9 3.9 0 017 2.5c0 5.1-7 9.4-7 9.4z"/>',
    people: '<circle cx="9" cy="9" r="3"/><path d="M3.5 19c.6-3.4 2.8-5 5.5-5s4.9 1.6 5.5 5"/><circle cx="17" cy="8" r="2.4"/><path d="M16 13.2c2.6-.2 4.3 1.6 4.7 4.6"/>',
    more: '<circle cx="5.5" cy="12" r="1.4" fill="currentColor" stroke="none"/><circle cx="12" cy="12" r="1.4" fill="currentColor" stroke="none"/><circle cx="18.5" cy="12" r="1.4" fill="currentColor" stroke="none"/>',
    close: '<path d="M6 6l12 12M18 6L6 18"/>',
    out: '<path d="M10 5H6.5A2.5 2.5 0 004 7.5v10A2.5 2.5 0 006.5 20h10a2.5 2.5 0 002.5-2.5V14M14 4h6v6M20 4l-9 9"/>',
    refresh: '<path d="M19 12a7 7 0 11-2.2-5.1M19 4.5V8h-3.5"/>',
    warn: '<path d="M12 4.5l8.5 14.5h-17z"/><path d="M12 10v4.2M12 17h.01"/>',
    text: '<path d="M4 18l4.2-11h1.6L14 18M5.6 14.2h6.8M15 18l2.6-6.6h1L21.2 18M16 15.6h4.2"/>',
    edge: '<path d="M5 4v16"/><path d="M9 12h11M15 7.5l4.5 4.5-4.5 4.5"/>',
    palette: '<path d="M12 4a8 8 0 100 16c1.2 0 1.8-.8 1.8-1.7 0-1.3-1-1.5-1-2.6 0-.9.7-1.6 1.7-1.6H16a4 4 0 004-4.1C20 6.6 16.4 4 12 4z"/><circle cx="8.3" cy="11" r="1" fill="currentColor"/><circle cx="11" cy="7.8" r="1" fill="currentColor"/><circle cx="15" cy="8.3" r="1" fill="currentColor"/>',
    lock: '<rect x="5.5" y="10.5" width="13" height="9.5" rx="2.4"/><path d="M8.5 10.5V8a3.5 3.5 0 017 0v2.5"/>',
    bulb: '<path d="M9 17.5h6M10 20.5h4M8.2 14.5a6 6 0 117.6 0c-.6.6-.8 1.2-.8 2H9c0-.8-.2-1.4-.8-2z"/>',
    person: '<circle cx="12" cy="8.5" r="3.5"/><path d="M5 20c.8-4 3.6-6 7-6s6.2 2 7 6"/>',
    info: '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5M12 8h.01"/>',
    tag: '<path d="M4 5h7l9 9-7 7-9-9z"/><circle cx="8.5" cy="9.5" r="1.3"/>',
    plane: '<path d="M21 3L3 10.5l6.5 2.6L12 20l3.2-5.3L21 3z" fill="currentColor"/><path d="M9.5 13.1L21 3" stroke-width="1.4"/>',
    wand: '<path d="M4 20L15 9" stroke-width="2.6"/><path d="M15 9l2-2" stroke-width="3.4"/><path d="M18 3.5l.6 1.4 1.4.6-1.4.6-.6 1.4-.6-1.4-1.4-.6 1.4-.6zM20.5 10l.4 1 1 .4-1 .4-.4 1-.4-1-1-.4 1-.4zM10.5 3l.4 1 1 .4-1 .4-.4 1-.4-1-1-.4 1-.4z" fill="currentColor" stroke-width="1"/>',
    bars: '<path d="M4 6.5h16M4 12h16M4 17.5h16" stroke-width="2.6"/>',
};
export const icon = (name, extra = '') => `<svg class="i ${extra}" viewBox="0 0 24 24" aria-hidden="true">${ICONS[name] ?? ''}</svg>`;

const MOTIFS = {
    lighthouse: `<g fill="#fff" opacity=".7"><circle cx="46" cy="64" r="1.4"/><circle cx="92" cy="128" r="1"/><circle cx="150" cy="44" r="1.2"/><circle cx="262" cy="70" r="1"/><circle cx="354" cy="48" r="1.5"/><circle cx="30" cy="190" r="1"/></g>
        <path d="M322 150L0 52v132z" fill="#f6d98a" opacity=".15"/><rect y="352" width="400" height="248" fill="#0d2838"/>
        <g stroke="#fff" stroke-opacity=".08" stroke-width="2" fill="none"><path d="M0 380q50-10 100 0t100 0 100 0 100 0"/><path d="M0 420q50-10 100 0t100 0 100 0 100 0"/></g>
        <path d="M306 352l9-190h14l9 190z" fill="#08141d"/><rect x="309" y="140" width="26" height="22" rx="2" fill="#f6d98a"/><path d="M304 141l18-17 18 17z" fill="#08141d"/>`,
    port: `<g stroke="#6fd3e0" stroke-opacity=".12" stroke-width="2"><path d="M0 90h400M0 330h400M70 0v600M250 0v600"/></g>
        <circle cx="318" cy="150" r="54" fill="#0b1e26" stroke="#6fd3e0" stroke-opacity=".5" stroke-width="5"/><circle cx="318" cy="150" r="40" fill="#123844"/><circle cx="330" cy="138" r="6" fill="#bfeef4" opacity=".7"/>`,
    shelves: `<g fill="#000" opacity=".24"><rect y="120" width="400" height="10"/><rect y="252" width="400" height="10"/><rect y="384" width="400" height="10"/></g>
        <g opacity=".85"><rect x="20" y="60" width="22" height="60" fill="#8a5a3c"/><rect x="46" y="48" width="16" height="72" fill="#c9a15a"/><rect x="66" y="66" width="26" height="54" fill="#5e7a6a"/><rect x="300" y="52" width="20" height="68" fill="#a0453a"/><rect x="324" y="70" width="28" height="50" fill="#c9a15a"/><rect x="356" y="58" width="18" height="62" fill="#4d5f86"/><rect x="24" y="188" width="30" height="64" fill="#4d5f86"/><rect x="336" y="182" width="24" height="70" fill="#8a5a3c"/></g>`,
    window: `<rect x="236" y="56" width="136" height="176" rx="8" fill="#fff3d6" opacity=".9"/><g stroke="#7a4a2a" stroke-opacity=".35" stroke-width="5"><path d="M304 56v176M236 144h136"/></g><rect x="20" y="96" width="70" height="92" rx="6" fill="#000" opacity=".12"/>`,
    sail: `<circle cx="96" cy="112" r="34" fill="#f4e3b8" opacity=".9"/><path d="M306 384V118l78 236z" fill="#e9dcc3" opacity=".85"/><path d="M300 384V150l-58 204z" fill="#d6c7a8" opacity=".7"/><rect y="378" width="400" height="222" fill="#000" opacity=".28"/>`,
    pines: `<g fill="#000" opacity=".3"><path d="M22 430l52-200 52 200zM296 430l46-240 46 240zM112 430l34-130 34 130z"/></g><g fill="#fff" opacity=".5"><circle cx="210" cy="60" r="1.3"/><circle cx="260" cy="110" r="1"/><circle cx="60" cy="90" r="1.2"/></g>`,
    candle: `<circle cx="322" cy="212" r="96" fill="#ffcf7a" opacity=".14"/><circle cx="322" cy="212" r="48" fill="#ffcf7a" opacity=".22"/><rect x="314" y="218" width="16" height="74" rx="3" fill="#efe6d2"/><path d="M322 186q12 16 0 32q-12-16 0-32z" fill="#ffb347"/>`,
    fire: `<circle cx="70" cy="440" r="170" fill="#ff8a3c" opacity=".13"/><circle cx="70" cy="440" r="90" fill="#ff8a3c" opacity=".2"/><g fill="#000" opacity=".3"><path d="M286 430l50-230 50 230zM210 430l30-120 30 120z"/></g>`,
};

function features(expr, ink) {
    const eyes = {
        neutral: `<ellipse cx="176" cy="262" rx="6.5" ry="8" fill="${ink}"/><ellipse cx="224" cy="262" rx="6.5" ry="8" fill="${ink}"/><circle cx="178" cy="259" r="2" fill="#fff"/><circle cx="226" cy="259" r="2" fill="#fff"/>`,
        joy: `<path d="M166 264q10-13 20 0M214 264q10-13 20 0" fill="none" stroke="${ink}" stroke-width="5" stroke-linecap="round"/>`,
        worry: `<ellipse cx="177" cy="264" rx="6" ry="7" fill="${ink}"/><ellipse cx="223" cy="264" rx="6" ry="7" fill="${ink}"/><circle cx="179" cy="261" r="1.8" fill="#fff"/><circle cx="225" cy="261" r="1.8" fill="#fff"/>`,
    }[expr];
    const brows = { neutral: 'M163 244q12-6 25-2M212 242q13-4 25 2', joy: 'M162 241q12-9 26-4M212 237q14-5 26 4', worry: 'M163 247q14-2 25-10M212 237q11 8 25 10' }[expr];
    const mouth = {
        neutral: '<path d="M187 300q13 6 26 0" fill="none" stroke="#9a4a3c" stroke-width="4" stroke-linecap="round"/>',
        joy: '<path d="M181 295q19 22 38 0z" fill="#7c2f28"/><path d="M190 304q10 6 20 0" fill="#e58a7c"/>',
        worry: '<path d="M189 303q11-7 22 0" fill="none" stroke="#9a4a3c" stroke-width="4" stroke-linecap="round"/>',
    }[expr];
    const blush = expr === 'joy' ? '<circle cx="160" cy="284" r="13" fill="#e8766a" opacity=".3"/><circle cx="240" cy="284" r="13" fill="#e8766a" opacity=".3"/>' : '';
    return `${blush}${eyes}<path d="${brows}" fill="none" stroke="${ink}" stroke-width="5" stroke-linecap="round" opacity=".8"/>
        <path d="M198 276q-5 10 2 14" fill="none" stroke="#000" stroke-opacity=".18" stroke-width="3" stroke-linecap="round"/>${mouth}`;
}

function figure(s, expr) {
    const ink = '#33262a';
    const hat = s.hat?.type;
    const back = {
        long: `<path d="M124 250c-16 66-12 140 8 204h136c20-64 24-138 8-204z" fill="${s.hair2}"/>`,
        bob: `<path d="M124 240c-14 44-10 92 6 122h140c16-30 20-78 6-122z" fill="${s.hair2}"/>`,
    }[s.style] ?? '';
    const hoodBack = hat === 'hood' ? `<path d="M104 440c-26-176 26-312 96-312s122 136 96 312z" fill="${s.hat.c}"/>` : '';
    const body = `<rect x="178" y="322" width="44" height="80" rx="16" fill="${s.skin}"/><rect x="178" y="330" width="44" height="26" fill="#000" opacity=".08"/>
        <g transform="translate(0 -122.7) scale(1 1.2045)">
        <path d="M52 600c4-96 32-158 102-176l46 32 46-32c70 18 98 80 102 176z" fill="${s.coat}"/>
        <path d="M154 424l46 32-22 144h-60z" fill="${s.coat2}"/><path d="M246 424l-46 32 22 144h60z" fill="${s.coat2}"/>
        ${s.scarf ? `<path d="M146 410c32 24 76 24 108 0l8 34c-38 26-86 26-124 0z" fill="${s.scarf}"/><path d="M224 444l28-8 12 92-32 6z" fill="${s.scarf}" opacity=".85"/>` : ''}
        </g>`;
    const sides = s.style === 'long' ? `<path d="M132 250c-10 44-6 86 12 118 4-42 6-76 2-112zM268 250c10 44 6 86-12 118-4-42-6-76-2-112z" fill="${s.hair}"/>` : '';
    const top = s.style !== 'none' && (!hat || hat === 'headset')
        ? `<path d="M130 264c-10-78 26-128 70-128s80 50 70 128c-10-42-34-64-70-64s-60 22-70 64z" fill="${s.hair}"/>${s.style === 'bun' ? `<circle cx="200" cy="126" r="26" fill="${s.hair}"/>` : ''}` : '';
    const hats = {
        beanie: () => `<path d="M128 240c0-64 32-100 72-100s72 36 72 100z" fill="${s.hat.c}"/><rect x="120" y="222" width="160" height="32" rx="16" fill="${s.hat.c2}"/><circle cx="200" cy="134" r="17" fill="${s.hat.c2}"/>`,
        tricorn: () => `<path d="M134 228c4-58 34-88 66-88s62 30 66 88z" fill="${s.hat.c}"/><path d="M88 238c44-28 180-28 224 0l-12 14c-50-18-150-18-200 0z" fill="${s.hat.c2}"/><circle cx="200" cy="204" r="7" fill="#d9b25a"/>`,
        hood: () => `<path d="M124 296c-8-94 26-158 76-158s84 64 76 158c-8-70-34-118-76-118s-68 48-76 118z" fill="${s.hat.c2}"/>`,
        headset: () => `<path d="M132 256a68 72 0 01136 0" fill="none" stroke="#c9d6dc" stroke-width="7"/><rect x="120" y="248" width="20" height="40" rx="9" fill="#c9d6dc"/><rect x="260" y="248" width="20" height="40" rx="9" fill="#c9d6dc"/><path d="M130 286q4 26 40 30" fill="none" stroke="#c9d6dc" stroke-width="4"/>`,
    };
    const beard = s.beard ? `<path d="M140 284q10 76 60 82q50-6 60-82q-30 26-60 26t-60-26z" fill="${s.hair2}"/>` : '';
    const glasses = s.glasses ? `<g fill="none" stroke="#2a2226" stroke-width="4"><circle cx="176" cy="263" r="17"/><circle cx="224" cy="263" r="17"/><path d="M193 262h14"/></g>` : '';
    return `${hoodBack}${back}${body}<ellipse cx="200" cy="266" rx="66" ry="78" fill="${s.skin}"/>${sides}${top}${hat ? hats[hat]() : ''}${beard}${features(expr, ink)}${glasses}`;
}

let artId = 0;
const VIEWS = {
    full: ['0 0 400 600', 'xMidYMin slice'],
    card: ['0 60 400 500', 'xMidYMid slice'],
    band: ['0 96 400 290', 'xMidYMid slice'],
    stage: ['0 150 400 290', 'xMidYMid slice'],
    face: ['112 164 176 176', 'xMidYMid slice'],
    bust: ['104 150 192 288', 'xMidYMid slice'],
};
// SillyTavern's avatar style (Circle, Square, Rounded, Rectangle) applies to every avatar.
// Rectangle avatars are portrait, so they show more of the picture.
let avatarShape = 'circle';
export const setAvatarShape = (shape) => { avatarShape = shape; };
export function portrait(char, { mode = 'card', expr = 'neutral', focus = 'full' } = {}) {
    const s = char.art; const id = `bg${artId++}`;
    const scene = mode === 'card' ? `<defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${s.bg[0]}"/><stop offset=".55" stop-color="${s.bg[1]}"/><stop offset="1" stop-color="${s.bg[2]}"/></linearGradient></defs>
        <rect width="400" height="600" fill="url(#${id})"/>${MOTIFS[s.motif] ?? ''}` : '';
    const [box, fit] = VIEWS[focus];
    return `<svg viewBox="${box}" preserveAspectRatio="${fit}" role="img" aria-label="Placeholder illustration of ${char.name}${mode === 'sprite' ? `, ${expr}` : ''}">${scene}${figure(s, expr)}</svg>`;
}
export const face = (char, expr = 'neutral') => `<span class="face">${portrait(char, { expr, focus: avatarShape === 'rect' ? 'bust' : 'face' })}</span>`;

// A full-bleed scene without the figure, used as SillyTavern's chat background.
export function scene(char) {
    const s = char.art; const id = `sc${artId++}`;
    return `<svg viewBox="0 0 400 600" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${s.bg[0]}"/><stop offset=".55" stop-color="${s.bg[1]}"/><stop offset="1" stop-color="${s.bg[2]}"/></linearGradient></defs>
        <rect width="400" height="600" fill="url(#${id})"/>${MOTIFS[s.motif] ?? ''}</svg>`;
}
// The stand-in for SillyTavern's default background outside a chat.
export const defaultScene = () => scene({ art: { bg: ['#0c1420', '#1c2a3a', '#10161e'], motif: 'pines' } });
export const groupFace = (members) => `<span class="face duo">${members.slice(0, 2).map((m) => `<span>${portrait(m, { focus: 'face' })}</span>`).join('')}</span>`;
export const mono = (persona) => `<span class="face mono" style="--mono:${persona.colour}" aria-hidden="true">${persona.name[0]}</span>`;

// Placeholder app icon tiles. The app has no approved identity yet; these only show where icons go.
const ICON_TILES = [['#b4281f', '#fff'], ['#16171b', '#ff6a5a'], ['#f3ead8', '#8a2a1e'], ['#123844', '#6fd3e0'], ['#2a2036', '#ffcf7a'], ['#1f3a2c', '#e8d9a8']];
export const appIcon = (i = 0) => `<svg class="appicon" viewBox="0 0 60 60" aria-hidden="true"><rect width="60" height="60" rx="14" fill="${ICON_TILES[i][0]}"/>
    <path d="M17 19h26a4 4 0 014 4v13a4 4 0 01-4 4H30l-9 7v-7h-4a4 4 0 01-4-4V23a4 4 0 014-4z" fill="${ICON_TILES[i][1]}"/></svg>`;
export const ICON_COUNT = ICON_TILES.length;

// A stand-in for an image SillyTavern's image generation would attach.
export const sceneImage = () => `<svg viewBox="0 0 400 230" preserveAspectRatio="xMidYMid slice" role="img" aria-label="Placeholder for a generated image: the lamp room at night">
    <rect width="400" height="230" fill="#10202c"/><circle cx="200" cy="96" r="120" fill="#f6d98a" opacity=".12"/><circle cx="200" cy="96" r="62" fill="#f6d98a" opacity=".2"/>
    <rect x="176" y="62" width="48" height="70" rx="10" fill="#f6d98a"/><rect x="164" y="132" width="72" height="12" rx="3" fill="#2b3b47"/><rect x="150" y="144" width="100" height="86" fill="#1b2a35"/>
    <g stroke="#0a141b" stroke-width="6"><path d="M40 0v230M120 0v230M280 0v230M360 0v230"/></g><rect y="196" width="400" height="34" fill="#0a141b"/></svg>`;
