# DMusl (Desktop Musl)

**DMusl** (*Desktop Musl*) is a C library forked from [musl libc](./MUSL_README), tailored for desktop-like Linux systems.

While upstream musl optimizes aggressively for minimal size and embedded environments, DMusl retains musl's clean architecture and standards conformance while addressing the practical pain points encountered on desktop systems such as: multi-threaded allocator throughput, pthread stack sizes, local network discovery (mDNS / DNS-SD), modern password hashing, etc.

---

## Differences from upstream musl

### Memory Allocator
- **`mimalloc` as the default allocator** (`--with-malloc=mimalloc`): integrates Microsoft's `mimalloc` directly into `libc` for significantly higher multi-threaded performance on desktop workloads.
- Upstream allocators remain selectable via `--with-malloc=mallocng` or `--with-malloc=oldmalloc`.

### Threading & Stack Sizes
- **Desktop-sized default thread stacks**: initializes the default pthread stack size from `RLIMIT_STACK`, with a **2 MiB fallback** (instead of musl's 128 KiB), preventing stack overflows in desktop applications.
- **No artificial maximum pthread stack cap**: removes musl's hard upper limit on pthread stack sizes.

### Networking & Local Service Discovery
- **Embedded `mDNSResponder` resolver** (`--with-mdnsresponder`, enabled by default):
  - Routes name resolution (`getaddrinfo`, `res_send`, etc.) through the `mdnsd` daemon (supporting `.local` mDNS and unicast DNS) with automatic fallback to musl's built-in resolver when the daemon is not running.
  - The daemon socket path defaults to `/var/run/mdnsd` and can be customized with `--with-mdnsresponder-socket=PATH`.
  - Can be disabled with `--without-mdnsresponder`.

### Password Hashing
- **`libxcrypt` integration** (`--with-libxcrypt`, enabled by default):
  - Replaces musl's built-in `crypt()` implementation with `libxcrypt` (supporting strong and glibc-compatible password hashes such as yescrypt, scrypt, bcrypt, SHA-512, etc.).
  - Can be disabled with `--without-libxcrypt` to use musl's built-in MIT `crypt` implementation.

### Additional Compatibility APIs
- **GNU error reporting (`<error.h>`)**: `error()`, `error_at_line()`, `error_print_progname`, `error_message_count`, `error_one_per_line` (enabled by default; toggle with `--enable-error` / `--disable-error`).
- **BSD file tree traversal (`<fts.h>`)**: `fts_open()`, `fts_read()`, `fts_children()`, `fts_set()`, `fts_close()` (enabled by default; toggle with `--enable-fts` / `--disable-fts`).
- **BSD random API (`<stdlib.h>`)**: `arc4random()`, `arc4random_buf()`, `arc4random_uniform()`, plus zero-byte read handling in `getentropy()`.
- **C23 (`<string.h>`)**: `memset_explicit()`.
- **POSIX.1-2024 (`<pthread.h>`)**: `pthread_cond_clockwait()`.
- **Linux scheduling (`<sched.h>`)**: `sched_getscheduler()`, `sched_setscheduler()`, `sched_getparam()`, `sched_setparam()`.

### glibc Binary Compatibility Overlay (`gcompat`)
- **`gcompat` overlay (`--with-gcompat`, enabled by default on supported architectures when both shared and static libraries are enabled)**:
  - Builds `libgcompat.so.0` and the `-static-pie` glibc ELF interpreter stub (`ld-linux-x86-64.so.2`, `ld-linux-aarch64.so.1`, etc.)
  - Supported architectures: `x86_64`, `i386`, `aarch64`, `arm`, `powerpc`, `powerpc64`.
---

## Licensing

Because DMusl integrates optional third-party components, the effective license of the built `libc.so` and `libc.a` depends on your `./configure` flags. See [COPYRIGHT](./COPYRIGHT) for full copyright notices and license details.

| Component | Configure Flag | License of Linked Code |
|---|---|---|
| **musl core & DMusl extensions** (`compat/`, `src/dnssd/`, etc.) | always | **MIT** |
| **mimalloc** (`src/malloc/mimalloc/mimalloc-impl`) | `--with-malloc=mimalloc` *(default)* | **MIT** |
| **mDNSResponder client** (`mDNSResponder`, `embed` target) | `--with-mdnsresponder` *(default)* | **BSD-3-Clause** *(no Apache-2.0 files are linked)* |
| **libxcrypt** (`libxcrypt`) | `--with-libxcrypt` *(default)* | **LGPL-2.1-or-later** *(+ BSD/0BSD/PD algorithms)* |
| **gcompat** (`gcompat`, separate overlay) | `--with-gcompat` *(default)* | **NCSA** *(not linked into `libc`)* |
| **libucontext** (`libucontext`, embedded in `libgcompat.so.0`) | `--with-gcompat` *(default)* | **ISC** *(not linked into `libc`)* |
| **libc-test** (`libc-test`) | test suite only (never linked) | **MIT** *(+ BSD/GPL math tests)* |

### Static vs. Dynamic Linking Considerations

- **Purely permissive license build (`--without-libxcrypt`)**:
  - Effective license: **MIT + BSD-3-Clause**.
  - Fully compatible with both **dynamic (`libc.so`)** and **static (`libc.a`)** linking across MIT, BSD, Apache-2.0, GPLv2-only, GPLv3, and proprietary applications, with no copyleft obligations beyond preserving copyright notices.

- **Default build (`--with-libxcrypt`)**:
  - Effective license: **MIT + BSD-3-Clause + LGPL-2.1-or-later**.
  - All included licenses are mutually compatible (including with GPLv2-only and GPLv3 software).
  - **Dynamic linking (`libc.so`)**: compatible with both open-source and proprietary applications, subject to standard LGPL-2.1+ distribution requirements for `libc.so` itself.
  - **Static linking (`libc.a`)**: compatible with open-source (GPL/LGPL/MIT/BSD) software. For **proprietary** binaries statically linked against `libc.a` that pull in `libxcrypt` symbols, **LGPL-2.1 Section 6** applies (requiring relinkable object files or source code to be provided).

---

## Building & Using DMusl

### Prerequisites
- A C99/C11 compiler (`clang` or `gcc`) and GNU `make`.
- `autoconf`, `automake`, and `libtool` (required only when building with `--with-libxcrypt`).

### Cloning
Clone the repository together with its submodules:

```sh
git clone --recurse-submodules https://github.com/EmilyCSh/dmusl.git dmusl
cd dmusl
```

If you already cloned without submodules:

```sh
git submodule update --init --recursive
```

### Configuring & Building

**Default desktop build** (`mimalloc`, `mDNSResponder`, `libxcrypt`, `gcompat`, `<error.h>`, `<fts.h>`):

```sh
./configure --prefix=/usr/local/dmusl
make -j"$(nproc)"
make install
```

**Purely permissive build (MIT + BSD-3-Clause, suitable for copyleft-free static binaries)**:

```sh
./configure --prefix=/usr/local/dmusl --without-libxcrypt
make -j"$(nproc)"
make install
```

### Key `./configure` Options

| Option | Default | Description |
|---|---|---|
| `--with-malloc=IMPL` | `mimalloc` | Allocator implementation (`mimalloc`, `mallocng`, `oldmalloc`) |
| `--with-libxcrypt` / `--without-libxcrypt` | enabled | Use `libxcrypt` vs. musl's built-in `crypt()` |
| `--with-mdnsresponder` / `--without-mdnsresponder` | enabled | Embed `mDNSResponder` client and DNS-SD resolver |
| `--with-mdnsresponder-socket=PATH` | `/var/run/mdnsd` | Unix socket path for `mdnsd` |
| `--with-gcompat` / `--without-gcompat` | enabled | Build `libgcompat.so.0` (with embedded `libucontext`) and glibc ELF loader stub |
| `--with-gcompat-loader-path=PATH` | auto (`/lib64/...` on `x86_64`/`powerpc64`, `/lib/...` elsewhere) | Install path for the glibc ELF interpreter stub |
| `--enable-error` / `--disable-error` | enabled | Include GNU `<error.h>` functions |
| `--enable-fts` / `--disable-fts` | enabled | Include BSD `<fts.h>` functions |
| `--disable-shared` / `--disable-static` | both enabled | Toggle `libc.so` or `libc.a` |

For standard installation and toolchain wrapper details (`musl-gcc`, `musl-clang`, cross-compilation), see [INSTALL](./INSTALL).

### Inspecting a Built `libc.so`
Running the built `libc.so` directly displays the architecture, musl base version, DMusl version, and the effective license summary for that build:

```sh
./lib/libc.so
```

Example output (default desktop build):

```text
musl libc (x86_64)
Version 1.2.6
Dynamic Program Loader
Usage: ./lib/libc.so [options] [--] pathname [args]
Musl version 1.2.6
DMusl version 0.1.0
License: MIT (musl, mimalloc), BSD-3-Clause (mDNSResponder), LGPL-2.1-or-later (libxcrypt)
```
