import { test } from 'node:test'
import assert from 'node:assert/strict'
import { round1, celsiusToFahrenheit, fahrenheitToCelsius } from '../src/temperature.js'

test('round1 rounds to one decimal place', () => {
  assert.equal(round1(36.66), 36.7)
  assert.equal(round1(-40), -40)
})

test('celsiusToFahrenheit converts and rounds to one decimal place', () => {
  assert.equal(celsiusToFahrenheit(0), 32)
  assert.equal(celsiusToFahrenheit(100), 212)
  assert.equal(celsiusToFahrenheit(-40), -40)
  assert.equal(celsiusToFahrenheit(37), 98.6)
})

test('fahrenheitToCelsius converts and rounds to one decimal place', () => {
  assert.equal(fahrenheitToCelsius(0), -17.8)
  assert.equal(fahrenheitToCelsius(100), 37.8)
  assert.equal(fahrenheitToCelsius(-40), -40)
  assert.equal(fahrenheitToCelsius(37), 2.8)
})

test('conversions throw a TypeError for non-numeric input', () => {
  for (const bad of [undefined, null, 'abc', '37', NaN, Infinity]) {
    assert.throws(() => celsiusToFahrenheit(bad), TypeError)
    assert.throws(() => fahrenheitToCelsius(bad), TypeError)
  }
})
