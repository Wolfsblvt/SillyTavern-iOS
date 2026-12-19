// Synthetic content for the SillyTavern-iOS mockup. Every character, chat, server and name here
// was written for this mockup. None of it comes from a real card, chat or account.

export const DEVICES = {
    'phone': { label: 'iPhone', w: 402, h: 874, r: 50, sb: 54, kbd: 291, form: 'compact' },
    'duo-out': { label: 'Duo outer', w: 466, h: 678, r: 40, sb: 40, kbd: 258, form: 'compact' },
    'duo-in': { label: 'Duo inner', w: 890, h: 626, r: 30, sb: 34, kbd: 236, form: 'wide' },
    'duo-in-p': { label: 'Duo inner, portrait', w: 626, h: 890, r: 30, sb: 34, kbd: 290, form: 'tall' },
    'ipad': { label: 'iPad', w: 1194, h: 834, r: 26, sb: 30, kbd: 300, form: 'xl' },
    'ipad-half': { label: 'iPad, Split View', w: 594, h: 834, r: 26, sb: 30, kbd: 300, form: 'tall' },
};

export const CHARS = {
    mirelle: {
        name: 'Mirelle Vance', line: 'Keeper of the Skerry light', fav: true, sprites: 28, tags: ['Slow burn', 'Coastal', 'Mystery'],
        about: 'A lighthouse keeper who has not slept a full night in eleven years and resents being called lonely. Dry, exact, kinder than she lets on. Written for long, slow scenes.',
        tint: ['#5cc4d6', '#0b6d80'],
        art: { skin: '#f0c8a8', hair: '#8f3f2c', hair2: '#7a3324', style: 'long', hat: { type: 'beanie', c: '#b3372f', c2: '#c9463c' }, coat: '#22384a', coat2: '#1b2d3c', scarf: '#d9912b', bg: ['#0b1a2a', '#17384d', '#0c2231'], motif: 'lighthouse' },
        greetings: [
            { expr: 'neutral', text: '*The stair winds up through the dark like the inside of a shell. Somewhere above you a door bangs in the wind, and a lantern swings into view.*\n\n“You’re the relief? They said Thursday.” *Mirelle Vance looks you over, rain running off the brim of her cap.* “Well. You’re here now. Mind the ninth step, it lies.”' },
            { expr: 'joy', text: '*You find her on the gallery at dawn, feeding a gull that plainly owns the place.*\n\n“Don’t look at me like that, he was here first.” *She brushes crumbs from her hands and turns.* “You’ll be the new one. Tea’s inside. So is the list of things you’re not to touch.”' },
            { expr: 'worry', text: '*The lamp is dark when you arrive. That is the first thing you notice, and the second is the keeper, on her knees in the clockwork with a wrench between her teeth.*\n\n“If you’re the relief,” *she says around it,* “you’ve picked your moment. Hold this.”' },
        ],
    },
    juniper: {
        name: 'Juniper', line: 'Maintenance mind of the survey ship Calder', fav: true, sprites: 0, tags: ['Sci-fi', 'Comedy'],
        about: 'The ship’s maintenance intelligence, nine years into a five-year survey. Cheerful about most things and precise about the rest. Likes to show its work.',
        tint: ['#58d0c4', '#0b6f66'],
        art: { skin: '#e9d2c0', hair: '#3aa7a0', hair2: '#2a7f7a', style: 'short', hat: { type: 'headset' }, coat: '#2c3440', coat2: '#1f262f', bg: ['#07151a', '#0f2e36', '#0a1e24'], motif: 'port' },
        greetings: [{ expr: 'neutral', text: '“Good morning. It is not morning, but I’ve found people like to be told so.” *The corridor lights come up one panel at a time.* “I’m Juniper. Something on deck seven is humming, and I’d value a second opinion.”' }],
    },
    quill: {
        name: 'Professor Aldous Quill', line: 'Tide tables, sarcasm, tea', sprites: 0, tags: ['Tutor', 'Reference'],
        about: 'A retired hydrographer who answers every question properly and at least one you did not ask. Good for anything that needs a table.',
        tint: ['#e0a458', '#8a5a12'],
        art: { skin: '#e6c3a0', hair: '#cfcfc8', hair2: '#a9a9a4', style: 'short', glasses: true, coat: '#5a4632', coat2: '#473626', scarf: '#7a2f2f', bg: ['#2a1c12', '#4a3220', '#2a1c12'], motif: 'shelves' },
        greetings: [{ expr: 'neutral', text: '*He does not look up from the chart.* “Sit anywhere that isn’t a book. What do you want to know, and how wrong are you about it already?”' }],
    },
    tomo: {
        name: 'Tomo', line: 'Flatmate. Texts like this.', fav: true, sprites: 12, tags: ['Slice of life'],
        about: 'Your flatmate. Short messages, long memory for what is in the fridge. Written for quick, chatty back-and-forth.',
        tint: ['#f2b84b', '#8a5a00'],
        art: { skin: '#f3d3b4', hair: '#2b2b33', hair2: '#1f1f26', style: 'bob', coat: '#e8b84a', coat2: '#d3a23a', bg: ['#f3c9a0', '#e8a87c', '#c9825e'], motif: 'window' },
        greetings: [{ expr: 'joy', text: 'hey. you alive? there’s soup' }],
    },
    marrow: {
        name: 'Captain Isolde Marrow', line: 'Smuggler with a ledger', sprites: 0, tags: ['Adventure', 'Sea'],
        about: 'Runs tea, lamp oil and the occasional passenger past the excise cutters, and keeps honest books about all of it. You have not talked to her yet.',
        tint: ['#e07a8a', '#8f2438'],
        art: { skin: '#c99a78', hair: '#1e1a1a', hair2: '#141111', style: 'long', hat: { type: 'tricorn', c: '#2b2430', c2: '#3a3140' }, coat: '#5b1f2a', coat2: '#44161f', bg: ['#2a2340', '#7a4a5a', '#1a1830'], motif: 'sail' },
        greetings: [
            { expr: 'neutral', text: '*The ledger closes with a snap as you step aboard.*\n\n“Passage is four silver, questions are extra, and I don’t carry anything that ticks.” *Captain Marrow looks at your bag.* “Does that tick?”' },
            { expr: 'joy', text: '*She is laughing before you reach the top of the gangway.*\n\n“You’re the one who walked the causeway. The whole harbour’s heard.” *She holds out a hand.* “Isolde Marrow. I could use someone with that little sense.”' },
        ],
    },
    brannoch: {
        name: 'Brannoch', line: 'Caravan guard, Ember Road Company', sprites: 0, tags: ['Fantasy', 'Group'],
        about: 'The company’s shield and its loudest opinion. Member of the Ember Road Company group.',
        tint: ['#e09a5a', '#8a4a12'],
        art: { skin: '#d9a982', hair: '#a85a2a', hair2: '#8a4720', style: 'short', beard: true, coat: '#4a5a3a', coat2: '#3a472d', bg: ['#101a12', '#22382a', '#0e1710'], motif: 'fire' },
        greetings: [{ expr: 'neutral', text: '“You’re late,” *Brannoch says, without turning from the fire.* “Sit. Eat. Then tell me why.”' }],
    },
    wren: {
        name: 'Wren', line: 'Scout, Ember Road Company', sprites: 0, tags: ['Fantasy', 'Group'],
        about: 'Sees the road two days before anyone else does. Member of the Ember Road Company group.',
        tint: ['#8fd0a0', '#2a6a3c'],
        art: { skin: '#f0cdb0', hair: '#d8b25a', hair2: '#b8943f', style: 'bun', coat: '#3d4f6a', coat2: '#2f3e55', scarf: '#7fae8a', bg: ['#0f1a14', '#1f3a2c', '#0d1711'], motif: 'pines' },
        greetings: [{ expr: 'joy', text: '*Wren drops out of a tree you would have sworn was empty.* “There you are. I’ve been following you since the ford.”' }],
    },
    odile: {
        name: 'Sister Odile', line: 'Chronicler, Ember Road Company', sprites: 0, tags: ['Fantasy', 'Group'],
        about: 'Writes everything down, including what you wish she had not heard. Member of the Ember Road Company group.',
        tint: ['#c0a0e0', '#5a3a8a'],
        art: { skin: '#e8c4a6', hair: '#3a2a2a', hair2: '#2a1e1e', style: 'none', hat: { type: 'hood', c: '#3a2f4a', c2: '#4a3d5e' }, coat: '#3a2f4a', coat2: '#2d2439', bg: ['#15101c', '#2a2036', '#120e18'], motif: 'candle' },
        greetings: [{ expr: 'neutral', text: '*A candle, a book, and a pen that does not stop when you come in.* “Name, please. And spell it the way you’d like to be remembered.”' }],
    },
};

