// SillyTavern-iOS app design reference, ratified by Wolf on 2026-12-17. Synthetic content. See docs/design/README.md.
// A web prototype of a native iOS app: state, navigation, simulated generation and gestures.
import { DEVICES, CHARS, GROUPS, CHATS, EARLIER, NEW_SWIPES, REPLIES, SUMMARY, PRESETS, PERSONA_LINKS, ST_THEMES, AVATAR_STYLES, CHAT_STYLES, chatById, subjectId, latestChat } from './data.js';
import { state, form, multi, route, currentChat, personaFor, linkedPersonas, theme, hero, listShown, stLook, stTheme, avatarStyle, chatStyle } from './state.js';
import * as V from './views.js';
import { outerOn, outerSize, outerHTML } from './outer.js';
import { issueList, similarHTML } from './community.js';
import { icon, setAvatarShape } from './art.js';

const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
const host = $('#device');
const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
let app; let live = null; let drag = null; let pressTimer = null; let toastTimer = null; let bannerTimer = null; let connectTimers = []; let quiet = 0;
const scrolls = {};

// ---------- Prototype controls (outside the design) ----------
const outerNow = () => (state.camera === 'denied' ? 'denied' : state.settings.outer && state.camera === 'allowed' ? state.settings.outerStyle : 'off');
function setOuter(value) {
    state.camera = value === 'denied' ? 'denied' : 'allowed'; state.settings.outer = value === 'picture' || value === 'cover';
    if (state.settings.outer) state.settings.outerStyle = value;
}
function buildLab() {
    const seg = (key, options, current) => `<span class="seg" role="group">${Object.entries(options).map(([value, label]) =>
        `<button data-set="${key}" data-value="${value}" aria-pressed="${String(current) === value}">${label}</button>`).join('')}</span>`;
    const go = (value, label) => `<button class="plain" data-go="${value}">${label}</button>`;
    const act = (value, label, pressed) => `<button class="plain" data-lab="${value}" ${pressed === undefined ? '' : `aria-pressed="${pressed}"`}>${label}</button>`;
    $('#lab').innerHTML = `
      <div class="ctl"><span>Device</span>${seg('device', Object.fromEntries(Object.entries(DEVICES).map(([k, v]) => [k, v.label])), state.device)}</div>
      <div class="ctl"><span>iOS appearance</span>${seg('system', { dark: 'Dark', light: 'Light' }, state.system)}</div>
      <div class="ctl"><span>iOS text size</span>${seg('ts', { m: 'Default', l: 'Large', xl: 'Accessibility' }, state.ts)}</div>
      <div class="ctl"><span>Server</span>${seg('net', { online: 'Online', reconnecting: 'Reconnecting', offline: 'Offline' }, state.net)}</div>
      <div class="ctl"><span>Supporter</span>${seg('supporter', { false: 'Off', true: 'On' }, state.supporter)}</div>
      <div class="ctl"><span>Go to</span>${go('home', 'Chats')}${go('library', 'Library')}${go('profile', 'Profile')}${go('chat', 'Conversation')}${go('newchat', 'New chat')}${go('group', 'Group')}${go('persona', 'Persona')}${go('persona-ask', 'Several personas')}${go('settings', 'Settings')}${go('outer', 'Outer screen')}${go('features', 'Features')}${go('news', 'What’s New')}${go('roadmap', 'Roadmap')}${go('feedback', 'Feedback')}${go('supporter', 'Supporter extras')}${go('st', 'Full SillyTavern')}${go('connect', 'Connection setup')}</div>
      <div class="ctl"><span>Try</span>${act('keyboard', 'Keyboard', state.keyboard)}${act('notify-done', 'Notification: reply')}${act('notify-failed', 'Notification: failed')}${act('fail-next', 'Fail the next reply', state.failNext)}</div>
      <div class="ctl"><span>Outer screen</span>${seg('outer', { off: 'Off', picture: 'Picture', cover: 'Book cover', denied: 'No camera access' }, outerNow())}</div>
      <div class="ctl"><span>Setup result</span>${seg('outcome', { ok: 'Connects', unreachable: 'Unreachable', refused: 'Refused' }, state.connect.outcome)}</div>
      <div class="ctl"><span>SillyTavern theme</span>${seg('stTheme', Object.fromEntries(Object.entries(ST_THEMES).map(([k, v]) => [k, v.name])), state.stTheme)}</div>
      <div class="ctl"><span>ST avatars</span>${seg('stAvatar', { theme: 'From theme', ...AVATAR_STYLES }, state.stAvatar ?? 'theme')}</div>
      <div class="ctl"><span>ST chat style</span>${seg('stChat', { theme: 'From theme', ...CHAT_STYLES }, state.stChat ?? 'theme')}</div>
      <p class="note"><strong>Ratified design reference.</strong> Synthetic content and placeholder art. Versions, requests and prices are examples. Icons stand in for SF Symbols, the keyboard is illustrative, and “Full SillyTavern” shows a stand-in for the live page.</p>`;
}
$('#lab').addEventListener('click', (event) => {
    const set = event.target.closest('[data-set]');
    if (set) {
        const { set: key, value } = set.dataset;
        if (key === 'supporter') { state.supporter = value === 'true'; if (!state.supporter) { state.settings.accent = 'st'; state.settings.icon = 0; } }
        else if (key === 'outcome') state.connect.outcome = value;
        else if (key === 'outer') setOuter(value);
        else if (key === 'stAvatar' || key === 'stChat') state[key] = value === 'theme' ? null : value;
        else state[key] = value;
        if (key === 'device') { settle(); deviceDefaults(); mount(); return; }
        buildLab(); writeHash();
        if (state.mode === 'app') { render(); refreshSheet(); } else flags();
        return;
    }
    const jump = event.target.closest('[data-go]'); if (jump) { go(jump.dataset.go); return; }
    const lab = event.target.closest('[data-lab]')?.dataset.lab;
    if (lab === 'keyboard') { if (currentChat() && state.mode === 'app') setKeyboard(!state.keyboard); else toast('Open a conversation first'); }
    if (lab === 'notify-done') notify('done');
    if (lab === 'notify-failed') notify('failed');
    if (lab === 'fail-next') { state.failNext = !state.failNext; buildLab(); toast(state.failNext ? 'The next reply will fail' : 'Replies work again'); }
});
const writeHash = () => history.replaceState(null, '', `#${new URLSearchParams({ device: state.device, theme: state.system, ts: state.ts, st: state.stTheme, ...(['picture', 'cover'].includes(outerNow()) ? { outer: outerNow() } : {}) })}`);

function deviceDefaults() {
    state.keyboard = false; state.collapsed = false;
    if (multi()) {
        if (!state.stack.length) state.stack = [{ name: 'chat', id: 'climb' }];
        state.showStage = true; state.showList = form() === 'xl';
    } else state.showStage = false;
}

