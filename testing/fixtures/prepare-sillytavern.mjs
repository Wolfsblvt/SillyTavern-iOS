// Test fixture for SillyTavern for iOS: prepares a disposable SillyTavern checkout before its first start.
// It skips the first-run persona prompt and points Chat Completion at the local mock model (mock-llm.mjs),
// by editing the default settings a fresh user copies. Never run this on a real SillyTavern.
//
// Usage: node testing/fixtures/prepare-sillytavern.mjs <SillyTavern checkout> [mock model URL]
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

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
settings.power_user = { ...settings.power_user, auto_connect: true };
settings.oai_settings = {
    ...settings.oai_settings,
    chat_completion_source: 'custom',
    custom_url: mockUrl,
    custom_model: 'mock-storyteller-1',
    stream_openai: true,
};
// There is no classifier in the test instance, so Character Expressions shows the fallback expression.
settings.extension_settings = {
    ...settings.extension_settings,
    expressions: { ...settings.extension_settings?.expressions, fallback_expression: 'joy' },
};
writeFileSync(file, JSON.stringify(settings, null, 4));
console.log(`Prepared ${file}: no first-run prompt, Chat Completion on ${mockUrl}, fallback expression joy`);
