import { test } from 'node:test'
import assert from 'node:assert/strict'
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'
import { spawnSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'

const CLI = fileURLToPath(new URL('../bin/temp.js', import.meta.url))

function run(...args) {
  return spawnSync(process.execPath, [CLI, ...args], { encoding: 'utf8' })
}

function assertConverts(arg, expected, ...rest) {
  const { stdout, stderr, status } = run(arg, ...rest)
  assert.equal(stdout, `${expected}\n`)
  assert.equal(stderr, '')
  assert.equal(status, 0)
}

function assertRejects(args, reason) {
  const { stdout, stderr, status } = run(...args)
  assert.equal(stdout, '')
  const lines = stderr.split('\n')
  assert.equal(lines[0], `temp: ${reason}`)
  assert.match(lines[1], /^usage: /)
  assert.equal(lines[2], '')
  assert.equal(lines.length, 3)
  assert.equal(status, 1)
}

test('converts Celsius to Fahrenheit', () => {
  assertConverts('100C', '212.0°F')
})

test('converts Fahrenheit to Celsius', () => {
  assertConverts('212F', '100.0°C')
})

test('accepts negative and decimal values', () => {
  assertConverts('-40C', '-40.0°F')
  assertConverts('37.5C', '99.5°F')
})

test('converts Kelvin to Celsius', () => {
  assertConverts('300K', '26.9°C')
})

test('accepts lowercase unit letters', () => {
  assertConverts('100c', '212.0°F')
  assertConverts('212f', '100.0°C')
  assertConverts('300k', '26.9°C')
})

test('rounds to the chosen precision', () => {
  assertConverts('100C', '212°F', '--precision', '0')
  assertConverts('100C', '212.00°F', '--precision', '2')
  assertConverts('300K', '26.850000°C', '--precision', '6')
  assertConverts('37.5c', '99.5°F', '--precision', '1')
  assertConverts('37.55C', '99.59°F', '--precision', '2')
})

test('accepts -p as a short alias for --precision', () => {
  assertConverts('100C', '212.00°F', '-p', '2')
  assertConverts('100C', '212°F', '-p', '0')
  assertRejects(['100C', '-p'], '-p: missing value')
  assertRejects(['100C', '-p', '7'], '7: invalid precision (use an integer from 0 to 6)')
  assertRejects(['100C', '-p', '2', 'extra'], 'extra: unexpected argument')
})

test('says --precision needs a value when N is missing', () => {
  assertRejects(['100C', '--precision'], '--precision: missing value')
})

test('rejects a precision that is not an integer from 0 to 6', () => {
  for (const n of ['7', '-1', '1.5', 'x', '', '10', '01', ' 2']) {
    assertRejects(['100C', '--precision', n], `${n}: invalid precision (use an integer from 0 to 6)`)
  }
})

test('names an extra argument after --precision N or an unknown flag', () => {
  assertRejects(['100C', '--precision', '2', 'extra'], 'extra: unexpected argument')
  assertRejects(['100C', '--prec', '2'], '--prec: unexpected argument')
})

test('prints the documented usage line, including --precision', () => {
  const { stderr } = run()
  assert.equal(
    stderr,
    'temp: no value given\nusage: temp <value><C|F|K> [-p|--precision N] | temp --version  e.g. temp 100C\n',
  )
})

test('--version prints the package.json version', () => {
  const { version } = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8'))
  assertConverts('--version', version)
})

test('--version with anything else prints usage', () => {
  assertRejects(['--version', '100C'], '100C: unexpected argument')
  assertRejects(['100C', '--version'], '--version: unexpected argument')
  assertRejects(['--version', '--version'], '--version: unexpected argument')
})

test('--version without a readable package.json says the version is unknown', () => {
  // The copy has no package.json of its own; the one a level up only marks the
  // files as ES modules, so Node still loads them.
  const root = mkdtempSync(join(tmpdir(), 'temp-version-'))
  try {
    writeFileSync(join(root, 'package.json'), '{"type":"module"}')
    for (const file of ['bin/temp.js', 'src/temperature.js']) {
      mkdirSync(join(root, 'pkg', dirname(file)), { recursive: true })
      copyFileSync(new URL(`../${file}`, import.meta.url), join(root, 'pkg', file))
    }
    const { stdout, stderr, status } = spawnSync(
      process.execPath,
      [join(root, 'pkg/bin/temp.js'), '--version'],
      { encoding: 'utf8' },
    )
    assert.equal(stdout, '')
    assert.equal(stderr, 'temp: version unknown\n')
    assert.equal(status, 1)
  } finally {
    rmSync(root, { recursive: true, force: true })
  }
})

test('names an unknown unit letter', () => {
  assertRejects(['100x'], '100x: unknown unit "x"')
  assertRejects(['100xy'], '100xy: unknown unit "y"')
  assertRejects(['x'], 'x: unknown unit "x"')
})

test('names a non-letter trailing character as an unknown unit', () => {
  assertRejects(['100%'], '100%: unknown unit "%"')
  assertRejects(['100°'], '100°: unknown unit "°"')
})

test('says not a number for a trailing dot', () => {
  assertRejects(['100.'], '100.: not a number')
})

test('says not a number for malformed values', () => {
  for (const arg of ['100 C', '100', 'C', '', '1e2C', '.5C', '1.C', '+5C', 'abc', '100CC']) {
    assertRejects([arg], `${arg}: not a number`)
  }
})

test('says not a number for numbers too large to represent', () => {
  const huge = '9'.repeat(400)
  for (const unit of ['C', 'F', 'K']) {
    assertRejects([`${huge}${unit}`], `${huge}${unit}: not a number`)
    assertRejects([`-${huge}${unit}`], `-${huge}${unit}: not a number`)
  }
})

test('says when no value is given', () => {
  assertRejects([], 'no value given')
})

test('names the first extra argument', () => {
  assertRejects(['100C', '212F'], '212F: unexpected argument')
  assertRejects(['100', 'C', 'x'], 'C: unexpected argument')
})

test('names absolute zero in the input unit', () => {
  assertRejects(['-500C'], '-500C: below absolute zero (-273.15°C)')
  assertRejects(['-500f'], '-500f: below absolute zero (-459.67°F)')
  assertRejects(['-1K'], '-1K: below absolute zero (0K)')
})

test('accepts absolute zero itself', () => {
  assertConverts('-273.15C', '-459.7°F')
  assertConverts('0K', '-273.1°C')
})