// ---------- Mount and render ----------
function mount() {
    const d = DEVICES[state.device];
    writeHash(); buildLab();
    host.style.setProperty('--w', `${d.w}px`); host.style.setProperty('--h', `${d.h}px`); host.style.setProperty('--r', `${d.r}px`);
    const keyRows = [['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'], ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'], ['shift|wide', 'z', 'x', 'c', 'v', 'b', 'n', 'm', 'delete|wide'], ['123|wide', 'space|space', 'return|wide']];
    host.innerHTML = `<div class="app">
      <div class="native">
        <div class="shell"></div>
        <div class="kbdwrap"><div class="keys">
          <button data-key="wrap" data-a="*" data-b="*" aria-label="Wrap in asterisks">*…*</button><button data-key="wrap" data-a="“" data-b="”" aria-label="Wrap in quotes">“…”</button>
          <button data-key="ins" data-a="/" aria-label="Slash command">/</button><button data-key="ins" data-a="{{" aria-label="Macro">{{ }}</button><span class="gap"></span>
          <button class="sys" data-act="tray" aria-label="Quick Replies">${icon('grid')}</button><button class="sys" data-act="kbd-done" aria-label="Hide keyboard">${icon('kbdDown')}</button></div>
          <div class="kbd" aria-hidden="true">${keyRows.map((row) => `<div class="krow">${row.map((key) => { const [k, c] = key.split('|'); return `<span class="${c ?? ''}">${k}</span>`; }).join('')}</div>`).join('')}</div></div>
        <div class="overlay"><div class="scrim" data-act="close"></div></div>
        <div class="toast" role="status"></div>
      </div>
      <div class="stview" hidden></div>
      <div class="connect" hidden></div>
      <div class="statusbar"><span class="time">21:47</span><span class="sys"><svg viewBox="0 0 18 12" aria-hidden="true"><rect x="0" y="8" width="3" height="4" rx="1"/><rect x="5" y="5" width="3" height="7" rx="1"/><rect x="10" y="2.5" width="3" height="9.5" rx="1"/><rect x="15" y="0" width="3" height="12" rx="1"/></svg><svg viewBox="0 0 27 12" aria-hidden="true"><rect x=".5" y=".5" width="22" height="11" rx="3.5" fill="none" stroke="currentColor" opacity=".45"/><rect x="2" y="2" width="16" height="8" rx="2"/><rect x="24" y="4" width="2" height="4" rx="1" opacity=".5"/></svg></span></div>
      <div class="banner"></div><div class="home"></div></div>`;
    app = $('.app', host);
    render();
    if (state.sheet) openSheet(state.sheet.name, state.sheet.arg);
    $('.native', app).hidden = state.mode !== 'app';
    if (state.mode === 'st') { $('.stview', app).hidden = false; $('.stview', app).innerHTML = V.stHTML(); }
    if (state.mode === 'connect') { $('.connect', app).hidden = false; renderConnect(); }
    flags(); fit();
}

function fit() {
    const d = DEVICES[state.device]; const bench = $('#bench'); const o = outerSize();
    const across = d.w + 20 + (state.device.startsWith('duo-in') ? 56 + o.w : 0); const down = Math.max(d.h + 20, state.device === 'duo-in' ? o.h + 60 : 0);
    const scale = Math.min(1, (bench.clientWidth - 36) / across, (bench.clientHeight - 36) / down);
    host.style.transform = `scale(${scale})`;
    Object.assign($('#outside').style, { left: `${(d.w + 56) * scale}px`, transform: `scale(${scale})` });
    Object.assign($('#fit').style, { width: `${across * scale}px`, height: `${down * scale}px` });
}
addEventListener('resize', fit);

// The second screen. The new picture fades in over the old one, so a change of expression reads as one.
function renderOuter() {
    const frame = $('#outside'); frame.hidden = !state.device.startsWith('duo-in'); if (frame.hidden) return;
    const screen = $('#outer'); const { w, h } = outerSize(); const on = outerOn(); const chat = currentChat();
    for (const [k, v] of [['--w', w], ['--h', h], ['--r', 40]]) screen.style.setProperty(k, `${v}px`);
    if (!$('.oscreen', screen)) screen.innerHTML = '<div class="oscreen"><i class="lens"></i></div>';
    const view = $('.oscreen', screen); view.dataset.on = on; view.dataset.lying = w > h;
    const key = on ? [V.stageChar(chat).name, chat.expr, state.settings.outerStyle].join('|') : '';
    if (view.dataset.key === key) return;
    view.dataset.key = key; const old = $$('.olayer', view);
    if (on) view.insertAdjacentHTML('beforeend', `<div class="olayer in">${outerHTML(chat)}</div>`);
    old.forEach((el) => { if (reduced()) el.remove(); else { el.classList.add('out'); setTimeout(() => el.remove(), 420); } });
}

function flags() {
    const d = DEVICES[state.device]; const chat = state.mode === 'app' ? currentChat() : null;
    const stage = !chat ? 'off' : hero() ? 'hero' : state.showStage ? 'on' : 'off';
    const card = chat && !V.stageChar(chat).sprites;
    let sb = '';
    if (card && d.form === 'wide' && stage === 'on') sb = 'left';
    if (card && stage === 'hero' && !state.collapsed && !state.keyboard) sb = 'all';
    if (state.mode === 'app' && route()?.name === 'profile') sb = listShown() ? 'right' : 'all';
    if (state.mode === 'st') sb = 'st';
    Object.assign(app.dataset, {
        form: d.form, device: state.device, theme: theme(), ts: state.ts, net: state.net, mode: state.mode,
        accent: state.supporter && state.settings.accent === 'character' ? 'character' : 'st',
        kbd: state.keyboard, gen: state.generating, view: route() ? 'detail' : 'list', list: listShown() ? 'on' : 'off',
        stage, collapsed: state.collapsed, own: state.settings.own, quotes: state.settings.quotes, sb,
        look: stLook() ? 'st' : 'ios', avatar: avatarStyle(), chatstyle: stLook() ? chatStyle() : 'app',
    });
    app.style.setProperty('--kbd', `${d.kbd}px`); app.style.setProperty('--sb', `${d.sb}px`);
    // The active SillyTavern theme becomes the app's colours (SmartTheme values from the server).
    const t = stTheme();
    for (const [name, value] of Object.entries({ body: t.body, em: t.em, underline: t.underline, quote: t.quote, blur: t.blurTint, chat: t.chatTint, user: t.user, bot: t.bot, shadow: t.shadow, border: t.border })) {
        app.style.setProperty(`--st-${name}`, value);
    }
    app.style.setProperty('--st-shadow-w', `${t.shadowW}px`); app.style.setProperty('--st-blur-px', `${t.blur}px`);
    app.style.setProperty('--st-solid', solid(t.chatTint)); app.style.setProperty('--st-panel', solid(t.blurTint));
    renderOuter();
    const send = $('.send', app); if (send) send.setAttribute('aria-label', state.generating ? 'Stop' : 'Send');
}

// A theme tint composited over a dark backdrop, for surfaces that must be opaque.
function solid(rgba, base = [18, 18, 20]) {
    const [r, g, b, a = 1] = rgba.match(/[\d.]+/g).map(Number);
    return `rgb(${[r, g, b].map((c, i) => Math.round(c * a + base[i] * (1 - a))).join(', ')})`;
}

function render(anim) {
    setAvatarShape(avatarStyle());
    $$('[data-scroll]', app).forEach((el) => { scrolls[el.dataset.scroll] = el.scrollTop; });
    const r = route(); const chat = currentChat();
    $('.shell', app).innerHTML = V.listPane() + (chat ? V.chatPane(chat) : r?.name === 'profile' ? V.profilePane(r.id) : V.emptyPane());
    flags();
    $$('[data-scroll]', app).forEach((el) => { if (el.dataset.scroll !== 'chat') el.scrollTop = scrolls[el.dataset.scroll] ?? 0; });
    const t = $('.transcript', app);
    if (t) { if (state.follow) t.scrollTop = t.scrollHeight; else t.scrollTop = scrolls.chat ?? t.scrollHeight; }
    if (anim) $(route() || multi() ? '.pane.detail' : '.pane.list', app)?.classList.add(multi() && anim !== 'swap' ? 'swap' : anim);
    markSearch(); focusMsg();
}
const updateResults = () => { const el = $('.list .results', app); if (el) el.innerHTML = state.tab === 'library' ? V.libraryResults() : V.chatsResults(); };
function renderMsg(m, cls = '') {
    const chat = currentChat(); if (!chat) return;
    const el = $(`.msg[data-id="${m.id}"]`, app);
    if (el) el.outerHTML = V.msgHTML(chat, m, cls); else $('.transcript', app).insertAdjacentHTML('beforeend', V.msgHTML(chat, m, cls));
}
function renderTranscript() { const chat = currentChat(); if (chat) { $('.transcript', app).innerHTML = V.transcriptHTML(chat); markSearch(); } }
function renderDock() { const chat = currentChat(); if (chat) $('.dock', app).innerHTML = V.dockHTML(chat); }
function renderStage() {
    const chat = currentChat(); if (!chat) return;
    $('.stage', app).innerHTML = V.stageHTML(chat);
    $('.nav .ava', app).innerHTML = V.avatarOf(subjectId(chat), chat.expr);
    $('.pane.chat', app).dataset.art = V.stageChar(chat).sprites ? 'sprite' : 'card';
    renderOuter();
}
const renderUnder = () => { const el = $('.under', app); if (el) el.innerHTML = V.searchbarHTML() + V.netbar() + V.linesHTML(currentChat()); };

// ---------- Navigation ----------
function openChat(id, { push = false, focus = null } = {}) {
    settle(true);
    const chat = chatById(id); if (!chat) return;
    const last = chat.messages.at(-1); const r = route();
    if (last?.role === 'ai' && !last.swipes && !last.first) { last.swipes = [{ expr: chat.expr ?? 'neutral', text: last.text }]; last.idx = 0; }
    chat.unread = false;
    if (r?.name === 'chat') state.stack[state.stack.length - 1] = { name: 'chat', id };
    else if (push && r) state.stack.push({ name: 'chat', id });
    else state.stack = [{ name: 'chat', id }];
    Object.assign(state, { keyboard: false, follow: true, search: null, collapsed: false, speaker: 'auto', focus, chatLoading: !chat.loaded });
    if (!multi()) state.showStage = false;
    closeOverlay(true);
    const pick = personaFor(chat); if (pick.id) state.persona = pick.id;
    render(r?.name === 'chat' ? 'swap' : 'push');
    if (!pick.id && linkedPersonas(chat).length) openSheet('persona-ask');
    if (!chat.loaded) setTimeout(() => { chat.loaded = true; if (currentChat() === chat) { state.chatLoading = false; renderTranscript(); pin(); focusMsg(); } }, 420);
}
function openProfile(id, push = false) {
    settle(true); const r = route();
    if (push && r) state.stack.push({ name: 'profile', id }); else state.stack = [{ name: 'profile', id }];
    state.keyboard = false; closeOverlay(true); render('push');
}
function back() {
    if (state.keyboard) setKeyboard(false);
    if (multi() && state.stack.length <= 1) {
        if (route()?.name === 'chat') { state.showList = true; if (form() === 'wide') state.showStage = false; render(); }
        return;
    }
    settle(true); state.stack.pop(); state.search = null; render('pop');
}
function setTab(tab) {
    settle(true); state.tab = tab;
    if (multi()) { state.showList = true; if (form() === 'wide') state.showStage = false; } else state.stack = [];
    render();
}
function newChat(id) {
    const c = CHARS[id];
    if (!c) { closeOverlay(); toast('A new group chat starts from the group’s first speaker'); return; }
    const many = c.greetings.length > 1; const g = c.greetings[0];
    const m = many ? { id: `n${state.nextId++}`, role: 'ai', time: 'now', greeting: true, idx: 0, swipes: c.greetings.map((x) => ({ ...x })) }
        : { id: `n${state.nextId++}`, role: 'ai', time: 'now', first: true, text: g.text };
    const chat = { id: `new${state.nextId++}`, char: id, name: 'New chat', count: 1, when: 'now', expr: g.expr, loaded: true, messages: [m] };
    CHATS.unshift(chat);
    openChat(chat.id, { push: route()?.name === 'profile' });
}
function go(target) {
    if (state.mode === 'st') exitST(true);
    if (state.mode === 'connect' && target !== 'connect') leaveConnect();
    if (target === 'home' || target === 'library') { closeOverlay(true); setTab(target === 'home' ? 'chats' : 'library'); }
    if (target === 'profile') openProfile('mirelle');
    if (target === 'chat') openChat('climb');
    if (target === 'newchat') newChat('marrow');
    if (target === 'group') openChat('hill');
    if (target === 'persona') { openChat('climb'); openSheet('persona', 'chats'); }
    if (target === 'persona-ask') { delete PERSONA_LINKS.chats.hill; openChat('hill'); }
    if (target === 'settings') openSheet('settings');
    if (['outer', 'features', 'news', 'roadmap', 'feedback', 'supporter'].includes(target)) { openSheet('settings'); openSheet(target); }
    if (target === 'st') enterST('');
    if (target === 'connect') enterConnect();
}

// ---------- Full SillyTavern and connection setup ----------
function swapLayer(from, to) {
    if (reduced()) { from.hidden = true; to.hidden = false; return; }
    from.classList.add('flip-out');
    setTimeout(() => { from.classList.remove('flip-out'); from.hidden = true; to.hidden = false; to.classList.add('flip-in'); setTimeout(() => to.classList.remove('flip-in'), 300); }, 170);
}
function enterST(panel) {
    closeOverlay(true); if (state.keyboard) setKeyboard(false);
    state.st = { panel, chat: currentChat()?.id ?? 'climb' }; state.mode = 'st';
    $('.stview', app).innerHTML = V.stHTML(); swapLayer($('.native', app), $('.stview', app)); flags();
}
function exitST(instant) {
    state.mode = 'app'; state.st = null;
    if (instant) { $('.stview', app).hidden = true; $('.native', app).hidden = false; } else swapLayer($('.stview', app), $('.native', app));
    flags();
}
const renderConnect = () => { $('.connect', app).innerHTML = V.connectHTML(); };
function enterConnect() {
    settle(); closeOverlay(true); connectTimers.forEach(clearTimeout);
    state.mode = 'connect'; state.connect.step = 'address'; state.keyboard = false;
    $('.native', app).hidden = true; $('.stview', app).hidden = true; $('.connect', app).hidden = false; renderConnect(); flags();
}
function leaveConnect(loading = false) {
    connectTimers.forEach(clearTimeout);
    state.mode = 'app'; $('.connect', app).hidden = true; $('.native', app).hidden = false;
    if (loading) { state.loading = true; state.tab = 'chats'; if (!multi()) state.stack = []; render(); setTimeout(() => { state.loading = false; updateResults(); }, 1100); } else flags();
}
function connectGo() {
    const c = state.connect; if (!c.url.trim()) c.url = 'https://tavern.example.net';
    c.step = 'checking'; c.at = 0; renderConnect();
    connectTimers.forEach(clearTimeout); connectTimers = [];
    const later = (ms, fn) => connectTimers.push(setTimeout(() => { fn(); renderConnect(); }, ms));
    if (c.outcome === 'unreachable') { later(1500, () => { c.step = 'unreachable'; }); return; }
    later(600, () => { c.at = 1; });
    if (c.outcome === 'refused') { later(1300, () => { c.step = 'refused'; }); return; }
    later(1200, () => { c.at = 2; }); later(1900, () => { c.step = 'accounts'; });
}

// ---------- Overlays ----------
function openSheet(name, arg) {
    const overlay = $('.overlay', app); const was = overlay.classList.contains('open');
    state.sheet = { name, arg, from: was ? state.sheet?.name : undefined };
    $$('.sheet, .menu', overlay).forEach((el) => el.remove());
    overlay.insertAdjacentHTML('beforeend', `<div class="sheet s-${name}" role="dialog" aria-modal="true">${V.sheetHTML()}</div>`);
    if (was) return;
    requestAnimationFrame(() => overlay.classList.add('open'));
}
// iOS's own question, with the reason the app gives.
function askCamera() {
    $('.overlay', app).insertAdjacentHTML('beforeend', `<div class="alert" role="alertdialog" aria-modal="true" aria-label="Camera access"><div><b>“SillyTavern” Would Like to Access the Camera</b>
      <p>iOS requires the camera to show content on the outer screen. Video is not recorded.</p><div class="abtns"><button data-act="camera-answer" data-value="denied">Don’t Allow</button><button data-act="camera-answer" data-value="allowed">Allow</button></div></div></div>`);
}
function refreshSheet() {
    const el = $('.sheet', app); if (!el || !state.sheet) return;
    setAvatarShape(avatarStyle());
    const top = $('.scroll', el)?.scrollTop ?? 0; el.innerHTML = V.sheetHTML(); const s = $('.scroll', el); if (s) s.scrollTop = top;
}
function closeOverlay(instant) {
    const overlay = $('.overlay', app); state.sheet = null;
    const old = $$('.sheet, .menu', overlay); overlay.classList.remove('open');
    if (instant) old.forEach((el) => el.remove()); else setTimeout(() => old.forEach((el) => el.remove()), 320);
}
function openMenu(kind, target, x, y) {
    const items = V.menuItems(kind, target); const overlay = $('.overlay', app);
    $$('.sheet, .menu', overlay).forEach((el) => el.remove()); state.sheet = null;
    const left = Math.max(10, Math.min(x, app.offsetWidth - 264)); const top = Math.max(60, Math.min(y, app.offsetHeight - items.length * 44 - 40));
    overlay.insertAdjacentHTML('beforeend', `<div class="menu" role="menu" style="left:${left}px;top:${top}px">${items.join('')}</div>`);
    overlay.classList.add('open');
}
function toast(text, action, handler) {
    const el = $('.toast', app); clearTimeout(toastTimer);
    el.innerHTML = `<span>${V.esc(text)}</span>${action ? `<button data-act="toast-action">${action}</button>` : ''}`;
    el.onclick = (event) => { if (event.target.closest('[data-act="toast-action"]')) { handler(); el.classList.remove('show'); } };
    el.classList.add('show'); toastTimer = setTimeout(() => el.classList.remove('show'), action ? 4200 : 2600);
}
function notify(kind) {
    if (state.mode === 'connect') { toast('Connect first'); return; }
    if (!state.settings[kind === 'failed' ? 'notifyFail' : 'notifyDone']) { toast('That notification is switched off in Settings'); return; }
    const target = kind === 'failed' ? 'deck' : 'climb';
    if (state.settings.notifyAway && state.mode === 'app' && currentChat()?.id === target) { toast('You’re in this chat, so no notification is sent'); return; }
    const chat = chatById(target);
    if (kind === 'failed') { if (!chat.messages.some((m) => m.role === 'error')) chat.messages.push({ id: `x${state.nextId++}`, role: 'error', text: 'The API answered 429, too many requests. Nothing was added to the chat.' }); }
    chat.unread = true; updateResults();
    const b = $('.banner', app); b.innerHTML = V.bannerHTML(kind); b.classList.add('show');
    clearTimeout(bannerTimer); bannerTimer = setTimeout(() => b.classList.remove('show'), 7000);
}

// ---------- Scrolling ----------
const gap = (t) => t.scrollHeight - t.scrollTop - t.clientHeight;
function pin(duration = 0) {
    const t = $('.transcript', app); if (!t) return; const until = performance.now() + duration;
    const step = () => { t.scrollTop = t.scrollHeight; if (performance.now() < until) requestAnimationFrame(step); };
    step();
}
function settlePin() { quiet = performance.now() + 380; if (state.follow) pin(340); }
host.addEventListener('scroll', (event) => {
    const t = event.target; if (!t.classList?.contains('transcript') || performance.now() < quiet) return;
    const g = gap(t); state.follow = g < 60; app.dataset.away = g > 220;
    if (hero()) {
        if (!state.collapsed && g > 130) { state.collapsed = true; flags(); }
        else if (state.collapsed && g < 6) { state.collapsed = false; flags(); settlePin(); }
    }
}, true);
function focusMsg() {
    if (!state.focus || state.chatLoading) return;
    const el = $(`.msg[data-id="${state.focus}"]`, app); state.focus = null; if (!el) return;
    state.follow = false; el.scrollIntoView({ block: 'center' }); el.classList.add('flash');
}
function markSearch() {
    const s = state.search; if (!s) return;
    const marks = $$('.transcript mark', app); s.n = marks.length; s.at = Math.min(s.at, Math.max(0, s.n - 1));
    marks.forEach((el, i) => el.classList.toggle('cur', i === s.at));
    if (marks[s.at]) { state.follow = false; marks[s.at].scrollIntoView({ block: 'center' }); }
    const count = $('.scount', app); if (count) count.textContent = s.q ? (s.n ? `${s.at + 1} of ${s.n}` : 'No matches') : '';
    $$('[data-act="search-prev"], [data-act="search-next"]', app).forEach((b) => { b.disabled = !s.n; });
}

// ---------- Generation (simulated streaming) ----------
function stream(chat, m, full, write) {
    state.generating = true; m.pending = true; state.follow = true;
    live = { chat, m, full, write, timers: [] };
    renderMsg(m, 'arrive'); flags(); renderDock(); pin();
    if (state.failNext) { state.failNext = false; buildLab(); live.timers.push(setTimeout(fail, 1100)); return; }
    const words = full.split(/(?<=\s)/); let i = 0; let text = '';
    live.timers.push(setTimeout(() => {
        m.pending = false; m.live = true;
        const tick = setInterval(() => {
            text += words[i++]; write(text);
            if (currentChat() === chat) { renderMsg(m); if (state.follow && state.settings.follow) pin(); }
            if (i >= words.length) finish();
        }, 42);
        live.timers.push(tick);
    }, 700));
}
function dropPending(chat, m) {
    if (m.swipes && m.swipes.length > 1) { m.swipes.pop(); m.idx = m.swipes.length - 1; } else chat.messages = chat.messages.filter((x) => x !== m);
}
function finish({ stopped = false, silent = false } = {}) {
    if (!live) return;
    const { chat, m } = live; live.timers.forEach((t) => { clearTimeout(t); clearInterval(t); }); live = null;
    const empty = m.pending; m.live = false; m.pending = false; state.generating = false;
    if (stopped && empty) dropPending(chat, m);
    else if (m.swipes) chat.expr = m.swipes[m.idx].expr ?? chat.expr;
    if (silent || currentChat() !== chat) return;
    renderTranscript(); flags(); renderDock(); renderStage(); if (state.follow) pin();
}
function fail() {
    const { chat, m } = live; live.timers.forEach((t) => { clearTimeout(t); clearInterval(t); }); live = null;
    m.pending = false; state.generating = false; dropPending(chat, m);
    chat.messages.push({ id: `x${state.nextId++}`, role: 'error', text: 'The API answered 429, too many requests. Nothing was added to the chat.' });
    if (currentChat() === chat) { renderTranscript(); flags(); renderDock(); pin(); }
    if (state.settings.notifyFail && !state.settings.notifyAway) toast('A “Generation failed” notification would be sent now');
}
function settle(markUnread = false) { if (!live) return; const { chat, full, write } = live; write(full); finish({ silent: true }); if (markUnread) chat.unread = true; }
function reply(chat) {
    const g = GROUPS[chat.group];
    const who = g ? (state.speaker !== 'auto' ? state.speaker : g.members[(g.members.indexOf(V.stageChar(chat) && [...chat.messages].reverse().find((x) => x.who)?.who) + 1) % g.members.length]) : chat.char;
    const pool = REPLIES[who]; const pick = pool[Math.floor(Math.random() * pool.length)];
    const m = { id: `r${state.nextId++}`, role: 'ai', time: 'now', idx: 0, swipes: [{ expr: pick.expr, text: '' }] };
    if (g) m.who = who;
    chat.messages = chat.messages.filter((x) => x.role !== 'error'); chat.messages.push(m); chat.count += 1; chat.when = 'now';
    if ($(`.msg.error`, app)) renderTranscript();
    stream(chat, m, pick.text, (t) => { m.swipes[0].text = t; });
}
function newSwipe() {
    const chat = currentChat(); const m = chat?.messages.at(-1);
    if (!m?.swipes || m.role !== 'ai' || m.greeting || state.generating || state.net !== 'online') return;
    const pool = m.id === 'c5' ? NEW_SWIPES : REPLIES[m.who ?? chat.char];
    const pick = pool[m.swipes.length % pool.length];
    m.swipes.push({ expr: pick.expr, text: '' }); m.idx = m.swipes.length - 1; const swipe = m.swipes[m.idx];
    stream(chat, m, pick.text, (t) => { swipe.text = t; });
}
function moveSwipe(delta) {
    const chat = currentChat(); const m = chat?.messages.at(-1);
    if (!m?.swipes || m.role !== 'ai' || state.generating) return;
    const next = m.idx + delta; if (next < 0 || next >= m.swipes.length) return;
    m.idx = next; chat.expr = m.swipes[next].expr ?? chat.expr; renderMsg(m); renderDock(); renderStage();
    $(`.msg[data-id="${m.id}"] .text`, app)?.classList.add(delta > 0 ? 'fromRight' : 'fromLeft');
}
function send() {
    if (state.generating) { finish({ stopped: true }); return; }
    const chat = currentChat(); const field = $('.composer textarea', app); const text = field.value.trim();
    if (state.net !== 'online') { toast('Not connected. Your text stays in the box.'); return; }
    field.value = ''; grow(field); $('.suggest', app).innerHTML = '';
    if (text.startsWith('/')) { toast(`Ran ${text.split(/\s/)[0]} in SillyTavern`); return; }
    if (text) { const m = { id: `u${state.nextId++}`, role: 'user', time: 'now', text }; chat.messages.push(m); chat.count += 1; renderMsg(m, 'arrive'); renderDock(); }
    reply(chat);
}
function runQR(id) {
    closeOverlay(); const chat = currentChat(); if (!chat || state.generating) return;
    if (id === 'recap') {
        if (state.net !== 'online') { toast('Not connected'); return; }
        const m = { id: `s${state.nextId++}`, role: 'note', text: '' }; chat.messages.push(m); renderDock();
        stream(chat, m, SUMMARY, (t) => { m.text = t; });
    } else if (id === 'undo') {
        const removed = chat.messages.pop(); if (!removed) return;
        renderTranscript(); renderDock(); pin();
        toast('Deleted the last message', 'Undo', () => { chat.messages.push(removed); renderTranscript(); renderDock(); pin(); });
    } else if (id === 'skip') {
        const m = { id: `u${state.nextId++}`, role: 'user', time: 'now', text: '*Some hours pass.*' }; chat.messages.push(m); renderMsg(m, 'arrive'); reply(chat);
    } else if (/^d\d+$/.test(id)) toast(`Rolled ${id}: ${1 + Math.floor(Math.random() * Number(id.slice(1)))}`);
    else if (id === 'lamp') toast('Lamp: lit · oil 62 %');
    else if (id === 'weather') toast('NW 31 kn · tide rising · glass 988');
}

// ---------- Composer and keyboard ----------
function grow(field) { field.style.height = 'auto'; field.style.height = `${Math.min(field.scrollHeight, 132)}px`; }
function suggest(value) { $('.suggest', app).innerHTML = V.suggestHTML(value); if (state.follow) pin(); }
function setKeyboard(on) {
    state.keyboard = on; flags(); buildLab();
    if (!on) $('.composer textarea', app)?.blur();
    settlePin();
}
function insert(field, before, after = '') {
    const { selectionStart: a, selectionEnd: b, value } = field;
    field.value = value.slice(0, a) + before + value.slice(a, b) + after + value.slice(b);
    const caret = after && a === b ? a + before.length : b + before.length + after.length;
    field.focus(); field.setSelectionRange(caret, caret); grow(field); suggest(field.value);
}
function startEdit(id) {
    const chat = currentChat(); const m = chat.messages.find((x) => x.id === id); if (!m || state.generating) return;
    chat.messages.forEach((x) => { x.editing = false; }); m.editing = true; renderTranscript();
    const field = $(`.msg[data-id="${id}"] .edit`, app); field.style.height = `${field.scrollHeight}px`; field.focus(); field.setSelectionRange(field.value.length, field.value.length);
}
function applySettings() { render(); refreshSheet(); }

// ---------- Events ----------
host.addEventListener('submit', (event) => { event.preventDefault(); send(); });
host.addEventListener('input', (event) => {
    const t = event.target; const key = t.dataset.in;
    if (t.matches('.composer textarea')) { grow(t); suggest(t.value); }
    if (t.dataset.range === 'temp') { state.temp = t.value; t.nextElementSibling.textContent = Number(state.temp).toFixed(2); }
    if (key === 'query' || key === 'libQuery') { state[key] = t.value; updateResults(); }
    if (key === 'url') state.connect.url = t.value;
    if (key === 'issues') { state.issueQuery = t.value; $('.issues', app).innerHTML = issueList(t.value); }
    if (t.dataset.fb) {
        state.fb[t.dataset.fb] = t.value; if (t.dataset.fb === 'title') $('.similar', app).innerHTML = similarHTML();
        $('[data-act="fb-preview"]', app).disabled = !(state.fb.title.trim() || state.fb.what.trim());
    }
    if (key === 'insearch') { state.search.q = t.value.trim(); state.search.at = 0; renderTranscript(); }
});
host.addEventListener('focusin', (event) => { if (event.target.matches('.composer textarea') && !state.keyboard) setKeyboard(true); });
host.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') { if ($('.overlay', app).classList.contains('open')) closeOverlay(); else if (state.search) { state.search = null; renderUnder(); renderTranscript(); } }
    if (event.key === 'Enter' && (event.metaKey || event.ctrlKey) && event.target.matches('.composer textarea')) { event.preventDefault(); send(); }
    if (event.key === 'Enter' && event.target.dataset.in === 'url') connectGo();
    if (event.key === 'Enter' && event.target.dataset.in === 'insearch') { event.preventDefault(); stepSearch(event.shiftKey ? -1 : 1); }
});
function stepSearch(delta) { const s = state.search; if (!s?.n) return; s.at = (s.at + delta + s.n) % s.n; markSearch(); }
host.addEventListener('dblclick', (event) => { const el = event.target.closest('.msg.user'); if (el && !event.target.closest('.edit')) startEdit(el.dataset.id); });
host.addEventListener('contextmenu', (event) => {
    const p = local(event); const row = event.target.closest('[data-menu]'); const msg = event.target.closest('.msg.ai, .msg.user');
    if (row) { event.preventDefault(); openMenu(row.dataset.menu, row.dataset.id, p.x, p.y); }
    else if (msg && !msg.querySelector('.edit')) { event.preventDefault(); openMenu('msg', msg.dataset.id, p.x, p.y); }
});

