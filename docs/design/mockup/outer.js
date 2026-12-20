// The iPhone Duo's outer screen while the phone is open: the character, as a picture or as a book cover.
import { portrait, scene } from './art.js';
import { currentChat, state } from './state.js';
import { stageChar } from './views.js';
import { DEVICES } from './data.js';

export const isDuo = () => state.device.startsWith('duo');
// iOS shows an app's content there only while the phone is open, the app fills it and the camera runs.
export const outerOn = () => state.device.startsWith('duo-in') && state.settings.outer && state.camera === 'allowed' && state.mode === 'app' && Boolean(currentChat());
// Held open in landscape, the outer screen stands upright. Held upright, it lies on its side.
export const outerSize = () => { const { w, h } = DEVICES['duo-out']; return state.device === 'duo-in-p' ? { w: h, h: w } : { w, h }; };

const figure = (c, expr) => portrait(c, { mode: c.sprites ? 'sprite' : 'card', expr: c.sprites ? expr : 'neutral', focus: 'full' });

export function outerHTML(chat, style = state.settings.outerStyle) {
    const c = stageChar(chat); const expr = chat.expr ?? 'neutral';
    const tint = `--cloth:${c.tint[1]};--foil:${c.tint[0]}`;
    const art = `<div class="oback">${scene(c)}</div><div class="ofig">${figure(c, expr)}</div>`;
    if (style === 'cover') return `<div class="ocover" style="${tint}"><i class="spine"></i><div class="cboard"><div class="window">${art}</div><b>${c.name}</b></div></div>`;
    return `<div class="opic ${c.sprites ? 'sprite' : 'card'}" style="${tint}">${art}</div>`;
}

// A stand-in for what the rear camera sees.
export const roomView = () => `<svg viewBox="0 0 160 120" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><rect width="160" height="120" fill="#b8a48c"/><rect y="84" width="160" height="36" fill="#7a624c"/>
    <rect x="14" y="14" width="44" height="46" rx="2" fill="#dfeaf0"/><path d="M36 14v46M14 37h44" stroke="#8d7a66" stroke-width="3"/><rect x="72" y="20" width="26" height="20" fill="#6f8f7d"/>
    <path d="M66 96V66a8 8 0 018-8h62a8 8 0 018 8v30z" fill="#5b6f86"/><rect x="60" y="72" width="16" height="28" rx="6" fill="#4d6078"/><rect x="134" y="72" width="16" height="28" rx="6" fill="#4d6078"/><rect x="80" y="66" width="22" height="18" rx="4" fill="#d9912b"/></svg>`;
export const cameraButton = () => (outerOn()
    ? `<button class="tool camtool" data-act="sheet" data-sheet="outer" aria-label="Outer screen settings and camera preview">${roomView()}</button>` : '');
