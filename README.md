# workr-sandbox

A tiny temperature library, used to test [workr](https://github.com) end to end: stories on its project board go through grooming, implementation, review, PRs and merges here before workr touches a real repo.

`node bin/temp.js 100C` prints `212.0°F`; `node bin/temp.js 212F` prints `100.0°C`; a value in kelvin (`300K`) prints Celsius. Units are case-insensitive (`100c` works too). `node bin/temp.js --version` prints the version from `package.json`, such as `temp 0.1.0`; it must be the only argument. Anything else prints a usage line to stderr and exits 1.

`make check` runs the tests.
