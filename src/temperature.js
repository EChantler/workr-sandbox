/** Rounds to one decimal place, the precision every conversion reports. */
export function round1(value) {
  return Math.round(value * 10) / 10
}

function assertFiniteNumber(value, name) {
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    throw new TypeError(`${name} must be a finite number, got ${String(value)}`)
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
