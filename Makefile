.PHONY: check bump
check:
	node --test

bump:
	@test -n "$(V)" || (echo "usage: make bump V=x.y.z" && exit 1)
	sed -i '' 's/^  "version": ".*"/  "version": "$(V)"/' web/package.json
	sed -i '' -E '1,12s/^( {2}| {6})"version": ".*"/\1"version": "$(V)"/' web/package-lock.json
	sed -i '' '1,/^version = /s/^version = ".*"/version = "$(V)"/' server/Cargo.toml
	sed -i '' '/^name = "codr"$$/{n;s/^version = ".*"/version = "$(V)"/;}' server/Cargo.lock
