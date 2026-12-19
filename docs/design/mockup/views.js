// HTML builders for the SillyTavern-iOS mockup. Pure functions of the shared state.
import { icon, portrait, face, groupFace, mono, appIcon, ICON_COUNT, sceneImage, scene, defaultScene } from './art.js';
import {
    CHARS, GROUPS, CHATS, PERSONAS, PERSONA_LINKS, SERVERS, ACCOUNTS, PROFILES, PRESETS, QR_SETS, PINNED, COMMANDS, MACROS, ALL_TAGS,
    AVATAR_STYLES, CHAT_STYLES, findQR, subject, subjectId, chatsOf, latestChat, memberChars,
} from './data.js';
import { state, form, multi, route, currentChat, persona, personaFor, linkedPersonas, server, hero, stLook, stTheme, avatarStyle, chatStyle } from './state.js';

export const esc = (text) => String(text).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const strip = (text) => text.replace(/\*/g, '').replace(/\s+/g, ' ').trim();
export const textOf = (m) => (m.swipes ? m.swipes[m.idx].text : m.text);
export const avatarOf = (id, expr) => (CHARS[id] ? face(CHARS[id], expr) : groupFace(memberChars(GROUPS[id])));
const first = (name) => name.replace(/^(Professor|Captain|Sister|The) /, '').split(' ')[0];
export const stageChar = (chat) => {
    if (chat.char) return CHARS[chat.char];
    const last = [...chat.messages].reverse().find((m) => m.role === 'ai' && m.who);
    return CHARS[last?.who ?? GROUPS[chat.group].members[0]];
};
const preview = (chat) => {
    const m = [...chat.messages].reverse().find((x) => x.role === 'ai' || x.role === 'user');
    if (!m) return 'No messages yet';
    const who = m.role === 'user' ? 'You: ' : chat.group && m.who ? `${first(CHARS[m.who].name)}: ` : '';
    return who + strip(textOf(m));
};
const tintVars = (id) => { const c = CHARS[id]; return c ? `--ct-d:${c.tint[0]};--ct-l:${c.tint[1]}` : ''; };

export const netbar = () => {
    if (state.net === 'online') return '';
    return state.net === 'reconnecting'
        ? `<div class="netbar" role="status"><span class="spin"></span>Reconnecting to ${server().name}…</div>`
        : `<div class="netbar off" role="alert">${icon('warn')}<span>Can’t reach ${server().name}. What’s on screen stays readable.</span><button data-act="retry-net">Retry</button></div>`;
};

// ---------- Root: Chats and Library ----------
const searchField = (key, placeholder) => `<label class="searchfield">${icon('search')}<input type="search" data-in="${key}" value="${esc(state[key])}" placeholder="${placeholder}" aria-label="${placeholder}"></label>`;

function chatRow(chat) {
    const id = subjectId(chat); const s = subject(id); const open = currentChat();
    return `<button class="crow" data-act="open-chat" data-id="${chat.id}" data-menu="row" aria-current="${Boolean(open && subjectId(open) === id && multi())}">
      ${avatarOf(id, chat.expr)}
      <span class="ctext"><span class="cline"><b>${s.name}</b><time>${chat.when}</time></span><span class="cprev">${esc(preview(chat))}</span></span>
      ${chat.unread ? '<i class="dot" role="img" aria-label="New reply"></i>' : ''}</button>`;
}

export function chatsResults() {
    if (state.loading) {
        return `<div class="favs">${'<span class="fav sk"><i></i><b></b></span>'.repeat(4)}</div>${'<div class="crow sk"><i></i><span><b></b><em></em></span></div>'.repeat(5)}`;
    }
    const q = state.query.trim().toLowerCase();
    const ids = [...new Set(CHATS.map(subjectId))];
    const rows = ids.filter((id) => !q || subject(id).name.toLowerCase().includes(q)).map((id) => chatRow(latestChat(id)));
    if (!q) {
        const favs = Object.entries(CHARS).filter(([, c]) => c.fav).map(([id, c]) => `<button class="fav" data-act="open-subject" data-id="${id}" aria-label="${c.name}">${face(c)}<span>${first(c.name)}</span></button>`);
        return `<div class="favs" aria-label="Favourites">${favs.join('')}</div><div class="rows">${rows.join('')}</div>`;
    }
    const hits = [];
    for (const chat of CHATS) for (const m of chat.messages) {
        const text = m.role === 'ai' || m.role === 'user' ? strip(textOf(m)) : ''; const at = text.toLowerCase().indexOf(q);
        if (at >= 0 && hits.length < 6) hits.push({ chat, m, snip: `${at > 24 ? '…' : ''}${esc(text.slice(Math.max(0, at - 24), at))}<mark>${esc(text.slice(at, at + q.length))}</mark>${esc(text.slice(at + q.length, at + 70))}` });
    }
    if (!rows.length && !hits.length) return `<p class="empty">Nothing matches “${esc(state.query)}”.<br>Search looks at names and at the text of your chats.</p>`;
    return `${rows.length ? `<h2 class="sec">Chats</h2><div class="rows">${rows.join('')}</div>` : ''}
      ${hits.length ? `<h2 class="sec">In messages</h2><div class="rows">${hits.map((h) => `<button class="crow hit" data-act="open-chat" data-id="${h.chat.id}" data-focus="${h.m.id}">${avatarOf(subjectId(h.chat))}
        <span class="ctext"><span class="cline"><b>${subject(subjectId(h.chat)).name}</b><time>${h.chat.name}</time></span><span class="cprev">${h.snip}</span></span></button>`).join('')}</div>` : ''}`;
}

export function libraryResults() {
    const q = state.libQuery.trim().toLowerCase(); const tag = state.libTag;
    const match = (s) => (!q || s.name.toLowerCase().includes(q) || s.line.toLowerCase().includes(q)) && (!tag || s.tags.includes(tag));
    const chips = ['', ...ALL_TAGS].map((t) => `<button data-act="lib-tag" data-value="${t}" aria-pressed="${tag === t}">${t || 'All'}</button>`).join('');
    const groups = Object.entries(GROUPS).filter(([, g]) => match(g));
    const chars = Object.entries(CHARS).filter(([, c]) => match(c));
    return `<div class="chips" role="group" aria-label="Filter by tag">${chips}</div>
      ${groups.length ? `<h2 class="sec">Groups</h2><div class="rows">${groups.map(([id, g]) => `<button class="crow" data-act="open-profile" data-id="${id}">${avatarOf(id)}
        <span class="ctext"><span class="cline"><b>${g.name}</b></span><span class="cprev">${g.members.length} members · ${chatsOf(id).length} chat</span></span></button>`).join('')}</div>` : ''}
      ${chars.length ? `<h2 class="sec">Characters</h2><div class="cards">${chars.map(([id, c]) => `<button class="card" data-act="open-profile" data-id="${id}">
        <span class="cart">${portrait(c, { focus: 'card' })}${c.fav ? `<span class="badge" role="img" aria-label="Favourite">${icon('star', 'fill')}</span>` : ''}</span>
        <b>${c.name}</b><small>${c.line}</small></button>`).join('')}</div>` : ''}
      ${!groups.length && !chars.length ? '<p class="empty">No characters match.<br>New characters are created or imported in full SillyTavern.</p>' : ''}`;
}

