// Design prototype: SillyTavern outside the app (widgets, Lock Screen, StandBy, Dynamic Island, Siri and Shortcuts).
// A draft for Wolf, not a ratified design. Characters and chats are the mockup's synthetic ones.
import { CHARS, DEVICES, ST_THEMES, chatById } from '../mockup/data.js';
import { appIcon, icon, portrait, scene, sceneImage } from '../mockup/art.js';

const DEFAULTS = {
    place: 'home', device: 'phone', dir: 'portrait', chat: 'climb', expr: 'neutral', lock: '0', locked: 'hidden',
    name: '0', line: '0', reply: 'gen', island: 'compact', night: '0', tint: '0', edit: '0', sys: 'shortcuts', theme: 'darklite', bare: '0',
};
const state = { ...DEFAULTS, ...Object.fromEntries(new URLSearchParams(location.hash.slice(1))) };

const PLACES = {
    home: ['Home Screen', 'Small and medium size of the same widget. Without the two options it shows the picture and nothing else. “Tinted” is what iOS does to pictures in its tinted look.'],
    lock: ['Lock Screen', 'iOS draws Lock Screen widgets in one colour. The phone unlocks while this screen is still showing, so “Hidden” turns into the character when it recognises the owner. The lower right corner is the control that opens the last chat.'],
    standby: ['StandBy', 'iOS removes the widget’s background and scales the small widget up. A phone in StandBy is usually locked, so the default shows nothing until it recognises the owner. On the Duo the layout of the folded outer screen is an assumption; Apple has not documented it.'],
    island: ['Dynamic Island', 'Starts when a message is sent and the app is left. iOS counts the time by itself; the app reports only the end. The text cannot be shown while it is written. On the Duo the island stands upright at the side; its exact place and how the Home Screen keeps clear of it are assumptions.'],
    system: ['Siri and Shortcuts', 'First tranche: opening a chat. Sending by voice is planned later and is not drawn. The same control fits Control Center, the Lock Screen corner and the Action button.'],
    share: ['Share sheet', 'Off by default. Sharing adds the item to that chat’s message field. Nothing is sent.'],
};
const CONTROLS = [
    ['place', 'Place', Object.entries(PLACES).map(([k, v]) => [k, v[0]])],
    ['device', 'Device', [['phone', 'iPhone'], ['duo', 'Duo, folded']], (s) => !['system', 'share'].includes(s.place)],
    ['dir', 'Direction', [['portrait', 'A · Portrait'], ['standing', 'B · Standing'], ['line', 'C · Last line']], (s) => ['home', 'standby', 'island'].includes(s.place)],
    ['chat', 'Last chat', [['climb', 'Mirelle · has expressions'], ['deck', 'Juniper · picture only'], ['none', 'None']]],
    ['expr', 'Her last reply left her', [['neutral', 'Neutral'], ['joy', 'Joy'], ['worry', 'Worry']], (s) => s.chat === 'climb'],
    ['lock', 'Phone', [['0', 'Unlocked'], ['1', 'Locked']], (s) => ['lock', 'standby'].includes(s.place)],
    ['locked', 'Setting: When locked', [['hidden', 'Hidden'], ['outline', 'Outline'], ['shown', 'Shown']], (s) => ['lock', 'standby'].includes(s.place)],
    ['name', 'Setting: Name', [['0', 'Off'], ['1', 'On']], (s) => !['system', 'share'].includes(s.place)],
    ['line', 'Setting: Last message', [['0', 'Off'], ['1', 'On']], (s) => ['home', 'standby', 'lock'].includes(s.place)],
    ['reply', 'Reply', [['none', 'None'], ['gen', 'Generating'], ['ready', 'Ready'], ['failed', 'Failed'], ['stale', 'No update']], (s) => ['lock', 'island'].includes(s.place)],
    ['island', 'Island', [['compact', 'Compact'], ['expanded', 'Expanded'], ['minimal', 'Minimal']], (s) => s.place === 'island'],
    ['night', 'StandBy', [['0', 'Day'], ['1', 'Night']], (s) => s.place === 'standby'],
    ['tint', 'iOS look', [['0', 'Colour'], ['1', 'Tinted']], (s) => s.place === 'home'],
    ['edit', 'Widget settings', [['0', 'Closed'], ['1', 'Open']], (s) => s.place === 'home'],
    ['sys', 'Show', [['shortcuts', 'Shortcuts'], ['search', 'Search'], ['controls', 'Controls']], (s) => s.place === 'system'],
    ['theme', 'SillyTavern theme', Object.entries(ST_THEMES).map(([k, v]) => [k, v.name.replace(' (new install)', '')])],
];

