#!/usr/bin/env bash
# File: scripts/secret.sh
# Purpose: One wrapper for this user's local secrets in the OS secret store:
#          macOS Keychain (`security`), Linux Secret Service (`secret-tool`,
#          libsecret), Windows Credential Manager (Git Bash or WSL →
#          `powershell.exe`, advapi32 Cred* via inline C#, nothing to install;
#          WSL uses the Windows store, as it rarely runs a keyring).
#          Names it writes are <prefix>/<area>/<name> (lowercase a-z 0-9 . _ -).
#          The prefix is SECRET_PREFIX, else a SECRET_PREFIX= line in an
#          optional, checked-in secret.env at the workspace root, else `ws`.
#          Values are stored as b64:<base64> so `get` returns the exact bytes,
#          multi-line PEM included. `get` also reads items it did not store:
#          a value without the b64: marker is printed as stored, and a name
#          outside the prefix (e.g. jev-api-key) is looked up verbatim,
#          read-only. The value never appears in argv or a temp file: each
#          backend gets it on stdin. `get` prints only the value, for piping —
#          never into a terminal or a transcript. A failed read errors; there
#          is no fallback to a file (a background run may not reach the store).
#          Size caps (stored form): Linux 8192 bytes, Windows 2560 bytes.
#          `prefix` prints the prefix in force (needs no store).
#          Exit: 0 ok; 2 usage, bad name or bad prefix; 3 not found / store
#          unreachable; 4 write failed, empty or too large.
#          SECRET_BACKEND=macos|linux|windows overrides the OS detection.
# See: docs/service-access.md → "Local secrets — scripts/secret.sh";
#      docs/template-adr/0017-local-os-secret-store.md.
#      Tests: scripts/tests/test-secret.sh (fakes), test-secret-live.sh (real store).
set -u
{ set +x; } 2>/dev/null   # a trace (bash -x) would print the encoded value to stderr

usage() {
  cat <<'SECRET_HELP'
secret.sh - this user's local secrets in the OS secret store
            (macOS Keychain, Linux Secret Service, Windows Credential Manager)

USAGE
  scripts/secret.sh get <name>    print the value to stdout; pipe it, never
                                  print it to a terminal
  scripts/secret.sh set <name>    store the value read from stdin (from a
                                  terminal: typed without echo). Replaces
                                  any existing value. <prefix>/... names only.
  scripts/secret.sh list          <prefix>/... names and last-change times,
                                  no values
  scripts/secret.sh prefix        print the name prefix in force
  scripts/secret.sh --help

NAMES   <prefix>/<area>/<name>, lowercase a-z 0-9 . _ -  e.g. ws/github/token
        prefix: $SECRET_PREFIX, else SECRET_PREFIX= in <workspace>/secret.env,
        else "ws". Any other name (e.g. jev-api-key) is read verbatim by
        `get` only, and its value is returned as stored.

EXAMPLES
  pbpaste | scripts/secret.sh set ws/example/api-token
  scripts/secret.sh set ws/example/client-key < client.key   # then delete client.key
  { printf 'Authorization: Bearer '; scripts/secret.sh get ws/example/api-token; } \
    | curl -H @- https://...       # header on stdin: the value stays out of argv

EXIT    0 ok; 2 usage, bad name or bad prefix; 3 not found or store
        unreachable; 4 write failed, empty value or too large
SECRET_HELP
}

die() { echo "secret.sh: $2" >&2; exit "$1"; }

case "${1:-}" in -h|--help|help) usage; exit 0 ;; esac

# --- prefix: env, then the optional workspace file (read, never sourced), then the default.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -n "${SECRET_PREFIX:-}" ]; then
  prefix="$SECRET_PREFIX"; prefix_src="SECRET_PREFIX"