export function listPane() {
    const lib = state.tab === 'library'; const p = persona();
    const tab = (value, name, label) => `<button data-act="tab" data-value="${value}" aria-current="${state.tab === value}">${icon(name)}<span>${label}</span></button>`;
    return `<section class="pane list" aria-label="${lib ? 'Library' : 'Chats'}">
      <div class="bgimg" aria-hidden="true">${defaultScene()}</div>
      <div class="sbs"></div>
      <header class="lnav"><h1>${lib ? 'Library' : 'Chats'}</h1><div class="ltools">
        ${lib ? `<button class="tool" data-act="st" data-panel="Character Management" aria-label="Add or import a character in SillyTavern">${icon('plus')}</button>` : ''}
        <button class="me" data-act="settings" aria-label="${p.name}. Persona and settings">${mono(p)}</button></div></header>
      ${multi() ? `<div class="segrow tabs" role="group" aria-label="Sections"><button data-act="tab" data-value="chats" aria-pressed="${!lib}">Chats</button><button data-act="tab" data-value="library" aria-pressed="${lib}">Library</button></div>` : ''}
      ${netbar()}
      <div class="scroll" data-scroll="list-${state.tab}">
        ${lib ? searchField('libQuery', 'Search characters') : searchField('query', 'Search chats and messages')}
        <div class="results">${lib ? libraryResults() : chatsResults()}</div>
      </div>
      ${multi() ? '' : `<nav class="tabbar" aria-label="Sections">${tab('chats', 'bubble', 'Chats')}${tab('library', 'books', 'Library')}</nav>`}
    </section>`;
}

// ---------- Profile ----------
export function profilePane(id) {
    const s = subject(id); const isGroup = Boolean(GROUPS[id]); const chats = chatsOf(id); const latest = chats[0];
    const back = !multi() || state.stack.length > 1;
    const art = isGroup ? `<div class="trio">${memberChars(s).map((c) => portrait(c, { focus: 'card' })).join('')}</div>` : portrait(s, { focus: form() === 'compact' ? 'full' : 'band' });
    const row = (c) => `<button class="row" data-act="open-chat" data-id="${c.id}" data-push="1" data-menu="chat">${c.branchOf ? icon('branch') : ''}<span class="grow">${c.name}<small>${c.count} messages · ${c.when}</small></span>${icon('chevR', 'chev')}</button>`;
    return `<section class="pane detail profile" style="${tintVars(id)}" aria-label="${s.name}">
      <div class="pscroll" data-scroll="profile-${id}">
        <div class="phero">${art}<div class="pshade"></div>
          <div class="pbar">${back ? `<button class="glassbtn" data-act="back" aria-label="Back">${icon('chevL')}</button>` : ''}<span class="grow"></span>
            ${isGroup ? '' : `<button class="glassbtn" data-act="fav" data-id="${id}" aria-pressed="${Boolean(s.fav)}" aria-label="Favourite">${icon('star', s.fav ? 'fill' : '')}</button>`}
            <button class="glassbtn" data-act="st" data-panel="${isGroup ? 'Group editor' : 'Character editor'}" aria-label="Edit in SillyTavern">${icon('pencil')}</button></div>
          <div class="ptitle"><h1>${s.name}</h1><p>${s.line}</p></div>
        </div>
        <div class="pbody">
          <div class="pactions">${latest ? `<button class="primary" data-act="open-chat" data-id="${latest.id}" data-push="1">Continue “${latest.name}”</button><button class="secondary" data-act="new-chat" data-id="${id}">New chat</button>`
            : `<button class="primary" data-act="new-chat" data-id="${id}">Start the first chat</button>`}</div>
          <div class="tags">${s.tags.map((t) => `<span>${t}</span>`).join('')}</div>
          <p class="about">${s.about}</p>
          ${isGroup ? `<h2 class="sec">Members</h2><div class="group">${s.members.map((m) => `<button class="row" data-act="open-profile" data-id="${m}" data-push="1">${face(CHARS[m])}<span class="grow">${CHARS[m].name}<small>${CHARS[m].line}</small></span>${icon('chevR', 'chev')}</button>`).join('')}</div>` : ''}
          <h2 class="sec">Chats</h2>
          ${chats.length ? `<div class="group">${chats.map(row).join('')}</div>` : '<p class="empty left">No chats yet. Starting one opens with the character’s greeting.</p>'}
          ${isGroup ? '' : `<h2 class="sec">Character</h2><div class="group">
            <div class="row">${icon('portrait')}<span class="grow">Expressions<small>${s.sprites ? `${s.sprites} sprites. The stage follows the mood of each reply.` : 'No sprites. The stage shows the card art.'}</small></span></div>
            <div class="row">${icon('bubble')}<span class="grow">Greetings<small>${s.greetings.length === 1 ? 'One greeting' : `${s.greetings.length} greetings. Swipe the first message of a new chat to choose.`}</small></span></div>
            <button class="row" data-act="char-colour">${icon('palette')}<span class="grow">Colour for this character<small>${state.supporter ? 'Automatic, from the art' : 'A supporter extra. Standard colour otherwise.'}</small></span><i class="swatch" style="background:${state.supporter ? `var(--tint)` : 'var(--label3)'}"></i></button>
            <button class="row" data-act="st" data-panel="Character editor">${icon('out')}<span class="grow">Edit in SillyTavern<small>Description, lore, advanced definitions</small></span>${icon('chevR', 'chev')}</button></div>`}
        </div>
      </div></section>`;
}

