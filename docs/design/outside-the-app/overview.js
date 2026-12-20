// Overview of the "outside the app" prototype: chosen states of index.html side by side, at real size.
const PHONE = [434, 906]; const PHONE_LAND = [906, 434]; const DUO = [498, 710]; const DUO_LAND = [710, 498];
const BOARDS = [
    ['The character widget: three directions', 'The same widget in its small and medium size. A is her picture in her place, B is the cut-out sprite on SillyTavern’s panel, C is a piece of the chat. A and B show nothing but her until an option is switched on.', [
        ['A · Portrait', 'place=home', PHONE],
        ['B · Standing', 'place=home&dir=standing', PHONE],
        ['C · Last line', 'place=home&dir=line&name=1&line=1', PHONE],
    ]],
    ['Only the story changes her', 'The expression is the one her last reply left her with. It does not change with the time of day or with how long the app stayed closed.', [
        ['Joy, with Name on', 'place=home&dir=standing&expr=joy&name=1', PHONE],
        ['Worry, with Name and Last message on', 'place=home&dir=portrait&expr=worry&name=1&line=1', PHONE],
        ['A character without expressions shows her picture', 'place=home&dir=standing&chat=deck&name=1', PHONE],
    ]],
    ['Widget settings, and what iOS does to pictures', 'The settings are the widget’s own, opened by holding it. In the tinted look iOS removes the colour of every picture.', [
        ['Widget settings', 'place=home&edit=1', PHONE],
        ['Tinted look', 'place=home&dir=standing&tint=1&name=1', PHONE],
        ['No chat yet', 'place=home&chat=none', PHONE],
    ]],
    ['Lock Screen: hidden until the phone recognises its owner', 'The default shows nothing of her while the phone is locked. The Lock Screen stays visible after Face ID unlocks, so she appears on it for the owner.', [
        ['Locked · Hidden (default)', 'place=lock&lock=1&reply=none', PHONE],
        ['Locked · Outline', 'place=lock&lock=1&locked=outline&reply=none', PHONE],
        ['Unlocked, with Name on', 'place=lock&name=1&reply=none', PHONE],
    ]],
    ['StandBy', 'iOS removes the widget’s background, so she stands beside the clock. A phone in StandBy is usually locked: with the default she is there only when it sees its owner.', [
        ['Locked · Hidden (default)', 'place=standby&lock=1', PHONE_LAND],
        ['Recognised', 'place=standby&expr=joy', PHONE_LAND],
        ['Night', 'place=standby&night=1&name=1', PHONE_LAND],
        ['C · Last line', 'place=standby&dir=line&name=1&line=1&expr=worry', PHONE_LAND],
    ]],
    ['Reply in progress: Lock Screen', 'Starts when a message is sent and the app is left. iOS counts the time by itself; the app reports only the end.', [
        ['Locked · Generating', 'place=lock&lock=1&reply=gen', PHONE],
        ['Unlocked · Ready', 'place=lock&reply=ready&expr=joy&name=1', PHONE],
        ['Unlocked · Failed', 'place=lock&reply=failed&name=1', PHONE],
    ]],
    ['Reply in progress: Dynamic Island', 'While another app is open. Her face changes to the new expression when the reply is ready.', [
        ['Compact · Generating', 'place=island&dir=standing&reply=gen', PHONE],
        ['Expanded · Generating', 'place=island&dir=standing&reply=gen&island=expanded&name=1', PHONE],
        ['Expanded · Ready', 'place=island&dir=standing&reply=ready&island=expanded&expr=joy&name=1', PHONE],
        ['Minimal', 'place=island&dir=standing&reply=gen&island=minimal', PHONE],
    ]],
    ['iPhone Duo, folded', 'The outer screen. The island sits upright at its side. The StandBy layout is an assumption: Apple has not documented it for the Duo.', [
        ['Home Screen', 'place=home&device=duo&expr=joy', DUO],
        ['Island · Generating', 'place=island&device=duo&dir=standing&reply=gen', DUO],
        ['Lock Screen · Ready', 'place=lock&device=duo&reply=ready&expr=joy&name=1', DUO],
        ['StandBy', 'place=standby&device=duo&expr=joy', DUO_LAND],
    ]],
    ['Opening a chat from outside', 'First tranche. Sending by voice is planned later and is not drawn.', [
        ['Shortcuts and Siri', 'place=system', PHONE],
        ['Search', 'place=system&sys=search', PHONE],
        ['Controls', 'place=system&sys=controls', PHONE],
        ['Share sheet · off by default', 'place=share', PHONE],
    ]],
];

const only = new URLSearchParams(location.hash.slice(1)).get('board');
document.getElementById('boards').innerHTML = BOARDS.map(([title, note, frames], i) => (only && Number(only) !== i + 1 ? '' : `<section class="board"><h2>${title}</h2><p>${note}</p><div class="row">${frames.map(([label, hash, [w, h]]) => `<figure><iframe src="./#${hash}&bare=1" width="${w}" height="${h}" title="${label}" ></iframe><figcaption><a href="./#${hash}">${label}</a></figcaption></figure>`).join('')}</div></section>`)).join('');