// ---------- Content ----------
const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
// SillyTavern's message formatting, as far as a widget needs it: *narration* and “speech”.
const stText = (text) => esc(text.replace(/\s*\n+\s*/g, ' ')).replace(/\*(.+?)\*/g, '<em>$1</em>').replace(/(“.+?”)/g, '<span class="q">$1</span>');

function subject() {
    if (state.chat === 'none') return null;
    if (state.chat === 'deck') {
        return { char: CHARS.juniper, chatName: 'Deck seven hum', time: '19:02', expr: 'neutral', sprites: false, text: chatById('deck').messages.at(-1).text };
    }
    const reply = chatById('climb').messages.at(-1).swipes.find((s) => s.expr === state.expr);
    return { char: CHARS.mirelle, chatName: 'The first climb', time: '21:36', expr: state.expr, sprites: true, text: reply.text };
}

const reframe = (svg, box, fit) => svg.replace(/viewBox="[^"]*"/, `viewBox="${box}"`).replace(/preserveAspectRatio="[^"]*"/, `preserveAspectRatio="${fit}"`);
const sprite = (sub, box = '56 104 288 336', fit = 'xMidYMax meet', expr = sub.expr) => reframe(portrait(sub.char, { mode: 'sprite', expr }), box, fit);
const card = (sub, box = '70 112 260 260', fit = 'xMidYMid slice', expr = sub.expr) => reframe(portrait(sub.char, { mode: 'card', expr }), box, fit);
const avatar = (sub, size, expr = sub.expr) => `<span class="av" style="--s:${size}px">${portrait(sub.char, { expr, focus: ST_THEMES[state.theme].avatar === 'rect' ? 'bust' : 'face' })}</span>`;
// The placeholder mark of the app. The real identity has its own room.
const GLYPH = '<svg class="glyph" viewBox="0 0 60 60" aria-hidden="true"><path d="M17 19h26a4 4 0 014 4v13a4 4 0 01-4 4H30l-9 7v-7h-4a4 4 0 01-4-4V23a4 4 0 014-4z"/></svg>';

/** How much of the character a place may show right now: 'shown', 'outline' or 'hidden'. */
const visibility = () => (['lock', 'standby'].includes(state.place) && state.lock === '1' ? state.locked : 'shown');

// ---------- The presence widget ----------
function presence(size, vis = 'shown', dir = state.dir) {
    const sub = subject();
    const cls = `w ${size} ${dir}`;
    if (!sub) return `<div class="${cls} hid">${GLYPH}<span>No chat</span></div>`;
    if (vis === 'hidden') return `<div class="${cls} hid" aria-label="Hidden while the phone is locked">${GLYPH}</div>`;
    if (vis === 'outline') {
        return `<div class="${cls} ol" aria-label="Outline while the phone is locked"><div class="w-fig sil">${sub.sprites ? sprite(sub) : '<span class="av blank"></span>'}</div></div>`;
    }
    const name = state.name === '1';
    const text = state.line === '1' ? `<p class="w-line">${stText(sub.text)}</p>` : '';
    const cap = name || text ? `<div class="w-cap">${name ? `<b>${sub.char.name}</b>` : ''}${text}</div>` : '';

    if (dir === 'line') {
        return `<div class="${cls}"><div class="w-head">${avatar(sub, size === 'small' ? 40 : 44)}<div>${name ? `<b>${sub.char.name}</b><i>${sub.chatName}</i>` : ''}<time>${sub.time}</time></div></div>${text}</div>`;
    }
    if (dir === 'standing') {
        const fig = sub.sprites ? sprite(sub) : avatar(sub, size === 'small' ? 96 : 104);
        return `<div class="${cls}${cap ? ' cap' : ''}${sub.sprites ? '' : ' pic'}"><div class="w-fig">${fig}</div>${cap}</div>`;
    }
    const art = size === 'small' || !sub.sprites
        ? `<div class="w-art">${card(sub, size !== 'small' ? '0 96 400 290' : text ? '40 150 320 320' : '60 98 280 280')}</div>`
        : `<div class="w-art">${scene(sub.char)}</div><div class="w-fig">${sprite(sub)}</div>`;
    return `<div class="${cls}${cap ? ' cap' : ''}">${art}${cap}</div>`;
}