// ---------- Conversation ----------
function prose(text, { live = false, q = '' } = {}) {
    const mark = (s) => (q ? s.replace(new RegExp(q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'gi'), (m) => `<mark>${m}</mark>`) : s);
    const inline = (s) => mark(esc(s)).replace(/“[^”]*(”|$)/g, (m) => `<span class="q">${m}</span>`).replace(/\*([^*]+)(\*|$)/g, '<em>$1</em>');
    const parts = text.split(/\n\n+/).filter((p) => p.trim() !== '');
    return parts.map((p, i) => `<p>${inline(p)}${live && i === parts.length - 1 ? '<span class="caret"></span>' : ''}</p>`).join('');
}
const EXTRAS = {
    board: () => `<div class="board hscroll" tabindex="0" aria-label="Station board, scrolls sideways"><table><caption>Station board · HTML from the reply, rendered by SillyTavern</caption>
      <tr><th>Lamp</th><th>Oil</th><th>Wind</th><th>Tide</th><th>Glass</th></tr><tr><td><b>Lit</b></td><td>62 %</td><td>NW 31 kn</td><td>Rising, high at 02:14</td><td>988 and falling</td></tr></table></div>`,
    tides: () => `<div class="board hscroll" tabindex="0" aria-label="Tide table, scrolls sideways"><table><caption>Skerry causeway · this week</caption>
      <tr><th>Day</th><th>Low water</th><th>Height</th><th>Cross between</th></tr><tr><td>Mon</td><td>06:42</td><td>0.4 m</td><td><b>04:42 – 08:42</b></td></tr><tr><td>Tue</td><td>07:31</td><td>0.3 m</td><td><b>05:31 – 09:31</b></td></tr><tr><td>Wed</td><td>08:17</td><td>0.5 m</td><td><b>06:17 – 10:17</b></td></tr></table></div>`,
    code: () => `<pre class="code hscroll" tabindex="0" aria-label="Code block, scrolls sideways"><code>pump-2  18:40:02  flow 41.8 l/min  vib 0.21 mm/s  ok
pump-2  18:50:02  flow 41.6 l/min  vib 0.34 mm/s  ok
pump-2  19:00:02  flow 41.1 l/min  vib 0.58 mm/s  ok   # still "ok"</code></pre>`,
    image: () => `<figure class="shot">${sceneImage()}<figcaption>Generated image</figcaption></figure>`,
};

export function swipebarHTML(m) {
    const n = m.swipes.length; const busy = state.generating; const g = m.greeting;
    return `<div class="swipebar" role="group" aria-label="${g ? 'Greetings' : 'Alternatives for the last reply'}">
      <button data-act="sw-prev" aria-label="Previous" ${m.idx === 0 || busy ? 'disabled' : ''}>${icon('chevL')}</button>
      <span class="count" aria-live="polite" aria-label="${g ? 'Greeting' : 'Alternative'} ${m.idx + 1} of ${n}">${m.idx + 1} / ${n}</span>
      <button data-act="sw-next" aria-label="Next" ${m.idx === n - 1 || busy ? 'disabled' : ''}>${icon('chevR')}</button>
      ${g ? '<span class="what">Greeting</span>' : `<button class="new" data-act="sw-new" aria-label="New swipe" ${busy || state.net !== 'online' ? 'disabled' : ''}>${icon('sparkle')}<span class="short">New</span><span class="long">New swipe</span></button>`}</div>`;
}

// The name line follows the SillyTavern theme's message details: timestamp, message number, generation time.
function metaHTML(chat, m, speaker) {
    const t = stLook() ? stTheme() : { timestamps: true };
    const n = (chat.earlier ?? 0) + chat.messages.indexOf(m);
    return `<div class="meta"><b>${speaker.name}</b>${t.timestamps ? `<time>${m.time}</time>` : ''}${t.mesId ? `<span class="mid">#${n}</span>` : ''}${t.timer && m.role === 'ai' ? `<span class="mid">${(4 + (n * 3.7) % 9).toFixed(1)}s</span>` : ''}</div>`;
}

export function msgHTML(chat, m, cls = '') {
    const q = state.search?.q ?? '';
    if (m.role === 'note') {
        return `<article class="msg note ${cls}" data-id="${m.id}"><div class="body"><div class="label">${icon('recap')}Scene summary · from your Recap Quick Reply</div>
          <div class="text">${m.pending ? '<span class="waiting"><i></i><i></i><i></i></span>' : prose(m.text, { live: m.live })}</div></div></article>`;
    }
    if (m.role === 'error') {
        return `<article class="msg error ${cls}" data-id="${m.id}" role="alert"><div class="body">${icon('warn')}<span class="grow"><b>No reply came back</b><span>${m.text}</span></span><button data-act="retry-gen">Try again</button></div></article>`;
    }
    const heads = Boolean(chat.group) || state.settings.avatars;
    const prev = chat.messages[chat.messages.indexOf(m) - 1];
    const cont = prev && prev.role === m.role && prev.who === m.who;
    const last = m === chat.messages.at(-1) && m.role === 'ai' && m.swipes;
    const speaker = m.role === 'ai' ? CHARS[m.who ?? chat.char] : persona();
    const who = m.role === 'ai' ? face(speaker, chat.char && speaker.sprites ? chat.expr : 'neutral') : mono(speaker);
    const body = m.editing
        ? `<textarea class="edit" aria-label="Edit message">${esc(textOf(m))}</textarea><div class="editbar"><button data-act="edit-cancel">Cancel</button><button class="save" data-act="edit-save">Save</button></div>`
        : `${m.reasoning && !m.live ? `<details class="reason"><summary>${icon('bulb')}Thought for ${m.reasoning.secs} seconds${icon('chevD', 'chev')}</summary><p>${m.reasoning.text}</p></details>` : ''}
           <div class="text">${m.pending ? '<span class="waiting" role="img" aria-label="Waiting for the first words"><i></i><i></i><i></i></span>' : prose(textOf(m), { live: m.live, q })}</div>${m.extra && !m.live ? EXTRAS[m.extra]() : ''}`;
    return `<article class="msg ${m.role} ${last ? 'last-ai' : ''} ${heads && cont ? 'cont' : ''} ${cls}" data-id="${m.id}">
      ${heads ? `<div class="avatar">${cont ? '' : who}</div>` : ''}
      <div class="body">${heads && !cont ? metaHTML(chat, m, speaker) : ''}
        ${!heads && m.role === 'user' && state.settings.own === 'plain' ? `<div class="meta"><b>${speaker.name}</b></div>` : ''}${body}
        ${last ? '<div class="pullhint" aria-hidden="true"></div>' : ''}</div></article>`;
}

export function transcriptHTML(chat) {
    if (state.chatLoading) return `<div class="tsk" role="status" aria-label="Loading chat">${'<p><i></i><i></i><i class="s"></i></p>'.repeat(4)}</div>`;
    const top = chat.earlier
        ? `<button class="earlier" data-act="earlier">${icon('chevU')}<span>Load earlier messages<small>${chat.earlier} more</small></span></button>`
        : `<p class="daymark">${chat.messages.length <= 1 ? 'New chat. Swipe the greeting to pick another opening.' : 'Start of chat'}</p>`;
    return top + chat.messages.map((m) => msgHTML(chat, m)).join('');
}

