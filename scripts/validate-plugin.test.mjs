import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { parseFrontmatter, slugify, checkPlugin } from './validate-plugin.mjs';

function makePlugin(files) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'plugin-'));
  for (const [rel, content] of Object.entries(files)) {
    const full = path.join(dir, rel);
    fs.mkdirSync(path.dirname(full), { recursive: true });
    fs.writeFileSync(full, content);
  }
  return dir;
}

const skill = (name, body = '') => `---\nname: ${name}\ndescription: Does a thing. Use when testing.\n---\n\n${body}\n`;
const resource = '# R\n\n## 2. Bar\n\ntext\n';

test('slugify matches GitHub', () => {
  assert.equal(slugify('4. Security principles'), '4-security-principles');
  assert.equal(slugify('When to use / not use'), 'when-to-use--not-use');
});

test('parses CRLF frontmatter', () => {
  const { data } = parseFrontmatter('---\r\nname: a\r\ndescription: b\r\n---\r\nbody');
  assert.equal(data.name, 'a');
  assert.equal(data.description, 'b');
});

test('accepts a valid plugin', () => {
  const dir = makePlugin({
    'resources/r.md': resource,
    'skills/foo/SKILL.md': skill('foo', 'See [bar](../../resources/r.md#2-bar).'),
  });
  assert.deepEqual(checkPlugin(dir), []);
});

test('reports name mismatch', () => {
  const dir = makePlugin({ 'skills/foo/SKILL.md': skill('bar') });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /skills\/foo\/SKILL\.md/);
  assert.match(errors[0], /name/);
});

test('reports broken anchor', () => {
  const dir = makePlugin({
    'resources/r.md': resource,
    'skills/foo/SKILL.md': skill('foo', 'See [x](../../resources/r.md#9-missing).'),
  });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /9-missing/);
});

test('ignores links in code fences', () => {
  const dir = makePlugin({
    'skills/foo/SKILL.md': skill('foo', '```\n[x](nowhere.md)\n```'),
  });
  assert.deepEqual(checkPlugin(dir), []);
});

test('reports index drift', () => {
  const dir = makePlugin({
    'skills/sf-mode/SKILL.md': skill('sf-mode', '- [A](playbooks/a.md)'),
    'skills/sf-mode/playbooks/a.md': '# A\n',
    'skills/sf-mode/playbooks/b.md': '# B\n',
  });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /b\.md/);
});

test('reports package id', () => {
  const dir = makePlugin({ 'skills/foo/SKILL.md': skill('foo', 'install 04tABCDEFGHIJKL') });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /04t/);
});

const ruleset = (message) =>
  `<?xml version="1.0"?>\n<ruleset name="sfstack-apex">\n  <rule ref="category/apex/performance.xml/AvoidDebugStatements" message="${message}"/>\n</ruleset>\n`;

test('reports ruleset rule without principle', () => {
  const dir = makePlugin({ 'resources/pmd/r.xml': ruleset('x') });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /sfstack:/);
});

test('reports unknown principle in ruleset', () => {
  const dir = makePlugin({ 'resources/pmd/r.xml': ruleset('x (sfstack: principle-nope)') });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /principle-nope/);
});

test('accepts tagged ruleset rule', () => {
  const dir = makePlugin({
    'skills/principle-bulkify/SKILL.md': skill('principle-bulkify'),
    'resources/pmd/r.xml': ruleset('x (sfstack: principle-bulkify)'),
  });
  assert.deepEqual(checkPlugin(dir), []);
});

const schema = (ids) =>
  JSON.stringify({ properties: { frameworks: { properties: Object.fromEntries(ids.map((i) => [i, {}])) } } });

test('reports framework id missing from sf-setup', () => {
  const dir = makePlugin({
    'resources/sfstack.schema.json': schema(['soql-lib', 'rest-client']),
    'skills/sf-setup/SKILL.md': skill('sf-setup', 'Uses `soql-lib`.'),
  });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /rest-client/);
});

test('reports unparseable schema', () => {
  const dir = makePlugin({
    'resources/sfstack.schema.json': '{',
    'skills/sf-setup/SKILL.md': skill('sf-setup'),
  });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /sfstack\.schema\.json/);
});

test('accepts schema ids named in sf-setup', () => {
  const dir = makePlugin({
    'resources/sfstack.schema.json': schema(['soql-lib']),
    'skills/sf-setup/SKILL.md': skill('sf-setup', 'Uses `soql-lib`.'),
  });
  assert.deepEqual(checkPlugin(dir), []);
});

test('accepts matching Claude and Antigravity manifests', () => {
  const manifest = JSON.stringify({ name: 'demo', version: '1.0.0' });
  const dir = makePlugin({
    '.claude-plugin/plugin.json': manifest,
    '.antigravity-plugin/plugin.json': manifest,
  });
  assert.deepEqual(checkPlugin(dir), []);
});

test('reports mismatched Claude and Antigravity manifests', () => {
  const dir = makePlugin({
    '.claude-plugin/plugin.json': JSON.stringify({ name: 'demo', version: '1.0.0' }),
    '.antigravity-plugin/plugin.json': JSON.stringify({ name: 'other', version: '2.0.0' }),
  });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 2);
  assert.match(errors[0], /name/);
  assert.match(errors[1], /version/);
});

test('reports invalid Antigravity manifest JSON', () => {
  const dir = makePlugin({
    '.antigravity-plugin/plugin.json': '{',
  });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /\.antigravity-plugin\/plugin\.json/);
});
