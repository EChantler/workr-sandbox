# workr-sandbox

A tiny temperature library, used to test [workr](https://github.com) end to end: stories on its project board go through grooming, implementation, review, PRs and merges here before workr touches a real repo.

`node bin/temp.js 100C` prints `212.0°F`; `node bin/temp.js 212F` prints `100.0°C`; a value in kelvin (`300K`) prints Celsius. Units are case-insensitive (`100c` works too). Anything else exits 1 with nothing on stdout, and prints a line on stderr saying what was wrong, then the usage line:

```
$ node bin/temp.js -500C
temp: -500C: below absolute zero (-273.15°C)
usage: temp <value><C|F|K> | temp --version  e.g. temp 100C
```

The reason is one of `unknown unit "x"`, `not a number`, `below absolute zero (…)`, `no value given` or `unexpected argument`.

`node bin/temp.js --version` prints the version from `package.json`, such as `0.1.0`, and exits 0; it must be the only argument, otherwise it is an `unexpected argument` like any other extra one. If `package.json` can't be read it prints `temp: version unknown` to stderr and exits 1.

`make check` runs the tests.

## Examples (1103-1530)

- `node bin/temp.js 100C` prints `212.0°F`

## Examples (1103-1534)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1105-1847)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1105-1919)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1105-1930)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1105-1953)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1101)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1242)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1246)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1249)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1256)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1301)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1313)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1326)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1344)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1349)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1806)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1904)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-1940)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-2009)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1109-2113)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1110-0746)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1110-0752)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1110-0806)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1110-0901)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1110-0921)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1110-0951)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1110-1002)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-1715)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-1736)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-1810)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-1834)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-1851)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-1907)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-2052)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-2254)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1111-2344)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1112-1533)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1112-1546)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1112-1557)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1112-1636)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1113-0906)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1113-0925)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1113-1621)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1113-1646)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1113-1739)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1113-1816)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1115-1033)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1115-1147)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1115-1648)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1116-1623)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1116-1645)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1118-1637)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1118-1820)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1118-1935)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1118-2022)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1119-1550)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1120-1904)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1123-1717)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1124-1836)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1125-1212)

- `node bin/temp.js 100C` prints `212.0°F`

## Examples (1125-1236)

- `node bin/temp.js 100C` prints `212.0°F`

## Examples (1125-1737)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1127-1315)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1301)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1330)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1333)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1806)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1851)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1859)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1911)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1919)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1202-1928)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1207-1347)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1207-1725)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1208-1451)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1208-1500)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1208-1512)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`

## Examples (1222-1328)

- `node bin/temp.js 100C` prints `212.0°F`
- `node bin/temp.js 300K` prints `26.9°C`