// ---------- Reply in progress (Live Activity) ----------
const REPLY = {
    gen: { text: 'Generating', timer: true },
    ready: { text: 'The reply is ready.', mark: 'check' },
    failed: { text: 'The reply couldn’t be generated.', mark: 'warn' },
    stale: { text: 'No update from the server.', mark: 'clock' },
};
const TIMER = '<time class="timer" data-timer>0:42</time>';
const replyMark = (r) => (r.timer ? TIMER : `<span class="mark ${r.mark}">${icon(r.mark)}</span>`);
// While the reply is written she still has the face of the message before it. The new one arrives with the reply.
const replyFace = (sub, size) => avatar(sub, size, state.reply === 'ready' ? sub.expr : 'neutral');

function activityBanner(vis) {
    const sub = subject(); const r = REPLY[state.reply];
    if (!sub || !r) return '';
    const who = vis === 'shown' ? replyFace(sub, 44) : vis === 'outline' ? '<span class="av blank" style="--s:44px"></span>' : `<span class="av mark-only" style="--s:44px">${GLYPH}</span>`;
    const title = vis === 'shown' ? `<b>${sub.char.name}</b>` : '';
    return `<div class="activity" data-reply="${state.reply}">${who}<div class="a-text">${title}<span>${r.text}</span></div>${replyMark(r)}</div>`;
}

function island(orientation) {
    const sub = subject(); const r = REPLY[state.reply];
    if (state.place !== 'island' || !sub || !r) return `<div class="island ${orientation}"></div>`;
    if (state.island === 'minimal') return `<div class="island ${orientation}"></div><div class="island-min ${orientation}">${replyFace(sub, 25)}</div>`;
    if (state.island === 'compact') return `<div class="island ${orientation} compact" data-reply="${state.reply}">${replyFace(sub, 25)}${replyMark(r)}</div>`;
    return `<div class="island ${orientation} expanded" data-reply="${state.reply}">
        <div class="i-top">${replyFace(sub, 52)}<div class="i-who"><b>${sub.char.name}</b>${state.name === '1' ? `<i>${sub.chatName}</i>` : ''}</div>${replyMark(r)}</div>
        <p class="i-state">${r.text}</p></div>`;
}

// ---------- iOS surroundings ----------
const statusBar = (time = '21:41') => `<div class="sbar"><b>${time}</b><span class="sb-r"><i class="sig"></i><i class="wifi"></i><i class="bat"></i></span></div>`;
const APPS = [['Calendar', 'grid', '#c8443a'], ['Photos', 'image', '#5a7fb8'], ['Maps', 'globe', '#3f8f6a'], ['Notes', 'note', '#c9a13a'], ['Clock', 'clock', '#2b2c33'], ['Books', 'book', '#b86a2a'], ['Music', 'heart', '#b8405f'], ['Settings', 'gear', '#6a6c76'], ['Files', 'copy', '#3a78c2'], ['Contacts', 'people', '#7a7c86'], ['Reminders', 'check', '#4d5f86'], ['Search', 'search', '#34353d']];
const app = ([label, glyph, colour]) => `<div class="app"><span class="tile" style="--c:${colour}">${icon(glyph)}</span><em>${label}</em></div>`;
const tile = ([, glyph, colour]) => `<span class="tile" style="--c:${colour}">${icon(glyph)}</span>`;
const stApp = () => `<div class="app">${appIcon(1)}<em>SillyTavern</em></div>`;

