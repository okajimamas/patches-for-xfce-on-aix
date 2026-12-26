/* Copyright 2026 okajimamas. SPDX-License-Identifier: MIT. Made with Claude (AI). */
/* On AIX, malloc(0), calloc(0, n), realloc(p, 0) and posix_memalign(&p, a, 0) give a null pointer. Much code takes that
   for out of memory: the HTML parser of Firefox stopped at an empty comment. This object is linked into every program and
   shared library of the build. The calls inside that module then go to the __linux_* functions of libc, which return a
   unique pointer for 0 bytes (stdlib.h uses them under _LINUX_SOURCE_COMPAT, a macro that changes other functions too).
   The names are hidden, so nothing outside the module changes, and free() of libc takes all these pointers.
   Compile with -fno-builtin. */
#include <errno.h>
#include <stddef.h>
extern void* __linux_malloc(size_t);
extern void* __linux_calloc(size_t, size_t);
extern void* __linux_realloc(void*, size_t);
extern void* __linux_valloc(size_t);
extern void* __linux_vec_malloc(size_t);
extern void* __linux_vec_calloc(size_t, size_t);
extern void* aligned_alloc(size_t, size_t);
#define HIDDEN __attribute__((visibility("hidden")))
HIDDEN void* malloc(size_t n) { return __linux_malloc(n); }
HIDDEN void* calloc(size_t n, size_t s) { return __linux_calloc(n, s); }
HIDDEN void* realloc(void* p, size_t n) { return __linux_realloc(p, n); }
HIDDEN void* valloc(size_t n) { return __linux_valloc(n); }
HIDDEN void* vec_malloc(size_t n) { return __linux_vec_malloc(n); }
HIDDEN void* vec_calloc(size_t n, size_t s) { return __linux_vec_calloc(n, s); }
HIDDEN int posix_memalign(void** p, size_t a, size_t n) {
  int e = errno;
  void* q;
  if (a < sizeof(void*) || (a & (a - 1))) return EINVAL;
  if (!n) n = 1;
  if (n > (size_t)-1 - (a - 1)) return ENOMEM;
  q = aligned_alloc(a, (n + a - 1) & ~(a - 1));
  errno = e;
  if (!q) return ENOMEM;
  *p = q;
  return 0;
}
