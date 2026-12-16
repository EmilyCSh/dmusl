#
# Makefile for musl (requires GNU make)
#
# This is how simple every makefile should be...
# No, I take that back - actually most should be less than half this size.
#
# Use config.mak to override any of the following variables.
# Do not make changes here.
#

srcdir = .
exec_prefix = /usr/local
bindir = $(exec_prefix)/bin

prefix = /usr/local/musl
includedir = $(prefix)/include
libdir = $(prefix)/lib
syslibdir = /lib

MALLOC_DIR = mallocng
WITH_ERROR = yes
WITH_FTS = yes
WITH_MDNSRESPONDER = no
MDNSRESPONDER_SRC = $(srcdir)/mDNSResponder
MDNSRESPONDER_SOCKET = /var/run/mdnsd
WITH_GCOMPAT = no
GCOMPAT_SRC = $(srcdir)/gcompat
LIBUCONTEXT_SRC = $(srcdir)/libucontext
GCOMPAT_SOVERSION = 0
GCOMPAT_LIB_NAME = libgcompat.so.$(GCOMPAT_SOVERSION)
GCOMPAT_LIB_PATH = $(syslibdir)/$(GCOMPAT_LIB_NAME)
GCOMPAT_LIB_DIR = $(libdir)/gcompat
GCOMPAT_LOADER_NAME =
GCOMPAT_LOADER_PATH =
LIBUCONTEXT_ARCH =
PIC_DEFAULT = yes
SRC_DIRS = $(addprefix $(srcdir)/,src/* src/malloc/$(MALLOC_DIR) crt ldso $(COMPAT_SRC_DIRS))
BASE_GLOBS = $(addsuffix /*.c,$(SRC_DIRS))
ARCH_GLOBS = $(addsuffix /$(ARCH)/*.[csS],$(SRC_DIRS))
BASE_SRCS = $(sort $(wildcard $(BASE_GLOBS)))
ARCH_SRCS = $(sort $(wildcard $(ARCH_GLOBS)))
BASE_OBJS = $(patsubst $(srcdir)/%,%.o,$(basename $(BASE_SRCS)))
ARCH_OBJS = $(patsubst $(srcdir)/%,%.o,$(basename $(ARCH_SRCS)))
REPLACED_OBJS = $(sort $(subst /$(ARCH)/,/,$(ARCH_OBJS)))
ALL_OBJS = $(addprefix obj/, $(filter-out $(REPLACED_OBJS), $(sort $(BASE_OBJS) $(ARCH_OBJS))))

LIBC_OBJS = $(filter obj/src/%,$(ALL_OBJS)) $(filter obj/compat/%,$(ALL_OBJS))
LDSO_OBJS = $(filter obj/ldso/%,$(ALL_OBJS:%.o=%.lo))
CRT_OBJS = $(filter obj/crt/%,$(ALL_OBJS))

AOBJS = $(LIBC_OBJS)
LOBJS = $(LIBC_OBJS:.o=.lo)
GENH = obj/include/bits/alltypes.h obj/include/bits/syscall.h
GENH_INT = obj/src/internal/version.h
IMPH = $(addprefix $(srcdir)/, src/internal/stdio_impl.h src/internal/pthread_impl.h src/internal/locale_impl.h src/internal/libc.h)

LDFLAGS =
LDFLAGS_AUTO =
LIBCC = -lgcc
CPPFLAGS =
CFLAGS =
CFLAGS_AUTO = -Os -pipe
CFLAGS_C99FSE = -std=c99 -ffreestanding -nostdinc 

CFLAGS_ALL = $(CFLAGS_C99FSE)
CFLAGS_ALL += -D_XOPEN_SOURCE=700 -I$(srcdir)/arch/$(ARCH) -I$(srcdir)/arch/generic -Iobj/src/internal -I$(srcdir)/src/include -I$(srcdir)/src/internal -Iobj/include -I$(srcdir)/include
CFLAGS_ALL += $(CPPFLAGS) $(CFLAGS_AUTO) $(CFLAGS)

LDFLAGS_ALL = $(LDFLAGS_AUTO) $(LDFLAGS)

AR      = $(CROSS_COMPILE)ar
RANLIB  = $(CROSS_COMPILE)ranlib
INSTALL = $(srcdir)/tools/install.sh

ARCH_INCLUDES = $(wildcard $(srcdir)/arch/$(ARCH)/bits/*.h)
GENERIC_INCLUDES = $(wildcard $(srcdir)/arch/generic/bits/*.h)
INCLUDES = $(wildcard $(srcdir)/include/*.h $(srcdir)/include/*/*.h)
ALL_INCLUDES = $(sort $(INCLUDES:$(srcdir)/%=%) $(GENH:obj/%=%) $(ARCH_INCLUDES:$(srcdir)/arch/$(ARCH)/%=include/%) $(GENERIC_INCLUDES:$(srcdir)/arch/generic/%=include/%))

