// SillyTavern for iOS: the companion adapter.
//
// The app injects this into the user's own SillyTavern page. It reads SillyTavern's state through the
// same APIs extensions use (getContext, events, slash commands, the server's endpoints) and answers the
// app's calls. SillyTavern stays the runtime: nothing here generates, formats, or stores chat data.
(() => {
    'use strict';
    if (window.STCompanion) return;

    const HANDLER = 'stCompanion';
    const PIN_KEY = 'companion.pinnedQuickReplies';
    /** SillyTavern APIs the app relies on; older servers lack them and get a clear message instead. */
    const REQUIRED = {
        context: ['chatInput', 'isGenerating', 'swipe', 'executeSlashCommandsWithOptions', 'getPresetManager', 'macros'],
        events: ['THEME_UPDATED', 'BACKGROUND_CHANGED', 'APP_READY'],
    };

    const post = (type, payload) => {
        try {
            window.webkit?.messageHandlers?.[HANDLER]?.postMessage(JSON.stringify({ type, payload }));
        } catch (error) {
            console.warn('[companion] post failed', error);
        }
    };

    const ctx = () => window.SillyTavern.getContext();
    const moduleUrl = (path) => new URL(path, document.baseURI).href;
    const load = (path) => import(moduleUrl(path));
    const toTime = (value) => {
        if (value === undefined || value === null || value === '') return null;
        const time = ctx().timestampToMoment(value)?.valueOf?.();
        return Number.isFinite(time) ? time : null;
    };
    const bool = (value) => value === true || value === 'true';
    const stripHtml = (html) => {
        // What is in a template stays inert. In an element of the page, the handlers in a message would run.
        const template = document.createElement('template');
        template.innerHTML = String(html ?? '');
        return (template.content.textContent ?? '').replace(/\s+/g, ' ').trim();
    };
    const quote = (text) => `"${String(text).replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;
    const slash = async (command) => {
        const result = await ctx().executeSlashCommandsWithOptions(command, { handleParserErrors: true, handleExecutionErrors: true });
        if (result?.isError) throw new Error(result.errorMessage || `${command.split(' ')[0]} failed`);
        return result?.pipe;
    };
    const debounce = (fn, ms) => {
        let timer;
        return (...args) => { clearTimeout(timer); timer = setTimeout(() => fn(...args), ms); };
    };

    // ---------- Projections ----------

    function themeSettings() {
        const p = ctx().powerUserSettings;
        const num = (v) => (v === undefined || v === null || v === '' ? null : Number(v));
        return {
            main_text_color: p.main_text_color, italics_text_color: p.italics_text_color,
            underline_text_color: p.underline_text_color, quote_text_color: p.quote_text_color,
            blur_tint_color: p.blur_tint_color, chat_tint_color: p.chat_tint_color,
            user_mes_blur_tint_color: p.user_mes_blur_tint_color, bot_mes_blur_tint_color: p.bot_mes_blur_tint_color,
            shadow_color: p.shadow_color, border_color: p.border_color,
            shadow_width: num(p.shadow_width), blur_strength: num(p.blur_strength),
            avatar_style: num(p.avatar_style), chat_display: num(p.chat_display),
            timestamps_enabled: !!p.timestamps_enabled, mesIDDisplay_enabled: !!p.mesIDDisplay_enabled, timer_enabled: !!p.timer_enabled,
        };
    }

    /** The visible background as an absolute URL, or null when there is none. */
    function backgroundUrl(cssValue) {
        const value = cssValue ?? getComputedStyle(document.getElementById('bg1') ?? document.body).backgroundImage;
        const match = /url\(["']?(.*?)["']?\)/.exec(String(value ?? ''));
        return match ? new URL(match[1], location.href).href : null;
    }

    async function personas() {
        // Without getPersonaStates (an older SillyTavern) the app only switches personas.
        const { user_avatar, getPersonaStates } = await load('scripts/personas.js');
        const p = ctx().powerUserSettings;
        const list = Object.entries(p.personas ?? {}).map(([avatar, name]) => {
            const states = getPersonaStates?.(avatar);
            return {
                avatar, name: String(name), note: stripHtml(p.persona_descriptions?.[avatar]?.description ?? '').slice(0, 120) || null,
                isDefault: !!states?.default, inChat: !!states?.locked.chat, withSubject: !!states?.locked.character,
            };
        });
        return { current: list.some((x) => x.avatar === user_avatar) ? user_avatar : null, list, canLock: !!getPersonaStates, asks: !!p.persona_allow_multi_connections };
    }

    async function snapshot() {
        const c = ctx();
        const tagName = new Map(c.tags.map((t) => [t.id, t.name]));
        let version = null;
        try {
            version = (await (await fetch(moduleUrl('version'))).json())?.pkgVersion ?? null;
        } catch { /* unknown */ }
        return {
            version,
            userHandle: null,
            personas: await personas(),
            theme: themeSettings(),
            background: backgroundUrl(),
            // SillyTavern's own "Auto-scroll chat": follow a streaming reply; scrolling up pauses it.
            autoScroll: c.powerUserSettings?.auto_scroll_chat_to_bottom !== false,
            characters: c.characters.map((ch) => ({
                avatar: ch.avatar,
                name: ch.name,
                fav: bool(ch.fav) || bool(ch.data?.extensions?.fav),
                tags: (c.tagMap[ch.avatar] ?? []).map((id) => tagName.get(id)).filter(Boolean),
                creatorNotes: ch.data?.creator_notes || ch.creatorcomment || null,
                description: ch.shallow ? null : (ch.description || null),
                chat: ch.chat || null,
                dateLastChat: Number(ch.date_last_chat) || null,
                greetings: 1 + (ch.data?.alternate_greetings?.length ?? 0),
            })),
            groups: c.groups.map((g) => ({
                id: String(g.id), name: g.name, members: g.members ?? [], fav: bool(g.fav),
                chatId: g.chat_id ?? null, chats: g.chats ?? [], dateLastChat: Number(g.date_last_chat) || null,
            })),
            tags: c.tags.map((t) => ({ id: String(t.id), name: t.name })),
        };
    }

    function chatState() {
        const c = ctx();
        document.body.classList.toggle('st-companion-group', !!c.groupId);
        const chat = c.chat ?? [];
        const lastIndex = chat.length - 1;
        const last = chat[lastIndex];
        const group = c.groupId ? c.groups.find((g) => g.id == c.groupId) : null;
        return {
            chatId: c.getCurrentChatId() ?? null,
            characterAvatar: c.groupId ? null : (c.characters[c.characterId]?.avatar ?? null),
            groupId: c.groupId ? String(c.groupId) : null,
            name: c.getCurrentChatId() ?? null,
            generating: !!c.isGenerating(),
            messageCount: chat.length,
            last: last ? {
                index: lastIndex,
                isUser: !!last.is_user,
                swipeId: Number(last.swipe_id ?? 0),
                swipeCount: Array.isArray(last.swipes) ? last.swipes.length : 1,
                isGreeting: lastIndex === 0 && !last.is_user,
            } : null,
            groupMembers: group?.members ?? [],
            attachments: pendingAttachments(),
            expressions: currentExpressions(),
            replyMissing: !!last?.is_user || isEmptyReply(last),
            replyFailed: !!failure,
        };
    }

    // ---------- Expression sprites ----------

    /**
     * The sprite each character in the open chat shows, by name, as Character Expressions reports it.
     * Kept per chat: the extension reports the new chat's sprites from its own CHAT_CHANGED listener,
     * which may run before or after ours, so a reset on CHAT_CHANGED would race it.
     */
    let expressions = { chatId: null, byName: {} };

    const currentExpressions = () => (expressions.chatId === (ctx().getCurrentChatId() ?? null) ? Object.values(expressions.byName) : []);

    function onExpressionUpdated({ name, expression, imageSrc }) {
        const chatId = ctx().getCurrentChatId() ?? null;
        if (expressions.chatId !== chatId) expressions = { chatId, byName: {} };
        if (imageSrc) expressions.byName[name] = { name, expression, imageSrc };
        else delete expressions.byName[name];
    }

    // ---------- Which chat a call is for ----------

    /** Chat switches asked for by the app that are still running. Until they finish, no chat is settled. */
    let switching = 0;
    let lastSwitch = Promise.resolve();
    /** The chat that is opening last, until another switch is asked for or it is open. */
    let opening = null;

    /** Runs one chat switch at a time, so quick taps end on the chat tapped last, and answers with the chat it ended on. */
    function switchChat(change) {
        switching++;
        opening = null;
        // Going to another chat ends an open persona question, or this would wait behind it.
        if (personaAsk) settlePersonaAsk(null);
        const run = lastSwitch.then(change).finally(() => { switching--; });
        lastSwitch = run.catch(() => {});
        return run.then(chatState);
    }

    function activeThread() {
        const c = ctx();
        return {
            avatar: c.groupId ? null : (c.characters[c.characterId]?.avatar ?? null),
            groupId: c.groupId ? String(c.groupId) : null,
            chatId: c.getCurrentChatId() ?? null,
        };
    }

    /**
     * Calls that act on the open chat name the chat they were made for. The app's screen and this page can
     * disagree for a moment, and a message must never land in the chat that happens to be open instead.
     */
    function requireThread({ avatar = null, groupId = null, chatId = null }) {
        const active = activeThread();
        if (switching > 0 || active.avatar !== avatar || active.groupId !== groupId || active.chatId !== chatId) {
            throw new Error('SillyTavern has a different chat open now, so nothing was changed.');
        }
    }

    // ---------- Attachments and sending ----------

    const pendingAttachments = () => ctx().chatInput.getFiles().map((file) => ({ name: file.name, size: file.size }));

    /** Files picked in the app arrive as base64 and join SillyTavern's own send form, like a paste or drop. */
    const toFiles = (files) => (files ?? []).map(({ name, type, base64 }) => {
        const binary = atob(base64);
        const bytes = new Uint8Array(binary.length);
        for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
        return new File([bytes], name, { type: type || 'application/octet-stream' });
    });

    async function attachFiles({ files }) {
        await ctx().chatInput.attachFiles(toFiles(files));
        return pendingAttachments();
    }

    /** Imports character card files and says who came out of it. SillyTavern reports files it can't read itself. */
    async function importCards({ files }) {
        const cards = ctx().characterCards;
        if (!cards?.import) throw new Error('This SillyTavern is too old to open cards from the app. Import them in full SillyTavern.');
        return await cards.import(toFiles(files));
    }

    /**
     * Sends like SillyTavern's send button. In a group, `speaker` (an avatar) answers instead of the reply order.
     * Answers once SillyTavern has taken the text, which it shows by emptying its chat box, and fails if it
     * leaves the text there. The reply streams on after that.
     */
    // SillyTavern has one chat box; Quick Replies, commands and extensions read and write it. The app keeps a draft
    // for each chat. While a chat is open, the box and that chat's draft are the same text.

    const chatBox = () => document.getElementById('send_textarea');
    /** The text in the box as the app last heard of it. */
    let sharedDraft = '';
    /** A message is on its way. The box is SillyTavern's until it has taken the text. */
    let sendingDraft = false;
    /** What the user typed, while a reply is written that must not take it along. The box is empty until then. */
    let heldDraft = null;

    /** The app's draft goes into SillyTavern's chat box. */
    function setDraft({ text }) {
        if (sendingDraft || !isCompanion()) return;
        sharedDraft = text;
        if (heldDraft !== null) heldDraft = text;
        else if (chatBox().value !== text) chatBox().value = text;
    }

    /** Tells the app what SillyTavern, a Quick Reply or an extension made of the chat box. */
    function reportDraft({ replace = false } = {}) {
        const text = chatBox().value;
        if (sendingDraft || heldDraft !== null || (!replace && text === sharedDraft)) return;
        const { characterAvatar, groupId, chatId } = chatState();
        // Without `was`, the text replaces the app's draft whatever that says.
        post('draft', { characterAvatar, groupId, chatId, text, was: replace ? null : sharedDraft });
        sharedDraft = text;
    }

    /** Writes a reply with an empty chat box, as SillyTavern sends what is in it, and puts the draft back after. */
    async function withoutDraft(write) {
        heldDraft = chatBox().value;
        chatBox().value = '';
        try {
            await write();
        } finally {
            const draft = heldDraft;
            heldDraft = null;
            // Nothing is held any more if the user sent a message since. An extension may have left its own text.
            if (draft && !chatBox().value) chatBox().value = draft;
            reportDraft();
        }
    }

    async function runQuickReply({ set, id }) {
        try {
            await window.quickReplyApi.executeQuickReply(set, Number(id));
        } finally {
            // Quick Replies write to the box without an event, also when they are meant not to send.
            if (isCompanion()) reportDraft();
        }
    }

    /** How often writing was stopped. */
    let stops = 0;

    async function send({ text, speaker }) {
        const c = ctx();
        if (c.isGenerating()) throw new Error('SillyTavern is still writing. Send again when it is done.');
        const box = chatBox();
        const index = speaker && c.groupId ? c.characters.findIndex((ch) => ch.avatar === speaker) : -1;
        // Without text there is nothing to lose: the send goes out with its files or asks for a reply.
        let taken = !text;
        let check;
        // A command empties the box within the call to send, so this listens before it.
        const emptied = new Promise((resolve) => {
            check = () => {
                if (box.value) return;
                taken = true;
                // What a command puts into the box from here on is for the app.
                sharedDraft = '';
                sendingDraft = false;
                resolve();
            };
        });
        sendingDraft = true;
        heldDraft = null;
        if (text) box.addEventListener('input', check);
        let sending;
        try {
            sending = c.chatInput.send(text, index >= 0 ? { forceChId: index } : {});
            if (text) await Promise.race([emptied, sending]);
        } finally {
            box.removeEventListener('input', check);
            taken ||= !box.value;
            sendingDraft = false;
            sharedDraft = taken ? '' : text;
            // A command may have left its own text in the box by now.
            if (taken) reportDraft();
        }
        if (!taken) {
            throw new Error(ctx().onlineStatus === 'no_connection'
                ? 'SillyTavern has no connection to an AI. Connect one in full SillyTavern, then send again.'
                : 'SillyTavern didn\'t take the message. It is still here to send again.');
        }
        const stopsBefore = stops;
        sending.catch(async (error) => {
            // The end of the chat says it if the reply failed, see onGenerationFailed. A reply the user stopped ends with an error too.
            await new Promise((resolve) => setTimeout(resolve, 100));
            if (!failure && stops === stopsBefore) post('notice', { text: String(error?.message ?? error) });
        });
    }

    async function postJSON(path, body) {
        const response = await fetch(moduleUrl(path.replace(/^\//, '')), {
            method: 'POST', headers: ctx().getRequestHeaders(), body: JSON.stringify(body ?? {}),
        });
        if (!response.ok) throw new Error(`SillyTavern answered ${response.status} for ${path}`);
        // Some endpoints answer plain "OK" instead of JSON.
        const text = await response.text();
        try {
            return text ? JSON.parse(text) : null;
        } catch {
            return text;
        }
    }

    const chatRow = (info) => ({
        fileName: String(info.file_name ?? '').replace(/\.jsonl$/, ''),
        messageCount: Number(info.chat_items ?? info.message_count ?? 0),
        lastMessage: stripHtml(info.mes ?? info.preview_message ?? ''),
        lastDate: toTime(info.last_mes),
        isBranch: !!info.chat_metadata?.main_chat,
    });

    async function recentChats() {
        const rows = await postJSON('/api/chats/recent', { max: 200 });
        const latest = new Map();
        for (const info of rows ?? []) {
            const key = info.group ? `g:${info.group}` : info.avatar ? `c:${info.avatar}` : null;
            if (!key) continue;
            const row = {
                ...chatRow(info),
                chatName: String(info.file_name ?? '').replace(/\.jsonl$/, ''),
                characterAvatar: info.group ? null : info.avatar,
                groupId: info.group ? String(info.group) : null,
                lastSpeaker: null,
                lastIsUser: false,
            };
            const known = latest.get(key);
            if (!known || (row.lastDate ?? 0) > (known.lastDate ?? 0)) latest.set(key, row);
        }
        return [...latest.values()].sort((a, b) => (b.lastDate ?? 0) - (a.lastDate ?? 0));
    }

    /**
     * The chats whose messages contain the query, latest first, with the passage that matched. SillyTavern
     * also finds chats by file name; those show their last message.
     */
    async function searchChats({ query }) {
        const rows = await postJSON('/api/chats/search', { query, all: true, max: 50 });
        return (rows ?? []).filter((info) => info.avatar || info.group).map((info) => {
            const row = chatRow(info);
            return {
                fileName: row.fileName,
                characterAvatar: info.group ? null : info.avatar,
                groupId: info.group ? String(info.group) : null,
                passage: stripHtml(info.match_message ?? info.preview_message ?? ''),
                lastDate: row.lastDate,
            };
        });
    }

    async function characterChats({ avatar }) {
        const rows = await postJSON('/api/characters/chats', { avatar_url: avatar, metadata: true });
        if (!Array.isArray(rows)) return [];
        return rows.map(chatRow).sort((a, b) => (b.lastDate ?? 0) - (a.lastDate ?? 0));
    }

    /** Whether the server answers the page right now. A page that is gone fails the call itself instead. */
    async function ping() {
        try {
            const response = await fetch(moduleUrl('version'), { cache: 'no-store', signal: AbortSignal.timeout(8000) });
            return { reachable: response.ok };
        } catch {
            return { reachable: false };
        }
    }

    /** How many expression sprites a character has, and whether Character Expressions will show them. */
    async function sprites({ name }) {
        const response = await fetch(moduleUrl(`api/sprites/get?name=${encodeURIComponent(name)}`), { headers: ctx().getRequestHeaders() });
        const rows = response.ok ? await response.json() : [];
        const disabled = ctx().extensionSettings?.disabledExtensions ?? [];
        return { count: Array.isArray(rows) ? rows.length : 0, enabled: !disabled.includes('expressions') };
    }

    async function groupChats({ id }) {
        const group = ctx().groups.find((g) => String(g.id) === String(id));
        if (!group) return [];
        const rows = await Promise.all((group.chats ?? []).map((chatId) => postJSON('/api/chats/group/info', { id: chatId }).catch(() => null)));
        return rows.filter(Boolean).map(chatRow).sort((a, b) => (b.lastDate ?? 0) - (a.lastDate ?? 0));
    }

    // ---------- Quick Replies ----------

    function pinned() {
        try {
            return new Set(JSON.parse(ctx().accountStorage.getItem(PIN_KEY) ?? '[]'));
        } catch {
            return new Set();
        }
    }

    function replyKey(setName, id) {
        return `${setName}::${id}`;
    }

    function projectSet(set, scope, pins, depth = 0) {
        return {
            name: set.name,
            scope,
            replies: (set.qrList ?? []).filter((qr) => !qr.isHidden).map((qr) => ({
                setName: set.name,
                id: Number(qr.id),
                label: qr.label || qr.title || '',
                title: qr.title || null,
                icon: qr.icon || null,
                pinned: pins.has(replyKey(set.name, qr.id)),
                children: depth < 2 && qr.contextList?.length
                    ? qr.contextList.filter((link) => link.set).map((link) => projectSet(link.set, 'menu', pins, depth + 1))
                    : null,
            })),
        };
    }

    function quickReplies() {
        const api = window.quickReplyApi;
        if (!api?.settings?.isEnabled) return [];
        const pins = pinned();
        const scopes = [
            ['global', api.settings.config],
            ['chat', api.settings.chatConfig],
            ['character', api.settings.charConfig],
        ];
        const seen = new Set();
        const sets = [];
        for (const [scope, config] of scopes) {
            for (const link of config?.setList ?? []) {
                if (!link.isVisible || !link.set || seen.has(link.set.name)) continue;
                seen.add(link.set.name);
                sets.push(projectSet(link.set, scope, pins));
            }
        }
        return sets;
    }

    function setQuickReplyPinned({ set, id, pinned: on }) {
        const pins = pinned();
        const key = replyKey(set, id);
        if (on) pins.add(key); else pins.delete(key);
        ctx().accountStorage.setItem(PIN_KEY, JSON.stringify([...pins]));
    }

    // ---------- Autocomplete ----------

    function commands() {
        const all = new Set(Object.values(ctx().SlashCommandParser.commands));
        return [...all].map((cmd) => ({
            name: cmd.name, aliases: cmd.aliases ?? [], help: stripHtml(cmd.helpString).slice(0, 160),
        })).sort((a, b) => a.name.localeCompare(b.name));
    }

    function macros() {
        return ctx().macros.registry.getAllMacros({ excludeHiddenAliases: true }).map((m) => ({
            name: m.name, help: stripHtml(m.description ?? '').slice(0, 160),
        })).sort((a, b) => a.name.localeCompare(b.name));
    }

    // ---------- Model and sampler ----------

    const REASONING = ['auto', 'min', 'low', 'medium', 'high', 'max'];

    function aiConfig() {
        const c = ctx();
        const manager = c.extensionSettings.connectionManager ?? {};
        const presetManager = c.getPresetManager();
        const isChat = c.mainApi === 'openai';
        return {
            profiles: (manager.profiles ?? []).map((p) => ({
                id: p.id, name: p.name, detail: [p.api, p.model].filter(Boolean).join(' · ') || null,
            })),
            selectedProfile: manager.selectedProfile ?? null,
            presets: presetManager ? presetManager.getAllPresets() : [],
            selectedPreset: presetManager?.getSelectedPresetName() ?? null,
            reasoningEffort: isChat ? (c.chatCompletionSettings.reasoning_effort ?? null) : null,
            reasoningOptions: isChat ? REASONING : [],
            temperature: Number(isChat ? c.chatCompletionSettings.temp_openai : c.textCompletionSettings.temp) || null,
        };
    }

    // The sampler controls have no setter API yet, so these go through SillyTavern's own inputs, which
    // apply and save the value exactly as a change in the settings panel would.
    function setControl(selector, value) {
        const element = document.querySelector(selector);
        if (!element) throw new Error('This setting is not available for the current API.');
        element.value = String(value);
        element.dispatchEvent(new Event('input', { bubbles: true }));
        element.dispatchEvent(new Event('change', { bubbles: true }));
    }

    // ---------- Actions ----------

    /**
     * Opens a chat. A tap and the screen it leads to can both ask for the same one: the second joins the first,
     * as a switch of its own would end the persona question the first is waiting on.
     */
    function openChat(args) {
        const { avatar = null, groupId = null, chat = null, message = null } = args;
        // The screen it leads to asks as well, and knows nothing of the message.
        const isSame = landing && landing.avatar === avatar && landing.groupId === groupId && (!chat || landing.chat === chat);
        if (message !== null) landing = { avatar, groupId, chat, message };
        else if (!isSame) landing = null;
        if (opening && opening.avatar === avatar && opening.groupId === groupId && (!chat || opening.chat === chat)) return opening.done;
        const done = switchChat(() => selectChat(args));
        const mine = opening = { avatar, groupId, chat, done };
        const finish = () => { if (opening === mine) opening = null; };
        done.then(finish, finish);
        return done;
    }
    function newChat(args) {
        landing = null;
        return switchChat(() => startChat(args));
    }

    async function selectChat({ avatar = null, groupId = null, chat = null }) {
        const isThere = () => {
            const active = activeThread();
            return active.avatar === avatar && active.groupId === groupId && (!chat || active.chatId === chat);
        };
        await closePanels();
        if (isThere()) return void land();
        if (!groupId && !ctx().characters.some((ch) => ch.avatar === avatar)) throw new Error('That character is no longer on the server.');
        // SillyTavern doesn't switch away from a chat it is writing in.
        if (ctx().isGenerating()) throw new Error('SillyTavern is still writing in the open chat. Wait for it or stop it, then open this one.');
        if (groupId) {
            // openGroupChat only switches chats within the selected group, so select the group first.
            if (activeThread().groupId !== groupId) {
                const { openGroupById } = await load('scripts/group-chats.js');
                await openGroupById(groupId);
            }
            if (chat && !isThere()) await ctx().openGroupChat(groupId, chat);
        } else {
            if (activeThread().avatar !== avatar) {
                await ctx().selectCharacterById(ctx().characters.findIndex((ch) => ch.avatar === avatar), { switchMenu: false });
            }
            if (chat && !isThere()) await ctx().openCharacterChat(chat);
        }
        if (!isThere()) throw new Error('SillyTavern didn\'t open that chat. It may still be saving the last one.');
    }

    /** A new chat with this character or group, which is selected first if another one is open. */
    async function startChat({ avatar = null, groupId = null, greeting }) {
        await closePanels();
        const active = activeThread();
        if (active.avatar !== avatar || active.groupId !== groupId) await selectChat({ avatar, groupId });
        if (ctx().isGenerating()) throw new Error('SillyTavern is still writing. Wait for it or stop it, then start a new chat.');
        const { doNewChat } = await load('script.js');
        await doNewChat({ deleteCurrentChat: false });
        // Alternate greetings are the opener's swipes; start on the chosen one.
        if (Number(greeting) > 0 && ctx().chat.length === 1) {
            await ctx().swipe.to(null, 'right', { message: ctx().chat[0], forceSwipeId: Number(greeting) });
        }
    }

    /** A new reply for the last message: SillyTavern's own overswipe past the last swipe. */
    async function newSwipe() {
        const chat = ctx().chat;
        const last = chat[chat.length - 1];
        if (!last || last.is_user) throw new Error('There is no reply to swipe.');
        landing = null;
        await ctx().swipe.to(null, 'right', { message: last, forceSwipeId: last.swipes?.length ?? 1 });
    }

    // ---------- Replies that failed ----------

    /** Why the open chat's last reply failed, until something newer happens: { chatId, count, type, member, text } */
    let failure = null;
    /** The group member whose turn it is, by avatar. */
    let draftedMember = null;

    function onGenerationFailed({ type, message }) {
        // Nobody waits for a reply in the chat here.
        if (type === 'quiet' || type === 'impersonate') return;
        const c = ctx();
        const text = String(message ?? '').trim();
        failure = { chatId: c.getCurrentChatId() ?? null, count: c.chat.length, type, member: c.groupId ? draftedMember : null, text };
        // The card below says it for as long as it matters, so SillyTavern's own short message can go.
        if (text && isCompanion()) {
            document.querySelectorAll('#toast-container > .toast-error').forEach((toast) => { if (toast.textContent.includes(text)) toast.remove(); });
        }
    }

    /** What SillyTavern leaves of a streamed reply that failed or was stopped before its first word. */
    const isEmptyReply = (message) => !!message && !message.is_user && !message.is_system && ['', '...'].includes(message.mes.trim())
        && !message.extra?.reasoning && !message.extra?.media?.length && !(message.swipes?.length > 1);

    /** Says at the end of the chat that the reply failed, why, and offers another try. */
    function showFailure() {
        const chat = document.getElementById('chat');
        const c = ctx();
        if (failure && (failure.chatId !== (c.getCurrentChatId() ?? null) || failure.count !== c.chat.length)) failure = null;
        const shown = chat.querySelector(':scope > .st-companion-error');
        if (!failure) {
            if (shown) keepReadingPosition(() => shown.remove());
            return;
        }
        if (shown?.failure === failure && shown === chat.lastElementChild) return;
        const last = c.chat.at(-1);
        const card = document.createElement('div');
        card.failure = failure;
        card.className = 'st-companion-error';
        card.setAttribute('role', 'alert');
        card.innerHTML = '<i class="fa-solid fa-triangle-exclamation" aria-hidden="true"></i><div><b></b><span></span></div><button type="button">Try again</button>';
        card.querySelector('b').textContent = !last || last.is_user || isEmptyReply(last) ? 'No reply came back' : 'The reply failed';
        card.querySelector('span').textContent = failure.text;
        card.querySelector('button').addEventListener('click', () => getReply().catch((error) => post('notice', { text: String(error?.message ?? error) })));
        keepReadingPosition(() => {
            shown?.remove();
            chat.append(card);
        });
    }

    /**
     * Asks for the reply that is missing: the chat ends with the user's message, or the last try failed. In a group,
     * `speaker` (an avatar) answers, or else whoever failed to. Like SillyTavern's /trigger, but the draft stays.
     */
    async function getReply({ speaker = null } = {}) {
        const c = ctx();
        if (c.isGenerating()) throw new Error('SillyTavern is still writing.');
        if (c.onlineStatus === 'no_connection') throw new Error('SillyTavern has no connection to an AI. Connect one in full SillyTavern, then try again.');
        const last = c.chat.at(-1);
        const member = speaker ?? failure?.member;
        const isReply = !!last && !last.is_user && !last.is_system && last.extra?.type !== 'narrator'
            && (!c.groupId || !member || last.original_avatar === member);
        if (failure?.type === 'continue' && isReply) {
            return void withoutDraft(() => c.generate('continue', { automatic_trigger: true })).catch(logFailure);
        }
        if (isEmptyReply(last)) await c.deleteLastMessage();
        else if (isReply) return void newSwipe().catch(logFailure);

        if (!c.groupId) return void withoutDraft(() => c.generate('normal', { automatic_trigger: true })).catch(logFailure);
        const [{ generateGroupWrapper }, { setExternalAbortController }] = await Promise.all([load('scripts/group-chats.js'), load('script.js')]);
        const abortController = new AbortController();
        setExternalAbortController(abortController);
        const index = c.characters.findIndex((ch) => ch.avatar === member);
        withoutDraft(() => generateGroupWrapper(true, 'normal', { signal: abortController.signal, ...(index >= 0 ? { force_chid: index } : {}) })).catch(logFailure);
    }

    // SillyTavern shows its errors itself, and GENERATION_FAILED brings them here.
    const logFailure = (error) => console.warn('[companion] the reply failed', error);

    /** Keeps the transcript's text clear of the native header and bottom band floating over it. */
    function setInsets({ top, bottom }) {
        keepReadingPosition(() => {
            document.documentElement.style.setProperty('--st-companion-top', `${Number(top) || 0}px`);
            document.documentElement.style.setProperty('--st-companion-bottom', `${Number(bottom) || 0}px`);
        });
    }

    /** Where the user is in the chat, as of the last scroll. Once the chat's size has changed it can't be read any more. */
    let lastPlace = null;
    /** Without a width, the chat is thousands of screens long and scrolls anywhere. */
    let hadNoWidth = false;

    /**
     * Where to begin in a chat opened from a notification or with something new in it: the first message from this
     * index on that the user didn't write. It may come only after the chat is open, when SillyTavern fetches it.
     */
    let landing = null;

    const transcript = () => document.getElementById('chat');

    /** Where the part of the chat begins that the native header doesn't cover. */
    const visibleTop = () => transcript().getBoundingClientRect().top
        + (isCompanion() ? parseFloat(document.documentElement.style.getPropertyValue('--st-companion-top')) || 0 : 0);

    /** The end of the chat, or the paragraph and the message under the header and how much of them has scrolled past it. */
    function readPlace() {
        const chat = transcript();
        const size = [chat.clientWidth, chat.clientHeight];
        if (chat.scrollHeight - chat.scrollTop - chat.clientHeight < 40) return { size, atEnd: true, marks: [] };
        const top = visibleTop();
        const firstVisible = (elements) => [...elements].find((element) => element.getBoundingClientRect().bottom > top);
        const message = firstVisible(chat.querySelectorAll('.mes'));
        const paragraph = message && firstVisible(message.querySelectorAll('.mes_text > *'));
        const marks = [paragraph, message].filter(Boolean).map((element) => {
            const box = element.getBoundingClientRect();
            return { element, past: top - box.top, height: box.height };
        });
        return { size, atEnd: false, marks };
    }

    /** Between scrolls the chat can still grow, or another one opens, so it is read anew unless its size has changed. */
    function notePlace() {
        const { clientWidth, clientHeight } = transcript();
        if (lastPlace && !clientWidth) {
            hadNoWidth = true;
        } else if (hadNoWidth) {
            hadNoWidth = false;
            returnTo(lastPlace);
        } else if (!lastPlace || (lastPlace.size[0] === clientWidth && lastPlace.size[1] === clientHeight)) {
            lastPlace = readPlace();
        }
        return lastPlace;
    }

    function returnTo(place) {
        const chat = transcript();
        if (place.atEnd) return void (chat.scrollTop = chat.scrollHeight);
        // SillyTavern may have drawn the message again since.
        const mark = place.marks.find(({ element }) => element.getClientRects().length);
        if (!mark) return;
        const box = mark.element.getBoundingClientRect();
        // At another width or text size the same words are as far into the paragraph in proportion.
        const past = mark.past > 0 ? mark.past * box.height / mark.height : mark.past;
        chat.scrollTop += box.top + past - visibleTop();
    }

    /**
     * Changes the page's layout without moving what is being read: the end of the chat stays in view if it
     * was, and otherwise what is right under the header stays there.
     */
    function keepReadingPosition(change) {
        const chat = transcript();
        if (!chat) return void change();
        const place = notePlace();
        const height = chat.offsetHeight;
        change();
        returnTo(place);
        if (chat.offsetHeight === height) return;
        // SillyTavern moves the chat by any change of its height, in a resize observer that runs before the
        // next frame. Observers run in the order they were made, so this one has the last word in that frame.
        const observer = new ResizeObserver(() => {
            observer.disconnect();
            returnTo(place);
        });
        observer.observe(chat);
    }

    /** Shows where the message to begin with starts, or the end of the chat if it fits from there. */
    function land() {
        const active = activeThread();
        if (!landing || active.avatar !== landing.avatar || active.groupId !== landing.groupId || active.chatId !== landing.chat) return;
        const chat = ctx().chat;
        const index = chat.findIndex((message, i) => i >= landing.message && !message.is_user);
        const message = chat[index];
        // It is still being written, or it has been shown and nothing has changed since.
        if (!message || message.mes === landing.shown) return;
        if (ctx().isGenerating() && index === chat.length - 1) return;
        const element = transcript().querySelector(`.mes[mesid="${index}"]`);
        if (!element?.getClientRects().length) return;
        landing.shown = message.mes;
        transcript().scrollTop += element.getBoundingClientRect().top - visibleTop();
        lastPlace = readPlace();
    }

    /**
     * Turning the device or resizing the window breaks every line anew. What was being read is still there after that.
     * iOS turns the page in steps: the width changes, for a moment there is none, and then the height changes. By
     * the height SillyTavern scrolls the chat itself, which must not pass for the user's scrolling.
     */
    function keepPlaceWhenSizeChanges() {
        notePlace();
        transcript().addEventListener('scroll', notePlace, { passive: true });
        // From the first touch on, the user decides where to read.
        for (const type of ['touchstart', 'wheel']) transcript().addEventListener(type, () => { landing = null; }, { passive: true });
        // Made after SillyTavern's own observer, so it has the last word here too.
        new ResizeObserver(() => {
            const { clientWidth, clientHeight } = transcript();
            if (!clientWidth) return void (hadNoWidth = true);
            // In full SillyTavern its own way applies when only the height changes, as by a longer message being typed.
            if (isCompanion() || hadNoWidth || lastPlace.size[0] !== clientWidth) returnTo(lastPlace);
            hadNoWidth = false;
            lastPlace = readPlace();
        }).observe(transcript());
    }

    // ---------- Messages ----------

    /**
     * Messages the app has a menu or an undo open for. The app refers to them by number rather than by index:
     * indexes shift when another message is deleted, so an action looks its own message up again when it runs.
     */
    const held = new Map();
    let lastRef = 0;

    function holdMessage(message) {
        const ref = ++lastRef;
        held.set(ref, { message, text: message.mes, chatId: ctx().getCurrentChatId() });
        if (held.size > 8) held.delete(held.keys().next().value);
        return ref;
    }

    function indexOfHeld(ref) {
        const entry = held.get(ref);
        const index = entry && entry.chatId === ctx().getCurrentChatId() ? ctx().chat.indexOf(entry.message) : -1;
        if (index < 0) throw new Error('That message is no longer in the open chat.');
        return index;
    }

    /** Hides a message while the app offers undo; the delete itself runs only once undo expires. */
    function startDelete({ ref }) {
        document.querySelector(`#chat .mes[mesid="${indexOfHeld(ref)}"]`)?.classList.add('st-companion-pending-delete');
    }

    function cancelDelete() {
        document.querySelectorAll('#chat .st-companion-pending-delete').forEach((mes) => mes.classList.remove('st-companion-pending-delete'));
    }

    /** Deletes the message undo was offered for, and only that one: if it is gone or was changed, it shows again instead. */
    async function finishDelete({ ref }) {
        cancelDelete();
        const index = indexOfHeld(ref);
        if (ctx().chat[index].mes !== held.get(ref).text) throw new Error('The message changed in the meantime, so it wasn\'t deleted.');
        await ctx().deleteMessage(index, undefined, false);
    }

    async function messageAction({ action, ref }) {
        const index = indexOfHeld(ref);
        switch (action) {
            case 'branch': return void await slash(`/branch-create ${index}`);
            case 'checkpoint': return void await slash(`/checkpoint-create mesId=${index}`);
            case 'hide': return void await slash(`/hide ${index}`);
            case 'unhide': return void await slash(`/unhide ${index}`);
            case 'openInSillyTavern':
                setPresentation({ mode: 'full' });
                // Once the reading position is settled in the new layout, show the message itself.
                await new Promise((resolve) => setTimeout(resolve, 50));
                document.querySelector(`#chat .mes[mesid="${index}"]`)?.scrollIntoView({ block: 'center' });
                return;
            default: throw new Error(`Unknown message action ${action}`);
        }
    }

    function editMessage({ ref }) {
        // SillyTavern edits messages in place; its own editor opens right in this transcript.
        const button = document.querySelector(`#chat .mes[mesid="${indexOfHeld(ref)}"] .mes_edit`);
        if (!button) throw new Error('That message isn\'t loaded in the chat.');
        button.click();
    }

    async function setFavourite({ avatar, fav }) {
        await postJSON('/api/characters/merge-attributes', { avatar, fav, data: { extensions: { fav } } });
        await ctx().getCharacters();
    }

    async function setPersona({ avatar }) {
        const { setUserAvatar } = await load('scripts/personas.js');
        await setUserAvatar(avatar, { toastPersonaNameChange: false });
    }

    /** Locks the persona in use to the open chat, its character or group, or as the default; or unlocks it. */
    async function setPersonaLock({ avatar, type, on }) {
        const module = await load('scripts/personas.js');
        if (module.user_avatar !== avatar) throw new Error('SillyTavern uses a different persona now, so nothing was changed.');
        await module.setPersonaLockState(on, type);
    }

    // Several personas are connected to the chat that opens. SillyTavern waits for an answer before it picks one.
    let personaAsk = null;

    const postPersonaAsk = () => post('personaAsk', { ask: personaAsk?.ask ?? null });

    function settlePersonaAsk(answer) {
        const asked = personaAsk;
        personaAsk = null;
        asked?.resolve(answer);
        postPersonaAsk();
    }

    async function onPersonaSelectionRequested(request) {
        // Full SillyTavern asks with its own popup.
        if (document.body.classList.contains('st-companion-full')) return;
        if (personaAsk) settlePersonaAsk(null);
        // Another chat is already waiting to open.
        if (switching > 1) {
            request.selected = null;
            return;
        }
        const chatId = ctx().getCurrentChatId();
        const { type, id } = request.connection ?? {};
        const answer = await new Promise((resolve) => {
            const ask = { personas: request.personas, avatar: type === 'character' ? id : null, groupId: type === 'group' ? String(id) : null };
            personaAsk = { ask, chatId, resolve };
            postPersonaAsk();
        });
        if (answer === undefined) return;
        request.selected = answer?.avatar ?? null;
        if (answer?.avatar && answer.remember && ctx().getCurrentChatId() === chatId) {
            await setPersona({ avatar: answer.avatar });
            await setPersonaLock({ avatar: answer.avatar, type: 'chat', on: true });
        }
    }

    /** The app's answer: one of the personas, or none of them. */
    function answerPersona({ avatar = null, remember = false }) {
        if (avatar && !personaAsk?.ask.personas.includes(avatar)) throw new Error('SillyTavern isn\'t asking for a persona any more.');
        if (personaAsk) settlePersonaAsk({ avatar, remember });
    }

    async function setConnectionProfile({ id }) {
        const profile = (ctx().extensionSettings.connectionManager?.profiles ?? []).find((p) => p.id === id);
        if (!profile) throw new Error('That connection profile no longer exists.');
        await slash(`/profile await=true ${quote(profile.name)}`);
    }

    function setPreset({ name }) {
        const manager = ctx().getPresetManager();
        const value = manager?.findPreset(name);
        if (value === undefined || value === null) throw new Error('That preset no longer exists.');
        manager.selectPreset(value);
    }

    async function renameChat({ name }) {
        const current = ctx().getCurrentChatId();
        if (!current) throw new Error('No chat is open.');
        await ctx().renameChat(current, name);
        return chatState();
    }

    async function deleteChat({ avatar, groupId, chat }) {
        if (groupId) {
            const { deleteGroupChatByName } = await load('scripts/group-chats.js');
            await deleteGroupChatByName(groupId, chat);
            return;
        }
        const index = ctx().characters.findIndex((ch) => ch.avatar === avatar);
        const { deleteCharacterChatByName } = await load('script.js');
        await deleteCharacterChatByName(String(index), chat);
    }

    // ---------- Presentation ----------

    const PANELS = {
        'AI Response Configuration': '#leftNavDrawerIcon',
        'World Info': '#WIDrawerIcon',
        'User Settings': '#user-settings-button .drawer-toggle',
        'Extensions': '#extensions-settings-button .drawer-toggle',
        'Quick Reply': '#extensions-settings-button .drawer-toggle',
        'Persona Management': '#persona-management-button .drawer-toggle',
        'Character Management': '#rightNavDrawerIcon',
        'Character editor': '#rightNavDrawerIcon',
        'Group editor': '#rightNavDrawerIcon',
        'Backgrounds': '#backgrounds-button .drawer-toggle',
        'Author’s Note': '#option_toggle_AN',
    };

    let options = {};

    function setPresentation({ mode, panel, options: next }) {
        if (next) options = next;
        const companion = mode !== 'full';
        const wasFull = document.body.classList.contains('st-companion-full');
        // Full SillyTavern takes over an open question with its own popup.
        if (!companion && personaAsk) settlePersonaAsk(undefined);
        keepReadingPosition(() => {
            if (options.textSize > 0) document.documentElement.style.setProperty('--st-companion-text-size', `${options.textSize}px`);
            document.body.classList.toggle('st-companion', companion);
            document.body.classList.toggle('st-companion-full', !companion);
            document.body.classList.toggle('st-companion-avatars', !!options.avatars);
            document.body.classList.toggle('st-companion-plain-quotes', options.quotes === false);
            document.body.classList.toggle('st-companion-ios', options.look === 'system');
            document.body.classList.toggle('st-companion-dark', !!options.dark);
        });
        // Full SillyTavern shows its popups and panels itself.
        if (companion && wasFull) parkedPanels = openPanels();
        pushPopup();
        pushPanel();
        // The draft goes along both ways. The box grows with its text when it hears of it.
        if (!companion && !wasFull) chatBox().dispatchEvent(new Event('input', { bubbles: true }));
        if (companion && wasFull) reportDraft({ replace: true });
        if (!companion && panel && PANELS[panel]) {
            const toggle = document.querySelector(PANELS[panel]);
            const drawer = toggle?.closest('.drawer');
            const isOpen = drawer?.querySelector('.drawer-content')?.classList.contains('openDrawer');
            if (toggle && !isOpen) toggle.click();
        }
    }

    // ---------- SillyTavern's popups ----------

    // SillyTavern and its extensions ask through one Popup class. The app draws a popup whose content is plain
    // text, with its buttons and declared inputs, and answers it through the popup's own controls, so the caller
    // gets the same result as from a tap in the page. Anything else, and anything in doubt, stays the page's popup.

    /** Popups on screen, oldest first: { popup, native, page, elements, known, notice, observer } */
    let openPopups = [];
    let postedPopup = 'null';

    const TEXT_TAGS = new Set(['B', 'STRONG', 'I', 'EM', 'U', 'S', 'SMALL', 'SPAN', 'CODE', 'VAR', 'KBD', 'SAMP', 'Q', 'FONT', 'MARK', 'SUB', 'SUP', 'ABBR', 'TIME']);
    const BLOCK_TAGS = new Set(['DIV', 'P', 'H1', 'H2', 'H3', 'H4', 'H5', 'H6', 'UL', 'OL', 'LI', 'PRE', 'BLOCKQUOTE', 'SECTION']);
    const INTERACTIVE = '[onclick], [contenteditable], [data-result], .menu_button, .interactable, [role="button"]';

    /** Thrown while reading a popup the app can't show faithfully. */
    class NotPlain extends Error {}

    const isShown = (element) => getComputedStyle(element).display !== 'none';

    /** The popup's text as blocks of styled runs, and the checkboxes in it. Throws NotPlain for anything else. */
    function readContent(root) {
        const blocks = [];
        const checkboxes = [];
        let block = null;
        const open = (style) => { block = { style, runs: [] }; blocks.push(block); };
        const add = (text, style, pre) => {
            const value = pre ? text : text.replace(/[\t\n\r ]+/g, ' ');
            if (!value) return;
            if (!block) open('text');
            const last = block.runs.at(-1);
            if (!pre && value.startsWith(' ') && (!last || /\s$/.test(last.text))) {
                if (value.length > 1) add(value.slice(1), style, pre);
                return;
            }
            if (last && last.bold === style.bold && last.italic === style.italic && last.code === style.code) last.text += value;
            else block.runs.push({ text: value, ...style });
        };
        const walk = (node, style, kind) => {
            if (node.nodeType === Node.TEXT_NODE) {
                add(node.data, style, getComputedStyle(node.parentElement).whiteSpace.startsWith('pre'));
                return;
            }
            if (node.nodeType !== Node.ELEMENT_NODE || !isShown(node)) return;
            const tag = node.tagName;
            if (tag === 'BR') {
                if (block?.runs.length) block.runs.at(-1).text += '\n';
                return;
            }
            if (tag === 'HR') { block = null; return; }
            if (node.matches(INTERACTIVE)) throw new NotPlain();
            if (tag === 'LABEL') {
                const boxes = node.querySelectorAll('input, select, textarea, button, a, img');
                if (boxes.length !== 1 || !boxes[0].matches('input[type="checkbox"]')) throw new NotPlain();
                checkboxes.push({ element: boxes[0], label: node.textContent.replace(/\s+/g, ' ').trim() });
                block = null;
                return;
            }
            // SillyTavern's icons are empty elements with an icon font.
            if (/(^|\s)fa-/.test(node.className) && !node.textContent.trim() && !node.children.length) {
                if (getComputedStyle(node).cursor === 'pointer') throw new NotPlain();
                return;
            }
            const isBlock = BLOCK_TAGS.has(tag);
            if (!isBlock && !TEXT_TAGS.has(tag)) throw new NotPlain();
            // Something to click, although nothing in the markup says so.
            if (getComputedStyle(node).cursor === 'pointer') throw new NotPlain();
            if (isBlock) {
                block = null;
                if (/^H[1-6]$/.test(tag)) kind = 'title';
                else if (tag === 'LI') kind = 'bullet';
                else if (tag === 'PRE') kind = 'code';
                if (kind !== 'text') open(kind);
            }
            const inner = {
                bold: style.bold || tag === 'B' || tag === 'STRONG',
                italic: style.italic || tag === 'I' || tag === 'EM' || tag === 'VAR',
                code: style.code || tag === 'CODE' || tag === 'KBD' || tag === 'SAMP' || tag === 'PRE',
            };
            for (const child of node.childNodes) walk(child, inner, kind);
            if (isBlock) block = null;
        };
        for (const child of root.childNodes) walk(child, { bold: false, italic: false, code: false }, 'text');
        for (const { runs } of blocks) {
            if (runs.length) runs.at(-1).text = runs.at(-1).text.trimEnd();
        }
        return { blocks: blocks.filter(({ runs }) => runs.some(({ text }) => text.trim())), checkboxes };
    }

    /** Names of the popups' controls. A control keeps its own, so an answer can't end up at another one. */
    const controlKeys = new WeakMap();
    let lastControlKey = 0;

    function controlKey(element) {
        if (!controlKeys.has(element)) controlKeys.set(element, `control-${++lastControlKey}`);
        return controlKeys.get(element);
    }

    const fieldValue = (element) => (element.type === 'checkbox' ? String(element.checked) : element.value);

    /** What the app needs to draw the popup. Throws NotPlain when the page has to show it. */
    function readPopup(entry) {
        const { popup } = entry;
        const { dlg, body, content } = popup;
        if (dlg.classList.contains('transparent_dialogue_popup') || isShown(popup.cropWrap)) throw new NotPlain();
        // Parts an extension added around the content.
        const known = new Set([content, popup.cropWrap, popup.mainInput, popup.inputControls, popup.buttonControls]);
        if ([...body.children].some((child) => !known.has(child) && isShown(child))) throw new NotPlain();
        if ([...dlg.children].some((child) => child !== body && child !== popup.closeButton && child.id !== 'toast-container' && isShown(child))) throw new NotPlain();

        const { blocks, checkboxes } = readContent(content);
        const elements = new Map();
        const fields = [];
        const addField = (element, type, label, hint) => {
            const key = controlKey(element);
            elements.set(key, element);
            const value = fieldValue(element);
            // The app keeps what the user types and takes a value from here only when the page set it.
            const fromPage = entry.known.get(element) !== value;
            entry.known.set(element, value);
            fields.push({
                key, type, label: label || null, hint: hint || null, value, fromPage,
                rows: Number(element.rows) || 1, disabled: !!element.disabled, focused: element.hasAttribute('autofocus'),
            });
        };
        for (const { element, label } of checkboxes) addField(element, 'checkbox', label, null);
        if (isShown(popup.mainInput)) {
            const input = popup.mainInput;
            addField(input, input.rows > 1 || input.value.includes('\n') ? 'multiline' : 'text', null, input.placeholder || input.title);
        }
        if (isShown(popup.inputControls)) {
            for (const label of popup.inputControls.children) {
                if (!isShown(label)) continue;
                const inputs = label.querySelectorAll('input, textarea, select, button, a, img');
                const input = inputs[0];
                if (label.tagName !== 'LABEL' || inputs.length !== 1) throw new NotPlain();
                const type = input.tagName === 'TEXTAREA' ? 'multiline' : { checkbox: 'checkbox', text: 'text', number: 'number' }[input.type];
                if (!type) throw new NotPlain();
                addField(input, type, label.textContent.replace(/\s+/g, ' ').trim(), type === 'checkbox' ? label.querySelector('[title]')?.title : input.placeholder);
            }
        }

        const buttons = [];
        const addButton = (element, label) => {
            const key = controlKey(element);
            elements.set(key, element);
            const result = element.dataset.result;
            buttons.push({
                key, label,
                isDefault: element.classList.contains('menu_button_default'),
                isCancel: element === popup.cancelButton || element === popup.closeButton || result === '0' || result === 'null',
                isDestructive: element.classList.contains('red_button') || element.classList.contains('caution'),
            });
        };
        if (isShown(popup.buttonControls)) {
            for (const element of popup.buttonControls.children) {
                if (!isShown(element)) continue;
                const label = element.textContent.replace(/\s+/g, ' ').trim();
                if (!element.classList.contains('menu_button') || !label || element.querySelector('input, select, textarea, img')) throw new NotPlain();
                addButton(element, label);
            }
        }
        if (isShown(popup.closeButton)) addButton(popup.closeButton, 'Close');
        if (!buttons.length || (!blocks.length && !fields.length)) throw new NotPlain();
        entry.elements = elements;
        return {
            blocks, fields, buttons,
            leading: dlg.classList.contains('left_aligned_dialogue_popup'),
            wide: dlg.matches('.wide_dialogue_popup, .wider_dialogue_popup, .large_dialogue_popup'),
        };
    }

    const isCompanion = () => document.body.classList.contains('st-companion');
    const isOpenPopup = ({ popup }) => popup.dlg.open && !popup.dlg.hasAttribute('closing');

    /** Tells the app which popup is on top now and how to show it. */
    function pushPopup({ again = false } = {}) {
        openPopups = openPopups.filter((entry) => {
            if (entry.popup.dlg.isConnected) return true;
            entry.observer.disconnect();
            return false;
        });
        let top = null;
        for (const entry of openPopups) {
            let read = null;
            if (isCompanion() && isOpenPopup(entry) && !entry.page) {
                try {
                    read = readPopup(entry);
                } catch (error) {
                    if (!(error instanceof NotPlain)) console.warn('[companion] popup stays in the page', error);
                    // Once the page has shown it, it stays there.
                    entry.page = true;
                }
            }
            entry.native = !!read;
            if (entry.popup.dlg.classList.contains('st-companion-native') !== entry.native && !entry.popup.dlg.hasAttribute('closing')) {
                entry.popup.dlg.classList.toggle('st-companion-native', entry.native);
                // No keyboard or caret for a popup the page doesn't show.
                if (entry.native && entry.popup.dlg.contains(document.activeElement)) document.activeElement.blur();
            }
            if (isCompanion() && isOpenPopup(entry)) {
                top = { id: entry.popup.id, native: read ? { ...read, notice: entry.notice } : null };
            }
        }
        const json = JSON.stringify(top);
        // Values the page set count once; the next message must not bring them back over what the user typed.
        if (json === postedPopup && !again) return;
        postedPopup = json;
        post('popup', { popup: top });
    }

    const pushPopupSoon = debounce(pushPopup, 30);

    function onPopupOpened(popup) {
        if (!popup?.dlg || openPopups.some((entry) => entry.popup === popup)) return;
        // A loading overlay is a popup without a way to close it. There is nothing to answer.
        if (!isShown(popup.closeButton) && !isShown(popup.buttonControls)) return;
        const entry = { popup, native: false, page: false, elements: new Map(), known: new Map(), notice: null };
        entry.observer = new MutationObserver((changes) => {
            for (const { target, addedNodes } of changes) {
                if (target.id !== 'toast-container' || !entry.native) continue;
                // SillyTavern explains here why a popup doesn't close.
                for (const node of addedNodes) entry.notice = node.textContent?.replace(/\s+/g, ' ').trim() || entry.notice;
            }
            if (popup.dlg.hasAttribute('closing') || !popup.dlg.open) pushPopup();
            else pushPopupSoon();
        });
        entry.observer.observe(popup.dlg, {
            childList: true, subtree: true, characterData: true, attributes: true,
            attributeFilter: ['class', 'style', 'disabled', 'hidden', 'placeholder', 'closing', 'open'],
        });
        openPopups.push(entry);
        pushPopup();
    }

    function nativePopup(id) {
        const entry = openPopups.find((x) => x.popup.id === id);
        if (!entry?.native || !isOpenPopup(entry)) throw new Error('SillyTavern isn\'t asking that any more.');
        return entry;
    }

    function setField(entry, key, value) {
        const element = entry.elements.get(key);
        if (!element || element.disabled || fieldValue(element) === value) return;
        entry.known.set(element, value);
        // A click is what a tap does: it changes the box and tells whoever listens.
        if (element.type === 'checkbox') { element.click(); return; }
        element.value = value;
        element.dispatchEvent(new Event('input', { bubbles: true }));
    }

    /** The user typed or ticked something. The popup's own page code can react to it, as it does in the page. */
    function setPopupField({ id, key, value }) {
        setField(nativePopup(id), key, value);
    }

    const until = async (condition, ms) => {
        for (const end = Date.now() + ms; Date.now() < end && !condition();) await new Promise((resolve) => setTimeout(resolve, 20));
        return condition();
    };

    /** Answers a popup with one of its buttons. A popup can refuse to close; then it stays as it is. */
    async function answerPopup({ id, button, values }) {
        const entry = nativePopup(id);
        // The page may have changed a moment ago. The answer has to fit what is there now.
        pushPopup();
        nativePopup(id);
        const element = entry.elements.get(button);
        if (!element || Object.keys(values ?? {}).some((key) => !entry.elements.has(key))) throw new Error('SillyTavern changed its question. Look at it again.');
        for (const [key, value] of Object.entries(values ?? {})) setField(entry, key, value);
        for (const field of entry.elements.values()) {
            if (field.matches('input:not([type="checkbox"]), textarea')) field.dispatchEvent(new Event('change', { bubbles: true }));
        }
        entry.notice = null;
        element.click();
        const closed = await until(() => !isOpenPopup(entry), 400);
        // The page may have corrected a value, which changes nothing else it could notice.
        if (!closed) pushPopup();
        return closed;
    }

    /** The way out of a popup the page shows, for a screen without an Escape key. */
    async function cancelPopup({ id }) {
        const entry = openPopups.find((x) => x.popup.id === id);
        if (!entry || !isOpenPopup(entry)) return true;
        entry.popup.dlg.dispatchEvent(new Event('cancel', { cancelable: true }));
        return until(() => !isOpenPopup(entry), 400);
    }

    /** The app shows only the page's popup over its own screens, so everything else in the page is see-through. */
    function setPopupStage({ on, top = 0, bottom = 0 }) {
        document.documentElement.style.setProperty('--st-companion-stage-top', `${Number(top) || 0}px`);
        document.documentElement.style.setProperty('--st-companion-stage-bottom', `${Number(bottom) || 0}px`);
        document.documentElement.classList.toggle('st-companion-popup-stage', !!on);
    }

    // ---------- Buttons and panels of extensions ----------

    // The companion view hides the menus extensions add their buttons to. SillyTavern lists those buttons
    // (getContext().actions, #6434), the app draws them as rows, and a tap there clicks the button itself.
    // What it opened shows in the page afterwards: nothing, more buttons, a panel, a popup, a file picker or a drawer.

    /** Buttons the app has rows for, by the key it uses for them: { element, label } */
    const listedActions = new Map();
    let lastActionKey = 0;

    /** SillyTavern's own buttons that the app's menus have already. */
    const NATIVE_ACTIONS = '#attachFile, .mes_copy, .mes_hide, .mes_unhide, .mes_create_bookmark, .mes_create_branch';

    /** Menus that opened inside or beside the hidden ones, the latest last: { opener, rows, list } */
    let actionMenus = [];
    /** What the last button opens is named after it, if it has no name of its own. */
    let lastActionLabel = null;
    /** A file input an extension wanted to open while a sheet of the app was still in the way. */
    let heldFileInput = null;

    const pause = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
    const listActions = (place, about) => (ctx().actions?.list(place, about) ?? []).filter(({ label, element }) => label && !element.matches(NATIVE_ACTIONS));

    const ICON_SIZE = 72;
    const drawnIcons = new Map();

    /** Draws the icon of a button as an image, because any icon of the page's icon font can be in use. */
    async function drawIcon(element) {
        const source = element.matches('[class*="fa-"]') ? element : element.querySelector('[class*="fa-"]');
        if (!source) return null;
        const style = getComputedStyle(source, '::before');
        const glyph = /^"([^"]+)"/.exec(style.content)?.[1];
        if (!glyph) return null;
        const font = `${style.fontWeight} 54px ${style.fontFamily}`;
        const key = `${font} ${glyph}`;
        if (!drawnIcons.has(key)) {
            await document.fonts.load(font, glyph);
            const canvas = document.createElement('canvas');
            canvas.width = canvas.height = ICON_SIZE;
            const context = canvas.getContext('2d');
            context.font = font;
            const box = context.measureText(glyph);
            const width = box.actualBoundingBoxLeft + box.actualBoundingBoxRight;
            const height = box.actualBoundingBoxAscent + box.actualBoundingBoxDescent;
            const scale = Math.min(1, (ICON_SIZE - 6) / Math.max(width, height));
            context.translate(ICON_SIZE / 2, ICON_SIZE / 2);
            context.scale(scale, scale);
            context.fillText(glyph, (box.actualBoundingBoxLeft - box.actualBoundingBoxRight) / 2, (box.actualBoundingBoxAscent - box.actualBoundingBoxDescent) / 2);
            drawnIcons.set(key, width && height ? canvas.toDataURL('image/png').split(',')[1] : null);
        }
        return drawnIcons.get(key);
    }

    const describeActions = (actions) => Promise.all(actions.map(async ({ label, element }) => {
        const key = `action-${++lastActionKey}`;
        listedActions.set(key, { element, label });
        // Only the menus on screen matter. The oldest keys belong to menus closed long ago.
        if (listedActions.size > 400) listedActions.delete(listedActions.keys().next().value);
        return { key, label, icon: await drawIcon(element).catch(() => null) };
    }));

    /** The buttons for the chat (wand menu and beside the input) or for one message. */
    async function actions({ ref = null }) {
        if (ref !== null) return describeActions(listActions('message', { messageId: indexOfHeld(ref) }));
        return describeActions([...listActions('wand'), ...listActions('input')]);
    }

    const MENU_ENTRY = '.list-group-item, .interactable';
    const menuEntries = (menu) => [...menu.querySelectorAll(MENU_ENTRY)].filter((x) => !x.querySelector(MENU_ENTRY) && x.textContent.trim() && isShown(x));
    const visibleText = (element) => element.innerText.replace(/\s+/g, '');
    /** Whether a floating box is a menu: marked as a list, or with nothing in it but entries. Others are windows. */
    const isMenu = (element) => !element.matches('dialog, #movingDivs, #toast-container')
        && menuEntries(element).length > 0
        && (!!element.querySelector(':scope > .list-group')
            || (!element.querySelector('input, textarea, select, iframe') && visibleText(element) === menuEntries(element).map(visibleText).join('')));
    /** Menus that extensions show over the page. */
    const floatingMenus = () => [...document.querySelectorAll('body > *')].filter((x) => x.getClientRects().length && isMenu(x));
    /** Windows that extensions put straight on the page, over everything. */
    const floatingWindows = () => [...document.querySelectorAll('body > :not(dialog, #movingDivs, #toast-container)')].filter((x) => {
        const { position, visibility, pointerEvents } = getComputedStyle(x);
        return ['fixed', 'absolute'].includes(position) && visibility !== 'hidden' && pointerEvents !== 'none'
            && x.offsetWidth >= 200 && x.offsetHeight >= 100 && !isMenu(x);
    });
    const openDrawers = () => [...document.querySelectorAll('#top-settings-holder .drawer-content.openDrawer')];
    const popupCount = () => document.querySelectorAll('dialog.popup[open]').length;

    /** Holds back a file picker while `run` goes on. iOS can't present it over a sheet that is about to close. */
    async function holdingFilePicker(run) {
        const prototype = HTMLInputElement.prototype;
        const { showPicker } = prototype;
        heldFileInput = null;
        const hold = (original) => function (...args) {
            if (this.type !== 'file') return original?.apply(this, args);
            heldFileInput = this;
        };
        const onClick = (event) => {
            if (event.target instanceof HTMLInputElement && event.target.type === 'file') {
                event.preventDefault();
                heldFileInput = event.target;
            }
        };
        prototype.click = hold(HTMLElement.prototype.click);
        prototype.showPicker = hold(showPicker);
        document.addEventListener('click', onClick, { capture: true });
        try {
            return await run();
        } finally {
            delete prototype.click;
            prototype.showPicker = showPicker;
            document.removeEventListener('click', onClick, { capture: true });
        }
    }

    // Status lines are short texts extensions keep in view (getContext().statusLines, #6456). SillyTavern shows them
    // above its own chat input, which the companion view hides, and the app shows them below its header.

    const statusLineElement = (id) => document.querySelector(`#status_lines [data-status-line-id="${CSS.escape(id)}"]`);

    const statusLines = () => Promise.all((ctx().statusLines?.list() ?? []).map(async ({ id, label, text, run }) => {
        const element = statusLineElement(id);
        return { id, label, text: text.replace(/\s+/g, ' ').trim(), icon: element && await drawIcon(element).catch(() => null), runs: !!run };
    }));

    let statusLineTurn = 0;

    async function pushStatusLines() {
        const turn = ++statusLineTurn;
        const lines = await statusLines();
        // Drawing an icon can take a while the first time. A later change is not undone by an earlier one.
        if (turn === statusLineTurn) post('statusLines', { lines });
    }

    /** Counts the taps on buttons and lines. What an earlier one opens late is not taken for the latest one's. */
    let actionTurn = 0;

    /** Clicks a button or a status line and says what that opened. More buttons come back as rows for a submenu. */
    async function runAction({ key = null, line = null }) {
        const action = line === null ? listedActions.get(key) : { element: statusLineElement(line), label: ctx().statusLines?.list().find((x) => x.id === line)?.label };
        if (!action?.element?.isConnected) throw new Error(line === null ? 'That button is gone. Open the menu again.' : 'That line is gone.');
        const before = {
            rows: new Set(listActions('wand').map((x) => x.element)), menus: floatingMenus(), windows: floatingWindows(), drawers: openDrawers(), popups: popupCount(), panels: shownPanels.length,
        };
        lastActionLabel = action.label;
        const turn = ++actionTurn;

        const findOpened = async ({ late = false } = {}) => {
            if (heldFileInput) return { opens: 'files' };
            if (popupCount() > before.popups) return { opens: 'popup' };
            if (shownPanels.length > before.panels) return { opens: 'panel' };
            if (openDrawers().some((drawer) => !before.drawers.includes(drawer))) return { opens: 'drawer' };
            const menu = floatingMenus().find((x) => !before.menus.includes(x));
            const rows = menu
                ? menuEntries(menu).map((element) => ({ element, label: element.textContent.trim().replace(/\s+/g, ' ') }))
                // Later on, a new row need not come from this button.
                : late ? [] : listActions('wand').filter((x) => !before.rows.has(x.element));
            if (!rows.length) {
                const opened = floatingWindows().find((x) => !before.windows.includes(x));
                if (!opened) return null;
                showAsPanel(opened);
                return { opens: 'panel' };
            }
            // The page's own menu would show beside the app's submenu.
            menu?.classList.add('st-companion-unseen');
            actionMenus.push({ opener: action.element, rows: rows.map((x) => x.element), floating: menu ?? null });
            return { opens: 'menu', title: action.label, items: await describeActions(rows) };
        };

        const opened = await holdingFilePicker(async () => {
            action.element.click();
            for (let i = 0; i < 6; i++) {
                await pause(50);
                const found = await findOpened();
                if (found) return found;
            }
            return { opens: 'nothing' };
        });
        if (opened.opens !== 'menu') await closeActionMenus({ all: true });
        if (opened.opens === 'nothing') reportLate(() => findOpened({ late: true }), turn).catch((error) => console.warn('[companion] a late menu failed', error));
        return opened;
    }

    /** Some menus and windows load something first. The app went back to the chat by then, so it is told about them. */
    async function reportLate(find, turn) {
        const chatId = ctx().getCurrentChatId();
        for (const end = Date.now() + 3000; Date.now() < end;) {
            await pause(50);
            if (turn !== actionTurn || !isCompanion() || ctx().getCurrentChatId() !== chatId) return;
            const opened = await find();
            if (opened) return void post('actionOpened', opened);
        }
    }

    /** Folds up the latest submenu, or all of them, in the page too. */
    async function closeActionMenus({ all = false } = {}) {
        do {
            const menu = actionMenus.pop();
            if (!menu) return;
            if (menu.floating) {
                // Choosing from it or a click elsewhere closes such a menu.
                if (menu.floating.getClientRects().length) document.body.click();
                await until(() => !menu.floating.getClientRects().length, 600);
                menu.floating.classList.remove('st-companion-unseen');
            } else if (listActions('wand').some((x) => menu.rows.includes(x.element))) {
                menu.opener.click();
            }
        } while (all);
    }

    /** Opens the file picker that was held back, now that nothing is in the way. */
    function openHeldFilePicker() {
        const input = heldFileInput;
        heldFileInput = null;
        input?.click();
    }

    // Movable panels, such as the Gallery, live in a layer the companion view hides. One that opens there gets the
    // area below a title bar of the app. Its content stays where it is, because it only works in the page.

    /** Panels that opened in the companion view, the latest last. */
    let shownPanels = [];
    /** Panels left open in full SillyTavern. They wait there. */
    let parkedPanels = [];
    let postedPanel = 'null';

    /** Windows outside that layer that a button in the app opened. Others stay as they are: they can be decoration. */
    let pageWindows = [];

    const openPanels = () => {
        pageWindows = pageWindows.filter((x) => x.isConnected && isShown(x));
        return [...document.querySelectorAll('#movingDivs > *')].filter(isShown).concat(pageWindows);
    };

    function panelTitle(panel) {
        const heading = panel.querySelector('.dragTitle span, .dragTitle b, h1, h2, h3, h4, .inline-drawer-header b')?.textContent.trim().replace(/\s+/g, ' ');
        if (heading) return heading.slice(0, 60);
        if (!panel.innerText.trim() && panel.querySelector('img, video')) return 'Picture';
        return lastActionLabel ?? 'SillyTavern';
    }

    function pushPanel() {
        const open = openPanels();
        if (!isCompanion()) parkedPanels = open;
        parkedPanels = parkedPanels.filter((panel) => open.includes(panel));
        shownPanels = [...shownPanels, ...open.filter((panel) => !shownPanels.includes(panel))]
            .filter((panel) => open.includes(panel) && !parkedPanels.includes(panel));
        const top = shownPanels.at(-1);
        document.querySelectorAll('.st-companion-shown').forEach((panel) => panel !== top && panel.classList.remove('st-companion-shown'));
        top?.classList.add('st-companion-shown');
        document.body.classList.toggle('st-companion-panel', !!top);
        const payload = { panel: top ? { title: panelTitle(top) } : null };
        const text = JSON.stringify(payload.panel);
        if (text === postedPanel) return;
        postedPanel = text;
        post('panel', payload);
    }

    const pushPanelSoon = debounce(pushPanel, 30);

    /** Closes the panel on top through its own close button. */
    async function closePanel() {
        const panel = shownPanels.at(-1);
        if (!panel) return;
        panel.querySelector(pageWindows.includes(panel) ? '[class*="close" i]' : '.floating_panel_close, .dragClose')?.click();
        // Some take a moment to fade. One without a button just goes out of sight, as it can open again.
        if (!await until(() => !panel.isConnected || !isShown(panel), 800)) panel.style.display = 'none';
        pushPanel();
    }

    async function closePanels() {
        while (shownPanels.length) await closePanel();
    }

    const panelWatcher = new MutationObserver(pushPanelSoon);

    function watchPanels() {
        const layer = document.getElementById('movingDivs');
        if (layer) panelWatcher.observe(layer, { childList: true, subtree: true, attributes: true, attributeFilter: ['style', 'class'] });
        panelWatcher.observe(document.body, { childList: true });
    }

    /** Gives a window on the page the panel view. */
    function showAsPanel(element) {
        pageWindows.push(element);
        panelWatcher.observe(element, { attributes: true, attributeFilter: ['style', 'class'] });
        pushPanel();
    }

    // Long-press on a message asks the app for its native message menu.
    function watchMessagePresses() {
        let timer = null;
        let start = null;
        const cancel = () => { clearTimeout(timer); timer = null; };
        document.addEventListener('touchstart', (event) => {
            if (!document.body.classList.contains('st-companion')) return;
            const mes = event.target.closest?.('#chat .mes');
            if (!mes || event.target.closest('textarea, input, a, button, .mes_edit_buttons')) return;
            start = { x: event.touches[0].clientX, y: event.touches[0].clientY };
            cancel();
            timer = setTimeout(() => {
                timer = null;
                const index = Number(mes.getAttribute('mesid'));
                const message = ctx().chat[index];
                if (!message) return;
                post('messageMenu', {
                    // A message hidden from the prompt keeps its speaker and gets is_system; a true system message has an extra.type.
                    ref: holdMessage(message), isUser: !!message.is_user, isSystem: !!message.extra?.type,
                    isHidden: !!message.is_system && !message.extra?.type,
                    text: String(message.mes ?? ''), preview: stripHtml(message.mes).slice(0, 300),
                });
            }, 450);
        }, { passive: true });
        document.addEventListener('touchmove', (event) => {
            if (!timer || !start) return;
            const t = event.touches[0];
            if (Math.abs(t.clientX - start.x) > 10 || Math.abs(t.clientY - start.y) > 10) cancel();
        }, { passive: true });
        document.addEventListener('touchend', cancel, { passive: true });
        document.addEventListener('touchcancel', cancel, { passive: true });
    }

    // Companion mode hides SillyTavern's swipe arrows, which its own swipe gesture relies on. Dragging
    // the last reply sideways swipes it here instead, unless the app's "Drag the last reply" is off.
    function watchSwipeGestures() {
        const onSwiped = (direction) => (event) => {
            if (!document.body.classList.contains('st-companion')) return;
            event.stopImmediatePropagation();
            if (options.dragSwipe === false) return;
            if (!event.target.closest?.('#chat .last_mes') || document.getElementById('curEditTextarea')) return;
            if (ctx().isGenerating()) return;
            const run = direction === 'left' ? ctx().swipe.right(null) : ctx().swipe.left(null);
            Promise.resolve(run).catch((error) => console.warn('[companion] swipe failed', error));
        };
        // Capture on window runs before SillyTavern's document listeners.
        window.addEventListener('swiped-left', onSwiped('left'), { capture: true });
        window.addEventListener('swiped-right', onSwiped('right'), { capture: true });
    }

    function setAutoScroll({ value }) {
        const box = document.getElementById('auto_scroll_chat_to_bottom');
        if (!(box instanceof HTMLInputElement)) throw new Error('This SillyTavern has no auto-scroll setting.');
        box.checked = !!value;
        box.dispatchEvent(new Event('input', { bubbles: true }));
    }

    /**
     * Answers once nothing is being written any longer. WebKit lets a page in the background run
     * for as long as the app waits for an answer from it, within the time iOS grants.
     */
    const untilQuiet = async () => {
        const isBusy = () => ctx().isGenerating() || !!ctx().getPendingReplies?.().length;
        // SillyTavern saves the chat after the last word, and an extension may go on from there.
        for (let quiet = 0; quiet < 5; quiet = isBusy() ? 0 : quiet + 1) {
            await new Promise((resolve) => setTimeout(resolve, 1000));
        }
    };

    // ---------- Calls from the app ----------

    const METHODS = {
        ping, snapshot, recentChats, searchChats, characterChats, groupChats, sprites, quickReplies, commands, macros, aiConfig,
        chatState: async () => chatState(),
        openChat, newChat,
        send, attachFiles, importCards,
        clearAttachments: () => { ctx().chatInput.clearFiles(); return pendingAttachments(); },
        stop: () => ctx().stopGeneration(),
        untilQuiet,
        swipe: ({ direction }) => { failure = null; return (direction === 'left' ? ctx().swipe.left(null) : ctx().swipe.right(null)); },
        newSwipe, getReply, startDelete, cancelDelete, finishDelete, setInsets,
        runQuickReply, setDraft,
        setQuickReplyPinned,
        messageAction, editMessage, setFavourite, setPersona, setPersonaLock, answerPersona,
        setPopupField, answerPopup, cancelPopup, setPopupStage,
        actions, runAction, closeActionMenus, openHeldFilePicker, closePanel,
        setConnectionProfile, setPreset,
        setReasoningEffort: ({ value }) => setControl('#openai_reasoning_effort', value),
        setTemperature: ({ value }) => setControl(ctx().mainApi === 'openai' ? '#temp_openai' : '#temp_textgenerationwebui', value),
        renameChat, deleteChat, setAutoScroll,
        setPresentation: async (args) => setPresentation(args),
    };

    async function call(method, args) {
        try {
            const fn = METHODS[method];
            if (!fn) throw new Error(`Unknown call ${method}`);
            if (args?.thread) requireThread(args.thread);
            const value = await fn(args ?? {});
            return JSON.stringify({ ok: true, value: value === undefined ? null : value });
        } catch (error) {
            console.warn(`[companion] ${method} failed`, error);
            return JSON.stringify({ ok: false, error: String(error?.message ?? error) });
        }
    }

    // ---------- Start-up and events ----------

    function missingApis() {
        const c = ctx();
        return [
            ...REQUIRED.context.filter((key) => c[key] === undefined).map((key) => `getContext().${key}`),
            ...REQUIRED.events.filter((key) => !c.eventTypes?.[key]).map((key) => `event ${key}`),
        ];
    }

    /** The app's own screens can't work with this SillyTavern. The page is all the user has, so it does everything itself. */
    async function giveUp({ missing = [], error = null }) {
        let version = null;
        try { version = (await (await fetch(moduleUrl('version'))).json())?.pkgVersion ?? null; } catch { /* unknown */ }
        try { setPresentation({ mode: 'full' }); } catch (error) { console.warn('[companion] full presentation failed', error); }
        post('unsupported', { version, missing, error });
    }

    async function start() {
        const missing = missingApis();
        if (missing.length) return giveUp({ missing });
        const c = ctx();
        const types = c.eventTypes;
        const pushChat = debounce(() => { showFailure(); notePlace(); land(); post('chat', chatState()); }, 40);
        // The user has gone on.
        c.eventSource.on(types.MESSAGE_SENT, () => { landing = null; });
        c.eventSource.on(types.GENERATION_STARTED, (type, _options, dryRun) => {
            if (!dryRun && type !== 'quiet') failure = null;
        });
        c.eventSource.on(types.GENERATION_STOPPED, () => { stops++; });
        // A reply grows without a scroll, so what was the end of the chat no longer is.
        let noting = null;
        c.eventSource.on(types.STREAM_TOKEN_RECEIVED, () => { noting ??= setTimeout(() => { noting = null; notePlace(); }, 100); });
        if (types.GENERATION_FAILED) {
            c.eventSource.on(types.GROUP_MEMBER_DRAFTED, (index) => { draftedMember = ctx().characters[index]?.avatar ?? null; });
            c.eventSource.on(types.GENERATION_FAILED, (event) => { onGenerationFailed(event); pushChat(); });
            // SillyTavern draws the last message again after a failed swipe, which would put it below the card.
            new MutationObserver(() => { if (failure) showFailure(); }).observe(document.getElementById('chat'), { childList: true });
        }
        // The native stage shows the sprites, so the page's own sprite holder hides. Without EXPRESSION_UPDATED
        // (an older SillyTavern) the stage keeps the card art and the page keeps its sprites.
        if (types.EXPRESSION_UPDATED) {
            document.body.classList.add('st-companion-stage-sprites');
            c.eventSource.on(types.EXPRESSION_UPDATED, (event) => { onExpressionUpdated(event); pushChat(); });
        }
        // A command, a Quick Reply or an extension changed the chat box.
        chatBox().addEventListener('input', () => { if (isCompanion()) reportDraft(); });
        const pushRecent = debounce(() => post('recentChanged', {}), 400);
        const pushSnapshot = debounce(async () => post('snapshot', await snapshot()), 400);
        const pushPersonas = debounce(async () => post('personas', await personas()), 60);
        const pushAI = debounce(() => post('aiConfig', aiConfig()), 200);

        for (const type of [
            types.CHAT_CHANGED, types.CHAT_LOADED, types.MESSAGE_SENT, types.MESSAGE_RECEIVED, types.MESSAGE_SWIPED,
            types.MESSAGE_DELETED, types.MESSAGE_EDITED, types.MESSAGE_SWIPE_DELETED, types.GENERATION_STARTED,
            types.GENERATION_STOPPED, types.GENERATION_ENDED, types.GROUP_WRAPPER_FINISHED, types.CHARACTER_MESSAGE_RENDERED,
            types.USER_MESSAGE_RENDERED, types.GROUP_UPDATED,
        ]) {
            if (type) c.eventSource.on(type, pushChat);
        }
        for (const type of [types.MESSAGE_RECEIVED, types.MESSAGE_SENT, types.CHAT_CREATED, types.CHAT_DELETED,
            types.GROUP_CHAT_CREATED, types.GROUP_CHAT_DELETED, types.CHAT_RENAMED, types.CHAT_CHANGED]) {
            if (type) c.eventSource.on(type, pushRecent);
        }
        for (const type of [types.CHARACTER_EDITED, types.CHARACTER_DELETED, types.CHARACTER_RENAMED, types.CHARACTER_PAGE_LOADED,
            types.GROUP_UPDATED]) {
            if (type) c.eventSource.on(type, pushSnapshot);
        }
        // Which persona speaks and why also depends on the chat that is open.
        for (const type of [types.PERSONA_CHANGED, types.PERSONA_CREATED, types.PERSONA_UPDATED, types.PERSONA_DELETED,
            types.PERSONA_RENAMED, types.PERSONA_LOCK_CHANGED, types.CHAT_CHANGED]) {
            if (type) c.eventSource.on(type, pushPersonas);
        }
        for (const type of [types.CONNECTION_PROFILE_LOADED, types.PRESET_CHANGED, types.OAI_PRESET_CHANGED_AFTER,
            types.MAIN_API_CHANGED, types.CHATCOMPLETION_SOURCE_CHANGED, types.SETTINGS_UPDATED]) {
            if (type) c.eventSource.on(type, pushAI);
        }
        c.eventSource.on(types.THEME_UPDATED, () => post('theme', themeSettings()));
        c.eventSource.on(types.BACKGROUND_CHANGED, (css) => post('background', { url: backgroundUrl(css) }));
        c.eventSource.on(types.CHAT_CHANGED, () => post('quickReplies', {}));

        keepPlaceWhenSizeChanges();
        watchMessagePresses();
        watchSwipeGestures();
        watchPanels();
        // iOS cuts the page's connections soon after the user leaves the app. With this, the server finishes a reply
        // meanwhile and the page picks it up on return, for this page only (SillyTavern#6439).
        c.overrideReplyRecovery?.(true);
        // The app asks iOS to wait for these while the page is suspended, so it can say that a reply is ready.
        if (c.getPendingReplies) {
            // Which message a reply will be is clear as long as its request has only just been sent.
            const messages = new Map();
            const messageOf = ({ id, kind }) => {
                if (!messages.has(id)) messages.set(id, { reply: ctx().chat.length, swipe: ctx().chat.length - 1 }[kind] ?? null);
                return messages.get(id);
            };
            const pushPending = () => {
                const replies = c.getPendingReplies().map((reply) => ({ ...reply, message: messageOf(reply) }));
                post('pendingReplies', { replies, headers: c.getRequestHeaders() });
            };
            c.eventSource.on(types.PENDING_REPLIES_CHANGED, pushPending);
            pushPending();
        }
        // Until everything is loaded the page stays whole: the user may open it when this takes too long.
        const first = await snapshot();
        setPresentation({ mode: 'companion' });
        post('ready', first);
        pushChat();
        if (types.STATUS_LINES_CHANGED) c.eventSource.on(types.STATUS_LINES_CHANGED, debounce(pushStatusLines, 40));
        pushStatusLines();
        // SillyTavern can open its last chat, and ask, before the app is ready for it.
        if (personaAsk) postPersonaAsk();
        if (openPopups.length) pushPopup({ again: true });
    }

    window.STCompanion = { call };

    // SillyTavern's modules load after this script; wait for its context, then for APP_READY (a sticky event).
    // A brand-new server first asks for a persona name, and APP_READY waits for that answer: the app shows
    // full SillyTavern for it instead of waiting on a loading screen.
    let started = false;
    let setupShown = false;
    // Says that the page is still loading, so the app gives up only on a page that has gone quiet.
    const alive = setInterval(() => post('loading', {}), 3000);
    const wait = setInterval(() => {
        if (!setupShown && document.querySelector('dialog .onboarding')) {
            setupShown = true;
            post('setup', {});
        }
        if (started || !window.SillyTavern?.getContext) return;
        started = true;
        const { eventSource, eventTypes } = ctx();
        if (eventTypes.PERSONA_SELECTION_REQUESTED) {
            eventSource.on(eventTypes.PERSONA_SELECTION_REQUESTED, onPersonaSelectionRequested);
            // An open question ends with the chat it was asked for.
            eventSource.on(eventTypes.CHAT_CHANGED, () => {
                if (personaAsk && personaAsk.chatId !== ctx().getCurrentChatId()) settlePersonaAsk(null);
            });
        }
        // Without these events (an older SillyTavern) the page shows its popups itself.
        if (eventTypes.POPUP_OPENED && eventTypes.POPUP_CLOSED) {
            eventSource.on(eventTypes.POPUP_OPENED, onPopupOpened);
            eventSource.on(eventTypes.POPUP_CLOSED, () => pushPopup());
        }
        eventSource.on(eventTypes.APP_READY, () => {
            clearInterval(wait);
            clearInterval(alive);
            start().catch((error) => giveUp({ error: String(error?.message ?? error) }));
        });
    }, 100);
})();