function home() {
    const duo = state.device === 'duo';
    const rest = duo ? '' : APPS.slice(4, 12).map(app).join('');
    return `<div class="wall"></div>${statusBar()}
        <div class="grid">${presence('small')}${APPS.slice(0, 4).map(app).join('')}${presence('medium')}${rest}</div>
        <div class="dock">${appIcon(1)}${APPS.slice(8, 11).map(tile).join('')}</div>
        ${state.edit === '1' && state.place === 'home' ? widgetSettings() : ''}`;
}

const row = (label, key, value, shown) => `<button class="s-row" data-k="${key}" data-v="${value}"><span>${label}</span>${shown}</button>`;
const toggle = (label, key) => row(label, key, state[key] === '1' ? '0' : '1', `<i class="switch" data-on="${state[key]}"></i>`);
function widgetSettings() {
    const lockedNames = { hidden: 'Hidden', outline: 'Outline', shown: 'Shown' };
    const next = { hidden: 'outline', outline: 'shown', shown: 'hidden' }[state.locked];
    const chats = { climb: 'deck', deck: 'none', none: 'climb' };
    const who = subject();
    return `<div class="scrim" data-k="edit" data-v="0"></div><section class="sheet" aria-label="Widget settings">
        <header>${appIcon(1)}<div><h2>Character</h2><p>Shows a character with the expression of the last reply.</p></div></header>
        <div class="s-group">${row('Character', 'chat', chats[state.chat], `<u>Last chat${who ? ` · ${who.char.name}` : ''}</u>`)}</div>
        <div class="s-group">${toggle('Name', 'name')}${toggle('Last message', 'line')}</div>
        <div class="s-group">${row('When locked', 'locked', next, `<u>${lockedNames[state.locked]}</u>`)}</div>
    </section>`;
}

function lock() {
    const vis = visibility(); const sub = subject();
    const locked = state.lock === '1';
    const circular = !sub || vis === 'hidden' ? `<span class="acc circ">${GLYPH}</span>`
        : `<span class="acc circ${vis === 'outline' ? ' sil' : ''}">${vis === 'outline' && sub.sprites ? sprite(sub, '100 150 200 200', 'xMidYMid slice') : card(sub, '100 150 200 200')}</span>`;
    const name = state.name === '1' && vis === 'shown';
    const rect = !sub ? '<span class="acc rect"><b>No chat</b></span>'
        : vis !== 'shown' ? '<span class="acc rect redact"><i></i><i></i><i></i></span>'
            : `<span class="acc rect">${name ? `<b>${sub.char.name}</b><span>${sub.chatName}</span>` : '<b>Last reply</b>'}${state.line === '1' ? `<span class="clamp">${esc(sub.text.replace(/[*“”]/g, '').replace(/\s*\n+\s*/g, ' '))}</span>` : `<span>${sub.time}</span>`}</span>`;
    return `<div class="wall lockwall"></div>${statusBar('')}
        <div class="padlock">${locked ? icon('lock') : '<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><rect x="5.5" y="10.5" width="13" height="9.5" rx="2.4"/><path d="M8.5 10.5V8a3.5 3.5 0 016.7-1.4"/></svg>'}</div>
        <div class="l-date">Sunday, 20 December</div><div class="l-clock">21:41</div>
        <div class="l-acc">${circular}${rect}</div>
        <div class="l-stack">${activityBanner(vis)}</div>
        <div class="l-corner left">${icon('bulb')}</div><div class="l-corner right" title="Open Last Chat">${GLYPH}</div><div class="homebar"></div>`;
}