EMPTY_LIB_NAMES = m rt pthread crypt util xnet resolv dl
EMPTY_LIBS = $(EMPTY_LIB_NAMES:%=lib/lib%.a)
CRT_LIBS = $(addprefix lib/,$(notdir $(CRT_OBJS)))
STATIC_LIBS = lib/libc.a
SHARED_LIBS = lib/libc.so
TOOL_LIBS = lib/musl-gcc.specs
ALL_LIBS = $(CRT_LIBS) $(STATIC_LIBS) $(SHARED_LIBS) $(EMPTY_LIBS) $(TOOL_LIBS)
ALL_TOOLS = obj/musl-gcc

WRAPCC_GCC = gcc
WRAPCC_CLANG = clang

LDSO_PATHNAME = $(syslibdir)/ld-musl-$(ARCH)$(SUBARCH).so.1

-include config.mak
-include $(srcdir)/arch/$(ARCH)/arch.mak

ifeq ($(WITH_ERROR),no)
BASE_SRCS := $(filter-out $(srcdir)/compat/error.c,$(BASE_SRCS))
endif
ifeq ($(WITH_FTS),no)
BASE_SRCS := $(filter-out $(srcdir)/compat/fts.c,$(BASE_SRCS))
endif
ifeq ($(WITH_ERROR),no)
ALL_INCLUDES := $(filter-out include/error.h,$(ALL_INCLUDES))
endif
ifeq ($(WITH_FTS),no)
ALL_INCLUDES := $(filter-out include/fts.h,$(ALL_INCLUDES))
endif

ifeq ($(WITH_LIBXCRYPT),yes)
BASE_SRCS := $(filter-out $(srcdir)/src/crypt/%,$(BASE_SRCS))
endif

ifeq ($(WITH_MDNSRESPONDER),yes)
BASE_SRCS := $(filter-out $(srcdir)/src/dnssd/dnssd_stub.c,$(BASE_SRCS))

MDNSRESPONDER_BUILD = obj/mDNSResponder
DNSSD_EMBED_OBJ = $(MDNSRESPONDER_BUILD)/libdns_sd_embed.o
AOBJS := $(AOBJS) $(DNSSD_EMBED_OBJ)
LOBJS := $(LOBJS) $(DNSSD_EMBED_OBJ)

DNSSD_EMBED_CFLAGS = -nostdinc \
	-isystem $(abspath $(srcdir)/arch/$(ARCH)) \
	-isystem $(abspath $(srcdir)/arch/generic) \
	-isystem $(abspath obj/include) \
	-isystem $(abspath $(srcdir)/include) \
	$(CPPFLAGS) $(CFLAGS_AUTO) $(CFLAGS)
else
BASE_SRCS := $(filter-out $(srcdir)/src/dnssd/dnssd_lookup.c,$(BASE_SRCS))
endif

ifeq ($(WITH_LIBXCRYPT),yes)
AOBJS := $(AOBJS) obj/libxcrypt/libxcrypt.o
LOBJS := $(LOBJS) obj/libxcrypt/libxcrypt.o

LIBXCRYPT_SRC = $(srcdir)/libxcrypt
LIBXCRYPT_BUILD = obj/libxcrypt
LIBXCRYPT_CPPFLAGS = -I$(abspath obj/include) \
	-I$(abspath $(srcdir)/arch/$(ARCH)) \
	-I$(abspath $(srcdir)/arch/generic) \
	-I$(abspath $(srcdir)/include)
