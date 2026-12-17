import { DEVICES, CHATS, PERSONAS, SERVERS, ST_THEMES } from './data.js';

const hash = Object.fromEntries(new URLSearchParams(location.hash.slice(1)));

export const state = {
    device: DEVICES[hash.device] ? hash.device : 'phone',
    system: hash.theme === 'light' ? 'light' : 'dark', // the device's own appearance
    ts: ['m', 'l', 'xl'].includes(hash.ts) ? hash.ts : 'm', // the device's text size
    go: hash.go ?? null,
    net: 'online', mode: 'app', tab: 'chats', stack: [],
    showStage: false, showList: true, collapsed: false,
    keyboard: false, generating: false, follow: true, loading: false, chatLoading: false,
    persona: 'sam', server: 'home', profile: 0, reasoning: 'Medium', temp: 0.9, preset: 0, speaker: 'auto',
    query: '', libQuery: '', libTag: '', search: null, failNext: false, sheet: null, supporter: false,
    connect: { step: 'address', outcome: 'ok', url: '' }, st: null, nextId: 100,
    // What the server reports: the active SillyTavern theme and its avatar and chat style.
    stTheme: ST_THEMES[hash.st] ? hash.st : 'darklite', stAvatar: null, stChat: null,
    settings: {
        look: 'st', themeMode: 'system', accent: 'st', own: 'bubble', avatars: false, stage: 'demand',
        quotes: true, follow: true, edgeBack: true, dragSwipe: true,
        notifyDone: true, notifyFail: true, notifyAway: true, icon: 0,
    },
};

export const form = () => DEVICES[state.device].form;
export const multi = () => form() === 'wide' || form() === 'xl';
export const route = () => state.stack.at(-1) ?? null;
export const currentChat = () => { const r = route(); return r?.name === 'chat' ? CHATS.find((c) => c.id === r.id) : null; };
export const persona = () => PERSONAS.find((p) => p.id === state.persona);
export const server = () => SERVERS.find((s) => s.id === state.server);
export const stLook = () => state.settings.look === 'st';
export const stTheme = () => ST_THEMES[state.stTheme];
export const avatarStyle = () => state.stAvatar ?? stTheme().avatar;
export const chatStyle = () => state.stChat ?? stTheme().chat;
export const theme = () => (stLook() ? 'dark' : state.settings.themeMode === 'system' ? state.system : state.settings.themeMode);
export const hero = () => !multi() && state.settings.stage === 'always';
export const listShown = () => multi() && (route()?.name !== 'chat' || state.showList);
