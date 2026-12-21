import {mkdir, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {preview, root} from './preview-bundle.mjs';

const {output, local, buildId} = await preview();
await mkdir(path.join(root, 'dist'), {recursive: true});
await writeFile(path.join(root, 'dist/OC.lua'), output);
await writeFile(path.join(root, 'dist/OC.local.lua'), local);
console.log('[OC 2.0] Read-only preview', buildId, Buffer.byteLength(output), 'bytes');