elif [ -f "$ROOT/secret.env" ] && grep -q '^SECRET_PREFIX=' "$ROOT/secret.env"; then
  prefix="$(sed -n 's/^SECRET_PREFIX=//p' "$ROOT/secret.env" | tail -1)"
  prefix="${prefix%$'\r'}"
  case "$prefix" in \"*\"|\'*\') prefix="${prefix:1:${#prefix}-2}" ;; esac   # one pair of quotes only
  prefix_src="$ROOT/secret.env"
else
  prefix="ws"; prefix_src="default"
fi
[[ "$prefix" =~ ^[a-z0-9][a-z0-9._-]*$ ]] \
  || die 2 "bad prefix '$prefix' (from $prefix_src): want one segment of lowercase a-z 0-9 . _ -"
[ "${1:-}" = prefix ] && { [ $# -eq 1 ] || die 2 "usage: secret.sh prefix"; echo "$prefix"; exit 0; }

seg='^[a-z0-9][a-z0-9._-]*$'
# owned <name> → 0 when the name is under the prefix (and then it must be well formed).
owned() {
  case "$1" in
    "$prefix"/*)
      local rest="${1#"$prefix"/}"
      [[ "${rest%%/*}" =~ $seg ]] && [[ "$rest" == */* ]] && [[ "${rest#*/}" =~ $seg ]] \
        || die 2 "bad name '$1': want $prefix/<area>/<name> (lowercase a-z 0-9 . _ -)"
      return 0 ;;
  esac
  return 1
}
check_name() {  # a name `get` may read: owned, or a plain store name read verbatim
  owned "$1" && return 0
  [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._@:+/-]*$ ]] \
    || die 2 "bad name '$1': want $prefix/<area>/<name>, or an existing store name (A-Z a-z 0-9 . _ @ : + / -)"
}

backend="${SECRET_BACKEND:-}"
if [ -z "$backend" ]; then
  case "$(uname -s)" in
    Darwin) backend=macos ;;
    Linux)  # WSL usually has no Secret Service; use the Windows store via interop.
      if [ -n "${WSL_DISTRO_NAME:-}" ] || [ -e /proc/sys/fs/binfmt_misc/WSLInterop ]; then
        backend=windows; else backend=linux; fi ;;
    MINGW*|MSYS*|CYGWIN*) backend=windows ;;
    *) die 3 "no secret store for $(uname -s)" ;;
  esac
fi