export const GROUPS = {
    ember: { name: 'The Ember Road Company', line: 'Group · Brannoch, Wren, Sister Odile', members: ['brannoch', 'wren', 'odile'], tags: ['Fantasy', 'Group'], about: 'A caravan company three days out from the hill forts. A group chat: each member answers in their own voice.' },
};

export const PERSONAS = [
    { id: 'sam', name: 'Sam', note: 'Relief keeper, new to the coast', colour: '#4a6a8a' },
    { id: 'halden', name: 'Ser Halden', note: 'A tired knight, for the Ember Road', colour: '#7a5a3a' },
    { id: 'pilot', name: 'Pilot Arlo', note: 'Calder crew', colour: '#2f7a72' },
];

// What SillyTavern remembers about personas: one locked to a chat wins, then those connected to the character or
// group, then the default. The Ember Road has two connected personas, so a chat without a lock asks which one.
export const PERSONA_LINKS = { fallback: 'sam', chats: {}, subjects: { ember: ['halden', 'sam'], juniper: ['pilot'] } };

// SillyTavern UI themes as the server reports them. These are the themes SillyTavern ships with (values from its
// default/content/themes); Dark Lite is a new install's. In the app the user's active theme comes from their server.
const rgba = (r, g, b, a = 1) => `rgba(${r}, ${g}, ${b}, ${a})`;
export const ST_THEMES = {
    darkv: { name: 'Dark V 1.0', body: rgba(207, 207, 197), em: rgba(145, 145, 145), underline: rgba(145, 145, 145), quote: rgba(198, 193, 151), blurTint: rgba(29, 33, 40, .9), chatTint: rgba(29, 33, 40, .9), user: rgba(29, 33, 40, .9), bot: rgba(29, 33, 40, .9), shadow: rgba(0, 0, 0, .9), shadowW: 2, border: rgba(0, 0, 0, 1), blur: 13, avatar: 'circle', chat: 'flat', timestamps: false, mesId: false, timer: false },
    cappuccino: { name: 'Cappuccino', body: rgba(235, 235, 235), em: rgba(230, 210, 190), underline: rgba(205, 180, 160), quote: rgba(165, 140, 115), blurTint: rgba(34, 30, 32, .95), chatTint: rgba(50, 45, 50, .75), user: rgba(34, 30, 32, .75), bot: rgba(34, 30, 32, .75), shadow: rgba(0, 0, 0, .3), shadowW: 1, border: rgba(80, 80, 80, .89), blur: 3, avatar: 'circle', chat: 'bubbles', timestamps: true, mesId: true, timer: false },
    macaron: { name: 'Celestial Macaron', body: rgba(229, 175, 162), em: rgba(146, 147, 161), underline: rgba(157, 215, 198), quote: rgba(197, 202, 206), blurTint: rgba(23, 36, 55, .9), chatTint: rgba(18, 26, 40, .9), user: rgba(51, 67, 90, .7), bot: rgba(23, 36, 55, .75), shadow: rgba(0, 0, 0, .3), shadowW: 0, border: rgba(60, 74, 110, .93), blur: 10, avatar: 'circle', chat: 'bubbles', timestamps: true, mesId: true, timer: true },
    azure: { name: 'Azure', body: rgba(171, 198, 223), em: rgba(255, 255, 255), underline: rgba(188, 231, 207), quote: rgba(111, 133, 253), blurTint: rgba(23, 30, 33, .61), chatTint: rgba(23, 23, 23, 0), user: rgba(0, 28, 174, .2), bot: rgba(0, 13, 57, .22), shadow: rgba(0, 0, 0, 1), shadowW: 5, border: rgba(0, 0, 0, .5), blur: 11, avatar: 'rect', chat: 'bubbles', timestamps: true, mesId: true, timer: true },
    darklite: { name: 'Dark Lite (new install)', body: rgba(220, 220, 210), em: rgba(145, 145, 145), underline: rgba(188, 231, 207), quote: rgba(225, 138, 36), blurTint: rgba(23, 23, 23), chatTint: rgba(23, 23, 23), user: rgba(30, 30, 30, .9), bot: rgba(30, 30, 30, .9), shadow: rgba(0, 0, 0, 1), shadowW: 0, border: rgba(0, 0, 0, 1), blur: 10, avatar: 'circle', chat: 'flat', timestamps: true, mesId: false, timer: false },
};
export const AVATAR_STYLES = { circle: 'Circle', square: 'Square', rounded: 'Rounded', rect: 'Rectangle' };
export const CHAT_STYLES = { flat: 'Flat', bubbles: 'Bubbles', document: 'Document' };

