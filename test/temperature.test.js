import { test } from 'node:test'
import assert from 'node:assert/strict'
import {
  round1,
  celsiusToKelvin,
  kelvinToCelsius,
  fahrenheitToKelvin,
  kelvinToFahrenheit,
} from '../src/temperature.js'

test('round1 rounds to one decimal place', () => {
  assert.equal(round1(36.66), 36.7)
  assert.equal(round1(-40), -40)
})

test('celsiusToKelvin converts through round1', () => {
  assert.equal(celsiusToKelvin(-273.15), 0)
  assert.equal(celsiusToKelvin(0), 273.2)
  assert.equal(celsiusToKelvin(100), 373.2)
})

test('kelvinToCelsius converts through round1', () => {
  assert.equal(kelvinToCelsius(0), -273.1)
  assert.equal(kelvinToCelsius(273.15), 0)
  assert.equal(kelvinToCelsius(373.15), 100)
})

test('fahrenheitToKelvin converts through round1', () => {
  assert.equal(fahrenheitToKelvin(-459.67), 0)
  assert.equal(fahrenheitToKelvin(32), 273.2)
  assert.equal(fahrenheitToKelvin(212), 373.2)
})

test('kelvinToFahrenheit converts through round1', () => {
  assert.equal(kelvinToFahrenheit(0), -459.7)
  assert.equal(kelvinToFahrenheit(273.15), 32)
  assert.equal(kelvinToFahrenheit(373.15), 212)
})

test('conversions throw a RangeError below absolute zero', () => {
  assert.throws(() => celsiusToKelvin(-273.16), RangeError)
  assert.throws(() => kelvinToCelsius(-0.1), RangeError)
  assert.throws(() => fahrenheitToKelvin(-459.68), RangeError)
  assert.throws(() => kelvinToFahrenheit(-0.1), RangeError)
})

test('conversions throw a RangeError for non-numeric or non-finite input', () => {
  for (const convert of [celsiusToKelvin, kelvinToCelsius, fahrenheitToKelvin, kelvinToFahrenheit]) {
    for (const bad of [NaN, undefined, null, 'abc', '100', Infinity, -Infinity]) {
      assert.throws(() => convert(bad), RangeError)
    }
  }
})

test('absolute zero is checked on the raw input, before rounding', () => {
  assert.throws(() => kelvinToCelsius(-0.04), RangeError)
  assert.throws(() => celsiusToKelvin(-273.151), RangeError)
})