export function dockHTML(chat) {
    const last = chat.messages.at(-1); const target = last?.role === 'ai' && last.swipes ? last : null;
    const chip = (q, cls) => `<button class="qr ${cls}" data-act="${q.children ? 'tray-open' : 'qr'}" data-id="${q.id}" aria-label="${q.label}${q.hint ? `. ${q.hint}` : ''}">${q.icon ? icon(q.icon) : ''}<span>${q.label}</span></button>`;
    const who = state.speaker === 'auto' ? 'Auto' : first(CHARS[state.speaker].name);
    return `${target ? swipebarHTML(target) : ''}<div class="actions" role="group" aria-label="Quick Replies">
      ${chat.group ? `<button class="qr speaker" data-act="speaker" aria-label="Who answers next: ${who}">${icon('people')}<span>${who}</span></button>` : ''}
      ${PINNED.map((id) => chip(findQR(id), 'pinned')).join('')}
      <button class="qr tray" data-act="tray" aria-label="All Quick Replies">${icon('grid')}</button></div>`;
}

export function stageHTML(chat) {
    const c = stageChar(chat); const sprite = c.sprites > 0; const expr = sprite ? chat.expr ?? 'neutral' : 'neutral';
    const p = PROFILES[state.profile];
    return `<div class="art">${portrait(c, { mode: sprite ? 'sprite' : 'card', expr, focus: multi() ? 'full' : hero() ? 'band' : 'stage' })}</div>
      <button class="plate" data-act="chats" aria-label="${c.name}, ${chat.name}. Chats, search and profile"><b>${c.name}</b>${sprite ? `<span class="expr">${expr}</span>` : ''}<span class="sub">${chat.name}${icon('chevD')}</span></button>
      <div class="facts"><div class="group">
        <button class="row" data-act="chats"><span class="grow">Chat<small>${chat.name} · ${chat.count} messages</small></span>${icon('chevR', 'chev')}</button>
        <button class="row" data-act="ai"><span class="grow">Connection profile<small>${p[0]} · ${p[1]}</small></span>${icon('chevR', 'chev')}</button>
        <button class="row" data-act="ai"><span class="grow">Preset<small>${PRESETS[state.preset]} · reasoning ${state.reasoning.toLowerCase()}</small></span>${icon('chevR', 'chev')}</button>
      </div></div>`;
}

export function searchbarHTML() {
    const s = state.search; if (!s) return '';
    return `<div class="searchbar"><label class="searchfield">${icon('search')}<input type="search" data-in="insearch" value="${esc(s.q)}" placeholder="Search in this chat" aria-label="Search in this chat"></label>
      <span class="scount" aria-live="polite">${s.q ? (s.n ? `${s.at + 1} of ${s.n}` : 'No matches') : ''}</span>
      <button data-act="search-prev" aria-label="Previous match" ${s.n ? '' : 'disabled'}>${icon('chevU')}</button><button data-act="search-next" aria-label="Next match" ${s.n ? '' : 'disabled'}>${icon('chevD')}</button>
      <button class="done" data-act="search-done">Done</button></div>`;
}

// What extensions keep in view: the first line, or all of them unfolded. A single line is used by a tap.
export function linesHTML(chat) {
    const all = chat?.lines ?? []; if (!all.length) return '';
    const row = (l, inner, cls = '') => (l.say ? `<button class="line ${cls}" data-act="say" data-say="${l.say}">${inner}${icon('chevR', 'chev')}</button>` : `<div class="line ${cls}">${inner}</div>`);
    if (state.linesOpen) {
        return `<div class="lines open"><div class="all">${all.map((l) => row(l, `${icon(l.icon)}<span class="grow"><small>${l.from}</small>${l.text}</span>`)).join('')}</div>
          <button class="fold" data-act="lines" aria-label="Show only one line">${icon('chevU')}</button></div>`;
    }
    const [first] = all; const text = `${icon(first.icon)}<span class="grow one">${first.text}</span>`;
    return `<div class="lines">${all.length === 1 ? row(first, text)
        : `<button class="line" data-act="lines" aria-label="${first.from}: ${first.text}, and ${all.length - 1} more">${text}<span class="more">+${all.length - 1}${icon('chevD')}</span></button>`}</div>`;
}

export function chatPane(chat) {
    const id = subjectId(chat); const s = subject(id); const c = stageChar(chat); const f = form();
    const backLabel = state.stack.length > 1 ? 'Back' : state.tab === 'library' ? 'Library' : 'Chats';
    const back = !multi() || state.stack.length > 1 ? `<button class="back" data-act="back" aria-label="Back to ${backLabel}">${icon('chevL')}<span>${backLabel}</span></button>`
        : f === 'xl' ? `<button class="tool" data-act="toggle-list" aria-pressed="${state.showList}" aria-label="Show or hide the chat list">${icon('sidebar')}</button>` : '<span></span>';
    const side = state.showStage ? 'stage' : state.showList ? 'list' : 'off';
    const sw = (value, name, label) => `<button data-act="side" data-value="${value}" aria-pressed="${side === value}" aria-label="${label}">${icon(name)}</button>`;
    const off = state.net === 'offline';
    return `<section class="pane detail chat" data-chat="${chat.id}" data-art="${c.sprites ? 'sprite' : 'card'}" style="${tintVars(chat.char ?? Object.keys(CHARS).find((k) => CHARS[k] === c))}" aria-label="Conversation with ${s.name}">
      <div class="bgimg" aria-hidden="true">${scene(c)}</div>
      <div class="sbs"></div>
      <aside class="stage" aria-label="Character stage">${stageHTML(chat)}</aside>
      <header class="nav">${back}
        <div class="who"><button class="ava" data-act="avatar" aria-label="${multi() ? `${s.name}, profile` : 'Show or hide the character stage'}">${avatarOf(id, chat.expr)}</button>
          <button class="title" data-act="chats" aria-label="${s.name}, ${chat.name}. Chats, search and profile"><b>${s.name}</b><small><span>${chat.name}</span>${icon('chevD')}</small></button></div>
        <div class="tools">${f === 'wide' ? `<span class="sideswitch" role="group" aria-label="Beside the chat">${sw('stage', 'portrait', 'Show the character')}${sw('list', 'sidebar', 'Show the chat list')}${sw('off', 'wide', 'Wider text')}</span>` : ''}
          ${f === 'xl' ? `<button class="tool" data-act="toggle-stage" aria-pressed="${state.showStage}" aria-label="Show or hide the character">${icon('portrait')}</button>` : ''}
          <button class="tool" data-act="ai" aria-label="Model and sampler">${icon('sliders')}</button></div></header>
      <div class="under">${searchbarHTML()}${netbar()}${linesHTML(chat)}</div>
      <section class="transcript ${chat.group || state.settings.avatars ? 'heads' : ''}" data-scroll="chat" aria-label="Messages">${transcriptHTML(chat)}</section>
      <button class="latest" data-act="latest">${icon('chevD')}Latest</button>
      <div class="dock">${dockHTML(chat)}</div>
      <div class="suggest"></div>
      <form class="composer"><button type="button" class="plus" data-act="tools" aria-label="Attach, tools and SillyTavern">${icon(stLook() ? 'bars' : 'plus')}</button>
        <div class="field"><textarea rows="1" placeholder="${off ? 'Waiting for the server…' : `Message ${first(s.name)}`}" aria-label="Message" ${off ? 'disabled' : ''}></textarea>
        <button class="send" aria-label="Send" ${off ? 'disabled' : ''}>${icon(stLook() ? 'plane' : 'up', 'go')}${icon('stop', 'stop')}</button></div></form>
    </section>`;
}

