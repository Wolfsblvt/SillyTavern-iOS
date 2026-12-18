// Test fixture for SillyTavern for iOS: seeds the isolated SillyTavern test instance with synthetic characters,
// multiple chats per character, groups, swipes and rich content. All content is invented here.
import zlib from 'node:zlib';

const BASE = process.env.ST_BASE ?? 'http://127.0.0.1:8000';
const DAY = 24 * 60 * 60 * 1000;
const now = Date.now();

// ---------- tiny PNG avatar generator (abstract two-tone, no likeness, no third-party assets) ----------
function png(width, height, pixel) {
    const raw = Buffer.alloc((width * 4 + 1) * height);
    for (let y = 0; y < height; y++) {
        raw[y * (width * 4 + 1)] = 0;
        for (let x = 0; x < width; x++) {
            const [r, g, b, a = 255] = pixel(x, y);
            const o = y * (width * 4 + 1) + 1 + x * 4;
            raw[o] = r; raw[o + 1] = g; raw[o + 2] = b; raw[o + 3] = a;
        }
    }
    const chunk = (type, data) => {
        const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
        const td = Buffer.concat([Buffer.from(type), data]);
        const crc = Buffer.alloc(4); crc.writeUInt32BE(zlib.crc32(td) >>> 0);
        return Buffer.concat([len, td, crc]);
    };
    const ihdr = Buffer.alloc(13);
    ihdr.writeUInt32BE(width, 0); ihdr.writeUInt32BE(height, 4); ihdr[8] = 8; ihdr[9] = 6;
    return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
}
function hsl(h, s, l) {
    const a = s * Math.min(l, 1 - l);
    const f = (n) => { const k = (n + h / 30) % 12; return Math.round(255 * (l - a * Math.max(-1, Math.min(k - 3, 9 - k, 1)))); };
    return [f(0), f(8), f(4)];
}
function avatar(hue, shape) {
    const W = 384, H = 576;
    return png(W, H, (x, y) => {
        const t = y / H;
        let [r, g, b] = hsl((hue + t * 40) % 360, 0.55, 0.28 + t * 0.18);
        const cx = W / 2, cy = H * 0.42;
        const d = Math.hypot(x - cx, y - cy);
        const lit = shape === 0 ? d < 110 : shape === 1 ? (d > 70 && d < 120) : (Math.abs(x - cx) + Math.abs(y - cy) < 130);
        if (lit) [r, g, b] = hsl((hue + 180) % 360, 0.6, 0.72);
        const body = Math.hypot((x - cx) / 1.5, y - H * 1.02) < 170;
        if (body) [r, g, b] = hsl((hue + 180) % 360, 0.45, 0.62);
        return [r, g, b];
    });
}

// An expression sprite: the same abstract figure on a transparent background, its head tinted by mood.
const MOODS = { neutral: 0, joy: 50, sadness: -60 };
function sprite(hue, mood) {
    const W = 256, H = 384;
    const cx = W / 2;
    return png(W, H, (x, y) => {
        const head = Math.hypot(x - cx, y - H * 0.3) < 62;
        const body = Math.hypot((x - cx) / 1.4, y - H * 1.05) < 190;
        if (head) return [...hsl((hue + 180 + MOODS[mood] + 360) % 360, 0.6, 0.7), 255];
        if (body) return [...hsl((hue + 180) % 360, 0.45, 0.58), 255];
        return [0, 0, 0, 0];
    });
}

// ---------- session ----------
let cookie = '';
let csrf = '';
async function init() {
    const res = await fetch(`${BASE}/csrf-token`);
    cookie = res.headers.getSetCookie().map(c => c.split(';')[0]).join('; ');
    csrf = (await res.json()).token;
}
async function post(path, body, isForm = false) {
    const headers = { 'X-CSRF-Token': csrf, Cookie: cookie };
    if (!isForm) headers['Content-Type'] = 'application/json';
    const res = await fetch(`${BASE}${path}`, { method: 'POST', headers, body: isForm ? body : JSON.stringify(body) });
    const text = await res.text();
    if (!res.ok) throw new Error(`${path} -> ${res.status} ${text.slice(0, 200)}`);
    try { return JSON.parse(text); } catch { return text; }
}

