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
        context: ['sendChatInput', 'isGenerating', 'swipe', 'executeSlashCommandsWithOptions', 'getPresetManager', 'macros',
            'attachFiles', 'getPendingFileAttachments', 'clearPendingFileAttachments'],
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
        const div = document.createElement('div');
        div.innerHTML = String(html ?? '');
        return (div.textContent ?? '').replace(/\s+/g, ' ').trim();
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
        const { user_avatar } = await load('scripts/personas.js');
        const p = ctx().powerUserSettings;
        const list = Object.entries(p.personas ?? {}).map(([avatar, name]) => ({
            avatar, name: String(name), note: stripHtml(p.persona_descriptions?.[avatar]?.description ?? '').slice(0, 120) || null,
        }));
        return { current: list.find((x) => x.avatar === user_avatar) ?? null, list };
    }

    async function snapshot() {
        const c = ctx();
        const tagName = new Map(c.tags.map((t) => [t.id, t.name]));
        const people = await personas();
        let version = null;
        try {
            version = (await (await fetch(moduleUrl('version'))).json())?.pkgVersion ?? null;
        } catch { /* unknown */ }
        return {
            version,
            userHandle: null,
            persona: people.current,
            personas: people.list,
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

    // ---------- Attachments and sending ----------

    const pendingAttachments = () => ctx().getPendingFileAttachments().map((file) => ({ name: file.name, size: file.size }));

    /** Files picked in the app arrive as base64 and join SillyTavern's own send form, like a paste or drop. */
    async function attachFiles({ files }) {
        const list = (files ?? []).map(({ name, type, base64 }) => {
            const binary = atob(base64);
            const bytes = new Uint8Array(binary.length);
            for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
            return new File([bytes], name, { type: type || 'application/octet-stream' });
        });
        await ctx().attachFiles(list);
        return pendingAttachments();
    }

    /** Sends like SillyTavern's send button. In a group, `speaker` (an avatar) answers instead of the reply order. */
    async function send({ text, speaker }) {
        const c = ctx();
        const index = speaker && c.groupId ? c.characters.findIndex((ch) => ch.avatar === speaker) : -1;
        await c.sendChatInput(text, index >= 0 ? { forceChId: index } : {});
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

    async function openChat({ avatar, groupId, chat }) {
        const c = ctx();
        if (groupId) {
            // openGroupChat only switches chats within the selected group, so select the group first.
            if (String(c.groupId) !== String(groupId)) {
                const { openGroupById } = await load('scripts/group-chats.js');
                await openGroupById(groupId);
            }
            if (chat && ctx().getCurrentChatId() !== chat) {
                await ctx().openGroupChat(groupId, chat);
            }
            return;
        }
        const index = c.characters.findIndex((ch) => ch.avatar === avatar);
        if (index < 0) throw new Error('That character is no longer on the server.');
        if (String(c.characterId) !== String(index) || c.groupId) {
            await c.selectCharacterById(index, { switchMenu: false });
        }
        if (chat && ctx().getCurrentChatId() !== chat) {
            await ctx().openCharacterChat(chat);
        }
    }

    async function newChat({ greeting }) {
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
        await ctx().swipe.to(null, 'right', { message: last, forceSwipeId: last.swipes?.length ?? 1 });
    }

    /** Keeps the transcript's text clear of the native header and bottom band floating over it. */
    function setInsets({ top, bottom }) {
        const chat = document.getElementById('chat');
        const atBottom = chat ? chat.scrollHeight - chat.scrollTop - chat.clientHeight < 40 : false;
        document.documentElement.style.setProperty('--st-companion-top', `${Number(top) || 0}px`);
        document.documentElement.style.setProperty('--st-companion-bottom', `${Number(bottom) || 0}px`);
        if (atBottom) ctx().scrollChatToBottom?.();
    }

    /** Hides a message while the app offers undo; the delete itself runs only once undo expires. */
    function setPendingDelete({ index, pending }) {
        document.querySelector(`#chat .mes[mesid="${index}"]`)?.classList.toggle('st-companion-pending-delete', !!pending);
    }

    async function messageAction({ action, index }) {
        const c = ctx();
        switch (action) {
            case 'branch': return void await slash(`/branch-create ${index}`);
            case 'checkpoint': return void await slash(`/checkpoint-create mesId=${index}`);
            case 'hide': return void await slash(`/hide ${index}`);
            case 'unhide': return void await slash(`/unhide ${index}`);
            case 'delete': return void await c.deleteMessage(index, undefined, false);
            case 'openInSillyTavern':
                setPresentation({ mode: 'full' });
                document.querySelector(`#chat .mes[mesid="${index}"]`)?.scrollIntoView({ block: 'center' });
                return;
            default: throw new Error(`Unknown message action ${action}`);
        }
    }

    function editMessage({ index }) {
        // SillyTavern edits messages in place; its own editor opens right in this transcript.
        const button = document.querySelector(`#chat .mes[mesid="${index}"] .mes_edit`);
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
        document.body.classList.toggle('st-companion', companion);
        document.body.classList.toggle('st-companion-full', !companion);
        document.body.classList.toggle('st-companion-avatars', !!options.avatars);
        document.body.classList.toggle('st-companion-plain-quotes', options.quotes === false);
        document.body.classList.toggle('st-companion-ios', options.look === 'system');
        document.body.classList.toggle('st-companion-dark', !!options.dark);
        if (!companion && panel && PANELS[panel]) {
            const toggle = document.querySelector(PANELS[panel]);
            const drawer = toggle?.closest('.drawer');
            const isOpen = drawer?.querySelector('.drawer-content')?.classList.contains('openDrawer');
            if (toggle && !isOpen) toggle.click();
        }
        if (companion) ctx().scrollChatToBottom?.();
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
                    index, isUser: !!message.is_user, isSystem: !!message.extra?.type,
                    isHidden: !!message.is_system && !message.extra?.type,
                    text: String(message.mes ?? ''),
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

    // ---------- Calls from the app ----------

    const METHODS = {
        ping, snapshot, recentChats, characterChats, groupChats, sprites, quickReplies, commands, macros, aiConfig,
        chatState: async () => chatState(),
        openChat, newChat,
        send, attachFiles,
        clearAttachments: () => { ctx().clearPendingFileAttachments(); return pendingAttachments(); },
        stop: () => ctx().stopGeneration(),
        swipe: ({ direction }) => (direction === 'left' ? ctx().swipe.left(null) : ctx().swipe.right(null)),
        newSwipe, setPendingDelete, setInsets,
        runQuickReply: ({ set, id }) => window.quickReplyApi.executeQuickReply(set, Number(id)),
        setQuickReplyPinned,
        messageAction, editMessage, setFavourite, setPersona,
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

    async function start() {
        const missing = missingApis();
        if (missing.length) {
            let version = null;
            try { version = (await (await fetch(moduleUrl('version'))).json())?.pkgVersion ?? null; } catch { /* unknown */ }
            post('unsupported', { version, missing });
            return;
        }
        const c = ctx();
        const types = c.eventTypes;
        const pushChat = debounce(() => post('chat', chatState()), 40);
        // The native stage shows the sprites, so the page's own sprite holder hides. Without EXPRESSION_UPDATED
        // (an older SillyTavern) the stage keeps the card art and the page keeps its sprites.
        if (types.EXPRESSION_UPDATED) {
            document.body.classList.add('st-companion-stage-sprites');
            c.eventSource.on(types.EXPRESSION_UPDATED, (event) => { onExpressionUpdated(event); pushChat(); });
        }
        const pushRecent = debounce(() => post('recentChanged', {}), 400);
        const pushSnapshot = debounce(async () => post('snapshot', await snapshot()), 400);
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
            types.GROUP_UPDATED, types.PERSONA_CHANGED, types.PERSONA_CREATED, types.PERSONA_UPDATED, types.PERSONA_DELETED,
            types.PERSONA_RENAMED]) {
            if (type) c.eventSource.on(type, pushSnapshot);
        }
        for (const type of [types.CONNECTION_PROFILE_LOADED, types.PRESET_CHANGED, types.OAI_PRESET_CHANGED_AFTER,
            types.MAIN_API_CHANGED, types.CHATCOMPLETION_SOURCE_CHANGED, types.SETTINGS_UPDATED]) {
            if (type) c.eventSource.on(type, pushAI);
        }
        c.eventSource.on(types.THEME_UPDATED, () => post('theme', themeSettings()));
        c.eventSource.on(types.BACKGROUND_CHANGED, (css) => post('background', { url: backgroundUrl(css) }));
        c.eventSource.on(types.CHAT_CHANGED, () => post('quickReplies', {}));

        watchMessagePresses();
        watchSwipeGestures();
        setPresentation({ mode: 'companion' });
        post('ready', await snapshot());
        pushChat();
    }

    window.STCompanion = { call };

    // SillyTavern's modules load after this script; wait for its context, then for APP_READY (a sticky event).
    // A brand-new server first asks for a persona name, and APP_READY waits for that answer: the app shows
    // full SillyTavern for it instead of waiting on a loading screen.
    let started = false;
    let setupShown = false;
    const wait = setInterval(() => {
        if (!setupShown && document.querySelector('dialog .onboarding')) {
            setupShown = true;
            post('setup', {});
        }
        if (started || !window.SillyTavern?.getContext) return;
        started = true;
        const { eventSource, eventTypes } = ctx();
        eventSource.on(eventTypes.APP_READY, () => {
            clearInterval(wait);
            start().catch((error) => post('unsupported', { version: null, missing: [String(error?.message ?? error)] }));
        });
    }, 100);
})();
