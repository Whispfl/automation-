// MS02 is an offline consumer of the existing bundle. Nothing here is bundled.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {preview, root} from './preview-bundle.mjs';

const read = file => readFile(path.join(root, file), 'utf8');
const tool = name => path.join(root, '.tools', 'luau', name + (process.platform === 'win32' ? '.exe' : ''));
const dir = path.join(root, '.test-output');
const {output, local, buildId} = await preview();
assert.equal(await read('dist/OC.lua'), output, 'Rebuild the preview first');
assert.equal(await read('dist/OC.local.lua'), local);
assert.doesNotMatch(local, /MS02|Sequence:observe|requireOC\("progression"\)/i);

const driver = 'oc2/tests/progression.luau';
const cases = 'oc2/tests/progression.spec.luau';
const source = await read(driver);
const tests = await read(cases);
assert.doesNotMatch(source, /\b(?:game|task|require|script|Instance|TaskScheduler|FireServer|InvokeServer)\b/);
assert.doesNotMatch(tests, /\b(?:loadstring|HttpGet|HttpPost|writefile|readfile|require|FireServer|InvokeServer)\b/);
assert(output.trimEnd().endsWith('return entry()'));
// Expose the private module cache as a second return value only in the CLI.
// The exact published constructor still builds the reader, Brain and scheduler.
const harness = [
  await read('oc2/tests/runtime.luau'),
  'local function bundle()', output.trimEnd() + ', requireOC', 'end',
  'local create, moduleFor = bundle()',
  'local Sequence = (function()', source, 'end)()', tests,
].join('\n');
await mkdir(dir, {recursive: true});
const file = path.join(dir, 'oc2-progression.luau');
await writeFile(file, harness);
execFileSync(process.env.LUAU_COMPILE_BIN || tool('luau-compile'), ['--null', driver, cases, file],
  {cwd: root, stdio: 'inherit'});
const run = () => execFileSync(process.env.LUAU_BIN || tool('luau'), [file],
  {cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit']}).replaceAll('\r\n', '\n');
const result = run();
assert.match(result, /^\[MS02\] PASS/m);
assert.equal(run(), result, 'The synthetic trace must be deterministic');
const trace = path.join(dir, 'MS02-trace.txt');
await writeFile(trace, 'OC 2.0 | MS02 | synthetic observations only | preview ' + buildId + '\n' + result);
process.stdout.write(result);
console.log('[MS02] Two identical runs. Trace saved to', trace);
