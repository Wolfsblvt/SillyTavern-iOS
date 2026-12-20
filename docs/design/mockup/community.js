// Settings pages about the app itself: the outer screen, features, releases, roadmap, feedback and the supporter extras.
// Versions, issues, votes and the price are examples, not real entries.
import { icon, face, appIcon, ICON_COUNT } from './art.js';
import { CHARS, CHATS } from './data.js';
import { state, server, currentChat } from './state.js';
import { outerHTML, roomView, isDuo } from './outer.js';

const esc = (text) => String(text).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const REPO = 'Wolfsblvt/SillyTavern-iOS';

const IN_APP = [['bubble', 'Chats and group chats'], ['search', 'Chat search'], ['branch', 'Swipes, branches and checkpoints'], ['person', 'Personas and persona locks'], ['run', 'Quick Replies'],
    ['sliders', 'Connection profiles and samplers'], ['clip', 'Attachments and image generation'], ['grid', 'Extension buttons and panels']];
const IN_ST = [['book', 'World Info', 'World Info'], ['note', 'Author’s Note', 'Author’s Note'], ['pencil', 'Character and group editor', 'Character editor'], ['sliders', 'AI Response Configuration', 'AI Response Configuration'], ['gear', 'User Settings', 'User Settings']];
const NEEDS_SERVER = [['clock', 'Replies continue in the background'], ['info', 'Status lines from extensions']];

const RELEASES = [
    { v: '1.1', items: [['portrait', 'Character on the outer screen', 'iPhone Duo', 'outer'], ['heart', 'Supporter extras', 'App icons and character colors', 'supporter'], ['flag', 'Roadmap & requests', 'Planned features from GitHub', 'roadmap']] },
    { v: '1.0', items: [['bubble', 'First release', 'Chats, groups, swipes, personas and Quick Replies', '']] },
];
export const ISSUES = [
    { n: 41, status: 'In development', title: 'Character widget', up: 38, talk: 12, body: 'A widget for the Home Screen and Lock Screen with the character’s picture and last expression.' },
    { n: 36, status: 'In development', title: 'Haptics for swipes and actions', up: 9, talk: 4, body: 'Haptic feedback when a swipe changes or a message is sent.' },
    { n: 33, status: 'Planned', title: 'Siri and Shortcuts', up: 27, talk: 8, body: 'Open a chat or send a message with Siri and the Shortcuts app.' },
    { n: 29, status: 'Planned', title: 'World Info editor for the phone', up: 64, talk: 31, body: 'Create and edit World Info entries in the app.' },
    { n: 24, status: 'Considering', title: 'Read replies aloud in the background', up: 15, talk: 6, body: 'Continue text-to-speech while the app is in the background.' },
    { n: 12, status: 'Released', title: 'Extension buttons in the app menus', up: 22, talk: 10, body: 'Buttons and panels of extensions appear in the app’s menus.' },
];
const diagRows = () => [['app', 'App version', '1.1 (112)'], ['device', 'Device', `${{ phone: 'iPhone', ipad: 'iPad', 'ipad-half': 'iPad' }[state.device] ?? 'iPhone Duo'}, iOS 27.2`],
    ['st', 'SillyTavern version', server().version], ['view', 'Screen', 'Chat'], ['error', 'Last error', 'None']].map(([key, label, value]) => ({ key, label, value }));

const issueRow = (i) => `<button class="row" data-act="sheet" data-sheet="issue" data-arg="${i.n}"><span class="grow">${i.title}<small>#${i.n} · ${i.up} votes · ${i.talk} comments</small></span>${icon('chevR', 'chev')}</button>`;
export const issueList = (q) => {
    const hits = ISSUES.filter((i) => !q || i.title.toLowerCase().includes(q.trim().toLowerCase()));
    if (!hits.length) return '<p class="fine lead">No matching requests.</p>';
    return ['In development', 'Planned', 'Considering', 'Released'].map((s) => [s, hits.filter((i) => i.status === s)]).filter(([, list]) => list.length)
        .map(([s, list]) => `<h3>${s}</h3><div class="group">${list.map(issueRow).join('')}</div>`).join('');
};
export const similarHTML = () => {
    const words = state.fb.title.toLowerCase().split(/\W+/).filter((w) => w.length > 3);
    const hits = words.length ? ISSUES.filter((i) => words.some((w) => i.title.toLowerCase().includes(w))).slice(0, 2) : [];
    return hits.length ? `<h3>Similar issues</h3><div class="group">${hits.map(issueRow).join('')}</div>` : '';
};

// The text that would be sent, exactly as the preview shows it.
function reportText() {
    const f = state.fb; const part = (title, body) => (body.trim() ? `${title}\n${body.trim()}\n\n` : '');
    const body = f.kind === 'bug' ? part('What happened', f.what) + part('What was expected', f.expected) : part(f.kind === 'idea' ? 'Idea' : 'Message', f.what);
    const diag = f.diag ? diagRows().filter((d) => !f.skip.includes(d.key)).map((d) => `${d.label}: ${d.value}`).join('\n') : '';
    return (body + (diag ? `Diagnostics\n${diag}` : '')).trim();
}