// ---------- content ----------
const characters = [
    { name: 'Mirelle Vance', tags: 'fantasy, slow-burn, narrative', fav: true, hue: 205, shape: 0,
        description: 'Keeper of the Saltgrave lighthouse for eleven years. Dry, exact, privately kind. Keeps a logbook she argues with.',
        first_mes: '*The gallery door bangs open on a gust and you half fall into the lamp room. A woman in an oilcloth coat looks up from the lens she is polishing, entirely unsurprised.*\n\n"Two hundred and six steps," *she says.* "Most people give up at the landing with the broken window. What do you want with my light?"',
        alternate_greetings: ['*Low tide. Mirelle is already on the causeway with a bucket and a lantern, and she does not slow down for you.*\n\n"If you are coming, come. The sea keeps appointments better than you do."'] },
    { name: 'Juniper', tags: 'sci-fi, comedy, ship AI', fav: true, hue: 150, shape: 1,
        description: 'Shipmind of the survey vessel KESTREL-7. Competent, theatrical, keeps status panels in every reply.',
        first_mes: 'Good morning, Captain. You slept through two course corrections and one existential crisis. Mine. Shall I put the **status** on screen?' },
    { name: 'Professor Aldous Quill', tags: 'tutor, utility, markdown', fav: false, hue: 35, shape: 2,
        description: 'Retired hydrographer who answers everything as a small lecture with tables, lists and worked code.',
        first_mes: 'Ah, a student. Sit anywhere that is not on the charts. What shall we be *precise* about today?' },
    { name: 'Tomo', tags: 'slice of life, casual, texting', fav: true, hue: 330, shape: 0,
        description: 'Your friend from the night shift. Texts in lowercase, never uses a full stop, always hungry.',
        first_mes: 'hey. you up' },
    { name: 'The Narrator', tags: 'game master, fantasy, group', fav: false, hue: 265, shape: 2,
        description: 'An impartial game master for the Ember Road campaign. Describes the world, asks what you do.',
        first_mes: '*The Ember Road begins, as most things do, at an inn that is slightly too far from anywhere.*' },
    { name: 'Brannoch', tags: 'fantasy, dwarf, group', fav: false, hue: 20, shape: 1,
        description: 'Gruff dwarven smith. Trusts stone, distrusts weather, counts everything twice.',
        first_mes: '"Hmph. You are late. The iron was hot an hour ago."' },
    { name: 'Sister Ilse', tags: 'fantasy, healer, group', fav: false, hue: 95, shape: 0,
        description: 'Travelling healer who listens more than she speaks and hears more than she should.',
        first_mes: '*She looks up from the herbs she is sorting.* "You are favouring the left leg. Sit."' },
    { name: 'Captain Wren Adeyemi', tags: 'sci-fi, drama', fav: false, hue: 185, shape: 2, description: 'Commander of a slow freighter with a fast temper.', first_mes: '"Report. And make it the short version."' },
    { name: 'Old Pell', tags: 'fantasy, mystery', fav: false, hue: 60, shape: 1, description: 'Ferryman who has never once reached the other bank.', first_mes: '*The pole dips. The fog does not thin.* "Coin first. Questions after."' },
    { name: 'Dr. Sana Okafor', tags: 'modern, medical, drama', fav: false, hue: 0, shape: 0, description: 'Night registrar who runs on tea and stubbornness.', first_mes: '"Bed four is yours. Try not to make it interesting."' },
    { name: 'Kestrel', tags: 'cyberpunk, noir', fav: false, hue: 290, shape: 2, description: 'Courier who knows every rooftop in the Lower Ring.', first_mes: '*A figure drops onto the fire escape beside you.* "You the client? You do not look like the client."' },
    { name: 'Marigold & Thistle', tags: 'comedy, fairy tale', fav: false, hue: 48, shape: 1, description: 'Two bickering garden spirits sharing one voice.', first_mes: '"Oh good, a human." "Do not say *oh good*, you do not know that yet."' },
    { name: 'Archivist Nine', tags: 'utility, assistant', fav: false, hue: 220, shape: 0, description: 'A patient index that answers in neat summaries.', first_mes: 'Catalogue open. What are we looking for?' },
    { name: 'Hana Fujimori', tags: 'slice of life, romance', fav: false, hue: 345, shape: 2, description: 'Runs the corner bookshop and recommends by weather.', first_mes: '"Rainy day. So, something with a lighthouse in it."' },
    { name: 'Vex', tags: 'fantasy, villain', fav: false, hue: 310, shape: 1, description: 'A polite antagonist who always offers tea first.', first_mes: '"Do sit. We have so much to disagree about."' },
    { name: 'Rook', tags: 'post-apocalyptic, survival', fav: false, hue: 110, shape: 0, description: 'Scavenger with a hand-drawn map and a rule about strangers.', first_mes: '"Hands where I can see them. Then we talk about water."' },
];

