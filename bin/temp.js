#!/usr/bin/env node
import {
  celsiusToFahrenheit,
  celsiusToKelvin,
  fahrenheitToCelsius,
  fahrenheitToKelvin,
  kelvinToCelsius,
} from '../src/temperature.js'

const USAGE = 'usage: temp <value><C|F|K>  e.g. temp 100C'
const ARGUMENT = /^(-?\d+(?:\.\d+)?)([CFK])$/i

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

function usage() {
  console.error(USAGE)
  process.exit(1)
}

const args = process.argv.slice(2)
const match = args.length === 1 ? ARGUMENT.exec(args[0]) : null
if (!match) usage()

// A digit string too long for a float becomes Infinity, which isn't a valid value.
const value = Number(match[1])
if (!Number.isFinite(value)) usage()

try {
  console.log(CONVERSIONS[match[2].toUpperCase()](value))
} catch (error) {
  if (error instanceof RangeError) usage()
  throw error
}
