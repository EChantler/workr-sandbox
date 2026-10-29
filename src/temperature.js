/** Rounds to one decimal place, the precision every conversion reports. */
export function round1(value) {
  return Math.round(value * 10) / 10
}

/**
 * Rounds to `digits` decimal places, with `Math.round` (halves go toward +Infinity), like `round1`.
 * `roundTo(v, 1)` equals `round1(v)`, which is why the converters can default
 * `digits` to 1 without changing any existing result. Not exported: callers
 * choose precision through the converters' optional `digits` argument.
 */
function roundTo(value, digits) {
  const factor = 10 ** digits
  return Math.round(value * factor) / factor
}

const ABSOLUTE_ZERO_C = -273.15
const ABSOLUTE_ZERO_F = -459.67
const ABSOLUTE_ZERO_R = 0

function assertFiniteNumber(value, name) {
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    throw new TypeError(`${name} must be a finite number, got ${String(value)}`)
  }
}

function assertAtLeast(value, minimum, unit) {
  if (value < minimum) {
    throw new RangeError(`${value}${unit} is below absolute zero`)
  }
}

/**
 * Converts degrees Celsius to degrees Fahrenheit.
 * @throws {TypeError} if `c` is not a finite number; numeric strings are rejected too.
 * @example
 * celsiusToFahrenheit(37) // 98.6
 * celsiusToFahrenheit(37.55, 2) // 99.59
 */
export function celsiusToFahrenheit(c, digits = 1) {
  assertFiniteNumber(c, 'c')
  return roundTo((c * 9) / 5 + 32, digits)
}

/**
 * Converts degrees Fahrenheit to degrees Celsius.
 * @throws {TypeError} if `f` is not a finite number; numeric strings are rejected too.
 * @example
 * fahrenheitToCelsius(100) // 37.8
 */
export function fahrenheitToCelsius(f, digits = 1) {
  assertFiniteNumber(f, 'f')
  return roundTo(((f - 32) * 5) / 9, digits)
}

/**
 * Converts degrees Celsius to kelvin.
 * @throws {TypeError} if `celsius` is not a finite number.
 * @throws {RangeError} if `celsius` is below absolute zero (-273.15).
 */
export function celsiusToKelvin(celsius) {
  assertFiniteNumber(celsius, 'celsius')
  assertAtLeast(celsius, ABSOLUTE_ZERO_C, '°C')
  return round1(celsius - ABSOLUTE_ZERO_C)
}

/**
 * Converts kelvin to degrees Celsius.
 * @throws {TypeError} if `kelvin` is not a finite number.
 * @throws {RangeError} if `kelvin` is below absolute zero (0).
 */
export function kelvinToCelsius(kelvin, digits = 1) {
  assertFiniteNumber(kelvin, 'kelvin')
  assertAtLeast(kelvin, 0, 'K')
  return roundTo(kelvin + ABSOLUTE_ZERO_C, digits)
}

/**
 * Converts degrees Fahrenheit to kelvin.
 * @throws {TypeError} if `fahrenheit` is not a finite number.
 * @throws {RangeError} if `fahrenheit` is below absolute zero (-459.67).
 */
export function fahrenheitToKelvin(fahrenheit) {
  assertFiniteNumber(fahrenheit, 'fahrenheit')
  assertAtLeast(fahrenheit, ABSOLUTE_ZERO_F, '°F')
  return round1(((fahrenheit - 32) * 5) / 9 - ABSOLUTE_ZERO_C)
}

/**
 * Converts kelvin to degrees Fahrenheit.
 * @throws {TypeError} if `kelvin` is not a finite number.
 * @throws {RangeError} if `kelvin` is below absolute zero (0).
 */
export function kelvinToFahrenheit(kelvin) {
  assertFiniteNumber(kelvin, 'kelvin')
  assertAtLeast(kelvin, 0, 'K')
  return round1(((kelvin + ABSOLUTE_ZERO_C) * 9) / 5 + 32)
}

/**
 * Converts degrees Rankine to kelvin.
 * @throws {TypeError} if `rankine` is not a finite number.
 * @throws {RangeError} if `rankine` is below absolute zero (0).
 * @example
 * rankineToKelvin(491.67) // 273.2
 */
export function rankineToKelvin(rankine, digits = 1) {
  assertFiniteNumber(rankine, 'rankine')
  assertAtLeast(rankine, ABSOLUTE_ZERO_R, '°R')
  return roundTo((rankine * 5) / 9, digits)
}

/**
 * Converts kelvin to degrees Rankine.
 * @throws {TypeError} if `kelvin` is not a finite number.
 * @throws {RangeError} if `kelvin` is below absolute zero (0).
 * @example
 * kelvinToRankine(273.15) // 491.7
 */
export function kelvinToRankine(kelvin, digits = 1) {
  assertFiniteNumber(kelvin, 'kelvin')
  assertAtLeast(kelvin, 0, 'K')
  return roundTo((kelvin * 9) / 5, digits)
}

/**
 * Converts degrees Rankine to degrees Fahrenheit.
 * @throws {TypeError} if `rankine` is not a finite number.
 * @throws {RangeError} if `rankine` is below absolute zero (0).
 * @example
 * rankineToFahrenheit(491.67) // 32
 */
export function rankineToFahrenheit(rankine, digits = 1) {
  assertFiniteNumber(rankine, 'rankine')
  assertAtLeast(rankine, ABSOLUTE_ZERO_R, '°R')
  return roundTo(rankine + ABSOLUTE_ZERO_F, digits)
}

/**
 * Converts degrees Fahrenheit to degrees Rankine.
 * @throws {TypeError} if `fahrenheit` is not a finite number.
 * @throws {RangeError} if `fahrenheit` is below absolute zero (-459.67).
 * @example
 * fahrenheitToRankine(32) // 491.7
 */
export function fahrenheitToRankine(fahrenheit, digits = 1) {
  assertFiniteNumber(fahrenheit, 'fahrenheit')
  assertAtLeast(fahrenheit, ABSOLUTE_ZERO_F, '°F')
  return roundTo(fahrenheit - ABSOLUTE_ZERO_F, digits)
}
