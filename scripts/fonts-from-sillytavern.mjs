#!/usr/bin/env node
// Converts the Noto Sans web fonts that SillyTavern ships (WOFF) into the TrueType files the app bundles.
// Noto Sans is licensed under the SIL Open Font License 1.1; its text sits next to the output.
//
// Usage: node scripts/fonts-from-sillytavern.mjs <path to a SillyTavern checkout>
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateSync } from 'node:zlib';

const FACES = ['Regular', 'Italic', 'SemiBold', 'SemiBoldItalic', 'Bold', 'BoldItalic'];
const root = process.argv[2];
if (!root) {
    console.error('Usage: node scripts/fonts-from-sillytavern.mjs <path to a SillyTavern checkout>');
    process.exit(2);
}
const outDir = join(dirname(fileURLToPath(import.meta.url)), '..', 'SillyTavern', 'Fonts');
mkdirSync(outDir, { recursive: true });

/** WOFF 1.0 to SFNT: each table is zlib-compressed on its own (https://www.w3.org/TR/WOFF/). */
function woffToSfnt(woff) {
    if (woff.toString('ascii', 0, 4) !== 'wOFF') throw new Error('not a WOFF 1.0 file');
    const flavor = woff.readUInt32BE(4);
    const numTables = woff.readUInt16BE(12);
    const tables = [];
    for (let i = 0; i < numTables; i++) {
        const at = 44 + i * 20;
        const tag = woff.toString('ascii', at, at + 4);
        const offset = woff.readUInt32BE(at + 4);
        const compLength = woff.readUInt32BE(at + 8);
        const origLength = woff.readUInt32BE(at + 12);
        const checksum = woff.readUInt32BE(at + 16);
        const raw = woff.subarray(offset, offset + compLength);
        const data = compLength < origLength ? inflateSync(raw) : Buffer.from(raw);
        if (data.length !== origLength) throw new Error(`table ${tag} has the wrong length`);
        tables.push({ tag, checksum, data });
    }
    tables.sort((a, b) => (a.tag < b.tag ? -1 : 1));
    const pow2 = 2 ** Math.floor(Math.log2(numTables));
    const header = Buffer.alloc(12 + numTables * 16);
    header.writeUInt32BE(flavor, 0);
    header.writeUInt16BE(numTables, 4);
    header.writeUInt16BE(pow2 * 16, 6);
    header.writeUInt16BE(Math.log2(pow2), 8);
    header.writeUInt16BE(numTables * 16 - pow2 * 16, 10);
    const chunks = [header];
    let offset = header.length;
    tables.forEach((table, i) => {
        const at = 12 + i * 16;
        header.write(table.tag, at, 'ascii');
        header.writeUInt32BE(table.checksum, at + 4);
        header.writeUInt32BE(offset, at + 8);
        header.writeUInt32BE(table.data.length, at + 12);
        const padded = Buffer.alloc((table.data.length + 3) & ~3);
        table.data.copy(padded);
        chunks.push(padded);
        offset += padded.length;
    });
    return Buffer.concat(chunks);
}

for (const face of FACES) {
    const source = join(root, 'public', 'webfonts', 'NotoSans', `NotoSans-${face}.woff`);
    const target = join(outDir, `NotoSans-${face}.ttf`);
    writeFileSync(target, woffToSfnt(readFileSync(source)));
    console.log(`${face} -> ${target}`);
}
