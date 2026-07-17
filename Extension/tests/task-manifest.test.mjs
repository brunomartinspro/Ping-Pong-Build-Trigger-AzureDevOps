import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import path from 'node:path';
import test from 'node:test';

const root = path.resolve(import.meta.dirname, '..');
const readJson = async (file) => JSON.parse(await readFile(path.join(root, file), 'utf8'));

test('extension and task versions stay in sync', async () => {
  const [extension, task] = await Promise.all([readJson('vss-extension.json'), readJson('task/task.json')]);
  assert.equal(extension.version, `${task.version.Major}.${task.version.Minor}.${task.version.Patch}`);
});

test('task declares secure, documented release selection input', async () => {
  const task = await readJson('task/task.json');
  const releaseVersion = task.inputs.find(({ name }) => name === 'releaseVersion');
  assert.deepEqual(releaseVersion && {
    type: releaseVersion.type,
    defaultValue: releaseVersion.defaultValue,
    required: releaseVersion.required,
  }, { type: 'string', defaultValue: 'latest', required: 'false' });
});

test('task script uses the argument-array helper instead of a shell command string', async () => {
  const script = await readFile(path.join(root, 'task/ping-pong-build-trigger.ps1'), 'utf8');
  assert.match(script, /Get-ExecutableArguments/);
  assert.match(script, /& \$executablePath @arguments/);
  assert.doesNotMatch(script, /Start-Process/);
});