const iso = (t) => new Date(t).toISOString();
const header = (charName) => ({ chat_metadata: {}, user_name: 'unused', character_name: 'unused' });
const userMsg = (text, t) => ({ name: 'User', is_user: true, is_system: false, send_date: iso(t), mes: text, extra: {} });
const charMsg = (name, text, t, more = {}) => ({ name, is_user: false, is_system: false, send_date: iso(t), mes: text, extra: { api: 'custom', model: 'mock-storyteller-1' }, ...more });

function longMirelleChat(start) {
    const beatsUser = ['I ask her how long she has kept the light.', 'I sit where she points and look out at the reef.', 'What is in the logbook?', 'I read the line aloud.', 'Did you know the keeper before you?', 'I offer to carry the oil up tomorrow.', 'I laugh and tell her the sea is never kind on purpose.', 'What happens when the fog comes in?', 'I ask whether she ever leaves the rock.', 'I tell her about the harbour town.'];
    const beatsChar = [
        '*She weighs the question the way she weighs a coil of rope before deciding whether it will hold.*\n\n"Eleven winters. The summers do not count; anyone can keep a light in summer."',
        '*The reef shows its teeth and hides them again. Mirelle watches you watch it.*\n\n"Everyone looks at the white water. The danger is the smooth patch beside it. Remember that and you already know more than the harbourmaster."',
        '"Weather. Oil. Who passed and whether they signalled." *A pause.* "And one sentence a day that is nobody\'s business."',
        '*She listens with her eyes closed.*\n\n"Again, slower. He wrote it slowly, you can tell from the ink."',
        '"I knew his handwriting for a year before I knew his face. That is a strange way round to meet a person. I do not recommend it and I would not trade it."',
        '*That earns you a long, measuring look.*\n\n"Four cans. Forty pounds each. You will hate me by the second landing." *The corner of her mouth moves.* "I will put the kettle on for the third."',
        '"No," *she agrees,* "but it is occasionally kind by accident, and I have decided that is enough to write down."',
        '*She crosses to the brass horn mounted by the stair and rests a hand on it, almost fondly.*\n\n"Then we stop being a light and become a voice. Every ninety seconds, all night. You learn to sleep between the notes."',
        '"Twice a year, for flour and for arguments. The baker supplies both."',
        '*She lets you talk. Somewhere in the middle of it she starts polishing the lens again, which you are beginning to understand is how she listens.*',
    ];
    const chat = [header()];
    let t = start;
    chat.push(charMsg('Mirelle Vance', characters[0].first_mes, t));
    for (let i = 0; i < 70; i++) {
        t += 4 * 60 * 1000 + (i % 7) * 60 * 1000;
        chat.push(userMsg(beatsUser[i % beatsUser.length], t));
        t += 60 * 1000;
        chat.push(charMsg('Mirelle Vance', beatsChar[i % beatsChar.length], t));
    }
    const last = chat.at(-1);
    last.swipes = [last.mes, '*She does not answer at once. The lens turns, and the beam walks out across the water and back.*\n\n"Tell me the part about the bakery again."', '"Hm." *Which, from Mirelle, is nearly applause.*'];
    last.swipe_id = 0;
    last.swipe_info = last.swipes.map(() => ({ send_date: last.send_date, extra: {} }));
    return chat;
}

