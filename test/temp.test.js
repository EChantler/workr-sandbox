import { test } from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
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

function assertUsage(...args) {
  const { stdout, stderr, status } = run(...args)
  assert.equal(stdout, '')
  assert.match(stderr, /^usage: .*\n$/)
  assert.equal(stderr.trimEnd().split('\n').length, 1)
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

test('--version prints the package.json version', () => {
  const { version } = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8'))
  assertConverts('--version', `temp ${version}`)
})

test('--version with anything else prints usage', () => {
  assertUsage('--version', '100C')
  assertUsage('100C', '--version')
  assertUsage('--version', '--version')
})

test('prints usage for malformed arguments', () => {
  for (const arg of ['100x', '100 C', '100', 'C', '', '1e2C', '.5C', '+5C', 'abc']) {
    assertUsage(arg)
  }
})

test('prints usage for missing or extra arguments', () => {
  assertUsage()
  assertUsage('100C', '212F')
  assertUsage('100', 'C')
})

test('prints usage below absolute zero in any unit', () => {
  assertUsage('-1K')
  assertUsage('-500C')
  assertUsage('-1000F')
})

test('prints usage for numbers too large to represent', () => {
  const huge = '9'.repeat(400)
  for (const unit of ['C', 'F', 'K']) {
    assertUsage(`${huge}${unit}`)
    assertUsage(`-${huge}${unit}`)
  }
})

test('accepts absolute zero itself', () => {
  assertConverts('-273.15C', '-459.7°F')
  assertConverts('0K', '-273.1°C')
})
