import test from 'node:test'
import assert from 'node:assert/strict'
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, existsSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join, dirname } from 'node:path'
import { fileURLToPath } from 'node:url'
import { spawnSync } from 'node:child_process'

const root = dirname(dirname(fileURLToPath(import.meta.url)))
const patch = join(root, 'patch-apply.js')
const verify = join(root, 'verify.js')
const TARGET = '0.2.2-rc.5'

function run(script, args) {
  return spawnSync(process.execPath, [script, ...args], { encoding: 'utf8' })
}

function makeProfile(versions, bundles = ['official', 'demo']) {
  const profile = mkdtempSync(join(tmpdir(), 'dsh-compat-fix-test-'))
  const deps = { '@deepseek-ai/dsh-webhook': versions[0], '@deepseek-ai/dsh-client-ui-settings': versions[1], '@deepseek-ai/dsh-client-ui-slots': versions[2], 'other-pkg': '1.0.0' }
  writeFileSync(join(profile, 'package.json'), JSON.stringify({ name: 'profile', dependencies: deps, dsh: { profile: { bundles } } }, null, 2) + '\n')
  return profile
}

test('patch-apply --dry-run reports changes without writing', () => {
  const profile = makeProfile(['0.2.1-rc.5', '0.1.7-rc.1', '0.1.7-rc.1'])
  try {
    const before = readFileSync(join(profile, 'package.json'), 'utf8')
    const res = run(patch, ['--profile', profile, '--target-version', TARGET, '--dry-run'])
    assert.equal(res.status, 0, res.stderr)
    assert.match(res.stdout, /dsh-webhook: 0\.2\.1-rc\.5 -> 0\.2\.2-rc\.5/)
    assert.equal(readFileSync(join(profile, 'package.json'), 'utf8'), before)
  } finally {
    rmSync(profile, { recursive: true, force: true })
  }
})

test('patch-apply aligns dependencies idempotently and preserves other keys', () => {
  const profile = makeProfile(['0.2.1-rc.5', undefined, undefined])
  try {
    const first = run(patch, ['--profile', profile, '--target-version', TARGET])
    assert.equal(first.status, 0, first.stderr)
    const pkg = JSON.parse(readFileSync(join(profile, 'package.json'), 'utf8'))
    assert.equal(pkg.dependencies['@deepseek-ai/dsh-webhook'], TARGET)
    assert.equal(pkg.dependencies['@deepseek-ai/dsh-client-ui-settings'], TARGET)
    assert.equal(pkg.dependencies['@deepseek-ai/dsh-client-ui-slots'], TARGET)
    assert.equal(pkg.dependencies['other-pkg'], '1.0.0')
    const second = run(patch, ['--profile', profile, '--target-version', TARGET])
    assert.equal(second.status, 0, second.stderr)
    assert.match(second.stdout, /already at the target state/)
  } finally {
    rmSync(profile, { recursive: true, force: true })
  }
})

test('verify passes when installed versions and bundles match, and fails on drift', () => {
  const profile = makeProfile(['0.2.1-rc.5', '0.1.7-rc.1', '0.1.7-rc.1'])
  try {
    // Snapshot the original profile the same way apply.ps1 does.
    mkdirSync(join(profile, '.compat-fix-snapshot'), { recursive: true })
    writeFileSync(join(profile, '.compat-fix-snapshot', 'package.json'), readFileSync(join(profile, 'package.json')))
    run(patch, ['--profile', profile, '--target-version', TARGET])
    for (const n of ['dsh-webhook', 'dsh-client-ui-settings', 'dsh-client-ui-slots']) {
      const dir = join(profile, 'node_modules', '@deepseek-ai', n)
      mkdirSync(dir, { recursive: true })
      writeFileSync(join(dir, 'package.json'), JSON.stringify({ name: n, version: TARGET }))
    }
    const ok = run(verify, ['--profile', profile, '--target-version', TARGET])
    assert.equal(ok.status, 0, ok.stdout + ok.stderr)
    assert.match(ok.stdout, /\[verify\] passed/)

    // Reordering bundles counts as drift.
    const p = join(profile, 'package.json')
    const obj = JSON.parse(readFileSync(p, 'utf8'))
    obj.dsh.profile.bundles = ['demo', 'official']
    writeFileSync(p, JSON.stringify(obj, null, 2) + '\n')
    const bad = run(verify, ['--profile', profile, '--target-version', TARGET])
    assert.equal(bad.status, 2)
    assert.match(bad.stdout, /DRIFTED!/)
    assert.ok(existsSync(join(profile, '.compat-fix-snapshot', 'package.json')))
  } finally {
    rmSync(profile, { recursive: true, force: true })
  }
})