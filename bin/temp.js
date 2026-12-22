#!/usr/bin/env node
import { readFileSync } from 'node:fs'
import {
  celsiusToFahrenheit,
  celsiusToKelvin,
  fahrenheitToCelsius,
  fahrenheitToKelvin,
  kelvinToCelsius,
} from '../src/temperature.js'

const USAGE = 'usage: temp <value><C|F|K> [-p|--precision N] | temp --version  e.g. temp 100C'
// -p is a short alias for --precision.
const PRECISION_FLAGS = ['--precision', '-p']
const NUMBER = /^-?\d+(?:\.\d+)?$/
// A trailing digit or "." is part of a malformed number, not a unit.
const UNIT_CHAR = /^[^\d.]$/
const ABSOLUTE_ZERO = { C: '-273.15°C', F: '-459.67°F', K: '0K' }
// A single digit from 0 to 6: a regex rather than Number() so that '1.5', '-1',
// '', ' 2' and '1e0' are all rejected instead of being coerced into a number.
const PRECISION = /^[0-6]$/
// One decimal place, so output without --precision is the same as it always was.
const DEFAULT_PRECISION = 1

// The C and F conversions don't check absolute zero, so C and F first run the
// Kelvin conversion, which throws RangeError below it, as the check.
// Each conversion rounds to `digits` places in the library (so the extra places
// are real), then toFixed(digits) pads trailing zeros so 212 prints as 212.00.
const CONVERSIONS = {
  C: (value, digits) => {
    celsiusToKelvin(value)
    return `${celsiusToFahrenheit(value, digits).toFixed(digits)}°F`
  },
  F: (value, digits) => {
    fahrenheitToKelvin(value)
    return `${fahrenheitToCelsius(value, digits).toFixed(digits)}°C`
  },
  K: (value, digits) => `${kelvinToCelsius(value, digits).toFixed(digits)}°C`,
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

// Past --version only two shapes are valid: `<value><unit>` alone, or
// `<value><unit> --precision N` (or `-p N`). Anything else (another flag, a
// missing N, extra arguments) is named and rejected.
if (args.length === 0) fail('no value given')
const [arg, flag, count, extra] = args
if (flag !== undefined && !PRECISION_FLAGS.includes(flag)) fail(`${flag}: unexpected argument`)
if (flag !== undefined && count === undefined) fail(`${flag}: missing value`)
if (extra !== undefined) fail(`${extra}: unexpected argument`)

// Split the argument into a numeric prefix and a one-character unit suffix.
const letter = arg.slice(-1)
const prefix = arg.slice(0, -1)
const unit = letter.toUpperCase()
if (UNIT_CHAR.test(letter) && !(unit in CONVERSIONS)) {
  fail(`${arg}: unknown unit "${letter}"`)
}

let digits = DEFAULT_PRECISION
if (flag !== undefined) {
  if (!PRECISION.test(count)) {
    fail(`${count}: invalid precision (use an integer from 0 to 6)`)
  }
  digits = Number(count)
}

// A digit string too long for a float becomes Infinity, which isn't a valid value.
const value = Number(prefix)
if (!(unit in CONVERSIONS) || !NUMBER.test(prefix) || !Number.isFinite(value)) {
  fail(`${arg}: not a number`)
}

try {
  console.log(CONVERSIONS[unit](value, digits))
} catch (error) {
  if (error instanceof RangeError) {
    fail(`${arg}: below absolute zero (${ABSOLUTE_ZERO[unit]})`)
  }
  throw error
}
