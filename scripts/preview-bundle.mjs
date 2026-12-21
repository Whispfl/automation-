import {readFile} from 'node:fs/promises';
import path from 'node:path';
import assert from 'node:assert/strict';
import {bundle} from './bundle.mjs';

export const root = path.resolve(import.meta.dirname, '..');
const read = async file => (await readFile(path.join(root,file),'utf8')).replaceAll('\r\n','\n');

// Link only audited, top-level read methods. Keep the frozen OC 1 source unchanged.
// The legacy modules also contain unrelated observers, so never link them wholesale.
async function projection(name, locals, methods) {
  const source = await read('src/OCFoundation/' + name + '.luau');
  const lines = source.split('\n');
  const parts = ['local ' + name + ' = {}', name + '.__index = ' + name];
  if (name === 'AccountStateReader') parts.push('local Players = game:GetService("Players")');
  const declarations = [...locals.map(f => 'local function ' + f + '('),
    ...methods.map(f => 'function ' + name + f + '(')];
  for (const declaration of declarations) {
    const matches = lines.flatMap((line,i) => line.startsWith(declaration) ? [i] : []);
    assert.equal(matches.length,1,declaration);
    const start = matches[0];
    const end = lines[start].endsWith(' end') ? start : lines.indexOf('end',start+1);
    assert(end >= start,declaration);
    parts.push('-- src/OCFoundation/' + name + '.luau:' + (start+1) + '-' + (end+1),
      ...lines.slice(start,end+1));
  }
  parts.push('return ' + name);
  return {name,source:parts.join('\n')};
}

export async function preview() {
  const modules = [
    await projection('AccountStateReader',['copy'],['.new',':_dependency',':GetSnapshot',':GetLiveProfile',':Destroy']),
    await projection('GameKnowledge',['detached'],['.new',':Get',':MasteryContext']),
    await projection('OCBrain',[],['.new',':AnalyzeMastery']),
  ];
  for (const name of ['TaskScheduler','MasteryPolicy'])
    modules.push({name,source:await read('src/OCFoundation/'+name+'.luau')});
  const files = ['OCConfig','AccountPreview','PreviewPlan','PreviewPanel'];
  for (const name of files) modules.push({name,source:await read('oc2/'+name+'.luau')});
  const entry = await read('oc2/OC.luau');
  const result = bundle({modules,entry});
  function annotate(code) {
    return code.replace(/^-- Phase 2:.*$/m,'-- OC 2.0 | Read-only account and goal preview')
      .replace('Edit src/', 'Edit oc2/')
      .replace('-- src/OC.luau','-- oc2/OC.luau')
      .replace(/^-- src\/OCFoundation\/(\w+)\.luau$/gm,(line,name) =>
        files.includes(name) ? '-- oc2/'+name+'.luau' : line);
  }
  const output = annotate(result.output);
  const local = '-- OC 2.0 | Read-only preview\nlocal Config = { GENERAL_SETTINGS = { FULL_AUTO = true, PREVIEW_ONLY = true } }\nlocal function loadPreview()\n'+output+'\nend\nreturn loadPreview()(Config)\n';
  return {output,local,library:annotate(result.library),buildId:result.buildId,files:[...files,'OC']};
}
