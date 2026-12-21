// The old suites verify their exact script tree, examples, dist and release pins.
// Run that unchanged tree in an isolated, local-only checkout.
import {execFileSync} from 'node:child_process';
import {existsSync, mkdirSync, copyFileSync} from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';

const base = '7284f7872dc3eb438c46385922b6c919ed2e0680';
const root = path.resolve(import.meta.dirname, '..');
const cwd = path.join(root, '.test-output', 'legacy-' + base.slice(0, 7));
const git = (dir, ...args) => execFileSync('git', args, {cwd: dir, encoding: 'utf8'}).trim();
git(root, 'diff', '--exit-code', base, '--', 'src', 'tests', 'examples', 'scripts/bundle.mjs');
if (!existsSync(path.join(cwd, '.git'))) {
  mkdirSync(path.dirname(cwd), {recursive:true});
  git(root, 'clone', '--quiet', '--no-checkout', '--local', '--no-hardlinks', root, cwd);
  git(cwd, 'checkout', '--quiet', '--detach', base);
}
assert.equal(git(cwd, 'rev-parse', 'HEAD'), base);
git(cwd, 'diff', '--exit-code', base);
const tool = name => path.join(root, '.tools', 'luau', name + (process.platform === 'win32' ? '.exe' : ''));
// A frozen Phase 4 suite uses these two literal paths even when LUAU_BIN is set.
mkdirSync(path.join(cwd,'.tools/luau'), {recursive:true});
for (const [name,bin] of [['luau',process.env.LUAU_BIN],['luau-compile',process.env.LUAU_COMPILE_BIN]]) {
  copyFileSync(bin || tool(name), path.join(cwd,'.tools/luau',name+'.exe'));
}
execFileSync(process.execPath, ['scripts/test.mjs'], {cwd, stdio:'inherit', env:{
  ...process.env, LUAU_BIN:process.env.LUAU_BIN || tool('luau'),
  LUAU_COMPILE_BIN:process.env.LUAU_COMPILE_BIN || tool('luau-compile')
}});
