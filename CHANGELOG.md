# Changelog

All notable changes to **DMusl** (*Desktop Musl*) will be documented in this file.

## [0.0.1] - 2026-12-11
- musl 1.2.6 + upstream fixes commit up to `91545404`.
- Integrated Microsoft's `mimalloc`.
- Initialized the default pthread stack size from `RLIMIT_STACK`, with a 2 MiB fallback (replacing musl's 128 KiB default).
- Removed musl's artificial maximum pthread stack size cap.
- Allowed larger thread stacks and added overflow checks to stack allocation arithmetic.
- Added `mDNSResponder`.
- Integrated `libxcrypt` implementation
- Added GNU error reporting API (`<error.h>`: `error()`, `error_at_line()`, `error_print_progname`, `error_message_count`, `error_one_per_line`).
- Added BSD file tree traversal API (`<fts.h>`: `fts_open()`, `fts_read()`, `fts_children()`, `fts_set()`, `fts_close()`).
- Added BSD `arc4random()`, `arc4random_buf()`, and `arc4random_uniform()`.
- Handled zero-byte reads in `getentropy()`.
- Added C23 `memset_explicit()`.
- Added GitHub Actions Alpine build and `libc-test` CI/CD pipelines.