const juniperPanel = `Already on screen. I took the liberty.

<div style="border:1px solid #3d8f6a;border-radius:10px;padding:10px 12px;font-family:ui-monospace,monospace;font-size:0.85em;background:rgba(20,60,45,0.35)">
<div style="display:flex;justify-content:space-between;margin-bottom:6px"><b>KESTREL-7 // SHIP STATUS</b><span style="color:#7fd1a8">CYCLE 398</span></div>
<div>Hull integrity <span style="float:right">94%</span></div>
<div style="height:6px;border-radius:3px;background:#1d3b30;margin:2px 0 6px"><div style="width:94%;height:6px;border-radius:3px;background:#5fc490"></div></div>
<div>Reactor load <span style="float:right">58%</span></div>
<div style="height:6px;border-radius:3px;background:#1d3b30;margin:2px 0 6px"><div style="width:58%;height:6px;border-radius:3px;background:#e0b45a"></div></div>
<div>Coffee reserves <span style="float:right;color:#e07a6a">critical</span></div>
</div>

<details><summary>Sensor log (2 entries)</summary>

- 03:50 micrometeorite, cosmetic
- 04:02 Captain snoring, structural

</details>`;

const quillLecture = `Certainly. The short version first, then the honest one.

## Spring and neap tides

| Phase | Sun and Moon | Tidal range |
| --- | --- | --- |
| New / full moon | Aligned | **Largest** (spring) |
| Quarter moon | At right angles | *Smallest* (neap) |

\`\`\`js
const range = (high, low) => Number((high - low).toFixed(2));
console.log(range(4.81, 0.62)); // 4.19
\`\`\`

1. "Spring" has nothing to do with the season.
2. The cycle repeats roughly every 14.8 days.
3. Local geography can double the textbook figure.

> Bring a notebook tomorrow. \`pencil\`, not ink; ink runs.

---

Inline maths if you want it: range = high − low.`;