function standby() {
    const vis = visibility(); const sub = subject();
    let widget;
    if (!sub || vis === 'hidden') widget = `<div class="sbw hid">${GLYPH}${sub ? '' : '<span>No chat</span>'}</div>`;
    else {
        const shown = vis === 'shown';
        const name = shown && state.name === '1' ? `<b>${sub.char.name}</b>` : '';
        const text = shown && state.line === '1' ? `<p class="w-line">${stText(sub.text)}</p>` : '';
        const fig = sub.sprites ? sprite(sub, '40 104 320 340') : vis === 'outline' ? '<span class="av blank" style="--s:150px"></span>' : avatar(sub, 150);
        widget = state.dir === 'line' && shown
            ? `<div class="sbw line"><div class="w-head">${avatar(sub, 64)}<div>${name}<time>${sub.time}</time></div></div>${text || `<p class="w-line dim">${sub.chatName}</p>`}</div>`
            : `<div class="sbw fig${vis === 'outline' ? ' sil' : ''}${sub.sprites ? '' : ' pic'}${text ? ' with-text' : ''}"><div class="w-fig">${fig}</div>${name || text ? `<div class="w-cap">${name}${text}</div>` : ''}</div>`;
    }
    return `<div class="sb-pane">${widget}</div><div class="sb-pane"><div class="sb-clock"><b>21</b><b>41</b></div><span class="sb-date">SUN 20</span></div>`;
}

function system() {
    const sub = subject() ?? { char: CHARS.mirelle, expr: 'neutral' };
    if (state.sys === 'search') {
        return `<div class="wall blur"></div>${statusBar()}<div class="spot">
            <div class="sp-card"><h3>Top Hit</h3><div class="sp-row">${avatar(sub, 44)}<div><b>${sub.char.name}</b><span>Character · SillyTavern</span></div></div></div>
            <div class="sp-card"><h3>Shortcuts</h3><div class="sp-row">${appIcon(1)}<div><b>Open Last Chat</b><span>SillyTavern</span></div></div>
            <div class="sp-row">${appIcon(1)}<div><b>Open Chat</b><span>SillyTavern</span></div></div></div>
            <div class="sp-field">${icon('search')}<span>${sub.char.name.slice(0, 4)}</span></div></div>`;
    }
    if (state.sys === 'controls') {
        const dot = (g, on = false) => `<span class="cc${on ? ' on' : ''}">${icon(g)}</span>`;
        return `<div class="wall blur"></div><div class="ccgrid">
            ${dot('plane')}${dot('globe', true)}${dot('bell')}${dot('bulb')}
            <span class="cc wide"><span class="cc-glyph">${GLYPH}</span><span><b>Last Chat</b><i>SillyTavern</i></span></span>${dot('clock')}${dot('image')}
            <span class="cc ours">${GLYPH}</span>${dot('search')}${dot('lock', true)}${dot('note')}</div>`;
    }
    const action = (title, param) => `<div class="sc-action">${appIcon(1)}<span><b>${title}</b>${param ? `<u>${param}</u>` : ''}</span></div>`;
    return `<div class="sc">${statusBar()}<div class="sc-nav">${icon('chevL')}<b>SillyTavern</b></div>
        <h3>Actions</h3>${action('Open Chat', 'Character')}${action('Open Last Chat')}
        <h3>Siri</h3><div class="sc-phrases"><p>“Open ${sub.char.name} in SillyTavern”</p><p>“Open last chat in SillyTavern”</p></div></div>`;
}

function share() {
    const person = (who, extra = '') => `<div class="sh-person">${who}<em>${extra}</em></div>`;
    const mirelle = { char: CHARS.mirelle, expr: 'neutral' }; const juniper = { char: CHARS.juniper, expr: 'neutral' };
    const badge = `<span class="sh-badge">${appIcon(1)}</span>`;
    return `<div class="photo">${sceneImage()}</div>${statusBar()}
        <section class="sharesheet"><header><span class="sh-thumb">${sceneImage()}</span><div><b>1 Photo</b><span>Options</span></div></header>
        <div class="sh-people">${person(`<span class="sh-face">${avatar(mirelle, 60)}${badge}</span>`, 'Mirelle Vance')}${person(`<span class="sh-face">${avatar(juniper, 60)}${badge}</span>`, 'Juniper')}${person('<span class="sh-face generic"></span>', 'AirDrop')}${person('<span class="sh-face generic"></span>', '')}</div>
        <div class="sh-apps">${[['Messages', 'bubble', '#3fa55a'], ['Mail', 'plane', '#3a78c2'], ['Notes', 'note', '#c9a13a']].map(app).join('')}${stApp()}</div>
        <div class="sh-list"><span>Copy Photo</span><span>Save to Files</span></div></section>`;
}

