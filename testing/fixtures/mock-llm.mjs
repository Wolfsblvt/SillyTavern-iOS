// Test fixture for SillyTavern for iOS: a tiny OpenAI-compatible mock so the isolated SillyTavern test instance
// can exercise real generation, streaming, stop, swipes and continue without any provider or key.
// Synthetic text only.
import http from 'node:http';
import zlib from 'node:zlib';

const PORT = Number(process.env.MOCK_LLM_PORT ?? 8124);
const TOKEN_DELAY_MS = Number(process.env.MOCK_LLM_DELAY ?? 45);

const narrative = [
    '*The lamp room smells of brass polish and rain. Mirelle sets the oil can down without looking at it, the way a person does when a thing has lived in the same place for eleven years.*\n\n"You climbed all two hundred and six steps to ask me that?" *She almost smiles.* "Sit. The glass will fog if we both stand here breathing at it."\n\n*Outside, the swell turns over on the reef with the patience of something that has never once been in a hurry. She watches it for a moment longer than the question deserves.*\n\n"The honest answer is that I stopped counting the ships. I count the nights the light stayed lit. It is a smaller number to be proud of, but it is mine."',
    '*She turns the logbook toward you, one finger resting under a line written in a hand much younger than hers.*\n\n"Read that one. No, aloud. I like hearing it in a voice that is not my own."\n\n*The wind finds the gap under the gallery door and worries at it. Somewhere below, the cat makes its opinion of the weather known.*\n\n"There. You hear it? He wrote *the sea was kind today* as though kindness were something the sea did on purpose. I have been arguing with that sentence ever since."',
    '*Mirelle laughs, short and surprised, and immediately looks annoyed at herself for it.*\n\n"That is a terrible idea. Fetch the second lantern. If we are going to do something foolish we will at least be able to see it properly."',
];

const shipStatus = (n) => `Course corrected. You are welcome, by the way.

<div style="border:1px solid #3d8f6a;border-radius:10px;padding:10px 12px;font-family:ui-monospace,monospace;font-size:0.85em;background:rgba(20,60,45,0.35)">
<div style="display:flex;justify-content:space-between;margin-bottom:6px"><b>KESTREL-7 // SHIP STATUS</b><span style="color:#7fd1a8">CYCLE ${400 + n}</span></div>
<div>Hull integrity <span style="float:right">91%</span></div>
<div style="height:6px;border-radius:3px;background:#1d3b30;margin:2px 0 6px"><div style="width:91%;height:6px;border-radius:3px;background:#5fc490"></div></div>
<div>Reactor load <span style="float:right">64%</span></div>
<div style="height:6px;border-radius:3px;background:#1d3b30;margin:2px 0 6px"><div style="width:64%;height:6px;border-radius:3px;background:#e0b45a"></div></div>
<div>Crew morale <span style="float:right;color:#e07a6a">questionable</span></div>
</div>

<details><summary>Sensor log (3 entries)</summary>

- 04:12 debris field, avoided
- 04:40 unidentified ping, bearing 212
- 05:03 you asked me the same question again

</details>

Anything else, Captain, or shall I go back to being *underappreciated*?`;

const lecture = `Good question. Let us be precise about it.

## Three ways to compare the tides

| Method | What it measures | When it fails |
| --- | --- | --- |
| Tide table | Predicted height | Storm surge |
| Staff gauge | Observed height | Nobody is reading it |
| Pressure sensor | Water column weight | Drift over months |

A minimal reading loop looks like this:

\`\`\`python
def read_level(sensor, samples=8):
    values = [sensor.read() for _ in range(samples)]
    return sum(values) / len(values)
\`\`\`

Remember:

1. A prediction is **not** an observation.
2. An observation without a timestamp is *gossip*.
3. Average first, argue second.

> "Measure what is measurable, and make measurable what is not so." A fine motto, as long as you also write down the date.

Shall I set you a short exercise?`;

const texts = [
    'omg yes. also did you see what the bakery put in the window today',
    'ok but hear me out. what if we just did not go',
    'lol. fine. 7pm. bring the umbrella you stole from me',
    'that is the funniest thing you have said all week and it is only tuesday',
];

const groupLines = [
    '*The road narrows where the old toll wall has fallen in. Rain has turned the ruts to brown mirrors, and somewhere ahead a cart bell is ringing with nobody near enough to be ringing it.*\n\nWhat do you do?',
    '"Hmph." *Brannoch squats, lays two fingers against the wet stone and rubs them together.* "Cut, not fallen. Somebody wanted this road shut and wanted it to look like weather."',
    '*Ilse draws her hood back and listens, head tilted.* "The bell is on the east side. And it is not ringing in time with the wind."',
];

/** Longer than any screen, to see where a chat opens. Each begins in its own words, so a test can't take another message for it. */
const longReply = (opening) => [opening, ...Array.from({ length: 24 }, (_, i) => `${i + 1}. ${'One more thing about that evening, as it has to be told in order. '.repeat(3).trim()}`), 'And that is all of it.'].join('\n\n');
const LONG = [[/take your time/i, longReply('So. The long version, then.')], [/take a moment/i, longReply('Fine. From the start.')]];

/** What is answered late: long after iOS has suspended an app in the background, or once the user has left the chat. */
const SLOW = [[/take your time/i, 100_000], [/take a minute/i, 60_000], [/take a breath|take a moment/i, 10_000]];
const pauseFor = (text) => SLOW.find(([words]) => words.test(text))?.[1] ?? 0;
const PICTURE_MS = 5000;
/** Answered with an error every other time, so the next try works. */
const REFUSED = /turn me down/i;
let refusals = 0;

let counter = 0;