export const communitySheets = ({ head, backTo, toggle, link, stLink }) => ({
    outer() {
        const chat = currentChat() ?? CHATS.find((c) => c.id === 'climb'); const denied = state.camera === 'denied'; const on = state.settings.outer && state.camera === 'allowed';
        const style = (value, label) => `<button class="ostyle" role="radio" aria-checked="${state.settings.outerStyle === value}" data-act="set" data-key="outerStyle" data-value="${value}"><span class="omini"><span>${outerHTML(chat, value)}</span></span>${label}</button>`;
        const back = ['settings', 'news'].includes(state.sheet.from) ? backTo(state.sheet.from) : '';
        return `${head('Outer screen', back)}<div class="scroll">
          <div class="group"><button class="row" role="switch" aria-checked="${on}" data-act="outer-toggle" ${denied ? 'disabled' : ''}><span class="grow">Show character on the outer screen<small>Uses the camera while a chat is open</small></span><span class="switch"></span></button>
            ${denied ? `<button class="row tinted" data-act="camera-allow">${icon('camera')}<span class="grow">Allow camera in iOS Settings</span></button>` : ''}</div>
          <h3>Style</h3><div class="ostyles" role="radiogroup" aria-label="Style">${style('picture', 'Picture')}${style('cover', 'Book cover')}</div>
          ${on ? `<h3>Camera preview</h3><div class="camlarge">${roomView()}</div><p class="fine">Required by iOS while the outer screen is on.</p>` : ''}</div>`;
    },
    features() {
        const srv = server(); const on = state.net === 'online';
        const row = (name, label, sub, end = '') => `<div class="row">${icon(name)}<span class="grow">${label}${sub ? `<small>${sub}</small>` : ''}</span>${end}</div>`;
        return `${head('Features & compatibility', backTo('settings'))}<div class="scroll">
          <div class="group"><div class="row"><i class="status ${on ? 'ok' : 'bad'}"></i><span class="grow">${srv.name}<small>${on ? `SillyTavern ${srv.version} · App 1.1` : `Not connected · SillyTavern ${srv.version} at 18:02`}</small></span></div></div>
          <h3>Requires SillyTavern 1.21.0</h3><div class="group">${NEEDS_SERVER.map(([i, label]) => row(i, label)).join('')}${link('out', 'Update SillyTavern', '', 'data-act="say" data-say="Opens the update guide of SillyTavern"')}</div>
          ${isDuo() ? '' : `<h3>Requires an iPhone Duo</h3><div class="group">${row('portrait', 'Character on the outer screen')}</div>`}
          <h3>In the app</h3><div class="group">${IN_APP.map(([i, label]) => row(i, label, '', icon('check', 'have'))).join('')}${isDuo() ? row('portrait', 'Character on the outer screen', '', icon('check', 'have')) : ''}</div>
          <h3>In full SillyTavern</h3><div class="group">${IN_ST.map(([i, label, panel]) => stLink(i, label, panel)).join('')}</div></div>`;
    },
    news() {
        return `${head('What’s New', backTo('settings'))}<div class="scroll">${RELEASES.map((r) => `<h3>Version ${r.v}</h3><div class="group">${r.items.map(([i, label, sub, to]) => (to && (to !== 'outer' || isDuo())
            ? link(i, label, sub, `data-act="sheet" data-sheet="${to}"`) : `<div class="row">${icon(i)}<span class="grow">${label}<small>${sub}</small></span></div>`)).join('')}</div>`).join('')}
          <div class="group">${link('out', 'All releases on GitHub', '', 'data-act="say" data-say="Opens the releases on GitHub"')}</div></div>`;
    },
    roadmap() {
        const stale = state.net !== 'online';
        return `${head('Roadmap & requests', backTo(state.sheet.from === 'news' ? 'news' : 'settings'))}<div class="scroll">
          <label class="searchfield">${icon('search')}<input type="search" data-in="issues" value="${esc(state.issueQuery)}" placeholder="Search requests" aria-label="Search requests"></label>
          <div class="issues">${issueList(state.issueQuery)}</div>
          <div class="group"><button class="row tinted" data-act="fb-start" data-value="idea">${icon('plus')}<span class="grow">New request</span></button></div>
          <p class="fine">${stale ? 'GitHub is not reachable. Last updated at 18:02.' : 'From GitHub, updated at 21:45.'}</p></div>`;
    },
    issue(n) {
        const i = ISSUES.find((x) => x.n === Number(n)) ?? ISSUES[0];
        return `${head(`#${i.n}`, backTo(state.sheet.from === 'feedback' ? 'feedback' : 'roadmap'))}<div class="scroll">
          <div class="pitch"><span class="istate" data-state="${i.status}">${i.status}</span><h2>${i.title}</h2><p>${i.body}</p></div>
          <div class="group">${link('up', 'Vote on GitHub', `${i.up} votes`, 'data-act="say" data-say="Opens the issue on GitHub"')}${link('bubble', 'Comment on GitHub', `${i.talk} comments`, 'data-act="say" data-say="Opens the issue on GitHub"')}</div></div>`;
    },
    feedback() {
        const f = state.fb; const kinds = [['bug', 'Bug'], ['idea', 'Idea'], ['other', 'Other']];
        const area = (key, label) => `<label class="ffield"><span>${label}</span><textarea rows="2" data-fb="${key}">${esc(f[key])}</textarea></label>`;
        const to = (value, name, label, sub) => `<button class="row" role="menuitemradio" aria-checked="${f.to === value}" data-act="fb-set" data-key="to" data-value="${value}">${icon('check', 'check')}${icon(name)}<span class="grow">${label}<small>${sub}</small></span></button>`;
        return `${head('Send feedback', backTo('settings'))}<div class="scroll">
          <div class="segrow wideseg" role="group" aria-label="Type">${kinds.map(([v, l]) => `<button data-act="fb-set" data-key="kind" data-value="${v}" aria-pressed="${f.kind === v}">${l}</button>`).join('')}</div>
          <div class="group form"><label class="ffield"><span>Title</span><input type="text" data-fb="title" value="${esc(f.title)}"></label>
            ${f.kind === 'bug' ? area('what', 'What happened?') + area('expected', 'What did you expect?') : area('what', f.kind === 'idea' ? 'Idea' : 'Message')}</div>
          <div class="similar">${similarHTML()}</div>
          <div class="group"><button class="row" role="switch" aria-checked="${f.diag}" data-act="fb-diag"><span class="grow">Include diagnostics</span><span class="switch"></span></button>
            ${f.diag ? diagRows().map((d) => `<button class="row" role="switch" aria-checked="${!f.skip.includes(d.key)}" data-act="fb-skip" data-value="${d.key}"><span class="grow">${d.label}<small>${d.value}</small></span><span class="switch"></span></button>`).join('') : ''}</div>
          <h3>Send as</h3><div class="group">${to('public', 'globe', 'GitHub issue', 'Public, requires a GitHub account')}${to('private', 'lock', 'Private message', 'Sent to the app’s developer')}</div>
          <button class="primary block" data-act="fb-preview" ${f.title.trim() || f.what.trim() ? '' : 'disabled'}>Preview</button></div>`;
    },
    'feedback-preview'() {
        const f = state.fb; const open = f.to === 'public';
        return `${head('Preview', backTo('feedback'))}<div class="scroll">
          <div class="group"><div class="row">${icon(open ? 'globe' : 'lock')}<span class="grow">${open ? 'Public GitHub issue' : 'Private message'}<small>${open ? REPO : 'Sent to the app’s developer'}</small></span></div></div>
          <div class="group report"><b>${esc(f.title || 'No title')}</b><pre>${esc(reportText())}</pre></div>
          <button class="primary block" data-act="fb-send">${open ? 'Continue on GitHub' : 'Send'}</button></div>`;
    },
    supporter() {
        const yes = state.supporter; const c = CHARS[state.sample.char]; const chosen = yes ? state.settings.icon : state.sample.icon;
        const pick = Object.entries(CHARS).slice(0, 6).map(([id, x]) => `<button data-act="sample" data-key="char" data-value="${id}" aria-pressed="${id === state.sample.char}" aria-label="${x.name}">${face(x)}</button>`).join('');
        const icons = Array.from({ length: ICON_COUNT }, (_, i) => `<button data-act="${yes ? 'pick-icon' : 'sample'}" data-key="icon" data-value="${i}" aria-pressed="${chosen === i}" aria-label="App icon ${i + 1}${i ? '' : ', standard'}">${appIcon(i)}</button>`).join('');
        const back = ['settings', 'news'].includes(state.sheet.from) ? backTo(state.sheet.from) : '';
        return `${head('Supporter extras', back)}<div class="scroll">
          <div class="pitch"><h2>${yes ? 'Thank you for your support' : 'Support the app'}</h2><p>${yes ? 'Extra icons and colors are available.' : 'SillyTavern and this app are free. This purchase supports Wolf’s work on the app and its distribution costs, and adds extra icons and colors.'}</p></div>
          <h3>Preview</h3><div class="sample" style="--ct-d:${c.tint[0]};--ct-l:${c.tint[1]}"><span class="sicon">${appIcon(chosen)}<small>SillyTavern</small></span>
            <span class="schat"><span class="shead">${face(c)}<b>${c.name}</b></span><span class="sline">The cup goes down. <q>“Stay a while.”</q></span><span class="sbar"><i></i>${icon('up')}</span></span></div>
          <h3>App icon</h3><div class="group"><div class="picks icons">${icons}</div></div>
          <h3>Color from character</h3><div class="group"><div class="picks">${pick}</div><div class="row">${icon('palette')}<span class="grow">Own color for a character</span></div></div>
          <div class="group">${yes ? toggle('heart', 'Show a heart in Settings') : `<button class="row tinted" data-act="say" data-say="Restores an earlier purchase">${icon('refresh')}<span class="grow">Restore Purchases</span></button>`}</div></div>
          ${yes ? '' : '<div class="foot"><button class="primary block buy" data-act="buy">Support for $6.99<small>One-time purchase</small></button></div>'}`;
    },
});
