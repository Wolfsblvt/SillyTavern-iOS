import { DEVICES, CHATS, PERSONAS, PERSONA_LINKS, SERVERS, ST_THEMES, subjectId } from './data.js';

const hash = Object.fromEntries(new URLSearchParams(location.hash.slice(1)));

export const state = {
    device: DEVICES[hash.device] ? hash.device : 'phone',
    system: hash.theme === 'light' ? 'light' : 'dark', // the device's own appearance
    ts: ['m', 'l', 'xl'].includes(hash.ts) ? hash.ts : 'm', // the device's text size
    go: hash.go ?? null,
    net: 'online', mode: 'app', tab: 'chats', stack: [],
    showStage: false, showList: true, linesOpen: hash.lines === 'open', collapsed: false,
    keyboard: false, generating: false, follow: true, loading: false, chatLoading: false,
    persona: 'sam', personaRemember: true, server: 'home', profile: 0, reasoning: 'Medium', temp: 0.9, preset: 0, speaker: 'auto',
    query: '', libQuery: '', libTag: '', search: null, failNext: false, sheet: null, supporter: hash.supporter === '1',
    // iOS asks for the camera once, the first time the outer screen is switched on.
    camera: hash.outer ? 'allowed' : 'ask', issueQuery: '', sample: { char: 'mirelle', icon: 1 },
    fb: { kind: 'bug', title: '', what: '', expected: '', diag: false, skip: [], to: 'public' },
    connect: { step: 'address', outcome: 'ok', url: '' }, st: null, nextId: 100,
    // What the server reports: the active SillyTavern theme and its avatar and chat style.
    stTheme: ST_THEMES[hash.st] ? hash.st : 'darklite', stAvatar: null, stChat: null,
    settings: {
        look: 'st', themeMode: 'system', accent: 'st', own: 'bubble', avatars: false, stage: 'demand',
        quotes: true, follow: true, edgeBack: true, dragSwipe: true,
        notifyDone: true, notifyFail: true, notifyAway: true, icon: 0,
        outer: Boolean(hash.outer), outerStyle: hash.outer === 'cover' ? 'cover' : 'picture', heart: true,
    },
};

export const form = () => DEVICES[state.device].form;
export const multi = () => form() === 'wide' || form() === 'xl';
export const route = () => state.stack.at(-1) ?? null;
export const currentChat = () => { const r = route(); return r?.name === 'chat' ? CHATS.find((c) => c.id === r.id) : null; };
export const persona = () => PERSONAS.find((p) => p.id === state.persona);
export const linkedPersonas = (chat) => (chat && PERSONA_LINKS.subjects[subjectId(chat)]) || [];
// The persona SillyTavern picks when this chat opens, and why. Several connected ones: it asks.
export const personaFor = (chat) => {
    const linked = linkedPersonas(chat);
    if (chat && PERSONA_LINKS.chats[chat.id]) return { id: PERSONA_LINKS.chats[chat.id], by: 'chat' };
    if (linked.length) return { id: linked.length === 1 ? linked[0] : null, by: 'subject' };
    return { id: PERSONA_LINKS.fallback, by: PERSONA_LINKS.fallback ? 'default' : null };
};
export const server = () => SERVERS.find((s) => s.id === state.server);
export const stLook = () => state.settings.look === 'st';
export const stTheme = () => ST_THEMES[state.stTheme];
export const avatarStyle = () => state.stAvatar ?? stTheme().avatar;
export const chatStyle = () => state.stChat ?? stTheme().chat;
export const theme = () => (stLook() ? 'dark' : state.settings.themeMode === 'system' ? state.system : state.settings.themeMode);
export const hero = () => !multi() && state.settings.stage === 'always';
export const listShown = () => multi() && (route()?.name !== 'chat' || state.showList);