function lastUserText({ messages }) {
    const last = Array.isArray(messages) ? messages.filter(m => m.role === 'user').at(-1) : null;
    return (last?.content ?? '').toString().toLowerCase();
}

function pickReply(body) {
    const messages = Array.isArray(body.messages) ? body.messages : [];
    const all = messages.map(m => (typeof m.content === 'string' ? m.content : JSON.stringify(m.content))).join('\n');
    const last = lastUserText(body);
    counter++;
    const long = LONG.find(([words]) => words.test(last))?.[1];
    if (long) return long;
    if (pauseFor(last)) return 'Well. That was worth the wait.';
    if (/status|report|scan/.test(last) || /KESTREL|Juniper/.test(all) && counter % 2 === 0) return shipStatus(counter);
    if (/Juniper/.test(all)) return 'I ran the numbers twice, Captain. The second time was purely to enjoy being right. We have fuel for the jump, air for nine days, and coffee for *two*, which I am told is the real emergency.';
    if (/Quill/.test(all) || /table|explain|code/.test(last)) return lecture;
    if (/Tomo/.test(all)) return texts[counter % texts.length];
    if (/Ember Road|Brannoch|Narrator/.test(all)) return groupLines[counter % groupLines.length];
    return narrative[counter % narrative.length];
}

/** A picture for Image Generation: a plain gradient, 512 by 768. */
function drawPicture(width = 512, height = 768) {
    const rows = Buffer.alloc((width * 3 + 1) * height);
    for (let y = 0; y < height; y++) {
        for (let x = 0; x < width; x++) rows.set([40 + x / 4, 60 + y / 6, 130], y * (width * 3 + 1) + 1 + x * 3);
    }
    const uint32 = (value) => { const bytes = Buffer.alloc(4); bytes.writeUInt32BE(value); return bytes; };
    const chunk = (type, data) => {
        const content = Buffer.concat([Buffer.from(type), data]);
        return Buffer.concat([uint32(data.length), content, uint32(zlib.crc32(content))]);
    };
    const header = Buffer.concat([uint32(width), uint32(height), Buffer.from([8, 2, 0, 0, 0])]);
    const signature = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
    return Buffer.concat([signature, chunk('IHDR', header), chunk('IDAT', zlib.deflateSync(rows)), chunk('IEND', Buffer.alloc(0))]);
}

/** A long reply goes out by the paragraph. Word by word, it would take another minute and a half. */
const tokenize = (text) => text.match(LONG.some(([, reply]) => reply === text) ? /\n+|[^\n]+/g : /\s+|[^\s]+/g) ?? [text];
const sleep = (ms) => new Promise(r => setTimeout(r, ms));

const server = http.createServer(async (req, res) => {
    const url = new URL(req.url, `http://${req.headers.host}`);
    if (req.method === 'GET' && url.pathname.endsWith('/models')) {
        res.writeHead(200, { 'Content-Type': 'application/json' });
        return res.end(JSON.stringify({ object: 'list', data: [{ id: 'mock-storyteller-1', object: 'model', owned_by: 'research-fixture' }] }));
    }
    if (req.method === 'POST' && url.pathname.endsWith('/chat/completions')) {
        let raw = '';
        for await (const chunk of req) raw += chunk;
        let body = {};
        try { body = JSON.parse(raw); } catch { /* keep empty */ }
        const reply = pickReply(body);
        const id = `chatcmpl-mock-${Date.now()}`;
        const pause = pauseFor(lastUserText(body));
        if (REFUSED.test(lastUserText(body)) && ++refusals % 2) {
            await sleep(500);
            res.writeHead(429, { 'Content-Type': 'application/json' });
            return res.end(JSON.stringify({ error: { message: 'Too many requests. The mock model wants a break.' } }));
        }
        if (!body.stream) {
            await sleep(600 + pause);
            res.writeHead(200, { 'Content-Type': 'application/json' });
            return res.end(JSON.stringify({ id, object: 'chat.completion', model: 'mock-storyteller-1', choices: [{ index: 0, message: { role: 'assistant', content: reply }, finish_reason: 'stop' }], usage: { prompt_tokens: 0, completion_tokens: 0, total_tokens: 0 } }));
        }
        res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache', Connection: 'keep-alive' });
        let closed = false;
        res.on('close', () => { closed = true; });
        await sleep(500 + pause);
        for (const token of tokenize(reply)) {
            if (closed) return;
            res.write(`data: ${JSON.stringify({ id, object: 'chat.completion.chunk', model: 'mock-storyteller-1', choices: [{ index: 0, delta: { content: token }, finish_reason: null }] })}\n\n`);
            await sleep(TOKEN_DELAY_MS);
        }
        if (closed) return;
        res.write(`data: ${JSON.stringify({ id, object: 'chat.completion.chunk', model: 'mock-storyteller-1', choices: [{ index: 0, delta: {}, finish_reason: 'stop' }] })}\n\n`);
        res.write('data: [DONE]\n\n');
        return res.end();
    }
    // The little of the SD WebUI API that SillyTavern needs to make a picture.
    if (url.pathname.startsWith('/sdapi/v1/')) {
        const isPicture = url.pathname.endsWith('/txt2img');
        if (isPicture) {
            let raw = '';
            for await (const chunk of req) raw += chunk;
            await sleep(PICTURE_MS + pauseFor(raw));
        }
        res.writeHead(200, { 'Content-Type': 'application/json' });
        return res.end(JSON.stringify(isPicture ? { images: [drawPicture().toString('base64')] } : url.pathname.endsWith('/options') ? {} : []));
    }
    res.writeHead(404, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ error: { message: 'mock: not found' } }));
});

server.listen(PORT, '127.0.0.1', () => console.log(`mock-llm listening on http://127.0.0.1:${PORT}/v1`));