const ACTIONS = {
    back, close: () => closeOverlay(),
    tab: (el) => setTab(el.dataset.value),
    settings: () => openSheet('settings'),
    sheet: (el) => openSheet(el.dataset.sheet, el.dataset.arg || undefined),
    'open-chat': (el) => openChat(el.dataset.id, { push: Boolean(el.dataset.push), focus: el.dataset.focus ?? null }),
    'open-subject': (el) => { const chat = latestChat(el.dataset.id); if (chat) openChat(chat.id); else openProfile(el.dataset.id); },
    'open-profile': (el) => openProfile(el.dataset.id, Boolean(el.dataset.push)),
    'switch-chat': (el) => openChat(el.dataset.id),
    'new-chat': (el) => newChat(el.dataset.id),
    fav: (el) => { const c = CHARS[el.dataset.id]; c.fav = !c.fav; render(); toast(c.fav ? 'Added to favourites, saved in SillyTavern' : 'Removed from favourites'); },
    'char-colour': () => { if (state.supporter) toast('Colour picker: automatic or your own'); else openSheet('supporter'); },
    st: (el) => enterST(el.dataset.panel ?? ''), 'st-back': () => exitST(),
    avatar: () => {
        const chat = currentChat();
        if (multi() || hero()) { openProfile(subjectId(chat), true); return; }
        state.showStage = !state.showStage; flags(); settlePin();
    },
    chats: () => openSheet('chats'), ai: () => openSheet('ai'), tools: () => openSheet('tools'), speaker: () => openSheet('speaker'),
    tray: () => openSheet('tray'), 'tray-open': (el) => openSheet('tray', el.dataset.id),
    side: (el) => { state.showStage = el.dataset.value === 'stage'; state.showList = el.dataset.value === 'list'; render(); settlePin(); },
    'toggle-list': () => { state.showList = !state.showList; render(); settlePin(); },
    'toggle-stage': () => { state.showStage = !state.showStage; render(); settlePin(); },
    lines: () => { state.linesOpen = !state.linesOpen; renderUnder(); $('.lines button', app)?.focus(); },
    latest: () => { state.follow = true; $('.transcript', app).scrollTo({ top: 1e6, behavior: reduced() ? 'auto' : 'smooth' }); },
    'sw-prev': () => moveSwipe(-1), 'sw-next': () => moveSwipe(1), 'sw-new': newSwipe,
    qr: (el) => runQR(el.dataset.id),
    'kbd-done': () => setKeyboard(false),
    cmd: (el) => { const f = $('.composer textarea', app); f.value = `${el.dataset.value} `; f.focus(); grow(f); suggest(f.value); },
    macro: (el) => { const f = $('.composer textarea', app); f.value = f.value.replace(/\{\{[^}\s]*$/, el.dataset.value); f.focus(); grow(f); suggest(f.value); },
    say: (el) => { if (state.mode === 'app') closeOverlay(); toast(el.dataset.say); },
    toggle: (el) => { const k = el.dataset.key; state.settings[k] = !state.settings[k]; applySettings(); },
    set: (el) => {
        const { key, value } = el.dataset;
        if (key === 'accent' && value === 'character' && !state.supporter) { openSheet('supporter'); return; }
        state.settings[key] = value; if (key === 'stage') { state.collapsed = false; if (!multi()) state.showStage = false; }
        applySettings();
    },
    pick: (el) => { state[el.dataset.key] = el.dataset.key === 'profile' ? Number(el.dataset.value) : el.dataset.value; refreshSheet(); renderStage(); },
    'cycle-preset': () => { state.preset = (state.preset + 1) % PRESETS.length; refreshSheet(); renderStage(); },
    'pick-persona': (el) => { state.persona = el.dataset.value; applySettings(); },
    'persona-lock': (el) => {
        const kind = el.dataset.value; const chat = currentChat(); const id = state.persona;
        if (kind === 'ask') state.personaRemember = !state.personaRemember;
        if (kind === 'default') PERSONA_LINKS.fallback = PERSONA_LINKS.fallback === id ? null : id;
        if (kind === 'chat') PERSONA_LINKS.chats[chat.id] = PERSONA_LINKS.chats[chat.id] === id ? null : id;
        if (kind === 'subject') {
            const linked = linkedPersonas(chat);
            PERSONA_LINKS.subjects[subjectId(chat)] = linked.includes(id) ? linked.filter((x) => x !== id) : [...linked, id];
        }
        applySettings();
    },
    'persona-answer': (el) => {
        state.persona = el.dataset.value; if (state.personaRemember) PERSONA_LINKS.chats[currentChat().id] = state.persona;
        closeOverlay(); render();
    },
    'persona-none': () => { state.persona = PERSONA_LINKS.fallback ?? state.persona; closeOverlay(); render(); },
    'pick-server': (el) => { state.server = el.dataset.value; refreshSheet(); toast('Switching server reloads your chats from there'); },
    'pick-icon': (el) => { const i = Number(el.dataset.value); if (i && !state.supporter) { toast('That icon is a supporter extra'); return; } state.settings.icon = i; refreshSheet(); },
    // Switching the outer screen on asks for the camera the first time.
    'outer-toggle': () => {
        if (!state.settings.outer && state.camera === 'ask') { askCamera(); return; }
        state.settings.outer = !state.settings.outer; buildLab(); applySettings();
    },
    'camera-answer': (el) => { $('.alert', app)?.remove(); state.camera = el.dataset.value; state.settings.outer = state.camera === 'allowed'; buildLab(); applySettings(); },
    'camera-allow': () => { state.camera = 'allowed'; state.settings.outer = true; buildLab(); applySettings(); },
    sample: (el) => { state.sample[el.dataset.key] = el.dataset.key === 'icon' ? Number(el.dataset.value) : el.dataset.value; refreshSheet(); },
    buy: () => { state.supporter = true; state.settings.icon = state.sample.icon; buildLab(); applySettings(); },
    'fb-start': (el) => { state.fb.kind = el.dataset.value; openSheet('feedback'); },
    'fb-set': (el) => { state.fb[el.dataset.key] = el.dataset.value; if (el.dataset.key === 'kind') state.fb.to = el.dataset.value === 'other' ? 'private' : 'public'; refreshSheet(); },
    'fb-diag': () => { state.fb.diag = !state.fb.diag; refreshSheet(); },
    'fb-skip': (el) => { const f = state.fb; const k = el.dataset.value; f.skip = f.skip.includes(k) ? f.skip.filter((x) => x !== k) : [...f.skip, k]; refreshSheet(); },
    'fb-preview': () => openSheet('feedback-preview'),
    'fb-send': () => { const open = state.fb.to === 'public'; closeOverlay(); toast(open ? 'Opens the issue on GitHub, filled in' : 'Message sent'); },
    'pick-speaker': (el) => { state.speaker = el.dataset.value; closeOverlay(); renderDock(); },
    'go-connect': enterConnect,
    'retry-net': () => { state.net = 'reconnecting'; buildLab(); render(); refreshSheet(); setTimeout(() => { state.net = 'online'; buildLab(); if (state.mode === 'app') { render(); refreshSheet(); } toast('Connected again'); }, 1400); },
    'retry-gen': () => reply(currentChat()),
    earlier: () => {
        const chat = currentChat(); const t = $('.transcript', app); const before = t.scrollHeight;
        chat.messages.unshift(...EARLIER.map((m) => ({ ...m }))); chat.earlier -= EARLIER.length; EARLIER.forEach((m) => { m.id += 'x'; });
        state.follow = false; renderTranscript(); t.scrollTop += t.scrollHeight - before;
    },
    'edit-cancel': () => { currentChat().messages.forEach((m) => { m.editing = false; }); renderTranscript(); },
    'edit-save': () => {
        const m = currentChat().messages.find((x) => x.editing); const value = $('.edit', app).value.trim();
        if (value) { if (m.swipes) m.swipes[m.idx].text = value; else m.text = value; }
        m.editing = false; renderTranscript(); toast(m.role === 'user' ? 'Saved. Swipe the reply to answer the new wording.' : 'Saved');
    },
    'search-start': () => { closeOverlay(); state.search = { q: '', at: 0, n: 0 }; renderUnder(); $('[data-in="insearch"]', app).focus(); },
    'search-prev': () => stepSearch(-1), 'search-next': () => stepSearch(1),
    'search-done': () => { state.search = null; renderUnder(); renderTranscript(); },
    'lib-tag': (el) => { state.libTag = el.dataset.value; updateResults(); },
    'connect-go': connectGo,
    'connect-pick': (el) => { state.connect.url = el.dataset.value; connectGo(); },
    'connect-edit': () => { connectTimers.forEach(clearTimeout); state.connect.step = 'address'; renderConnect(); },
    'connect-account': () => leaveConnect(true),
    'banner-open': (el) => {
        $('.banner', app).classList.remove('show'); const failed = el.dataset.kind === 'failed';
        if (state.mode === 'st') exitST(true);
        const chat = chatById(failed ? 'deck' : 'climb'); const target = [...chat.messages].reverse().find((m) => (failed ? m.role === 'error' : m.role === 'ai'));
        openChat(chat.id, { focus: target?.id ?? null });
    },
    ctx: (el) => {
        const { ctx: what, id } = el.dataset; const chat = currentChat(); closeOverlay();
        const m = chat?.messages.find((x) => x.id === id);
        if (what === 'edit') startEdit(id);
        else if (what === 'delete') { const at = chat.messages.indexOf(m); chat.messages.splice(at, 1); renderTranscript(); renderDock(); toast('Message deleted', 'Undo', () => { chat.messages.splice(at, 0, m); renderTranscript(); renderDock(); }); }
        else if (what === 'branch') {
            const at = chat.messages.indexOf(m); const copy = chat.messages.slice(0, at + 1).map((x) => ({ ...x, swipes: x.swipes?.map((s) => ({ ...s })) }));
            const branch = { id: `br${state.nextId++}`, [chat.group ? 'group' : 'char']: subjectId(chat), name: `${chat.name.replace(/ · branch.*/, '')} · branch`, branchOf: chat.id, count: copy.length, when: 'now', expr: chat.expr, loaded: true, messages: copy };
            CHATS.splice(CHATS.indexOf(chat) + 1, 0, branch); toast('Branch created from this message', 'Open', () => openChat(branch.id));
        }
        else if (what === 'st-msg') enterST('Message actions');
        else if (what === 'fav') { const c = CHARS[subjectId(chatById(id))]; c.fav = !c.fav; render(); }
        else if (what === 'new') newChat(subjectId(chatById(id)));
        else if (what === 'profile') openProfile(subjectId(chatById(id)));
        else toast({ copy: 'Copied', checkpoint: 'Checkpoint saved', hide: 'Hidden from the prompt', rename: 'Rename this chat', 'branch-list': 'Branches are listed under their chat', 'delete-chat': 'Deleting a chat asks first, then removes it on the server' }[what]);
    },
};
host.addEventListener('click', (event) => {
    const key = event.target.closest('[data-key][data-a]');
    if (key) { const f = $('.composer textarea', app); if (key.dataset.key === 'wrap') insert(f, key.dataset.a, key.dataset.b); else insert(f, key.dataset.a); return; }
    const el = event.target.closest('[data-act]');
    if (!el) { if (event.target.closest('.transcript') && state.keyboard && !getSelection().toString()) setKeyboard(false); return; }
    if (el.disabled) return;
    ACTIONS[el.dataset.act]?.(el);
});

// Pointer: long press for menus, drag on the last reply for swipes, left edge for back.
function local(event) { const r = app.getBoundingClientRect(); const s = r.width / app.offsetWidth; return { x: (event.clientX - r.left) / s, y: (event.clientY - r.top) / s, s }; }
host.addEventListener('pointerdown', (event) => {
    if (event.button !== 0 || !app) return;
    const p = local(event);
    const canBack = state.mode === 'st' || (state.mode === 'app' && !multi() && route() && !$('.overlay', app).classList.contains('open'));
    if (state.settings.edgeBack && p.x < 22 && canBack) { drag = { kind: 'edge', x0: event.clientX, s: p.s }; return; }
    if (state.mode !== 'app' || event.target.closest('textarea, input, .overlay, .hscroll, .edit')) return;
    const row = event.target.closest('[data-menu]'); const el = event.target.closest('.msg.ai, .msg.user');
    clearTimeout(pressTimer);
    if (row) { pressTimer = setTimeout(() => { drag = { kind: 'held' }; openMenu(row.dataset.menu, row.dataset.id, p.x, p.y); }, 520); drag = { kind: 'press', x0: event.clientX, y0: event.clientY, s: p.s }; return; }
    if (!el || event.target.closest('button')) return;
    pressTimer = setTimeout(() => { drag = { kind: 'held' }; openMenu('msg', el.dataset.id, p.x, p.y); }, 520);
    const m = currentChat().messages.find((x) => x.id === el.dataset.id);
    const swipeable = el.classList.contains('last-ai') && !state.generating && state.settings.dragSwipe;
    drag = { kind: swipeable ? 'swipe' : 'press', x0: event.clientX, y0: event.clientY, s: p.s, m, el, active: false };
});
addEventListener('pointermove', (event) => {
    if (!drag || drag.kind === 'held') return;
    const dx = (event.clientX - drag.x0) / drag.s; const dy = drag.y0 === undefined ? 0 : (event.clientY - drag.y0) / drag.s;
    if (Math.abs(dx) > 8 || Math.abs(dy) > 8) clearTimeout(pressTimer);
    if (drag.kind !== 'swipe') return;
    if (!drag.active) {
        if (Math.abs(dy) > 12 && Math.abs(dy) > Math.abs(dx)) { drag = null; return; }
        if (Math.abs(dx) > 10 && Math.abs(dx) > Math.abs(dy) * 1.3) { drag.active = true; app.classList.add('dragging'); getSelection().removeAllRanges(); } else return;
    }
    event.preventDefault();
    const m = drag.m; const atEnd = m.idx === m.swipes.length - 1; const atStart = m.idx === 0; const canNew = !m.greeting && state.net === 'online';
    const offset = dx < 0 ? (atEnd ? dx * (canNew ? 0.55 : 0.25) : dx * 0.9) : (atStart ? dx * 0.25 : dx * 0.9);
    const text = $('.text', drag.el); text.style.transform = `translateX(${offset}px)`; text.style.opacity = String(1 - Math.min(0.5, Math.abs(offset) / 400));
    const hint = $('.pullhint', drag.el);
    drag.armed = atEnd && canNew && dx < -150;
    if (atEnd && canNew && dx < -40) { hint.textContent = drag.armed ? 'Release for a new swipe' : 'Keep pulling for a new swipe'; hint.classList.add('show'); hint.classList.toggle('armed', drag.armed); }
    else hint.classList.remove('show', 'armed');
    drag.dx = dx;
});
addEventListener('pointerup', (event) => {
    clearTimeout(pressTimer); const d = drag; drag = null; if (!d) return;
    if (d.kind === 'edge') { if ((event.clientX - d.x0) / d.s > 70) { if (state.mode === 'st') exitST(); else back(); } return; }
    if (d.kind !== 'swipe' || !d.active) return;
    app.classList.remove('dragging');
    const text = $('.text', d.el); text.style.transform = ''; text.style.opacity = ''; $('.pullhint', d.el)?.classList.remove('show', 'armed');
    const atEnd = d.m.idx === d.m.swipes.length - 1;
    if (d.dx < -70 && !atEnd) moveSwipe(1); else if (d.armed) newSwipe(); else if (d.dx > 70) moveSwipe(-1);
});
addEventListener('pointercancel', () => { clearTimeout(pressTimer); drag = null; app?.classList.remove('dragging'); });
// A long press opens a menu; swallow the click that follows it.
host.addEventListener('click', (event) => { if (drag?.kind === 'held') { drag = null; event.stopPropagation(); event.preventDefault(); } }, true);

deviceDefaults();
mount();
if (state.go) go(state.go);
