// Optional local review. Present only the three synthetic records printed by the CLI.
import {execFileSync} from 'node:child_process';
import {writeFile, readFile} from 'node:fs/promises';
import {root, preview} from './preview-bundle.mjs';
import path from 'node:path';

const {buildId,output} = await preview();
const fixture = path.join(root,'.test-output','oc2-preview.luau');
if (!(await readFile(fixture,'utf8')).includes(output)) throw Error('Run node scripts/test-preview.mjs first');
const cli = process.env.LUAU_BIN || path.join(root,'.tools/luau',process.platform==='win32'?'luau.exe':'luau');
const log = execFileSync(cli,[fixture],{encoding:'utf8'});
const cases = log.split(/\r?\n/).filter(line=>line.startsWith('[OC2 case]\t')).map(line=>line.split('\t').slice(1));
if (cases.length !== 3 || !log.includes('[OC2] PASS')) throw Error('Expected three passing preview cases');
const html = await readFile(path.join(root,'oc2/tests/review.html'),'utf8');
const dest = path.join(root,'.test-output','OC-2-Preview.html');
await writeFile(dest,html.replace('/*CASES*/',()=>JSON.stringify(cases).replaceAll('<','\\u003c')).replace('__BUILD__',buildId));
console.log(dest);
