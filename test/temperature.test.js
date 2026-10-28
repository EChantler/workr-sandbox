import { test } from 'node:test'
import assert from 'node:assert/strict'
import { round1 } from '../src/temperature.js'

test('round1 rounds to one decimal place', () => {
  assert.equal(round1(36.66), 36.7)
  assert.equal(round1(-40), -40)
})
