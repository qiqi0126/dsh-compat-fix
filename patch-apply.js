#!/usr/bin/env node
/**
 * Align three @deepseek-ai dependencies in the DSH profile package.json to the
 * target host version (default 0.2.2-rc.5). Idempotent; --dry-run only reports.
 *
 * Profile resolution: --profile <dir> | DSH_PROFILE_DIR | %DSH_HOME%/.dsh | ~/.dsh
 */
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');

function argValue(flag) {
  const i = process.argv.indexOf(flag);
  return i >= 0 && i + 1 < process.argv.length ? process.argv[i + 1] : undefined;
}

const PROFILE_DIR = argValue('--profile')
  || process.env.DSH_PROFILE_DIR
  || path.join(process.env.DSH_HOME || path.join(os.homedir(), '.dsh'), 'profiles', 'desktop');
const VERSION = argValue('--target-version') || process.env.DSH_TARGET_VERSION || '0.2.2-rc.5';
const PKG = path.join(PROFILE_DIR, 'package.json');
const DRY = process.argv.includes('--dry-run');

const NAMES = [
  '@deepseek-ai/dsh-webhook',
  '@deepseek-ai/dsh-client-ui-settings',
  '@deepseek-ai/dsh-client-ui-slots',
];

// Keep keys in code-point order, matching the original profile package.json.
function sortKeys(obj) {
  const out = {};
  for (const k of Object.keys(obj).sort((a, b) => (a < b ? -1 : a > b ? 1 : 0))) out[k] = obj[k];
  return out;
}

function main() {
  if (!fs.existsSync(PKG)) {
    console.error('FATAL: package.json not found at ' + PKG);
    process.exit(1);
  }
  const raw = fs.readFileSync(PKG, 'utf8');
  const eol = raw.includes('\r\n') ? '\r\n' : '\n';
  const obj = JSON.parse(raw);

  if (!obj.dependencies || typeof obj.dependencies !== 'object') {
    console.error('FATAL: package.json has no dependencies section');
    process.exit(1);
  }

  const changes = [];
  for (const name of NAMES) {
    const before = obj.dependencies[name];
    if (before !== VERSION) {
      changes.push(`  ${name}: ${before === undefined ? '(not declared)' : before} -> ${VERSION}`);
      obj.dependencies[name] = VERSION;
    }
  }

  if (changes.length === 0) {
    console.log('[patch] package.json is already at the target state; nothing written');
    return;
  }

  console.log('[patch] planned changes:');
  console.log(changes.join('\n'));

  if (DRY) {
    console.log('[patch] --dry-run: no files written');
    return;
  }

  obj.dependencies = sortKeys(obj.dependencies);
  const out = JSON.stringify(obj, null, 2).replace(/\n/g, eol) + eol;
  fs.writeFileSync(PKG, out, 'utf8');
  console.log('[patch] package.json updated');
}

main();