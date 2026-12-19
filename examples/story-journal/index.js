// Story Journal keeps short notes with a chat. It shows how an extension works in a browser and in the iOS app
// with the same code. See docs/extension-guide.md.

const ID = 'story-journal';
const { actions, statusLines, eventSource, eventTypes, Popup, POPUP_TYPE } = SillyTavern.getContext();

/** The notes of the open chat. They are saved with it, so always read them from the current context. */
const notes = () => SillyTavern.getContext().chatMetadata[ID] ?? [];

async function saveNotes(changed) {
    const context = SillyTavern.getContext();
    context.chatMetadata[ID] = changed;
    showLatest();
    await context.saveMetadata();
}

/** Keeps the latest note in view. SillyTavern versions without status lines skip this. */
function showLatest() {
    const latest = notes().at(-1);
    if (latest) statusLines?.set(`${ID}:latest`, { label: 'Story Journal', text: latest, icon: 'fa-book', run: openJournal });
    else statusLines?.remove(`${ID}:latest`);
}

/** Asks for text only, so the app shows this as a dialog of its own. */
async function addNote({ messageId }) {
    const { chat, getCurrentChatId } = SillyTavern.getContext();
    const chatId = getCurrentChatId();
    const suggestion = chat[messageId].mes.split('\n')[0].slice(0, 80);
    const note = await Popup.show.input('Add to journal', 'What should be remembered?', suggestion);
    // The user can be in another chat by the time they answer.
    if (note && getCurrentChatId() === chatId) await saveNotes([...notes(), note]);
}

/** Has buttons in its content, so the app shows SillyTavern's popup. */
async function openJournal() {
    const list = document.createElement('div');
    list.className = 'story_journal';

    const render = () => {
        list.replaceChildren(...notes().map((note, index) => {
            const row = document.createElement('div');
            const text = document.createElement('span');
            text.textContent = note;
            const remove = document.createElement('button');
            remove.className = 'menu_button fa-solid fa-trash-can';
            remove.title = 'Remove note';
            // The icon is text to a screen reader, and comes before the title.
            remove.ariaLabel = 'Remove note';
            remove.addEventListener('click', async () => {
                await saveNotes(notes().filter((_, i) => i !== index));
                render();
            });
            row.append(text, remove);
            return row;
        }));
        if (!notes().length) list.textContent = 'No notes yet. Add one from the buttons of a message.';
    };

    render();
    await new Popup(list, POPUP_TYPE.TEXT, '', { okButton: 'Close', allowVerticalScrolling: true }).show();
}

/** SillyTavern calls this once, as the manifest says. */
export function activate() {
    // Each becomes a button in its place, and a row in the menus of the app.
    actions?.register(`${ID}:open`, { place: 'wand', label: 'Story journal', icon: 'fa-book', run: openJournal });
    actions?.register(`${ID}:add`, { place: 'message', label: 'Add to journal', icon: 'fa-bookmark', run: addNote });

    eventSource.on(eventTypes.CHAT_CHANGED, showLatest);
}
