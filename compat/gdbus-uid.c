/* Copyright 2026 okajimamas. SPDX-License-Identifier: MIT. Made with Claude (AI). */
/* AIX: GLib has no peer credentials here, so GDBus logs in to the message bus as uid 4294967295 and is refused.
   Preloaded (LDR_PRELOAD64) into the session: puts the real uid into that one line. dbus-daemon still checks the
   uid against the one the kernel reports for the socket. */
#include <dlfcn.h>
#include <stdio.h>
#include <string.h>
#include <sys/types.h>
#include <unistd.h>
static const char bad[] = "AUTH EXTERNAL 34323934393637323935\r\n";
typedef ssize_t (*send_fn)(int, const void *, size_t, int);
ssize_t send(int fd, const void *buf, size_t len, int flags)
{
  static send_fn next;
  if (!next && !(next = (send_fn)dlsym(RTLD_NEXT, "send"))) _exit(127);
  if (len == sizeof bad - 1 && !memcmp(buf, bad, len)) {
    char uid[24], line[80]; int i, n = strlen(strcpy(line, "AUTH EXTERNAL "));
    snprintf(uid, sizeof uid, "%lu", (unsigned long)geteuid());
    for (i = 0; uid[i]; i++) n += snprintf(line + n, sizeof line - n, "%02x", (unsigned char)uid[i]);
    line[n++] = 0x0d; line[n++] = 0x0a;
    ssize_t r = next(fd, line, n, flags);
    return r == n ? (ssize_t)len : r < 0 ? r : -1;
  }
  return next(fd, buf, len, flags);
}