export function emptyPane() {
    return `<section class="pane detail blank"><div><h2>Pick a chat</h2><p>Your conversations are on the left. The Library has everyone else.</p></div></section>`;
}

// ---------- Sheets ----------
const head = (title, left = '') => `<div class="grab"></div><header>${left || '<span></span>'}<h2>${title}</h2><button class="done" data-act="close">Done</button></header>`;
const backTo = (sheet, arg = '') => `<button data-act="sheet" data-sheet="${sheet}" data-arg="${arg}" aria-label="Back">${icon('chevL')}</button>`;
const toggle = (key, label, sub = '') => `<button class="row" role="switch" aria-checked="${state.settings[key]}" data-act="toggle" data-key="${key}"><span class="grow">${label}${sub ? `<small>${sub}</small>` : ''}</span><span class="switch"></span></button>`;
const seg = (key, label, options) => `<div class="row"><span>${label}</span><span class="segrow" role="group" aria-label="${label}">${options.map(([value, text]) => `<button data-act="set" data-key="${key}" data-value="${value}" aria-pressed="${String(state.settings[key]) === value}">${text}</button>`).join('')}</span></div>`;
const link = (name, label, sub, attrs) => `<button class="row" ${attrs}>${icon(name)}<span class="grow">${label}${sub ? `<small>${sub}</small>` : ''}</span>${icon('chevR', 'chev')}</button>`;
const stLink = (name, label, panel, sub = '') => link(name, label, sub, `data-act="st" data-panel="${panel}"`);

// Why this persona speaks here, in the words of the rule that picked it.
function personaReason(chat) {
    const p = persona(); const { id, by } = personaFor(chat); const s = chat && subject(subjectId(chat));
    if (chat && linkedPersonas(chat).length > 1 && by === 'subject' && linkedPersonas(chat).includes(p.id)) return `Connected to ${s.name}`;
    if (id !== p.id) {
        const back = PERSONAS.find((x) => x.id === id);
        return back ? `Only for now. ${back.name} is back the next time this chat opens.` : 'Only for now, until another chat opens';
    }
    return { chat: 'Locked to this chat', subject: `Connected to ${s?.name}`, default: 'Your default persona' }[by] ?? 'Nothing is locked';
}
const personaRow = (p, { act = 'pick-persona', on = p.id === state.persona, sub = p.note, end = '' } = {}) => `<button class="row" role="menuitemradio" aria-checked="${on}" data-act="${act}" data-value="${p.id}">${icon('check', 'check')}${mono(p)}<span class="grow">${p.name}<small>${sub}</small></span>${end}</button>`;
const lockRow = (kind, name, label, sub, on) => `<button class="row" role="switch" aria-checked="${on}" data-act="persona-lock" data-value="${kind}">${icon(name)}<span class="grow">${label}<small>${sub}</small></span><span class="switch"></span></button>`;