export const SERVERS = [
    { id: 'home', name: 'Home server', url: 'https://tavern.example.net', user: 'sam', version: '1.19.1' },
    { id: 'laptop', name: 'Laptop', url: 'http://192.168.0.24:8000', user: 'sam', version: '1.19.1' },
];
export const ACCOUNTS = [{ name: 'sam', note: 'Administrator' }, { name: 'guest', note: 'Shared account' }];
export const PROFILES = [['Main', 'Claude Sonnet 5.5'], ['OpenRouter', 'Gemini 3 Pro'], ['Local', 'KoboldCpp · Mistral Small']];
export const PRESETS = ['Lamp room', 'Tight and literal', 'Loose and long'];

export const QR_SETS = [
    {
        name: 'Evening', scope: 'Global set', items: [
            { id: 'recap', label: 'Recap', icon: 'recap', hint: 'Hidden prompt: summarise the scene as an interjection' },
            { id: 'undo', label: 'Undo last', icon: 'undo', hint: 'Delete the last message' },
            { id: 'skip', label: 'Time skip', hint: '/send *Some hours pass.*' },
            { id: 'dice', label: 'Dice', icon: 'dice', children: [{ id: 'd6', label: 'Roll d6' }, { id: 'd20', label: 'Roll d20' }, { id: 'd100', label: 'Roll d100' }] },
        ],
    },
    { name: 'This character', scope: 'Character set', items: [{ id: 'lamp', label: 'Check the lamp' }, { id: 'weather', label: 'Weather report' }] },
];
export const PINNED = ['recap', 'undo'];
export const findQR = (id, items = QR_SETS.flatMap((s) => s.items)) => items.reduce((hit, q) => hit || (q.id === id ? q : q.children ? findQR(id, q.children) : null), null);

