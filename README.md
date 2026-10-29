# workr-sandbox

A tiny temperature library, used to test [workr](https://github.com) end to end: stories on its project board go through grooming, implementation, review, PRs and merges here before workr touches a real repo.

`node bin/temp.js 100C` prints `212.0°F`; `node bin/temp.js 212F` prints `100.0°C`; a value in kelvin (`300K`) prints Celsius. Units are case-insensitive (`100c` works too). Anything else exits 1 with nothing on stdout, and prints a line on stderr saying what was wrong, then the usage line:

```
$ node bin/temp.js -500C
temp: -500C: below absolute zero (-273.15°C)
usage: temp <value><C|F|K>  e.g. temp 100C
```

The reason is one of `unknown unit "x"`, `not a number`, `below absolute zero (…)`, `no value given` or `unexpected argument`.

`make check` runs the tests.