const SHEETS = {
    persona() {
        const chat = currentChat(); const p = persona(); const s = chat && subject(subjectId(chat)); const linked = linkedPersonas(chat);
        const back = state.sheet.arg ? backTo(state.sheet.arg) : '';
        const badges = (x) => [chat && PERSONA_LINKS.chats[chat.id] === x.id && ['lock', 'Locked to this chat'], linked.includes(x.id) && [chat.group ? 'people' : 'person', `Connected to ${s.name}`], PERSONA_LINKS.fallback === x.id && ['star', 'Default']]
            .filter(Boolean).map(([name, label]) => `<span class="badge" role="img" aria-label="${label}" title="${label}">${icon(name)}</span>`).join('');
        return `${head('Persona', back)}<div class="scroll">
          <div class="persona-now">${mono(p)}<div><b>${p.name}</b><small>${personaReason(chat)}</small></div></div>
          <h3>Use ${p.name}</h3><div class="group">
            ${chat ? lockRow('chat', 'lock', 'In this chat', chat.name, PERSONA_LINKS.chats[chat.id] === p.id) : ''}
            ${chat ? lockRow('subject', chat.group ? 'people' : 'person', `With ${s.name}`, chat.group ? 'Every chat with this group' : 'Every chat with this character', linked.includes(p.id)) : ''}
            ${lockRow('default', 'star', 'By default', 'Wherever nothing else is set', PERSONA_LINKS.fallback === p.id)}</div>
          ${chat ? `<p class="fine">The chat’s persona comes first, then the ${chat.group ? 'group' : 'character'}’s, then your default.${linked.length > 1 ? ` ${s.name} has ${linked.length} personas, so a new chat asks which one.` : ''}</p>` : ''}
          <h3>All personas</h3><div class="group">${PERSONAS.map((x) => personaRow(x, { end: `<span class="val">${badges(x)}</span>` })).join('')}</div>
          <div class="group">${stLink('out', 'Manage personas in SillyTavern', 'Persona Management', 'Descriptions, pictures, lorebooks and backups')}</div></div>`;
    },
    'persona-ask'() {
        const chat = currentChat(); const s = subject(subjectId(chat));
        return `<div class="grab"></div><header><span></span><h2>Who are you here?</h2><button class="done" data-act="persona-none">None</button></header><div class="scroll">
          <p class="fine lead">${s.name} has several personas connected. Pick one for this chat.</p>
          <div class="group">${linkedPersonas(chat).map((id) => PERSONAS.find((p) => p.id === id)).map((p) => personaRow(p, { act: 'persona-answer', on: false })).join('')}</div>
          <div class="group">${lockRow('ask', 'lock', 'Remember for this chat', 'Otherwise it asks again next time', state.personaRemember)}</div></div>`;
    },
    chats() {
        const chat = currentChat(); const id = subjectId(chat); const s = subject(id);
        return `${head(s.name)}<div class="scroll">
          <div class="group">${link('search', 'Search in this chat', '', 'data-act="search-start"')}</div>
          <h3>Chats</h3><div class="group">${chatsOf(id).map((c) => `<button class="row" role="menuitemradio" aria-checked="${c.id === chat.id}" data-act="switch-chat" data-id="${c.id}">${icon('check', 'check')}<span class="grow">${c.name}<small>${c.branchOf ? 'Branch · ' : ''}${c.count} messages · ${c.when}</small></span></button>`).join('')}</div>
          <div class="group"><button class="row tinted" data-act="new-chat" data-id="${id}">${icon('plus')}<span class="grow">New chat</span></button>
            <button class="row" data-act="say" data-say="Rename this chat">${icon('pencil')}<span class="grow">Rename this chat</span></button>
            ${link('portrait', GROUPS[id] ? 'Group profile' : 'Character profile', '', `data-act="open-profile" data-id="${id}" data-push="1"`)}</div>
          <h3>You</h3><div class="group"><button class="row" data-act="sheet" data-sheet="persona" data-arg="chats">${mono(persona())}<span class="grow">${persona().name}<small>${personaReason(chat)}</small></span>${icon('chevR', 'chev')}</button></div></div>`;
    },
    ai() {
        return `${head('Model and sampler')}<div class="scroll">
          <h3>Connection profile</h3><div class="group">${PROFILES.map((p, i) => `<button class="row" role="menuitemradio" aria-checked="${i === state.profile}" data-act="pick" data-key="profile" data-value="${i}">${icon('check', 'check')}<span class="grow">${p[0]}<small>${p[1]}</small></span></button>`).join('')}</div>
          <h3>Sampler</h3><div class="group">
            <button class="row" data-act="cycle-preset"><span class="grow">Preset</span><span class="val">${PRESETS[state.preset]}${icon('chevR', 'chev')}</span></button>
            <div class="row"><span>Reasoning</span><span class="segrow" role="group" aria-label="Reasoning">${['Off', 'Low', 'Medium', 'High'].map((r) => `<button data-act="pick" data-key="reasoning" data-value="${r}" aria-pressed="${r === state.reasoning}">${r}</button>`).join('')}</span></div>
            <label class="row"><span>Temperature</span><input type="range" min="0" max="2" step="0.05" value="${state.temp}" data-range="temp"><output>${Number(state.temp).toFixed(2)}</output></label></div>
          <div class="group">${stLink('sliders', 'All settings in SillyTavern', 'AI Response Configuration')}</div></div>`;
    },
    tray(parentId) {
        const parent = parentId ? findQR(parentId) : null;
        const row = (q) => `<button class="row" data-act="${q.children ? 'tray-open' : 'qr'}" data-id="${q.id}">${icon(q.icon ?? (q.children ? 'dice' : 'run'))}<span class="grow">${q.label}${q.hint ? `<small>${q.hint}</small>` : ''}</span>${q.children ? icon('chevR', 'chev') : PINNED.includes(q.id) ? '<span class="val">Pinned</span>' : ''}</button>`;
        const body = parent ? `<div class="group">${parent.children.map(row).join('')}</div>`
            : `${QR_SETS.map((s) => `<h3>${s.name} · ${s.scope}</h3><div class="group">${s.items.map(row).join('')}</div>`).join('')}
               <div class="group">${link('pencil', 'Choose pinned Quick Replies', 'Saved in SillyTavern, for your account', 'data-act="say" data-say="Pick up to two Quick Replies for the bar"')}${stLink('out', 'Edit Quick Replies in SillyTavern', 'Quick Reply')}</div>`;
        return `${head(parent ? parent.label : 'Quick Replies', parent ? backTo('tray') : '')}<div class="scroll">${body}</div>`;
    },
    tools() {
        return `${head('Add and open')}<div class="scroll">
          <div class="group">${link('clip', 'Attach a file', '', 'data-act="say" data-say="Opens the file picker"')}${link('image', 'Generate an image', '', 'data-act="say" data-say="Runs SillyTavern’s image generation"')}</div>
          <h3>Open in full SillyTavern</h3><div class="group">${stLink('book', 'World Info', 'World Info')}${stLink('note', 'Author’s Note', 'Author’s Note')}${stLink('grid', 'Extensions', 'Extensions')}${stLink('globe', 'This chat, original interface', '')}</div></div>`;
    },
    speaker() {
        const g = GROUPS[currentChat().group];
        const row = (value, label, sub, lead) => `<button class="row" role="menuitemradio" aria-checked="${state.speaker === value}" data-act="pick-speaker" data-value="${value}">${icon('check', 'check')}${lead}<span class="grow">${label}<small>${sub}</small></span></button>`;
        return `${head('Who answers next')}<div class="scroll"><div class="group">${row('auto', 'Automatic', 'SillyTavern’s group reply order decides', '')}${g.members.map((m) => row(m, CHARS[m].name, CHARS[m].line, face(CHARS[m]))).join('')}</div>
          <div class="group">${stLink('people', 'Group settings in SillyTavern', 'Group editor', 'Reply strategy, muting, auto mode')}</div></div>`;
    },
    settings(page) {
        if (page === 'server') return SHEETS.server();
        const srv = server();
        return `${head('Settings')}<div class="scroll">
          <h3>Persona</h3><div class="group"><button class="row" data-act="sheet" data-sheet="persona" data-arg="settings">${mono(persona())}<span class="grow">${persona().name}<small>${personaReason(currentChat())}</small></span>${icon('chevR', 'chev')}</button></div>
          <h3>Appearance</h3><div class="group">
            ${seg('look', 'Look', [['st', 'SillyTavern theme'], ['system', 'iOS']])}
            ${stLook() ? `${stLink('palette', `Theme · ${stTheme().name}`, 'User Settings', 'Colours, background and fonts from your SillyTavern')}
              ${stLink('text', `Chat style · ${CHAT_STYLES[chatStyle()]}`, 'User Settings', 'From SillyTavern')}`
            : `${seg('themeMode', 'Theme', [['system', 'System'], ['light', 'Light'], ['dark', 'Dark']])}
              ${seg('own', 'Your messages', [['bubble', 'Bubble'], ['plain', 'Plain']])}`}
            ${stLink('person', `Avatars · ${AVATAR_STYLES[avatarStyle()]}`, 'User Settings', 'From SillyTavern, for every avatar')}
            ${seg('accent', 'Colour', [['st', stLook() ? 'Theme' : 'SillyTavern'], ['character', 'From character']])}
            ${seg('stage', 'Character stage', [['demand', 'On demand'], ['always', 'Always']])}
            ${toggle('avatars', 'Avatar and name on every message', 'Groups always show them')}
            <div class="row">${icon('text')}<span class="grow">Text size<small>Follows the iOS text size setting</small></span></div></div>
          <h3>Reading</h3><div class="group">${toggle('quotes', 'Colour quoted speech')}${toggle('follow', 'Follow the reply while it streams', 'Scrolling up pauses it')}</div>
          <h3>Gestures</h3><div class="group">${toggle('edgeBack', 'Left edge goes back', 'The back button is always there too')}${toggle('dragSwipe', 'Drag the last reply to change swipe')}</div>
          <h3>Server</h3><div class="group">${link('server', srv.name, `${state.net === 'online' ? 'Connected' : state.net === 'reconnecting' ? 'Reconnecting' : 'Not reachable'} · ${srv.url.replace(/^https?:\/\//, '')}`, 'data-act="sheet" data-sheet="settings" data-arg="server"')}</div>
          <h3>Notifications</h3><div class="group">${toggle('notifyDone', 'Reply finished')}${toggle('notifyFail', 'Generation failed')}${toggle('notifyAway', 'Only when I’ve left the chat')}</div>
          <h3>Support</h3><div class="group">${link('heart', 'Supporter extras', state.supporter ? 'On. Thank you.' : 'Optional looks. Every feature stays free.', 'data-act="sheet" data-sheet="supporter"')}</div>
          <h3>SillyTavern</h3><div class="group">${stLink('globe', 'Open full SillyTavern', '')}${stLink('gear', 'User settings', 'User Settings')}${stLink('grid', 'Extensions', 'Extensions')}</div>
          <p class="fine">Settings here belong to this app. Everything else, from presets to lorebooks, lives in SillyTavern and is one tap away.</p></div>`;
    },
    server() {
        const srv = server(); const dot = state.net === 'online' ? 'ok' : state.net === 'reconnecting' ? 'mid' : 'bad';
        return `${head('Server', backTo('settings'))}<div class="scroll">
          <div class="group"><div class="row"><i class="status ${dot}"></i><span class="grow">${srv.name}<small>${srv.url}</small><small>${state.net === 'online' ? `Connected · SillyTavern ${srv.version} · signed in as ${srv.user}` : state.net === 'reconnecting' ? 'Reconnecting…' : 'Not reachable right now'}</small></span></div>
            <button class="row tinted" data-act="retry-net">${icon('refresh')}<span class="grow">Reconnect now</span></button>
            <button class="row" data-act="say" data-say="Signs out of this server and returns to connection setup">${icon('person')}<span class="grow">Sign out</span></button></div>
          <h3>Saved servers</h3><div class="group">${SERVERS.map((s) => `<button class="row" role="menuitemradio" aria-checked="${s.id === state.server}" data-act="pick-server" data-value="${s.id}">${icon('check', 'check')}<span class="grow">${s.name}<small>${s.url}</small></span></button>`).join('')}
            <button class="row tinted" data-act="go-connect">${icon('plus')}<span class="grow">Add a server</span></button></div>
          <p class="fine">The app keeps the address and your session on this device. Your chats, characters and settings stay on the server.</p></div>`;
    },
    supporter() {
        const tints = Object.values(CHARS).slice(0, 6).map((c) => `<i style="background:${c.tint[0]}"></i>`).join('');
        const icons = Array.from({ length: ICON_COUNT }, (_, i) => `<button data-act="pick-icon" data-value="${i}" aria-pressed="${state.settings.icon === i}" aria-label="App icon ${i + 1}${i ? ', supporter extra' : ', standard'}">${appIcon(i)}${i && !state.supporter ? icon('lock', 'lockmark') : ''}</button>`).join('');
        return `${head('Supporter extras', state.sheet?.from === 'settings' ? backTo('settings') : '')}<div class="scroll">
          <div class="pitch"><h2>Everything works without paying.</h2><p>Supporter extras are looks only. They never change what the app can do, which servers it works with, or when you get updates.</p></div>
          <h3>What you get</h3><div class="group">
            <div class="row tall">${icon('palette')}<span class="grow">Character colours<small>The app’s colour follows who you’re talking to, picked from their avatar. If a picture can’t be read, the standard colour stays.</small><span class="swatches">${tints}</span></span></div>
            <div class="row tall">${icon('grid')}<span class="grow">App icons<small>The first one is the standard icon.</small><span class="icons">${icons}</span></span></div>
            <div class="row tall">${icon('pencil')}<span class="grow">Per-character style<small>Keep a colour automatic, or set your own for one character.</small></span></div></div>
          ${state.supporter ? '<p class="fine">Supporter extras are on. Thank you for keeping this going.</p>'
            : `<button class="primary block" data-act="say" data-say="The purchase itself is not part of this mockup">Become a supporter</button>
               <p class="fine">Price and purchase are handled by the App Store. <button class="inline" data-act="say" data-say="Restores an earlier purchase">Restore purchase</button></p>`}</div>`;
    },
};
export const sheetHTML = () => SHEETS[state.sheet.name](state.sheet.arg);

export function menuItems(kind, target) {
    const item = (act, label, name, cls = '') => `<button class="${cls}" data-act="ctx" data-ctx="${act}" data-id="${target}">${label}${icon(name)}</button>`;
    if (kind === 'row') {
        const chat = CHATS.find((c) => c.id === target); const id = subjectId(chat); const fav = CHARS[id]?.fav;
        return [CHARS[id] ? item('fav', fav ? 'Remove from favourites' : 'Add to favourites', 'star') : '', item('new', 'New chat', 'plus'), item('profile', 'Profile', 'portrait'), item('delete-chat', 'Delete chat', 'trash', 'danger')].filter(Boolean);
    }
    if (kind === 'chat') return [item('rename', 'Rename', 'pencil'), item('branch-list', 'Show branches', 'branch'), item('delete-chat', 'Delete chat', 'trash', 'danger')];
    const m = currentChat().messages.find((x) => x.id === target);
    const base = [item('copy', 'Copy', 'copy'), item('edit', 'Edit', 'pencil'), item('branch', 'Branch from here', 'branch'), item('checkpoint', 'Checkpoint', 'flag'), item('hide', 'Hide from prompt', 'eyeOff'), item('st-msg', 'More in SillyTavern', 'out'), item('delete', 'Delete', 'trash', 'danger')];
    return m.role === 'user' ? [base[1], base[0], ...base.slice(2)] : base;
}

export const suggestHTML = (value) => {
    const slash = value.match(/^\/(\w*)$/); const macro = value.match(/\{\{([^}\s]*)$/);
    if (slash) {
        const hits = COMMANDS.filter(([name]) => name.startsWith(`/${slash[1]}`));
        return hits.length ? `<div class="cmds" role="listbox" aria-label="Commands">${hits.map(([name, about]) => `<button data-act="cmd" data-value="${name}"><code>${name}</code><span>${about}</span></button>`).join('')}</div>` : '';
    }
    if (macro) return `<div class="macros" role="listbox" aria-label="Macros">${MACROS.filter((x) => x.startsWith(`{{${macro[1]}`)).map((x) => `<button data-act="macro" data-value="${x}">${x}</button>`).join('')}</div>`;
    return '';
};

// ---------- Full SillyTavern (stand-in for the live original page) ----------
const ST_PANELS = {
    'World Info': [['Active for all chats', 'Skerry coast'], ['Entry', 'Causeway · keys: causeway, low tide'], ['Entry', 'The Teeth · keys: reef, teeth'], ['Entry', 'Gallery door · keys: gallery, key']],
    'AI Response Configuration': [['Preset', 'Lamp room'], ['Temperature', '0.90'], ['Context size', '32000 tokens'], ['Response length', '600 tokens']],
    'Author’s Note': [['Note', 'Keep the storm building. No rescue before midnight.'], ['Insertion depth', '4']],
    'Extensions': [['Quick Reply', 'Enabled · 2 sets'], ['Character Expressions', 'Local classifier'], ['Image Generation', 'Not configured']],
    'User Settings': [['UI theme', 'Default (Dark) 1.7.1'], ['Chat style', 'Flat'], ['Message sound', 'Off']],
    'Quick Reply': [['Global sets', 'Evening'], ['Chat sets', 'None'], ['Edit set', 'Evening · 4 replies']],
    'Persona Management': [['Current persona', 'Sam'], ['Description', 'Relief keeper, new to the coast.']],
    'Character Management': [['Import', 'From file or URL'], ['Create', 'New character']],
    'Character editor': [['Name', 'Mirelle Vance'], ['Description', 'A lighthouse keeper who has not slept a full night in eleven years…'], ['First message', 'The stair winds up through the dark…']],
    'Group editor': [['Name', 'The Ember Road Company'], ['Reply order', 'Natural order'], ['Members', 'Brannoch, Wren, Sister Odile']],
    'Message actions': [['Selected message', 'Translate · Narrate · Generate Image · Prompt · Exclude from prompts']],
};
export function stHTML() {
    const chat = CHATS.find((c) => c.id === state.st.chat) ?? CHATS[0]; const panel = state.st.panel;
    const tools = ['sliders', 'server', 'text', 'globe', 'gear', 'image', 'grid', 'person', 'portrait'];
    const msgs = chat.messages.filter((m) => m.role === 'ai' || m.role === 'user').slice(-3).map((m) => {
        const c = m.role === 'ai' ? CHARS[m.who ?? chat.char] : persona();
        return `<div class="st-mes">${m.role === 'ai' ? face(c) : mono(c)}<div><b>${c.name}</b><div class="st-text">${prose(textOf(m))}</div></div></div>`;
    }).join('');
    return `<div class="st-crumb"><button data-act="st-back" aria-label="Back to the app">${icon('chevL')}<span>Back to the app</span></button></div>
      <div class="st-top" aria-hidden="true">${tools.map((t) => `<span>${icon(t)}</span>`).join('')}</div>
      ${panel ? `<div class="st-drawer"><h3>${panel}</h3>${(ST_PANELS[panel] ?? []).map(([k, v]) => `<label><span>${k}</span><div>${v}</div></label>`).join('')}</div>` : ''}
      <div class="st-chat">${msgs}</div>
      <div class="st-form" aria-hidden="true"><span>${icon('more')}</span><div>Type a message, or /? for help</div><span>${icon('up')}</span></div>
      <p class="st-note">Stand-in for the real SillyTavern page. In the app this is the live original interface on the same session${panel ? `, opened at ${panel}` : ''}.</p>`;
}

// ---------- Connection setup ----------
export function connectHTML() {
    const c = state.connect; const host = (c.url || 'https://tavern.example.net').replace(/^https?:\/\//, '');
    if (c.step === 'address') {
        return `<div class="cx">${appIcon(state.settings.icon)}<h1>Connect to your SillyTavern</h1>
          <p>Enter the address you open SillyTavern at. The app shows your own server. Your chats and settings stay there.</p>
          <label class="field"><span>Server address</span><input type="url" data-in="url" value="${esc(c.url)}" placeholder="https://tavern.example.net" autocomplete="off" autocapitalize="off" spellcheck="false"></label>
          <button class="primary block" data-act="connect-go">Connect</button>
          <h3>Recent</h3><div class="group">${SERVERS.map((s) => `<button class="row" data-act="connect-pick" data-value="${s.url}">${icon('server')}<span class="grow">${s.name}<small>${s.url}</small></span>${icon('chevR', 'chev')}</button>`).join('')}</div>
          <button class="inline" data-act="say" data-say="It’s the address in your browser when SillyTavern is open, reachable from this device">Where do I find the address?</button></div>`;
    }
    if (c.step === 'checking') {
        const steps = [`Reaching ${host}`, 'Checking SillyTavern', 'Opening your session'];
        return `<div class="cx mid" role="status"><span class="spin big"></span><h1>Connecting</h1>
          <ol class="steps">${steps.map((s, i) => `<li class="${i < c.at ? 'done' : i === c.at ? 'now' : ''}">${i < c.at ? icon('check') : '<i></i>'}${s}</li>`).join('')}</ol>
          <button class="secondary" data-act="connect-edit">Cancel</button></div>`;
    }
    if (c.step === 'unreachable' || c.step === 'refused') {
        const refused = c.step === 'refused';
        return `<div class="cx mid" role="alert"><span class="bigicon">${icon(refused ? 'lock' : 'warn')}</span>
          <h1>${refused ? 'The server refused this device' : 'Can’t reach the server'}</h1>
          <p>${refused ? `SillyTavern answered at ${host}, but its whitelist doesn’t include this device. Add this device’s address to the whitelist in config.yaml, or turn on user accounts or basic authentication instead.`
            : `Nothing answered at ${host}. Check that SillyTavern is running and that this device can reach it: the same Wi-Fi, a VPN, or a tunnel.`}</p>
          <button class="primary block" data-act="connect-go">Try again</button><button class="secondary block" data-act="connect-edit">Edit address</button></div>`;
    }
    return `<div class="cx mid"><h1>Who’s using SillyTavern?</h1><p>${host} has user accounts. Accounts with a password ask for it next.</p>
      <div class="group">${ACCOUNTS.map((a) => `<button class="row" data-act="connect-account">${mono({ name: a.name.toUpperCase(), colour: '#4a6a8a' })}<span class="grow">${a.name}<small>${a.note}</small></span>${icon('chevR', 'chev')}</button>`).join('')}</div>
      <button class="secondary" data-act="connect-edit">Use another server</button></div>`;
}

export function bannerHTML(kind) {
    const failed = kind === 'failed';
    const last = CHATS.find((c) => c.id === 'climb').messages.filter((m) => m.role === 'ai').at(-1);
    const words = last ? strip(textOf(last)) : '';
    return `<button class="bn" data-act="banner-open" data-kind="${kind}">${appIcon(state.settings.icon)}<span class="grow"><b>${failed ? 'Juniper' : 'Mirelle Vance'}</b>
      <span>${failed ? 'No reply came back. The API answered 429, too many requests.' : esc(words)}</span></span><time>now</time></button>`;
}