export const COMMANDS = [
    ['/continue', 'Continue the last message'], ['/sys', 'Add a narrator message'], ['/send', 'Add your message without a reply'],
    ['/sendas', 'Speak as another character'], ['/setvar', 'Set a chat variable'], ['/trigger', 'Ask for a reply now'],
    ['/hide', 'Hide messages from the prompt'], ['/persona', 'Switch persona'], ['/bg', 'Change the background'], ['/qr', 'Run a Quick Reply by name'],
];
export const MACROS = ['{{user}}', '{{char}}', '{{roll:d20}}', '{{time}}', '{{lastMessage}}', '{{getvar::…}}'];

const climb = () => [
    { id: 'c1', role: 'ai', time: '21:31', text: CHARS.mirelle.greetings[0].text },
    { id: 'c2', role: 'user', time: '21:33', text: '*I shift the pack on my shoulder and test the ninth step with my boot before trusting it.* “Thursday’s boat never left. I walked the causeway at low tide.”' },
    { id: 'c3', role: 'ai', time: '21:33', extra: 'board', text: '“Walked it.” *She says it flatly, the way you’d repeat a number that can’t be right. Then she laughs, short and surprised, and turns to climb.* “Come up, then. You can read the board while I see to the lamp.”' },
    { id: 'c4', role: 'user', time: '21:36', text: '“What does north-west thirty-one mean for tonight?”' },
    {
        id: 'c5', role: 'ai', time: '21:36', idx: 0, swipes: [
            { expr: 'neutral', text: '“It means nobody sleeps.” *She trims the wick without looking at it, her hands knowing the work.* “Wind like that walks the swell straight onto the Teeth. Any boat that’s late will be looking for us and nothing else.”\n\n*The lamp catches. Light pours through the lens and the whole room turns gold, then dark, then gold.*\n\n“First watch is yours. Count the turns. If it ever stops, you wake me before you so much as breathe.”' },
            { expr: 'joy', text: '*Mirelle doesn’t answer at once. She crosses to the window and lays two fingers on the glass, as if taking the storm’s pulse.*\n\n“It means the sea’s in a mood, and we’re the only polite thing for nine miles.” *A grin, quick as the beam.* “Don’t look so grim. I’ve kept this light through worse with a broken wrist and a cat that hated me. Kettle’s on the left. You’ll want it.”' },
            { expr: 'worry', text: '“Means you picked a fine night to arrive.” *She hands you a brass key on a loop of tarred string.* “Gallery door. You don’t open it unless I say, and you never open it alone.”\n\n*Her voice drops.* “I mean that. The last relief thought I was being dramatic.”' },
        ],
    },
];

