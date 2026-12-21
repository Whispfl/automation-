import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
import assert from 'node:assert/strict';
import path from 'node:path';
import {preview,root} from './preview-bundle.mjs';

const read = file => readFile(path.join(root,file),'utf8');
const {output,local,buildId,files} = await preview();
assert.equal(await read('dist/OC.lua'),output,'Rebuild the distribution');
assert.equal(await read('dist/OC.local.lua'),local);
assert.equal((await preview()).output,output);
assert.doesNotMatch(output,/\b(?:FireServer|InvokeServer|FireClient|HttpGet|HttpPost|loadstring|firetouchinterest|GetObjects|TeleportService|CFrame|MoveTo|GameMechanics|PivotTo|VirtualInputManager|writefile|readfile|RemoteEvent|RemoteFunction|CoreGui|setclipboard|hookfunction|getgc|_G)\b/i);
assert.doesNotMatch(output,/\bscript\.|__OC_BUILD_ID__|Instance\.new\(["'](?:Script|LocalScript|ModuleScript)/);
const tool = name => path.join(root,'.tools','luau',name+(process.platform==='win32'?'.exe':''));
const dir = path.join(root,'.test-output');
await mkdir(dir,{recursive:true});
const test = path.join(dir,'oc2-preview.luau');
const harness = (await read('oc2/tests/runtime.luau'))+'\nlocal function bundle()\n'+output+
  '\nend\nlocal create=bundle()\n'+await read('oc2/tests/preview.luau');
await writeFile(test,harness);
const run = (command,args) => execFileSync(command,args,{cwd:root,stdio:'inherit'});
run(process.env.LUAU_COMPILE_BIN || tool('luau-compile'),['--null',...files.map(f=>'oc2/'+f+'.luau'),'dist/OC.lua','dist/OC.local.lua',test]);
run(process.env.LUAU_BIN || tool('luau'),[test]);
console.log('[OC 2.0] Deterministic build and offline preview passed',buildId);
