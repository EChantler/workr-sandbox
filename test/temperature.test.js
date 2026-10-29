import { test } from 'node:test'
import assert from 'node:assert/strict'
import {
  round1,
  celsiusToFahrenheit,
  fahrenheitToCelsius,
  celsiusToKelvin,
  kelvinToCelsius,
  fahrenheitToKelvin,
  kelvinToFahrenheit,
  rankineToKelvin,
  kelvinToRankine,
  rankineToFahrenheit,
  fahrenheitToRankine,
} from '../src/temperature.js'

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

test('kelvin conversions throw a RangeError below absolute zero', () => {
  assert.throws(() => celsiusToKelvin(-273.16), RangeError)
  assert.throws(() => kelvinToCelsius(-0.1), RangeError)
  assert.throws(() => fahrenheitToKelvin(-459.68), RangeError)
  assert.throws(() => kelvinToFahrenheit(-0.1), RangeError)
})

test('kelvin conversions throw a TypeError for non-numeric or non-finite input', () => {
  for (const convert of [celsiusToKelvin, kelvinToCelsius, fahrenheitToKelvin, kelvinToFahrenheit]) {
    for (const bad of [NaN, undefined, null, 'abc', '100', Infinity, -Infinity]) {
      assert.throws(() => convert(bad), TypeError)
    }
  }
})

test('celsiusToFahrenheit, fahrenheitToCelsius and kelvinToCelsius take optional digits', () => {
  assert.equal(celsiusToFahrenheit(37.55, 2), 99.59)
  assert.equal(celsiusToFahrenheit(37.55, 0), 100)
  assert.equal(fahrenheitToCelsius(100, 3), 37.778)
  assert.equal(kelvinToCelsius(300, 2), 26.85)
  assert.equal(celsiusToFahrenheit(37.55), round1(99.59))
})

test('absolute zero is checked on the raw input, before rounding', () => {
  assert.throws(() => kelvinToCelsius(-0.04), RangeError)
  assert.throws(() => celsiusToKelvin(-273.151), RangeError)
})

test('rankine converters handle absolute zero and the freezing point of water', () => {
  assert.equal(rankineToKelvin(0), 0)
  assert.equal(kelvinToRankine(0), 0)
  assert.equal(rankineToFahrenheit(0), -459.7)
  assert.equal(fahrenheitToRankine(-459.67), 0)
  assert.equal(rankineToKelvin(491.67), 273.2)
  assert.equal(kelvinToRankine(273.15), 491.7)
  assert.equal(rankineToFahrenheit(491.67), 32)
  assert.equal(fahrenheitToRankine(32), 491.7)
})

test('rankine converters take an optional digits argument', () => {
  assert.equal(rankineToKelvin(491.67, 2), 273.15)
  assert.equal(kelvinToRankine(273.15, 2), 491.67)
  assert.equal(rankineToFahrenheit(491.67, 2), 32)
  assert.equal(fahrenheitToRankine(32, 2), 491.67)
})

test('rankine converters throw a RangeError below absolute zero', () => {
  assert.throws(() => rankineToKelvin(-1), RangeError)
  assert.throws(() => rankineToFahrenheit(-1), RangeError)
  assert.throws(() => kelvinToRankine(-1), RangeError)
  assert.throws(() => fahrenheitToRankine(-459.68), RangeError)
})

test('rankine converters throw a TypeError for non-numeric input', () => {
  for (const bad of [undefined, null, 'abc', '37', NaN, Infinity]) {
    assert.throws(() => rankineToKelvin(bad), TypeError)
    assert.throws(() => kelvinToRankine(bad), TypeError)
    assert.throws(() => rankineToFahrenheit(bad), TypeError)
    assert.throws(() => fahrenheitToRankine(bad), TypeError)
  }
})
