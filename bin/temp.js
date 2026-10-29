#!/usr/bin/env node
import { readFileSync } from 'node:fs'
import {
  celsiusToFahrenheit,
  celsiusToKelvin,
  fahrenheitToCelsius,
  fahrenheitToKelvin,
  kelvinToCelsius,
} from '../src/temperature.js'

const USAGE = 'usage: temp <value><C|F|K> | temp --version  e.g. temp 100C'
const NUMBER = /^-?\d+(?:\.\d+)?$/
// A trailing digit or "." is part of a malformed number, not a unit.
const UNIT_CHAR = /^[^\d.]$/
const ABSOLUTE_ZERO = { C: '-273.15°C', F: '-459.67°F', K: '0K' }

// The C and F conversions don't check absolute zero, so C and F first run the
// Kelvin conversion, which throws RangeError below it, as the check.
const CONVERSIONS = {
  C: (value) => {
    celsiusToKelvin(value)
    return `${celsiusToFahrenheit(value).toFixed(1)}°F`
  },
  F: (value) => {
    fahrenheitToKelvin(value)
    return `${fahrenheitToCelsius(value).toFixed(1)}°C`
  },
  K: (value) => `${kelvinToCelsius(value).toFixed(1)}°C`,
}

function fail(reason) {
  console.error(`temp: ${reason}`)
  console.error(USAGE)
  process.exit(1)
}

const args = process.argv.slice(2)

// --version only works alone; with anything else it falls through to the errors below.
if (args.length === 1 && args[0] === '--version') {
  let version
  try {
    ;({ version } = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8')))
  } catch {
    console.error('temp: version unknown')
    process.exit(1)
  }
  console.log(version)
  process.exit(0)
}

if (args.length === 0) fail('no value given')
if (args.length > 1) fail(`${args[1]}: unexpected argument`)

// Split the argument into a numeric prefix and a one-character unit suffix.
const [arg] = args
const letter = arg.slice(-1)
const prefix = arg.slice(0, -1)
const unit = letter.toUpperCase()
if (UNIT_CHAR.test(letter) && !(unit in CONVERSIONS)) {
  fail(`${arg}: unknown unit "${letter}"`)
}

// A digit string too long for a float becomes Infinity, which isn't a valid value.
const value = Number(prefix)
if (!(unit in CONVERSIONS) || !NUMBER.test(prefix) || !Number.isFinite(value)) {
  fail(`${arg}: not a number`)
}

try {
  console.log(CONVERSIONS[unit](value))
} catch (error) {
  if (error instanceof RangeError) {
    fail(`${arg}: below absolute zero (${ABSOLUTE_ZERO[unit]})`)
  }
  throw error
}