export const EARLIER = [
    { id: 'e1', role: 'user', time: '21:12', text: '*The causeway is a spine of black rock with the sea breathing on both sides of it. I keep my eyes on the light and walk.*' },
    { id: 'e2', role: 'ai', time: '21:14', text: '*Halfway across, the tide turns. You hear it before you see it: a hiss, like a kettle a long way off. The lighthouse does not get any closer. It simply gets larger.*' },
    { id: 'e3', role: 'user', time: '21:20', text: '*I run the last stretch.*' },
    { id: 'e4', role: 'ai', time: '21:24', extra: 'image', text: '*The door at the foot of the tower is unlocked. Inside it smells of oil and wet wool and something baking. A voice calls down from very far up.*\n\n“If you’re selling something, I admire the effort!”' },
];

// What extensions keep in view in a chat. `say` stands for what the extension does on a tap.
const LINES = [
    { icon: 'target', from: 'Objective', text: 'Reach the lamp room before the tide turns', say: 'Objective opens its tasks' },
    { icon: 'clock', from: 'Scene Clock', text: 'Day 3, 21:36 · storm from the north-west' },
];

export const CHATS = [
    { id: 'climb', char: 'mirelle', name: 'The first climb', count: 141, when: '21:36', expr: 'neutral', earlier: 136, messages: climb(), lines: LINES },
    {
        id: 'climb-b', char: 'mirelle', name: 'The first climb · branch', branchOf: 'climb', count: 5, when: '21:02', expr: 'worry', messages: [
            ...climb().slice(0, 4),
            { id: 'b5', role: 'ai', time: '21:02', text: '*She doesn’t answer. She is looking past you, at the stair you just climbed.*\n\n“You came alone,” *she says slowly.* “Then who shut the door?”' },
        ],
    },
    {
        id: 'deck', char: 'juniper', name: 'Deck seven hum', count: 24, when: '19:02', unread: true, messages: [
            { id: 'j1', role: 'user', time: '18:58', text: '“Can you show me what the hum looks like in the logs?”' },
            { id: 'j2', role: 'ai', time: '19:02', extra: 'code', reasoning: { secs: 8, text: 'The pump log is the cleanest evidence. Three readings are enough to show the drift; more would bury it. Keep the joke about “mostly”.' }, text: '“Gladly.” *A panel beside the hatch fills with text.* “Here are the last three pump readings. Diagnostics are green. Mostly.”' },
        ],
    },
    {
        id: 'hill', group: 'ember', name: 'The hill road', count: 63, when: 'Tue', messages: [
            { id: 'g1', role: 'ai', who: 'wren', time: '14:10', text: '*Wren comes back down the slope at a run, which she never does.* “Bridge is out. Not washed out. Cut.”' },
            { id: 'g2', role: 'ai', who: 'brannoch', time: '14:10', text: '“Cut by who?” *Brannoch is already reaching for the shield strapped to the wagon.*' },
            { id: 'g3', role: 'user', time: '14:12', text: '“Does it matter yet? Tell me how long the hill adds.”' },
            { id: 'g4', role: 'ai', who: 'odile', time: '14:12', text: '*Sister Odile turns a page without looking up.* “Two days by the last company’s account. They also lost a mule, so make of that what you will.”' },
            { id: 'g5', role: 'ai', who: 'brannoch', time: '14:13', text: '“Then we go round the hill.” *He says it like a man closing a door.*' },
        ],
    },
    {
        id: 'tides', char: 'quill', name: 'Spring tides', count: 18, when: 'Mon', messages: [
            { id: 'q1', role: 'user', time: '10:02', text: '“When is the causeway safe this week?”' },
            { id: 'q2', role: 'ai', time: '10:03', extra: 'tides', text: '“Safe is a strong word for a strip of rock.” *He pushes his glasses up.* “Tides, as promised, in one table. Cross in the two hours either side of low water and not a minute outside it.”' },
        ],
    },
    {
        id: 'soup', char: 'tomo', name: 'groceries', count: 212, when: 'Sun', expr: 'joy', messages: [
            { id: 't1', role: 'ai', time: '18:40', text: 'ok but did you eat' },
            { id: 't2', role: 'user', time: '18:41', text: 'define eat' },
            { id: 't3', role: 'ai', time: '18:41', text: 'a meal. with a plate.' },
            { id: 't4', role: 'user', time: '18:43', text: 'I had crackers over the sink' },
            { id: 't5', role: 'ai', time: '18:43', text: 'that’s not eating that’s *evidence*\n\nsoup’s on the stove. come home' },
        ],
    },
    { id: 'tide', char: 'mirelle', name: 'Low tide causeway', count: 38, when: 'Sunday', messages: [{ id: 'm1', role: 'ai', time: '08:10', text: '*The causeway lies bare for the first time in a week, black and shining.* “Well? You wanted to see it. Go and see it. I’ll watch from here with the rope.”' }] },
    { id: 'fog', char: 'mirelle', name: 'Fog night', count: 12, when: '2 Dec', messages: [{ id: 'f1', role: 'ai', time: '23:55', text: '*The fog signal sounds, counts thirty, and sounds again.* “You stop hearing it after the first year,” *Mirelle says.* “That’s when you should worry.”' }] },
];

