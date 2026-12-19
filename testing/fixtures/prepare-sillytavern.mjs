// Test fixture for SillyTavern for iOS: prepares a disposable SillyTavern checkout before its first start.
// It skips the first-run persona prompt and points Chat Completion at the local mock model (mock-llm.mjs),
// by editing the default settings a fresh user copies. Never run this on a real SillyTavern.
//
// Usage: node testing/fixtures/prepare-sillytavern.mjs <SillyTavern checkout> [mock model URL]
import { copyFileSync, cpSync, readFileSync, writeFileSync } from 'node:fs';
import { basename, join } from 'node:path';

const root = process.argv[2];
const mockUrl = process.argv[3] ?? 'http://127.0.0.1:8124/v1';
if (!root) {
    console.error('Usage: node testing/fixtures/prepare-sillytavern.mjs <SillyTavern checkout> [mock model URL]');
    process.exit(2);
}

const file = join(root, 'default', 'content', 'settings.json');
const settings = JSON.parse(readFileSync(file, 'utf8'));
settings.firstRun = false;
settings.main_api = 'openai';
// Two personas connected to one character, so opening Kestrel's chat asks which one to use.
const personas = { 'sam.png': ['Sam', 'Relief keeper, new to the coast.'], 'ser-halden.png': ['Ser Halden', 'A tired knight.'] };
settings.power_user = {
    ...settings.power_user,
    auto_connect: true,
    persona_allow_multi_connections: true,
    personas: { ...settings.power_user?.personas, ...Object.fromEntries(Object.entries(personas).map(([avatar, [name]]) => [avatar, name])) },
    persona_descriptions: {
        ...settings.power_user?.persona_descriptions,
        ...Object.fromEntries(Object.entries(personas).map(([avatar, [, description]]) => [
            avatar, { description, position: 0, connections: [{ type: 'character', id: 'Kestrel.png' }] },
        ])),
    },
};
settings.oai_settings = {
    ...settings.oai_settings,
    chat_completion_source: 'custom',
    custom_url: mockUrl,
    custom_model: 'mock-storyteller-1',
    stream_openai: true,
};
// There is no classifier in the test instance, so Character Expressions shows the fallback expression.
// Image Generation asks the mock model too, which answers like the SD WebUI.
settings.extension_settings = {
    ...settings.extension_settings,
    expressions: { ...settings.extension_settings?.expressions, fallback_expression: 'joy' },
    sd: { ...settings.extension_settings?.sd, source: 'auto', auto_url: new URL(mockUrl).origin },
};
writeFileSync(file, JSON.stringify(settings, null, 4));

// SillyTavern copies the persona pictures named in its content index to a new user.
const content = join(root, 'default', 'content');
const index = JSON.parse(readFileSync(join(content, 'index.json'), 'utf8'));
for (const avatar of Object.keys(personas)) {
    copyFileSync(join(content, 'user-default.png'), join(content, avatar));
    index.push({ filename: avatar, type: 'avatar' });
}
writeFileSync(join(content, 'index.json'), JSON.stringify(index, null, 4));
// An extension that adds its interface to the page by hand, and the guide's example, which uses SillyTavern's calls.
for (const source of [join(import.meta.dirname, 'test-extension'), join(import.meta.dirname, '..', '..', 'examples', 'story-journal')]) {
    cpSync(source, join(root, 'public', 'scripts', 'extensions', 'third-party', basename(source)), { recursive: true });
}
console.log(`Prepared ${file}: no first-run prompt, Chat Completion on ${mockUrl}, fallback expression joy, two personas for Kestrel, test extension, Story Journal`);
