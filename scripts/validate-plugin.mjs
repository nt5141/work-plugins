import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export function parseFrontmatter(text) {
  const normalized = text.replace(/\r\n/g, '\n');
  const match = normalized.match(/^---\n([\s\S]*?)\n---\n?([\s\S]*)$/);
  if (!match) return { data: {}, body: normalized };
  const data = {};
  for (const line of match[1].split('\n')) {
    const kv = line.match(/^([A-Za-z0-9_-]+):\s*(.*)$/);
    if (kv) data[kv[1]] = kv[2].trim().replace(/^["']|["']$/g, '');
  }
  return { data, body: match[2] };
}

export function slugify(heading) {
  return heading
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9 _-]/g, '')
    .replace(/ /g, '-');
}

function stripCode(text) {
  const lines = text.replace(/\r\n/g, '\n').split('\n');
  let inFence = false;
  return lines
    .map((line) => {
      if (/^\s*(```|~~~)/.test(line)) {
        inFence = !inFence;
        return '';
      }
      return inFence ? '' : line.replace(/`[^`]*`/g, '');
    })
    .join('\n');
}

function headingSlugs(text) {
  const slugs = new Set();
  for (const line of stripCode(text).split('\n')) {
    const m = line.match(/^#{1,6}\s+(.*?)\s*#*\s*$/);
    if (m) slugs.add(slugify(m[1]));
  }
  return slugs;
}

function links(text) {
  const out = [];
  const re = /\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)/g;
  for (const m of stripCode(text).matchAll(re)) out.push(m[1]);
  return out;
}

function walk(dir) {
  const files = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === 'node_modules' || entry.name === '.git') continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) files.push(...walk(full));
    else files.push(full);
  }
  return files;
}

const rel = (root, file) => path.relative(root, file).split(path.sep).join('/');

function checkFrontmatter(root, errors) {
  const skillsDir = path.join(root, 'skills');
  if (fs.existsSync(skillsDir)) {
    for (const entry of fs.readdirSync(skillsDir, { withFileTypes: true })) {
      if (!entry.isDirectory()) continue;
      const file = path.join(skillsDir, entry.name, 'SKILL.md');
      if (!fs.existsSync(file)) {
        errors.push(`${rel(root, file)}: missing SKILL.md`);
        continue;
      }
      const { data } = parseFrontmatter(fs.readFileSync(file, 'utf8'));
      if (data.name !== entry.name) {
        errors.push(`${rel(root, file)}: frontmatter name "${data.name ?? ''}" must equal folder "${entry.name}"`);
      }
      if (!data.description) errors.push(`${rel(root, file)}: missing description`);
    }
  }
  const agentsDir = path.join(root, 'agents');
  if (fs.existsSync(agentsDir)) {
    for (const name of fs.readdirSync(agentsDir).filter((n) => n.endsWith('.md'))) {
      const file = path.join(agentsDir, name);
      const { data } = parseFrontmatter(fs.readFileSync(file, 'utf8'));
      if (!data.name) errors.push(`${rel(root, file)}: missing name`);
      if (!data.description) errors.push(`${rel(root, file)}: missing description`);
    }
  }
}

function checkLinks(root, file, text, errors) {
  for (const target of links(text)) {
    if (/^(https?:|mailto:)/.test(target)) continue;
    const [filePart, anchor] = target.split('#');
    const resolved = filePart ? path.resolve(path.dirname(file), decodeURIComponent(filePart)) : file;
    if (!fs.existsSync(resolved)) {
      errors.push(`${rel(root, file)}: broken link ${target}`);
      continue;
    }
    if (anchor && resolved.endsWith('.md') && !headingSlugs(fs.readFileSync(resolved, 'utf8')).has(anchor)) {
      errors.push(`${rel(root, file)}: broken anchor ${target}`);
    }
  }
}

