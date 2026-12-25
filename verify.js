#!/usr/bin/env node
/**
 * Verify the compatibility fix.
 *   Default: the three packages must match the target version, and
 *            dsh.profile.bundles must equal the pre-apply snapshot.
 *   --baseline: post-rollback report mode — print actual versions; bundles must
 *               still equal the snapshot.
 * Exit code 0 = pass; 2 = mismatches.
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

const PROFILE = argValue('--profile')
  || process.env.DSH_PROFILE_DIR
  || path.join(process.env.DSH_HOME || path.join(os.homedir(), '.dsh'), 'profiles', 'desktop');
const VERSION = argValue('--target-version') || process.env.DSH_TARGET_VERSION || '0.2.2-rc.5';
const NM = path.join(PROFILE, 'node_modules', '@deepseek-ai');
const SNAPSHOT = path.join(PROFILE, '.compat-fix-snapshot', 'package.json');
const NAMES = ['dsh-webhook', 'dsh-client-ui-settings', 'dsh-client-ui-slots'];
const BASELINE = process.argv.includes('--baseline');

function readVersion(name) {
  try {
    return JSON.parse(fs.readFileSync(path.join(NM, name, 'package.json'), 'utf8')).version;
  } catch (_) {
    return '(missing)';
  }
}

function readJson(p) {
  return JSON.parse(fs.readFileSync(p, 'utf8'));
}

let ok = true;

console.log(`[verify] ${BASELINE ? 'post-rollback report' : 'post-fix check'} — installed node_modules versions`);
for (const n of NAMES) {
  const got = readVersion(n);
  if (BASELINE) {
    let note = '';
    if (fs.existsSync(SNAPSHOT)) {
      const want = readJson(SNAPSHOT).dependencies[n];
      if (want !== undefined) {
        const pass = got === want;
        if (!pass) ok = false;
        note = `  expected ${want} ${pass ? '(match)' : '(MISMATCH!)'}`;
      } else {
        note = '  (was a transitive dependency; no direct expectation)';
      }
    }
    console.log(`  INFO  ${n}: ${got}${note}`);
  } else {
    const pass = got === VERSION;
    if (!pass) ok = false;
    console.log(`  ${pass ? 'OK  ' : 'FAIL'}  ${n}: ${got}${pass ? '' : `  expected ${VERSION}`}`);
  }
}

console.log('[verify] dsh.profile.bundles integrity');
try {
  const cur = readJson(path.join(PROFILE, 'package.json'));
  const curB = JSON.stringify(cur.dsh && cur.dsh.profile && cur.dsh.profile.bundles);
  if (fs.existsSync(SNAPSHOT)) {
    const base = readJson(SNAPSHOT);
    const baseB = JSON.stringify(base.dsh && base.dsh.profile && base.dsh.profile.bundles);
    const same = curB === baseB;
    if (!same) ok = false;
    console.log(`  ${same ? 'OK  ' : 'FAIL'}  ${same ? 'identical to snapshot (unchanged)' : 'DRIFTED!'}`);
  } else {
    console.log(`  SKIP  no snapshot to compare; current bundle entries=${(cur.dsh?.profile?.bundles || []).length}`);
  }
} catch (e) {
  ok = false;
  console.log(`  FAIL  cannot read bundles: ${e.message}`);
}

console.log(ok ? '[verify] passed' : '[verify] has mismatches');
process.exit(ok ? 0 : 2);