import { test } from 'node:test'
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'

const CLI = fileURLToPath(new URL('../bin/temp.js', import.meta.url))

function run(...args) {
  return spawnSync(process.execPath, [CLI, ...args], { encoding: 'utf8' })
}

function assertConverts(arg, expected) {
  const { stdout, stderr, status } = run(arg)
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