LIBXCRYPT_CONFIGURE = \
	$(abspath $(LIBXCRYPT_SRC))/configure \
	CC="$(CC)" AR="$(AR)" RANLIB="$(RANLIB)" \
	CPPFLAGS="$(LIBXCRYPT_CPPFLAGS)" \
	CFLAGS="$(CFLAGS) -std=c99 -fPIC" \
	--disable-werror --disable-static --enable-shared \
	--enable-hashes=strong,glibc \
	--enable-obsolete-api=musl --disable-failure-tokens
endif

ifeq ($(WITH_GCOMPAT),yes)
GCOMPAT_SRCS = $(sort $(wildcard $(GCOMPAT_SRC)/libgcompat/*.c))
GCOMPAT_SRCS := $(filter-out $(GCOMPAT_SRC)/libgcompat/ucontext.c,$(GCOMPAT_SRCS))
ifeq ($(WITH_ERROR),yes)
GCOMPAT_SRCS := $(filter-out $(GCOMPAT_SRC)/libgcompat/error.c,$(GCOMPAT_SRCS))
endif
GCOMPAT_OBJS = $(patsubst $(GCOMPAT_SRC)/libgcompat/%.c,obj/gcompat/%.o,$(GCOMPAT_SRCS))

LIBUCONTEXT_C_SRCS = $(sort $(wildcard $(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH)/*.c))
LIBUCONTEXT_S_SRCS = $(sort $(wildcard $(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH)/*.S))
LIBUCONTEXT_OBJS = \
	$(patsubst $(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH)/%.c,obj/libucontext/%.o,$(LIBUCONTEXT_C_SRCS)) \
	$(patsubst $(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH)/%.S,obj/libucontext/%.o,$(LIBUCONTEXT_S_SRCS))

GCOMPAT_LOADER_OBJ = obj/gcompat/loader.o
GCOMPAT_LIB = lib/$(GCOMPAT_LIB_NAME)
GCOMPAT_LOADER = lib/$(GCOMPAT_LOADER_NAME)
GCOMPAT_ARTIFACTS = $(GCOMPAT_LIB) $(GCOMPAT_LOADER)
GCOMPAT_OBJ_DIRS = obj/gcompat obj/libucontext
GCOMPAT_INSTALL_TARGETS = $(DESTDIR)$(GCOMPAT_LIB_PATH) $(DESTDIR)$(GCOMPAT_LOADER_PATH)
endif

ifeq ($(ARCH),)

all:
	@echo "Please set ARCH in config.mak before running make."
	@exit 1

else

all: $(ALL_LIBS) $(ALL_TOOLS) $(GCOMPAT_ARTIFACTS)

OBJ_DIRS = $(sort $(patsubst %/,%,$(dir $(ALL_LIBS) $(ALL_TOOLS) $(ALL_OBJS) $(GENH) $(GENH_INT))) obj/include $(GCOMPAT_OBJ_DIRS))

$(ALL_LIBS) $(ALL_TOOLS) $(ALL_OBJS) $(ALL_OBJS:%.o=%.lo) $(GENH) $(GENH_INT): | $(OBJ_DIRS)

$(OBJ_DIRS):
	mkdir -p $@

obj/include/bits/alltypes.h: $(srcdir)/arch/$(ARCH)/bits/alltypes.h.in $(srcdir)/include/alltypes.h.in $(srcdir)/tools/mkalltypes.sed
	sed -f $(srcdir)/tools/mkalltypes.sed $(srcdir)/arch/$(ARCH)/bits/alltypes.h.in $(srcdir)/include/alltypes.h.in > $@

obj/include/bits/syscall.h: $(srcdir)/arch/$(ARCH)/bits/syscall.h.in
	cp $< $@
	sed -n -e s/__NR_/SYS_/p < $< >> $@

DMUSL_MIT_COMPONENTS = musl
ifeq ($(MALLOC_DIR),mimalloc)
DMUSL_MIT_COMPONENTS := $(DMUSL_MIT_COMPONENTS), mimalloc
endif
DMUSL_LICENSE = MIT ($(DMUSL_MIT_COMPONENTS))
ifeq ($(WITH_MDNSRESPONDER),yes)
DMUSL_LICENSE := $(DMUSL_LICENSE), BSD-3-Clause (mDNSResponder)
endif
ifeq ($(WITH_LIBXCRYPT),yes)
DMUSL_LICENSE := $(DMUSL_LICENSE), LGPL-2.1-or-later (libxcrypt)
endif

obj/src/internal/version.h: $(wildcard $(srcdir)/MUSL_VERSION $(srcdir)/DMUSL_VERSION $(srcdir)/.git config.mak)
	{ \
		printf '#define MUSL_VERSION "%s"\n' "$$(tr -d '\r\n' < $(srcdir)/MUSL_VERSION)"; \
		printf '#define DMUSL_VERSION "%s"\n' "$$(cd $(srcdir); sh tools/version.sh)"; \
		printf '#define DMUSL_LICENSE "%s"\n' "$(DMUSL_LICENSE)"; \
		printf '#define VERSION MUSL_VERSION\n'; \
	} > $@

obj/src/internal/version.o obj/src/internal/version.lo: obj/src/internal/version.h

obj/crt/rcrt1.o obj/ldso/dlstart.lo obj/ldso/dynlink.lo: $(srcdir)/src/internal/dynlink.h $(srcdir)/arch/$(ARCH)/reloc.h

obj/crt/crt1.o obj/crt/Scrt1.o obj/crt/rcrt1.o obj/ldso/dlstart.lo: $(srcdir)/arch/$(ARCH)/crt_arch.h

obj/crt/rcrt1.o: $(srcdir)/ldso/dlstart.c

obj/crt/Scrt1.o obj/crt/rcrt1.o: CFLAGS_ALL += -fPIC

OPTIMIZE_SRCS = $(wildcard $(OPTIMIZE_GLOBS:%=$(srcdir)/src/%))
$(OPTIMIZE_SRCS:$(srcdir)/%.c=obj/%.o) $(OPTIMIZE_SRCS:$(srcdir)/%.c=obj/%.lo): CFLAGS += -O3

MEMOPS_OBJS = $(filter %/memcpy.o %/memmove.o %/memcmp.o %/memset.o, $(LIBC_OBJS))
$(MEMOPS_OBJS) $(MEMOPS_OBJS:%.o=%.lo): CFLAGS_ALL += $(CFLAGS_MEMOPS)

NOSSP_OBJS = $(CRT_OBJS) $(LDSO_OBJS) $(filter \
	%/__libc_start_main.o %/__init_tls.o %/__stack_chk_fail.o \
	%/__set_thread_area.o %/memset.o %/memcpy.o \
	, $(LIBC_OBJS))
$(NOSSP_OBJS) $(NOSSP_OBJS:%.o=%.lo): CFLAGS_ALL += $(CFLAGS_NOSSP)

$(CRT_OBJS): CFLAGS_ALL += -DCRT

$(LOBJS) $(LDSO_OBJS): CFLAGS_ALL += -fPIC

ifeq ($(MALLOC_DIR),mimalloc)
MIMALLOC_DIR = $(srcdir)/src/malloc/mimalloc/mimalloc-impl
MIMALLOC_DEPS = $(shell find $(MIMALLOC_DIR)/include $(MIMALLOC_DIR)/src -name '*.[ch]')
MIMALLOC_CFLAGS = -I$(MIMALLOC_DIR)/include -isystem $(shell $(CC) -print-file-name=include) -std=gnu11 -fvisibility=hidden -DMI_LIBC_MUSL=1 -DMI_BUILD_RELEASE=1
obj/src/malloc/mimalloc/malloc.o: CFLAGS_ALL += $(MIMALLOC_CFLAGS)
obj/src/malloc/mimalloc/malloc.lo: CFLAGS_ALL += $(MIMALLOC_CFLAGS)
obj/src/malloc/calloc.o obj/src/malloc/calloc.lo obj/src/malloc/libc_calloc.o obj/src/malloc/libc_calloc.lo obj/src/malloc/lite_malloc.o obj/src/malloc/lite_malloc.lo: CFLAGS_ALL += -DLIBC_CALLOC_EXTERNAL

MIMALLOC_NM = $(shell $(CC) -print-prog-name=nm)
MIMALLOC_OBJCOPY = $(shell $(CC) -print-prog-name=objcopy)
MIMALLOC_GLOBAL_SYMBOLS = malloc aligned_alloc malloc_usable_size \
	__libc_malloc_impl __libc_calloc __libc_free __libc_realloc __malloc_donate \
	__malloc_init __malloc_process_cleanup __malloc_thread_cleanup
MIMALLOC_LOCALIZE = \
	$(MIMALLOC_NM) -g --defined-only $@ | awk -v keep='$(MIMALLOC_GLOBAL_SYMBOLS)' 'BEGIN { n=split(keep, names, " "); for (i=1; i<=n; i++) keep_name[names[i]]=1 } NF && !keep_name[$$NF] { print $$NF }' > $@.symbols && \
	$(MIMALLOC_OBJCOPY) --localize-symbols=$@.symbols $@ && \
	rm -f $@.symbols

obj/src/malloc/mimalloc/malloc.o: $(srcdir)/src/malloc/mimalloc/malloc.c $(GENH) $(IMPH) $(CONFIG_DEP) $(MIMALLOC_DEPS)
	$(CC_CMD)
	$(MIMALLOC_LOCALIZE)

obj/src/malloc/mimalloc/malloc.lo: $(srcdir)/src/malloc/mimalloc/malloc.c $(GENH) $(IMPH) $(CONFIG_DEP) $(MIMALLOC_DEPS)
	$(CC_CMD)
	$(MIMALLOC_LOCALIZE)
endif

CC_CMD = $(CC) $(CFLAGS_ALL) -c -o $@ $<
CONFIG_DEP = $(wildcard config.mak)

# Choose invocation of assembler to be used
ifeq ($(ADD_CFI),yes)
	AS_CMD = LC_ALL=C awk -f $(srcdir)/tools/add-cfi.common.awk -f $(srcdir)/tools/add-cfi.$(ARCH).awk $< | $(CC) $(CFLAGS_ALL) -x assembler -c -o $@ -
else
	AS_CMD = $(CC_CMD)
endif

obj/%.o: $(srcdir)/%.s $(CONFIG_DEP)
	$(AS_CMD)

obj/%.o: $(srcdir)/%.S $(CONFIG_DEP)
	$(CC_CMD)

obj/%.o: $(srcdir)/%.c $(GENH) $(IMPH) $(CONFIG_DEP)
	$(CC_CMD)

obj/%.lo: $(srcdir)/%.s $(CONFIG_DEP)
	$(AS_CMD)

obj/%.lo: $(srcdir)/%.S $(CONFIG_DEP)
	$(CC_CMD)

obj/%.lo: $(srcdir)/%.c $(GENH) $(IMPH) $(CONFIG_DEP)
	$(CC_CMD)

ifeq ($(WITH_MDNSRESPONDER),yes)
DNSSD_NM = $(shell $(CC) -print-prog-name=nm)
DNSSD_OBJCOPY = $(shell $(CC) -print-prog-name=objcopy)
DNSSD_INTERNAL_SYMBOLS = \
	__DNSServiceCreateConnection __DNSServiceQueryRecord \
	__DNSServiceRefSockFD __DNSServiceProcessResult __DNSServiceRefDeallocate
DNSSD_LOCALIZE = \
	$(DNSSD_NM) -g --defined-only $@ | awk -v keep='$(DNSSD_INTERNAL_SYMBOLS)' 'BEGIN { n=split(keep, names, " "); for (i=1; i<=n; i++) keep_name[names[i]]=1 } NF && !keep_name[$$NF] { print $$NF }' > $@.symbols && \
	$(DNSSD_OBJCOPY) --localize-symbols=$@.symbols $@ && \
	rm -f $@.symbols

obj/src/dnssd/dnssd_lookup.o obj/src/dnssd/dnssd_lookup.lo: CFLAGS_ALL += -I$(MDNSRESPONDER_BUILD) -I$(MDNSRESPONDER_SRC)/mDNSShared
obj/src/dnssd/dnssd_lookup.o obj/src/dnssd/dnssd_lookup.lo: $(MDNSRESPONDER_BUILD)/dns_sd_embed.h $(srcdir)/src/network/lookup.h

$(DNSSD_EMBED_OBJ): $(GENH) $(CONFIG_DEP) $(wildcard $(MDNSRESPONDER_SRC)/mDNSShared/*.[ch] $(MDNSRESPONDER_SRC)/mDNSPosix/Makefile)
	$(MAKE) -C $(abspath $(MDNSRESPONDER_SRC))/mDNSPosix os=linux embed \
		CC="$(CC)" AR="$(AR)" \
		NM="$(DNSSD_NM)" \
		OBJCOPY="$(DNSSD_OBJCOPY)" \
		CFLAGS="$(DNSSD_EMBED_CFLAGS)" \
		UDS_SERVERPATH="$(MDNSRESPONDER_SOCKET)" \
		OBJDIR="$(abspath $(MDNSRESPONDER_BUILD))" \
		BUILDDIR="$(abspath $(MDNSRESPONDER_BUILD))"
	$(DNSSD_LOCALIZE)

$(MDNSRESPONDER_BUILD)/dns_sd_embed.h: $(DNSSD_EMBED_OBJ)
endif

ifeq ($(WITH_LIBXCRYPT),yes)
LIBXCRYPT_NM = $(shell $(CC) -print-prog-name=nm)
LIBXCRYPT_OBJCOPY = $(shell $(CC) -print-prog-name=objcopy)
LIBXCRYPT_GLOBAL_SYMBOLS = \
	crypt crypt_r crypt_rn crypt_ra \
	crypt_gensalt crypt_gensalt_rn crypt_gensalt_ra \
	crypt_checksalt crypt_preferred_method \
	encrypt encrypt_r setkey setkey_r fcrypt
LIBXCRYPT_LOCALIZE = \
	$(LIBXCRYPT_NM) -g --defined-only $@ | awk -v keep='$(LIBXCRYPT_GLOBAL_SYMBOLS)' 'BEGIN { n=split(keep, names, " "); for (i=1; i<=n; i++) keep_name[names[i]]=1 } NF && !keep_name[$$NF] { print $$NF }' > $@.symbols && \
	$(LIBXCRYPT_OBJCOPY) --localize-symbols=$@.symbols $@ && \
	rm -f $@.symbols

obj/libxcrypt/build.stamp: $(GENH) $(CONFIG_DEP) $(LIBXCRYPT_SRC)/configure.ac $(LIBXCRYPT_SRC)/Makefile.am $(wildcard $(LIBXCRYPT_SRC)/lib/*.c)
	cd $(LIBXCRYPT_SRC) && autoreconf -fi
	mkdir -p $(LIBXCRYPT_BUILD)
	cd $(LIBXCRYPT_BUILD) && $(LIBXCRYPT_CONFIGURE)
	rm -f $(LIBXCRYPT_BUILD)/crypt-symbol-vers.h $(LIBXCRYPT_BUILD)/crypt-symbol-vers.h.stamp
	$(MAKE) -C $(LIBXCRYPT_BUILD) APPLY_SYMVERS=no libcrypt.la
	touch $@

obj/libxcrypt/libxcrypt.o: $(LIBXCRYPT_BUILD)/build.stamp
	$(CC) -r -o $@ $(LIBXCRYPT_BUILD)/lib/.libs/libcrypt_la-*.o
	$(LIBXCRYPT_LOCALIZE)
endif

ifeq ($(WITH_GCOMPAT),yes)
GCOMPAT_INC = \
	-nostdinc \
	-isystem $(abspath $(srcdir)/arch/$(ARCH)) \
	-isystem $(abspath $(srcdir)/arch/generic) \
	-isystem $(abspath obj/include) \
	-isystem $(abspath $(srcdir)/include) \
	-isystem $(shell $(CC) -print-file-name=include)

GCOMPAT_CFLAGS = $(GCOMPAT_INC) -Os -pipe $(CPPFLAGS) $(CFLAGS) \
	-std=c99 -D_BSD_SOURCE -fPIC \
	-I$(GCOMPAT_SRC)/libgcompat \
	-DLIBGCOMPAT='"$(GCOMPAT_LIB_PATH)"' \
	-DGCOMPAT_LIBPATH='"$(GCOMPAT_LIB_DIR)"' \
	-DLINKER='"$(LDSO_PATHNAME)"' \
	-DLOADER='"$(GCOMPAT_LOADER_NAME)"' \
	-Wno-frame-address -Wno-unused-parameter

LIBUCONTEXT_CFLAGS = $(GCOMPAT_INC) -Os -pipe $(CPPFLAGS) $(CFLAGS) \
	-std=gnu99 -D_DEFAULT_SOURCE -DEXPORT_UNPREFIXED -fPIC -DPIC \
	-I$(LIBUCONTEXT_SRC)/include \
	-I$(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH) \
	-I$(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH)/include \
	-I$(LIBUCONTEXT_SRC)/arch/common \
	-I$(LIBUCONTEXT_SRC)/arch/common/include

LIBUCONTEXT_ASFLAGS = $(LIBUCONTEXT_CFLAGS) -Wa,--noexecstack

obj/gcompat/%.o: $(GCOMPAT_SRC)/libgcompat/%.c $(GENH) $(CONFIG_DEP) $(wildcard $(GCOMPAT_SRC)/libgcompat/*.h) | obj/gcompat
	$(CC) $(GCOMPAT_CFLAGS) -c -o $@ $<

obj/libucontext/%.o: $(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH)/%.c $(GENH) $(CONFIG_DEP) | obj/libucontext
	$(CC) $(LIBUCONTEXT_CFLAGS) -c -o $@ $<

obj/libucontext/%.o: $(LIBUCONTEXT_SRC)/arch/$(LIBUCONTEXT_ARCH)/%.S $(GENH) $(CONFIG_DEP) | obj/libucontext
	$(CC) $(LIBUCONTEXT_ASFLAGS) -c -o $@ $<

$(GCOMPAT_LOADER_OBJ): $(GCOMPAT_SRC)/loader/loader.c $(GENH) $(CONFIG_DEP) | obj/gcompat
	$(CC) $(GCOMPAT_CFLAGS) $(CFLAGS_NOSSP) -ffreestanding -fno-builtin -fvisibility=hidden -c -o $@ $<

$(GCOMPAT_LIB): $(GCOMPAT_OBJS) $(LIBUCONTEXT_OBJS) lib/libc.so lib/crti.o lib/crtn.o
	$(CC) $(CFLAGS) $(LDFLAGS) -nostdlib -shared \
		-Wl,-soname,$(GCOMPAT_LIB_NAME) -Wl,-z,noexecstack \
		-o $@ lib/crti.o $(GCOMPAT_OBJS) $(LIBUCONTEXT_OBJS) -Llib -lc $(LIBCC) lib/crtn.o

$(GCOMPAT_LOADER): $(GCOMPAT_LOADER_OBJ)
	$(CC) $(CFLAGS) $(LDFLAGS) -nostdlib -shared \
		-Wl,-e,_start -Wl,-Bsymbolic -Wl,-z,noexecstack \
		-o $@ $(GCOMPAT_LOADER_OBJ)
endif

lib/libc.so: $(LOBJS) $(LDSO_OBJS)
	$(CC) $(CFLAGS_ALL) $(LDFLAGS_ALL) -nostdlib -shared \
	-Wl,-e,_dlstart -o $@ $(LOBJS) $(LDSO_OBJS) $(LIBCC)

lib/libc.a: $(AOBJS)
	rm -f $@
	$(AR) rc $@ $(AOBJS)
	$(RANLIB) $@

$(EMPTY_LIBS):
	rm -f $@
	$(AR) rc $@

lib/%.o: obj/crt/$(ARCH)/%.o
	cp $< $@

lib/%.o: obj/crt/%.o
	cp $< $@

lib/musl-gcc.specs: $(srcdir)/tools/musl-gcc.specs.sh config.mak
	sh $< "$(includedir)" "$(libdir)" "$(LDSO_PATHNAME)" > $@

obj/musl-gcc: config.mak
	printf '#!/bin/sh\nexec "$${REALGCC:-$(WRAPCC_GCC)}" "$$@" -specs "%s/musl-gcc.specs"\n' "$(libdir)" > $@
	chmod +x $@

obj/%-clang: $(srcdir)/tools/%-clang.in config.mak
	sed -e 's!@CC@!$(WRAPCC_CLANG)!g' -e 's!@PREFIX@!$(prefix)!g' -e 's!@INCDIR@!$(includedir)!g' -e 's!@LIBDIR@!$(libdir)!g' -e 's!@LDSO@!$(LDSO_PATHNAME)!g' $< > $@
	chmod +x $@

$(DESTDIR)$(bindir)/%: obj/%
	$(INSTALL) -D $< $@

$(DESTDIR)$(libdir)/%.so: lib/%.so
	$(INSTALL) -D -m 755 $< $@

$(DESTDIR)$(libdir)/%: lib/%
	$(INSTALL) -D -m 644 $< $@

$(DESTDIR)$(includedir)/bits/%: $(srcdir)/arch/$(ARCH)/bits/%
	$(INSTALL) -D -m 644 $< $@

$(DESTDIR)$(includedir)/bits/%: $(srcdir)/arch/generic/bits/%
	$(INSTALL) -D -m 644 $< $@

$(DESTDIR)$(includedir)/bits/%: obj/include/bits/%
	$(INSTALL) -D -m 644 $< $@

ifeq ($(WITH_LIBXCRYPT),yes)
obj/include/crypt.h: obj/libxcrypt/build.stamp
	cp obj/libxcrypt/crypt.h $@

$(DESTDIR)$(includedir)/crypt.h: obj/include/crypt.h
	$(INSTALL) -D -m 644 $< $@
else
$(DESTDIR)$(includedir)/crypt.h: $(srcdir)/include/crypt.h
	$(INSTALL) -D -m 644 $< $@
endif

$(DESTDIR)$(includedir)/%: $(srcdir)/include/%
	$(INSTALL) -D -m 644 $< $@

$(DESTDIR)$(LDSO_PATHNAME): $(DESTDIR)$(libdir)/libc.so
	$(INSTALL) -D -l $(libdir)/libc.so $@ || true

ifeq ($(WITH_GCOMPAT),yes)
$(DESTDIR)$(GCOMPAT_LIB_PATH): $(GCOMPAT_LIB)
	$(INSTALL) -D -m 755 $< $@

$(DESTDIR)$(GCOMPAT_LOADER_PATH): $(GCOMPAT_LOADER)
	$(INSTALL) -D -m 755 $< $@
endif

install-libs: $(ALL_LIBS:lib/%=$(DESTDIR)$(libdir)/%) $(if $(SHARED_LIBS),$(DESTDIR)$(LDSO_PATHNAME),) $(GCOMPAT_INSTALL_TARGETS)

install-headers: $(ALL_INCLUDES:include/%=$(DESTDIR)$(includedir)/%)

install-tools: $(ALL_TOOLS:obj/%=$(DESTDIR)$(bindir)/%)

install: install-libs install-headers install-tools

musl-git-%.tar.gz: .git
	 git --git-dir=$(srcdir)/.git archive --format=tar.gz --prefix=$(patsubst %.tar.gz,%,$@)/ -o $@ $(patsubst musl-git-%.tar.gz,%,$@)

musl-%.tar.gz: .git
	 git --git-dir=$(srcdir)/.git archive --format=tar.gz --prefix=$(patsubst %.tar.gz,%,$@)/ -o $@ v$(patsubst musl-%.tar.gz,%,$@)

endif

clean:
	rm -rf obj lib

distclean: clean
	rm -f config.mak

.PHONY: all clean install install-libs install-headers install-tools
