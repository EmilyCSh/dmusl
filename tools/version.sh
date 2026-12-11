#!/bin/sh

if [ -e .git ] && command -v git >/dev/null 2>&1; then
	ver=$(git describe --tags --match 'v[0-9]*' 2>/dev/null | sed -e 's/^v//' -e 's/-/-git-/')
	if [ -n "$ver" ]; then
		printf '%s\n' "$ver"
		exit 0
	fi
fi

if [ -f DMUSL_VERSION ]; then
	ver=$(tr -d '\r\n' < DMUSL_VERSION)
	if [ -n "$ver" ]; then
		printf '%s\n' "$ver"
		exit 0
	fi
fi

if [ -e .git ] && command -v git >/dev/null 2>&1; then
	ver=$(git rev-parse --short HEAD 2>/dev/null)
	if [ -n "$ver" ]; then
		printf '%s\n' "$ver"
		exit 0
	fi
fi

printf 'unknown\n'