# --- backends: be_read <name> <owned 1|0> → stored form on stdout; be_write <name>
#     ← stored form on stdin; be_list → "<name>\t<YYYYMMDDhhmmssZ>" lines, prefix only.
case "$backend" in
macos)
  acct="${USER:-$(id -un)}"
  # acct goes unquoted onto a `security -i` command line: a space or newline would
  # split or inject commands, so only plain account names are accepted.
  [[ "$acct" =~ ^[A-Za-z0-9._@-]+$ ]] || die 2 "unusable account name in USER for the macOS store"
  # `security -i` fails on an input line of 4096+ characters, so a long stored form is
  # split: part 1 under <name>, the rest under <name>#2, <name>#3, ... ('#' cannot occur
  # in a valid name). be_read joins the parts; list hides them.
  part=1500   # stored characters per item: 3000 hex characters on the line
  mac_one() { security find-generic-password -a "$acct" -s "$1" -w 2>/dev/null; }
  be_read() {
    # A name outside the prefix was stored by another tool, under any account, unsplit.
    if [ "$2" = 0 ]; then security find-generic-password -s "$1" -w 2>/dev/null; return; fi
    local out n=2 p rc; out="$(mac_one "$1")" || return 1
    while :; do
      p="$(mac_one "$1#$n")"; rc=$?
      [ "$rc" -eq 0 ] || break
      out="$out$p"; n=$((n+1))
    done
    [ "$rc" -eq 44 ] || return 1   # only "not found" ends the parts; any other failure is not a full read
    printf '%s\n' "$out"
  }
  be_write() {
    local s n=1 svc chunk; s="$(cat)"
    while :; do
      chunk="${s:0:$part}"; s="${s:$part}"
      if [ "$n" -eq 1 ]; then svc="$1"; else svc="$1#$n"; fi
      # Fed on stdin to `security -i`, so the value is never in any argv.
      printf 'add-generic-password -U -a %s -s %s -X %s\n' "$acct" "$svc" \
        "$(printf '%s' "$chunk" | od -An -v -tx1 | tr -d ' \n')" \
        | security -i >/dev/null 2>&1 || return 1
      n=$((n+1)); [ -n "$s" ] || break
    done
    # drop parts left over from an earlier, longer value
    while security delete-generic-password -a "$acct" -s "$1#$n" >/dev/null 2>&1; do n=$((n+1)); done
  }
  be_list() {
    # dump-keychain without -d prints attributes only, never secret data.
    security dump-keychain 2>/dev/null | awk -v p="$prefix/" '
      function out() { if (index(s, p) == 1 && s !~ /#/) print s "\t" d; s=""; d="" }
      /^keychain: / { out() }
      /"svce"<blob>="/ { s=$0; sub(/.*"svce"<blob>="/, "", s); sub(/"$/, "", s) }
      /"mdat"<timedate>=/ { d=$0; sub(/^.*  "/, "", d); sub(/\\000"$/, "", d) }
      END { out() }'
  }
  max=0 ;;
linux)
  command -v secret-tool >/dev/null 2>&1 \
    || die 3 "secret-tool not found (install libsecret-tools; needs a Secret Service such as gnome-keyring)"
  attr="$prefix-secret"   # marks items this script wrote, so list can find them
  # Read by `service` alone: that also finds items stored by hand (docs/service-access.md).
  be_read() { secret-tool lookup service "$1" 2>/dev/null; }
  be_write() { secret-tool store --label="$1" "$attr" yes service "$1" >/dev/null 2>&1; }
  be_list() {
    # search prints each item's secret too: keep only the name and the date.
    secret-tool search --all "$attr" yes 2>&1 | awk -v p="$prefix/" '
      function out() { if (index(s, p) == 1) print s "\t" d; s=""; d="" }
      /^\[/ { out() }
      /^attribute\.service = / { s=$0; sub(/^attribute\.service = /, "", s) }
      /^modified = / { d=$0; sub(/^modified = /, "", d); gsub(/[-: ]/, "", d); d=d "Z" }
      END { out() }'
  }
  max=8192 ;;
windows)
  command -v powershell.exe >/dev/null 2>&1 || die 3 "powershell.exe not found (run from Git Bash on Windows)"
  # Name, operation and list filter go in the environment; the value only on stdin.
  ps_run() {
    local code enc
    # Loaded with read, not $(cat <<'EOF'): bash 3.2 cannot parse a backtick (`n) in a
    # quoted here-doc inside $(...).
    IFS= read -r -d '' code <<'SECRET_PS' || true
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Collections.Generic;
using System.Runtime.InteropServices;
using FT = System.Runtime.InteropServices.ComTypes.FILETIME;
public static class SecretShCred {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  struct CRED { public uint Flags; public uint Type; public string TargetName; public string Comment;
    public FT LastWritten; public uint BlobSize; public IntPtr Blob; public uint Persist;
    public uint AttributeCount; public IntPtr Attributes; public string TargetAlias; public string UserName; }
  [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern bool CredReadW(string target, uint type, uint flags, out IntPtr cred);
  [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern bool CredWriteW(ref CRED cred, uint flags);
  [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern bool CredEnumerateW(string filter, uint flags, out uint count, out IntPtr creds);
  [DllImport("advapi32.dll")] static extern void CredFree(IntPtr p);
  static string When(FT t) {
    long v = ((long)(uint)t.dwHighDateTime << 32) | (uint)t.dwLowDateTime;
    return DateTime.FromFileTimeUtc(v).ToString("yyyyMMddHHmmss") + "Z"; }
  public static string Read(string target) {
    IntPtr p; if (!CredReadW(target, 1, 0, out p)) return null;
    try { CRED c = (CRED)Marshal.PtrToStructure(p, typeof(CRED));
      byte[] b = new byte[c.BlobSize]; Marshal.Copy(c.Blob, b, 0, b.Length);
      // This script writes UTF-8; cmdkey and most Windows tools write UTF-16LE.
      if (b.Length >= 2 && b.Length % 2 == 0 && b[1] == 0) return Encoding.Unicode.GetString(b);
      return Encoding.UTF8.GetString(b); } finally { CredFree(p); } }
  public static int Write(string target, string value) {
    byte[] b = Encoding.UTF8.GetBytes(value);
    CRED c = new CRED(); c.Type = 1; c.TargetName = target; c.Persist = 2;
    c.UserName = Environment.UserName; c.BlobSize = (uint)b.Length;
    c.Blob = Marshal.AllocHGlobal(b.Length);
    try { Marshal.Copy(b, 0, c.Blob, b.Length);
      return CredWriteW(ref c, 0) ? 0 : Marshal.GetLastWin32Error(); }
    finally { Marshal.FreeHGlobal(c.Blob); } }
  public static string[] List(string filter) {
    uint n; IntPtr p; List<string> r = new List<string>();
    if (!CredEnumerateW(filter, 0, out n, out p)) return r.ToArray();
    try { for (int i = 0; i < n; i++) {
        CRED c = (CRED)Marshal.PtrToStructure(Marshal.ReadIntPtr(p, i * IntPtr.Size), typeof(CRED));
        r.Add(c.TargetName + "\t" + When(c.LastWritten)); } }
    finally { CredFree(p); }
    return r.ToArray(); }
}
'@
switch ($env:SECRET_OP) {
  'read'  { $v = [SecretShCred]::Read($env:SECRET_NAME); if ($null -eq $v) { exit 44 }; [Console]::Out.Write($v) }
  'write' { $v = [Console]::In.ReadToEnd().Trim(); $e = [SecretShCred]::Write($env:SECRET_NAME, $v)
            if ($e -ne 0) { [Console]::Error.WriteLine("CredWrite failed: Win32 error $e"); exit 1 } }
  'list'  { foreach ($l in [SecretShCred]::List($env:SECRET_FILTER)) { [Console]::Out.Write($l + "`n") } }
}
SECRET_PS
    enc="$(printf '%s' "$code" | iconv -t UTF-16LE | base64 | tr -d '\n')"
    # WSLENV carries the names across WSL interop; Git Bash ignores it.
    SECRET_OP="$1" SECRET_NAME="${2:-}" SECRET_FILTER="$prefix/*" \
      WSLENV="SECRET_OP:SECRET_NAME:SECRET_FILTER${WSLENV:+:$WSLENV}" \
      powershell.exe -NoProfile -NonInteractive -EncodedCommand "$enc"
  }
  be_read()  { ps_run read "$1" 2>/dev/null | tr -d '\r'; return "${PIPESTATUS[0]}"; }
  be_write() { ps_run write "$1" >/dev/null; }   # stderr kept: error code only, never the value
  be_list()  { ps_run list 2>/dev/null | tr -d '\r'; }
  max=2560 ;;
*) die 2 "SECRET_BACKEND must be macos, linux or windows (got '$backend')" ;;
esac

cmd="${1:-}"
case "$cmd" in
  get)
    [ $# -eq 2 ] || die 2 "usage: secret.sh get <name>"
    check_name "$2"
    if owned "$2"; then own=1; else own=0; fi
    stored="$(be_read "$2" "$own")" \
      || die 3 "no item '$2' in the $backend store (or the store is unreachable — a background run may not reach it)"
    case "$stored" in
      b64:*) printf '%s' "${stored#b64:}" | base64 -d 2>/dev/null || die 3 "item '$2' does not decode" ;;
      *) printf '%s' "$stored" ;;   # not written by secret.sh: return it as stored
    esac
    ;;
  set)
    [ $# -eq 2 ] || die 2 "usage: secret.sh set <name>  (value on stdin)"
    check_name "$2"
    owned "$2" || die 2 "secret.sh writes only $prefix/<area>/<name> names; '$2' is outside the prefix (read-only)"
    if [ -t 0 ]; then
      printf 'value for %s (not echoed): ' "$2" >&2
      IFS= read -rs val; echo >&2
      enc="$(printf '%s' "$val" | base64)"; unset val
    else
      enc="$(base64)"
    fi
    enc="$(printf '%s' "$enc" | tr -d '\n')"
    [ -n "$enc" ] || die 4 "empty value; nothing stored"
    stored="b64:$enc"; unset enc
    if [ "$max" -gt 0 ] && [ "${#stored}" -gt "$max" ]; then
      die 4 "value too large for the $backend store (${#stored} bytes encoded, max $max); nothing stored"
    fi
    printf '%s' "$stored" | be_write "$2" || die 4 "write failed for '$2' ($backend store)"
    # Read back and compare, so a silent failure cannot pass (prints nothing).
    [ "$(be_read "$2" 1)" = "$stored" ] || die 4 "write of '$2' did not read back"
    unset stored
    echo "stored $2" >&2
    ;;
  list)
    [ $# -eq 1 ] || die 2 "usage: secret.sh list"
    out="$(set -o pipefail; be_list)" || die 3 "cannot read the $backend store"
    [ -z "$out" ] || printf '%s\n' "$out" | sort
    ;;
  *) usage >&2; exit 2 ;;
esac
