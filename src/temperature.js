/** Rounds to one decimal place, the precision every conversion reports. */
export function round1(value) {
  return Math.round(value * 10) / 10
}

const ABSOLUTE_ZERO_C = -273.15
const ABSOLUTE_ZERO_F = -459.67

function assertAtLeast(value, minimum, unit) {
  if (typeof value !== 'number' || !Number.isFinite(value)) {
    throw new RangeError(`${String(value)} is not a finite number`)
  }
  if (value < minimum) {
    throw new RangeError(`${value}${unit} is below absolute zero`)
  }
}

/** Converts Celsius to Kelvin. Throws a RangeError below absolute zero. */
export function celsiusToKelvin(celsius) {
  assertAtLeast(celsius, ABSOLUTE_ZERO_C, '°C')
  return round1(celsius - ABSOLUTE_ZERO_C)
}

/** Converts Kelvin to Celsius. Throws a RangeError below absolute zero. */
export function kelvinToCelsius(kelvin) {
  assertAtLeast(kelvin, 0, 'K')
  return round1(kelvin + ABSOLUTE_ZERO_C)
}

/** Converts Fahrenheit to Kelvin. Throws a RangeError below absolute zero. */
export function fahrenheitToKelvin(fahrenheit) {
  assertAtLeast(fahrenheit, ABSOLUTE_ZERO_F, '°F')
  return round1(((fahrenheit - 32) * 5) / 9 - ABSOLUTE_ZERO_C)
}

/** Converts Kelvin to Fahrenheit. Throws a RangeError below absolute zero. */
export function kelvinToFahrenheit(kelvin) {
  assertAtLeast(kelvin, 0, 'K')
  return round1(((kelvin + ABSOLUTE_ZERO_C) * 9) / 5 + 32)
}