async function main() {
    await init();
    const avatars = {};
    for (const c of characters) {
        const form = new FormData();
        form.set('ch_name', c.name);
        form.set('description', c.description);
        form.set('first_mes', c.first_mes);
        form.set('tags', c.tags);
        form.set('fav', String(c.fav));
        form.set('creator_notes', 'Synthetic research fixture character.');
        for (const g of c.alternate_greetings ?? []) form.append('alternate_greetings', g);
        form.set('avatar', new Blob([avatar(c.hue, c.shape)], { type: 'image/png' }), 'avatar.png');
        avatars[c.name] = await post('/api/characters/create', form, true);
        console.log('character', c.name, '->', avatars[c.name]);
    }

    // Mirelle has expression sprites; everyone else shows card art on the stage.
    const mirelle = characters.find((c) => c.name === 'Mirelle Vance');
    for (const mood of Object.keys(MOODS)) {
        const form = new FormData();
        form.set('name', mirelle.name);
        form.set('label', mood);
        form.set('avatar', new Blob([sprite(mirelle.hue, mood)], { type: 'image/png' }), `${mood}.png`);
        await post('/api/sprites/upload', form, true);
    }
    console.log('sprites', mirelle.name, '->', Object.keys(MOODS).join(', '));

    const saveChat = (name, file, chat) => post('/api/chats/save', { ch_name: name, file_name: file, chat, avatar_url: avatars[name], force: true });
    const setCurrent = (name, file) => post('/api/characters/merge-attributes', { avatar: avatars[name], chat: file });

    // Mirelle: three separate histories
    await saveChat('Mirelle Vance', 'Mirelle Vance - The first climb', longMirelleChat(now - 6 * DAY));
    await saveChat('Mirelle Vance', 'Mirelle Vance - Low tide causeway', [header(),
        charMsg('Mirelle Vance', characters[0].alternate_greetings[0], now - 2 * DAY),
        userMsg('I catch up and ask what the bucket is for.', now - 2 * DAY + 60e3),
        charMsg('Mirelle Vance', '"Mussels, if the gulls have left us any. Lamp glass, if the storm has not." *She holds the lantern lower so you can see the weed on the stones.* "Mind the green ones. They are slick and they hold grudges."', now - 2 * DAY + 120e3),
        userMsg('I slip anyway.', now - 2 * DAY + 180e3),
        charMsg('Mirelle Vance', '*She has your elbow before you finish falling, which suggests she was expecting it.*\n\n"There. Now you have met the causeway properly."', now - 2 * DAY + 240e3),
    ]);
    await saveChat('Mirelle Vance', 'Mirelle Vance - Fog night', [header(),
        charMsg('Mirelle Vance', '*The horn sounds. Ninety seconds. The horn sounds.*\n\n"You are awake," *Mirelle observes, without turning from the window.* "Good. Count with me. It helps."', now - 3 * 60 * 60e3),
        userMsg('I count with her until the kettle boils.', now - 3 * 60 * 60e3 + 90e3),
        charMsg('Mirelle Vance', '"...eighty-eight, eighty-nine." *The horn.* "There. You kept time better than the last apprentice, and he had a watch."', now - 3 * 60 * 60e3 + 180e3),
    ]);
    await setCurrent('Mirelle Vance', 'Mirelle Vance - Fog night');

    // Juniper: HTML-heavy
    await saveChat('Juniper', 'Juniper - Survey leg 14', [header(),
        charMsg('Juniper', characters[1].first_mes, now - 26 * 60 * 60e3),
        userMsg('Status, please.', now - 26 * 60 * 60e3 + 60e3),
        charMsg('Juniper', juniperPanel, now - 26 * 60 * 60e3 + 120e3),
        userMsg('Why is coffee on the status panel?', now - 26 * 60 * 60e3 + 180e3),
        charMsg('Juniper', 'Because, Captain, I have learned which system failures actually ground this ship.', now - 26 * 60 * 60e3 + 240e3),
    ]);
    await saveChat('Juniper', 'Juniper - Docking at Halcyon', [header(),
        charMsg('Juniper', 'Halcyon Station is hailing us. They would like our registry, our cargo manifest and, I quote, "an explanation".', now - 9 * DAY),
        userMsg('Send them the registry. Stall on the rest.', now - 9 * DAY + 60e3),
        charMsg('Juniper', 'Stalling is my *native language*. Transmitting.', now - 9 * DAY + 120e3),
    ]);
    await setCurrent('Juniper', 'Juniper - Survey leg 14');

    await saveChat('Professor Aldous Quill', 'Professor Aldous Quill - Tides', [header(),
        charMsg('Professor Aldous Quill', characters[2].first_mes, now - 4 * DAY),
        userMsg('Explain spring and neap tides, with a table.', now - 4 * DAY + 60e3),
        charMsg('Professor Aldous Quill', quillLecture, now - 4 * DAY + 120e3),
    ]);
    await setCurrent('Professor Aldous Quill', 'Professor Aldous Quill - Tides');

    // Tomo: short texting, two threads
    const tomoLines = [['hey. you up', false], ['unfortunately', true], ['same. want noodles', false], ['it is 2am', true], ['that was not a no', false], ['...the place on 5th?', true], ['see you in ten', false], ['bring cash they do not take cards', false], ['since when', true], ['since the card thing broke. in march', false]];
    let tt = now - 40 * 60e3;
    await saveChat('Tomo', 'Tomo - 2am noodles', [header(), ...tomoLines.map(([text, isUser]) => { tt += 45e3; return isUser ? userMsg(text, tt) : charMsg('Tomo', text, tt); })]);
    await saveChat('Tomo', 'Tomo - moving day', [header(),
        charMsg('Tomo', 'how many boxes is too many boxes', now - 12 * DAY),
        userMsg('How many do you have?', now - 12 * DAY + 60e3),
        charMsg('Tomo', 'i stopped counting at the ones labelled "misc"', now - 12 * DAY + 120e3),
    ]);
    await setCurrent('Tomo', 'Tomo - 2am noodles');

    // Kestrel: the chat that asks which of two connected personas to use (prepare-sillytavern.mjs)
    await saveChat('Kestrel', 'Kestrel - Night run', [header(),
        charMsg('Kestrel', '*A figure drops onto the fire escape beside you.* "You the client? You do not look like the client."', now - 10 * 60e3),
        userMsg('The client could not make it.', now - 9 * 60e3),
        charMsg('Kestrel', '"They never can." *She holds out a hand for the parcel.*', now - 8 * 60e3),
    ]);
    await setCurrent('Kestrel', 'Kestrel - Night run');

    // Groups
    const g = (name, t, text) => charMsg(name, text, t, { original_avatar: avatars[name], force_avatar: `/thumbnail?type=avatar&file=${encodeURIComponent(avatars[name])}` });
    const emberA = String(now - 5000), emberB = String(now - 4000), crew = String(now - 3000);
    await post('/api/groups/create', { name: 'The Ember Road Company', members: ['The Narrator', 'Brannoch', 'Sister Ilse', 'Mirelle Vance'].map(n => avatars[n]), fav: true, chat_id: emberA, chats: [emberA, emberB] });
    await new Promise(r => setTimeout(r, 20));
    await post('/api/groups/create', { name: 'Late Night Crew', members: ['Tomo', 'Juniper'].map(n => avatars[n]), fav: false, chat_id: crew, chats: [crew] });
    let gt = now - 90 * 60e3;
    const step = () => (gt += 70e3);
    await post('/api/chats/group/save', { id: emberA, force: true, chat: [header(),
        g('The Narrator', step(), '*The Ember Road begins, as most things do, at an inn that is slightly too far from anywhere. Rain needles the shutters. Three strangers share your table because there is only one table left.*\n\nWhat do you do?'),
        userMsg('I ask the dwarf what he is carrying under the oilcloth.', step()),
        g('Brannoch', step(), '"An anvil." *He does not elaborate. The bench creaks in agreement.*'),
        g('Sister Ilse', step(), '*Ilse hides a smile in her cup.* "He has carried it from Karrowdeep. I have stopped asking why. You will too."'),
        userMsg('I offer to buy the next round if someone explains the anvil.', step()),
        g('Brannoch', step(), '"Hmph. Two rounds."'),
        g('The Narrator', step(), '*The innkeeper, sensing commerce, appears at your elbow with the speed of a much younger man.*\n\n**Roll for persuasion**, or simply pay him.'),
        g('Mirelle Vance', step(), '*From the corner by the window, a woman in an oilcloth coat speaks without turning round.* "Pay him. It is cheaper than the dice."'),
    ] });
    await post('/api/chats/group/save', { id: emberB, force: true, chat: [header(),
        g('The Narrator', now - 8 * DAY, '*Second day on the road. The toll wall has fallen across the track.*'),
        userMsg('We look for a way around.', now - 8 * DAY + 60e3),
        g('Brannoch', now - 8 * DAY + 120e3, '"Cut, not fallen."'),
    ] });
    await post('/api/chats/group/save', { id: crew, force: true, chat: [header(),
        g('Tomo', now - 30 * 60 * 60e3, 'ok who added the spaceship to the group chat'),
        g('Juniper', now - 30 * 60 * 60e3 + 60e3, 'I added myself. Your security is, and I say this with affection, *decorative*.'),
        userMsg('Be nice, both of you.', now - 30 * 60 * 60e3 + 120e3),
        g('Tomo', now - 30 * 60 * 60e3 + 180e3, 'i am always nice. juniper do you eat noodles'),
    ] });
    console.log('seed complete');
}

main().catch((e) => { console.error(e); process.exit(1); });
