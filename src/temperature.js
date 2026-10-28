/** Rounds to one decimal place, the precision every conversion reports. */
export function round1(value) {
  return Math.round(value * 10) / 10
}

/**
 * Converts degrees Celsius to degrees Fahrenheit.
 * @example
 * celsiusToFahrenheit(37) // 98.6
 */
export function celsiusToFahrenheit(c) {
  return round1((c * 9) / 5 + 32)
}

/**
 * Converts degrees Fahrenheit to degrees Celsius.
 * @example
 * fahrenheitToCelsius(100) // 37.8
 */
export function fahrenheitToCelsius(f) {
  return round1(((f - 32) * 5) / 9)
}
