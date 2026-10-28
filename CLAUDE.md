# workr sandbox

A tiny temperature library and CLI, used to test workr end to end.

- ES modules, no dependencies. Pure functions in `src/`, the CLI in `bin/`.
- Tests use `node:test` and live in `test/`; every function and CLI behaviour has one. Run them with `make check`.
- Conversions report one decimal place through `round1`.
- Conventional Commits.