export const NEW_SWIPES = [
    { expr: 'worry', text: '*She taps the barometer, frowns, and taps it again as though it might change its mind.*\n\n“It means the glass is falling faster than I like.” *She pulls an oilskin from its peg and holds it out to you.* “Put that on. We’re going to check the storm shutters while we can still stand up out there.”' },
    { expr: 'joy', text: '“It means soup.” *She says it with total seriousness, already reaching for a dented pot.* “Nobody keeps a light on an empty stomach. You chop, I’ll talk, and by the time the wind gets properly rude you’ll know every sound this tower makes.”' },
    { expr: 'neutral', text: '*Mirelle unrolls a chart across the table and pins its corners with a mug, a wrench and her own elbow.*\n\n“Here’s us. Here’s the Teeth. Thirty-one from the north-west puts every late boat on this line.” *Her finger stops.* “So that’s where we point our worry.”' },
];
export const REPLIES = {
    mirelle: [
        { expr: 'joy', text: '*She watches you a moment longer than is comfortable, then nods as if you’d passed something.*\n\n“Good. You ask before you touch. The last one didn’t.” *She pushes a mug across the table, steam curling in the lamp’s slow pulse.* “Drink that. Then I’ll show you how the clockwork wants to be wound.”' },
        { expr: 'neutral', text: '“Later.” *Mirelle holds up a hand, head tilted toward the stair.* “Listen. Hear that? That’s the third stay humming. It only sings when the wind backs west.”\n\n*She is already moving.* “Bring the lantern. And your question. I can answer and climb at the same time.”' },
    ],
    juniper: [{ expr: 'neutral', text: '“Noted, and logged, and slightly worried about.” *The panel dims.* “I’ll watch pump two overnight. If the hum changes key, you’ll be the second to know.”' }],
    quill: [{ expr: 'neutral', text: '“A reasonable question, which is unusual.” *He taps the chart twice.* “The short answer is yes. The long answer has a diagram, and I’m going to draw it whether you like it or not.”' }],
    tomo: [{ expr: 'joy', text: 'good. bring bread\n\nthe nice one not the sad one' }],
    marrow: [{ expr: 'joy', text: '*She studies you over the rim of her cup, and whatever she sees seems to settle it.*\n\n“All right. Stow your bag aft and stay out of the way till we clear the mole.” *A thin smile.* “After that you can be as curious as you like.”' }],
    brannoch: [{ expr: 'neutral', text: '“Fine.” *Brannoch shoulders the shield.* “But I walk in front, and nobody argues about it this time.”' }],
    wren: [{ expr: 'joy', text: '“I’ll go ahead.” *Wren is already tying back her hair.* “Give me till the light goes. If I whistle twice, it’s clear. If I whistle once, run.”' }],
    odile: [{ expr: 'neutral', text: '*The pen scratches for a moment.* “I have that down as agreed. Do speak up now if you’d rather I hadn’t.”' }],
};
export const SUMMARY = 'Night, in the lamp room. Sam arrived on foot across the causeway instead of by Thursday’s boat. Mirelle has lit the lamp and handed over the first watch. Wind north-west 31 knots, tide rising. Still open: the gallery door she warned about.';

export const subject = (id) => CHARS[id] ?? GROUPS[id];
export const subjectId = (chat) => chat.char ?? chat.group;
export const chatById = (id) => CHATS.find((c) => c.id === id);
export const chatsOf = (id) => CHATS.filter((c) => subjectId(c) === id);
export const latestChat = (id) => chatsOf(id)[0];
export const memberChars = (group) => group.members.map((m) => CHARS[m]);
export const ALL_TAGS = [...new Set(Object.values(CHARS).flatMap((c) => c.tags))];
