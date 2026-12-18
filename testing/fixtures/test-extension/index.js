// A test extension that puts its interface on the page by hand, as many extensions do: a row of buttons below the
// chat input, a bar above the chat, and a menu and a window straight in the body. None of it uses SillyTavern's classes
// for menus and panels.
const { eventSource, eventTypes } = SillyTavern.getContext();

const add = (parent, html) => {
    parent.insertAdjacentHTML('beforeend', html);
    return parent.lastElementChild;
};

const row = document.createElement('div');
row.innerHTML = '<div id="test_tools" class="interactable fa-solid fa-flask" title="Test tools"></div>';
document.getElementById('nonQRFormItems').after(row);

const bar = document.createElement('div');
bar.id = 'test_bar';
bar.textContent = 'Test bar';
document.getElementById('chat').before(bar);

const menu = add(document.body, `
    <div id="test_menu" style="display: none; position: absolute; bottom: 60px; left: 8px;">
        <div id="test_open" class="interactable">Open window</div>
        <hr>
        <div class="interactable">Do nothing</div>
    </div>`);
const panel = add(document.body, `
    <div id="test_window" style="display: none; position: absolute; inset: 0; background: #222;">
        <h2>Test window</h2>
        <button class="test-close">Close</button>
        <p>No reply has ended yet.</p>
        <textarea></textarea>
    </div>`);

const show = (element, shown) => { element.style.display = shown ? 'block' : 'none'; };
document.addEventListener('click', ({ target }) => show(menu, target.id === 'test_tools'));
menu.querySelector('#test_open').addEventListener('click', () => show(panel, true));
panel.querySelector('.test-close').addEventListener('click', () => show(panel, false));
eventSource.on(eventTypes.GENERATION_ENDED, () => { panel.querySelector('p').textContent = 'A reply has ended.'; });