const SCREENS = { home, lock, standby, island: home, system, share };

// ---------- Shell ----------
const lab = document.getElementById('lab'); const fit = document.getElementById('fit'); const bench = document.getElementById('bench');
const rgbOf = (c) => c.replace(/rgba?\(([^)]+)\)/, '$1').split(',').slice(0, 3).join(',');

function device() {
    const d = DEVICES[state.device === 'duo' && !['system', 'share'].includes(state.place) ? 'duo-out' : 'phone'];
    return state.place === 'standby' ? { ...d, w: d.h, h: d.w, land: true } : d;
}

function render() {
    const d = device(); const t = ST_THEMES[state.theme];
    const duo = state.device === 'duo' && !['system', 'share'].includes(state.place);
    const orientation = duo === Boolean(d.land) ? 'h' : 'v';
    const vars = `--st-body:${t.body};--st-em:${t.em};--st-quote:${t.quote};--st-tint:${t.blurTint};--st-border:${t.border};--st-body-rgb:${rgbOf(t.body)};--sb:${d.sb}px`;
    fit.innerHTML = `<div class="device" style="--w:${d.w}px;--h:${d.h}px;--r:${d.r}px">
        <div class="out" data-place="${state.place}" data-device="${duo ? 'duo' : 'phone'}" data-avatar="${t.avatar}" data-night="${state.place === 'standby' ? state.night : '0'}" data-tint="${state.place === 'home' ? state.tint : '0'}" data-locked="${state.lock}" style="${vars}">
        ${SCREENS[state.place]()}${island(orientation)}</div></div>`;
    renderLab(); layout();
}

function renderLab() {
    document.body.classList.toggle('bare', state.bare === '1');
    if (state.bare === '1') { lab.innerHTML = ''; return; }
    const controls = CONTROLS.filter(([, , , when]) => !when || when(state)).map(([key, label, options]) => `<div class="ctl"><span>${label}</span><div class="seg">${options.map(([v, text]) => `<button data-k="${key}" data-v="${v}" aria-pressed="${state[key] === v}">${text}</button>`).join('')}</div></div>`).join('');
    lab.innerHTML = `<div class="ctl title"><strong>Outside the app</strong><span>Draft for Wolf, not ratified · synthetic content · <span id="scale"></span></span></div>${controls}<p class="note">${PLACES[state.place][1]}</p>`;
}

function layout() {
    const d = device(); const w = d.w + 20; const h = d.h + 20;
    const scale = state.bare === '1' ? 1 : Math.min(1, (bench.clientWidth - 36) / w, (bench.clientHeight - 36) / h);
    fit.style.width = `${w * scale}px`; fit.style.height = `${h * scale}px`;
    fit.firstElementChild.style.transform = `scale(${scale})`;
    if (state.bare !== '1') document.getElementById('scale').textContent = scale === 1 ? 'real size' : `${Math.round(scale * 100)} % of real size`;
}

function set(key, value) {
    state[key] = value;
    // The text direction is about the text, so choosing it switches its two options on.
    if (key === 'dir' && value === 'line') { state.name = '1'; state.line = '1'; }
    if (key === 'place' && ['system', 'share'].includes(value)) state.edit = '0';
    const changed = Object.entries(state).filter(([k, v]) => DEFAULTS[k] !== v);
    history.replaceState(null, '', changed.length ? `#${new URLSearchParams(changed)}` : location.pathname);
    render();
}

document.addEventListener('click', (event) => {
    const target = event.target.closest('[data-k]');
    if (target) set(target.dataset.k, target.dataset.v);
});
window.addEventListener('resize', layout);

// iOS counts a Live Activity's time by itself. Here a clock in the page does it.
let seconds = 42;
setInterval(() => {
    seconds += 1;
    for (const timer of document.querySelectorAll('[data-timer]')) timer.textContent = `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
}, 1000);

render();