function checkModeIndex(root, errors) {
  const modeFile = path.join(root, 'skills', 'sf-mode', 'SKILL.md');
  if (!fs.existsSync(modeFile)) return;
  const linked = links(fs.readFileSync(modeFile, 'utf8'));
  const where = rel(root, modeFile);

  const playbooksDir = path.join(root, 'skills', 'sf-mode', 'playbooks');
  const onDisk = fs.existsSync(playbooksDir) ? fs.readdirSync(playbooksDir).filter((n) => n.endsWith('.md')) : [];
  const listed = new Set(linked.map((l) => l.match(/^playbooks\/([^#]+\.md)/)?.[1]).filter(Boolean));
  for (const name of onDisk) if (!listed.has(name)) errors.push(`${where}: playbook ${name} is not listed`);

  const principleDirs = fs
    .readdirSync(path.join(root, 'skills'))
    .filter((n) => n.startsWith('principle-'));
  const listedPrinciples = new Set(
    linked.map((l) => l.match(/^\.\.\/(principle-[^/]+)\/SKILL\.md/)?.[1]).filter(Boolean),
  );
  for (const name of principleDirs) {
    if (!listedPrinciples.has(name)) errors.push(`${where}: principle ${name} is not listed`);
  }
}

function checkRulesets(root, errors) {
  const pmdDir = path.join(root, 'resources', 'pmd');
  if (!fs.existsSync(pmdDir)) return;
  for (const name of fs.readdirSync(pmdDir).filter((n) => n.endsWith('.xml'))) {
    const file = path.join(pmdDir, name);
    const text = fs.readFileSync(file, 'utf8');
    for (const tag of text.match(/<rule\s[^>]*>/g) ?? []) {
      const label = tag.match(/(?:ref|name)="([^"]+)"/)?.[1] ?? tag;
      const principle = tag.match(/message="[^"]*\(sfstack: (principle-[a-z-]+)\)"/)?.[1];
      if (!principle) {
        errors.push(`${rel(root, file)}: rule ${label} message must end with (sfstack: principle-<name>)`);
      } else if (!fs.existsSync(path.join(root, 'skills', principle, 'SKILL.md'))) {
        errors.push(`${rel(root, file)}: rule ${label} names unknown ${principle}`);
      }
    }
  }
}

function checkFrameworkIds(root, errors) {
  const schemaFile = path.join(root, 'resources', 'sfstack.schema.json');
  if (!fs.existsSync(schemaFile)) return;
  let ids;
  try {
    ids = Object.keys(JSON.parse(fs.readFileSync(schemaFile, 'utf8')).properties?.frameworks?.properties ?? {});
  } catch (e) {
    errors.push(`${rel(root, schemaFile)}: invalid JSON (${e.message})`);
    return;
  }
  const setupFile = path.join(root, 'skills', 'sf-setup', 'SKILL.md');
  if (!fs.existsSync(setupFile)) {
    errors.push(`${rel(root, schemaFile)}: framework ids need ${rel(root, setupFile)}`);
    return;
  }
  const text = fs.readFileSync(setupFile, 'utf8');
  for (const id of ids) {
    if (!text.includes(`\`${id}\``)) errors.push(`${rel(root, setupFile)}: framework id \`${id}\` is not named`);
  }
}

function checkManifests(root, errors) {
  const paths = {
    claude: path.join(root, '.claude-plugin', 'plugin.json'),
    antigravity: path.join(root, '.antigravity-plugin', 'plugin.json'),
  };
  const parsed = {};
  for (const [label, file] of Object.entries(paths)) {
    if (!fs.existsSync(file)) continue;
    try {
      parsed[label] = JSON.parse(fs.readFileSync(file, 'utf8'));
    } catch (e) {
      errors.push(`${rel(root, file)}: invalid JSON (${e.message})`);
    }
  }
  if (parsed.claude && parsed.antigravity) {
    if (parsed.claude.name !== parsed.antigravity.name) {
      errors.push(
        `.antigravity-plugin/plugin.json: name "${parsed.antigravity.name ?? ''}" must match .claude-plugin/plugin.json "${parsed.claude.name ?? ''}"`,
      );
    }
    if (parsed.claude.version !== parsed.antigravity.version) {
      errors.push(
        `.antigravity-plugin/plugin.json: version "${parsed.antigravity.version ?? ''}" must match .claude-plugin/plugin.json "${parsed.claude.version ?? ''}"`,
      );
    }
  }
}

export function checkPlugin(pluginDir) {
  const root = path.resolve(pluginDir);
  const errors = [];
  checkManifests(root, errors);
  checkFrontmatter(root, errors);
  for (const file of walk(root)) {
    if (!/\.(md|json)$/.test(file)) continue;
    const text = fs.readFileSync(file, 'utf8');
    if (/04t[A-Za-z0-9]{12,}/.test(text)) errors.push(`${rel(root, file)}: hard-coded package version id (04t...)`);
    if (file.endsWith('.md')) checkLinks(root, file, text, errors);
  }
  checkModeIndex(root, errors);
  checkRulesets(root, errors);
  checkFrameworkIds(root, errors);
  return errors;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const dir = process.argv[2];
  if (!dir) {
    console.error('usage: node scripts/validate-plugin.mjs <pluginDir>');
    process.exit(2);
  }
  const errors = checkPlugin(dir);
  if (errors.length) {
    for (const e of errors) console.error(e);
    process.exit(1);
  }
  const count = walk(path.resolve(dir)).filter((f) => /\.(md|json)$/.test(f)).length;
  console.log(`ok: ${count} files checked`);
}
