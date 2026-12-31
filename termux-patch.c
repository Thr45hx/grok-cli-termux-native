/* termux-patch: makes Grok Build's Linux programs start on Termux. Only text inside the file is overwritten, with something that is not longer:
 * size and date stay the same, because Grok compares both and would put its own file back.
 *
 *   termux-patch loader FILE...   glibc programs:  /lib/ld-linux-aarch64.so.1 -> /data/data/com.termux/ld (a link to Termux's glibc loader)
 *   termux-patch dns FILE         the static program: /etc/resolv.conf -> /sdcard/.grokdns (both 16 letters)
 *   termux-patch dns-undo FILE    the way back
 *
 * Every change is made in a copy that then replaces the file, so a running program is not touched. Prints the files it changed. */
#define _GNU_SOURCE
#include <elf.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
static const char LD[] = "/lib/ld-linux-aarch64.so.1", LD_NEW[] = "/data/data/com.termux/ld", RC[] = "/etc/resolv.conf", RC_NEW[] = "/sdcard/.grokdns";

/* where the loader path sits: 0 = no glibc program, or already done */
static size_t find_loader(const unsigned char *b, size_t n) {
  Elf64_Ehdr e; if (n < sizeof e) return 0;
  memcpy(&e, b, sizeof e); if (memcmp(e.e_ident, ELFMAG, SELFMAG) || e.e_ident[EI_CLASS] != ELFCLASS64 || e.e_machine != EM_AARCH64) return 0;
  for (size_t k = 0; k < e.e_phnum; k++) {
    Elf64_Phdr p; size_t at = e.e_phoff + k * e.e_phentsize; if (at > n || n - at < sizeof p) return 0;
    memcpy(&p, b + at, sizeof p); if (p.p_type != PT_INTERP) continue;
    return p.p_filesz >= sizeof LD && p.p_offset < n && p.p_filesz <= n - p.p_offset && !memcmp(b + p.p_offset, LD, sizeof LD) ? p.p_offset : 0;
  }
  return 0;
}
static int patch(const char *path, int mode) {
  int in = open(path, O_RDONLY | O_CLOEXEC), rc = -1; struct stat st; if (in < 0 || fstat(in, &st) || st.st_size < 64) { if (in >= 0) close(in); return in < 0 ? -1 : 0; }
  size_t n = (size_t)st.st_size, at = 0, len; const char *put; const unsigned char *b = mmap(NULL, n, PROT_READ, MAP_PRIVATE, in, 0); close(in); if (b == MAP_FAILED) return -1;
  if (mode == 0) { at = find_loader(b, n); put = LD_NEW; len = sizeof LD_NEW; }
  else { const char *old = mode == 1 ? RC : RC_NEW; put = mode == 1 ? RC_NEW : RC; len = sizeof RC - 1; const unsigned char *q = memmem(b, n, old, len);
    if (q) { at = (size_t)(q - b); if (memmem(q + len, n - at - len, old, len)) { fprintf(stderr, "termux-patch: %s has the DNS path more than once, left as it is\n", path); munmap((void *)b, n); return -1; } } }
  if (!at) { munmap((void *)b, n); return 0; }
  char *tmp; if (asprintf(&tmp, "%s.termux", path) < 0) return -1;
  int out = open(tmp, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600); struct timespec t[2] = {st.st_atim, st.st_mtim}; size_t k = 0;
  if (out >= 0) {
    while (k < n) { ssize_t w = write(out, b + k, n - k); if (w <= 0) break; k += (size_t)w; }
    if (k == n && pwrite(out, put, len, (off_t)at) == (ssize_t)len && !fchmod(out, st.st_mode & 07777) && !futimens(out, t)) rc = 1;
    if (close(out)) rc = -1;
    if (rc == 1 && rename(tmp, path)) rc = -1;
  }
  if (rc < 0) { perror(path); unlink(tmp); }
  free(tmp); munmap((void *)b, n); return rc;
}
int main(int argc, char **argv) {
  int mode = argc < 3 ? -1 : !strcmp(argv[1], "loader") ? 0 : !strcmp(argv[1], "dns") ? 1 : !strcmp(argv[1], "dns-undo") ? 2 : -1, bad = 0;
  if (mode < 0) { fprintf(stderr, "usage: termux-patch loader|dns|dns-undo FILE...\n"); return 2; }
  for (int i = 2; i < argc; i++) { int r = patch(argv[i], mode); if (r == 1) puts(argv[i]); if (r < 0) bad = 1; }
  return bad;
}
