#!/usr/bin/env python3
"""kube-to-secret-store.py - move kubeconfig user credentials into the local secret store.

For every user entry that embeds credentials (client-certificate-data,
client-key-data, token), this:
  1. stores them as one ready-made ExecCredential (client.authentication.k8s.io/v1)
     JSON under <prefix>/<area>/<user name, lowercased> via scripts/secret.sh
     (the prefix is the one secret.sh uses: `scripts/secret.sh prefix`);
  2. reads it back and checks it matches (nothing printed);
  3. replaces the entry's credentials with an `exec` entry that runs
     `secret.sh get <name>`, so the kubeconfig holds no secret.

Re-run it after anything that writes plain credentials back (a cloud CLI's
"get credentials" command, a tool that writes its own kubeconfig). Users already
on `exec` are left alone. Never prints a credential value. Never contacts a
cluster. Needs kubectl (only its local `config` commands are used). Not for
Windows: its store holds about 1.9 KB, too small for a certificate login.

USAGE
  python3 scripts/kube-to-secret-store.py [--kubeconfig FILE] [--area kube] [--dry-run]

The caller makes a backup first if they want one; a backup of the old file
holds the plain credentials, so delete it once the converted file works.
"""
import argparse
import base64
import json
import os
import re
import subprocess
import sys

# Path to the secret.sh helper: a file path, not a secret. Credential values go
# to it only on stdin and come back only for the read-back compare; no die() or
# print() carries one (secret.sh errors name the item, never the value). CodeQL's
# py/clear-text-logging-sensitive-data may flag this by its name: a false positive.
SECRET_SH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "secret.sh")
API = "client.authentication.k8s.io/v1"
FIELDS = ("client-certificate-data", "client-key-data", "token")
SEG = r"[a-z0-9][a-z0-9._-]*"


def die(msg, code=1):
    print(f"kube-to-secret-store: {msg}", file=sys.stderr)
    sys.exit(code)


def kubectl(kc, *args, capture=False):
    r = subprocess.run(["kubectl", "--kubeconfig", kc, *args],
                       stdout=subprocess.PIPE if capture else subprocess.DEVNULL,
                       stderr=subprocess.PIPE)
    if r.returncode != 0:
        # stderr from kubectl config commands carries names, not values
        die(f"kubectl {args[0]} {args[1] if len(args) > 1 else ''} failed: "
            f"{r.stderr.decode(errors='replace').strip()}")
    return r.stdout


def credential(user):
    status = {}
    if "token" in user:
        status["token"] = user["token"]
    cert, key = user.get("client-certificate-data"), user.get("client-key-data")
    if bool(cert) != bool(key):
        return None, "has only one of client-certificate-data / client-key-data"
    if cert:
        status["clientCertificateData"] = base64.b64decode(cert).decode()
        status["clientKeyData"] = base64.b64decode(key).decode()
    return {"apiVersion": API, "kind": "ExecCredential", "status": status}, None


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--kubeconfig", default=os.path.expanduser("~/.kube/config"))
    ap.add_argument("--area", default="kube")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    kc = os.path.abspath(a.kubeconfig)
    if not os.path.isfile(kc):
        die(f"no such file: {kc}")

    r = subprocess.run([SECRET_SH, "prefix"], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if r.returncode != 0:
        die(f"secret.sh prefix failed: {r.stderr.decode(errors='replace').strip()}")
    prefix = r.stdout.decode().strip()
    name_re = re.compile(rf"^{re.escape(prefix)}/{SEG}/{SEG}$")

    cfg = json.loads(kubectl(kc, "config", "view", "--raw", "-o", "json", capture=True))
    plan, names = [], {}
    for u in cfg.get("users") or []:
        uname, user = u["name"], u.get("user") or {}
        present = [f for f in FIELDS if f in user]
        if not present:
            print(f"skip   {uname}: no embedded credentials"
                  + (" (already exec)" if "exec" in user else ""))
            continue
        other = [k for k in user if k not in FIELDS]
        if other:
            die(f"{uname}: also has {other}; not converting a mixed entry")
        sname = f"{prefix}/{a.area}/{uname.lower()}"
        if not name_re.match(sname):
            die(f"{uname}: '{sname}' is not a valid secret name")
        if sname in names:
            die(f"{uname} and {names[sname]} map to the same name {sname}")
        names[sname] = uname
        cred, err = credential(user)
        if err:
            die(f"{uname}: {err}")
        plan.append((uname, sname, present, cred))
        print(f"{'would ' if a.dry_run else ''}convert {uname} -> {sname} "
              f"({', '.join(present)})")

    if a.dry_run or not plan:
        print(f"{len(plan)} user(s) {'to convert' if a.dry_run else 'converted'}")
        return

    for uname, sname, present, cred in plan:
        blob = json.dumps(cred).encode()
        r = subprocess.run([SECRET_SH, "set", sname], input=blob,
                           stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        if r.returncode != 0:
            die(f"{uname}: secret.sh set failed ({r.returncode}): "
                f"{r.stderr.decode(errors='replace').strip()}; file not changed for this user")
        r = subprocess.run([SECRET_SH, "get", sname], stdout=subprocess.PIPE,
                           stderr=subprocess.DEVNULL)
        if r.returncode != 0 or r.stdout != blob:
            die(f"{uname}: read-back of {sname} did not match; file not changed for this user")
        kubectl(kc, "config", "set-credentials", uname,
                f"--exec-command={SECRET_SH}", f"--exec-api-version={API}",
                "--exec-arg=get", f"--exec-arg={sname}",
                "--exec-interactive-mode=Never")
        for f in present:
            kubectl(kc, "config", "unset", f"users.{uname}.{f}")
        print(f"done   {uname}: stored, verified, file now uses exec")

    # final check on the file itself
    after = json.loads(kubectl(kc, "config", "view", "--raw", "-o", "json", capture=True))
    left = [u["name"] for u in after.get("users") or []
            if any(f in (u.get("user") or {}) for f in FIELDS)]
    if left:
        die(f"credentials still embedded for: {left}")
    print(f"{len(plan)} user(s) converted; no embedded credentials left in {kc}")


if __name__ == "__main__":
    main()
