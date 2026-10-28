/** Rounds to one decimal place, the precision every conversion reports. */
export function round1(value) {
  return Math.round(value * 10) / 10
}

const ABSOLUTE_ZERO_C = -273.15
const ABSOLUTE_ZERO_F = -459.67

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
 */
export function celsiusToFahrenheit(c) {
  assertFiniteNumber(c, 'c')
  return round1((c * 9) / 5 + 32)
}

/**
 * Converts degrees Fahrenheit to degrees Celsius.
 * @throws {TypeError} if `f` is not a finite number; numeric strings are rejected too.
 * @example
 * fahrenheitToCelsius(100) // 37.8
 */
export function fahrenheitToCelsius(f) {
  assertFiniteNumber(f, 'f')
  return round1(((f - 32) * 5) / 9)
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
export function kelvinToCelsius(kelvin) {
  assertFiniteNumber(kelvin, 'kelvin')
  assertAtLeast(kelvin, 0, 'K')
  return round1(kelvin + ABSOLUTE_ZERO_C)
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
