# remote-ide-access — live findings

Live checks that settle "Not verified" items in design.html. Newest on top.

- **2026-12-06 — v1 service on the MacBook: `doctor` passes, and `down` leaves nothing behind.**
  `scripts/remote-ide.sh up --accept-license` installed the launchd agent; `doctor` passed all ten
  checks (token 600 / folder 700, service running, loopback 403 without token and 302 with it,
  listening on 127.0.0.1:18000 only, certificates on, serve rule ours, Funnel off, HTTPS from the host 403).
  Under launchd the job's main pid is `code-tunnel` itself (caffeinate runs as its child) and the
  server's node processes share its process group: after `down`, nothing was left in that group, the
  port was free and the rule gone. `rotate-token` (kickstart -k) also left the old group empty.
  `curl` to the LAN address and the tailnet IP on :18000, from the host, was refused. launchd created
  the log as 644 although the plist sets Umask 077, and the server prints the token in it once: `up`
  now creates the log itself as 600. The plist runs `code-tunnel` directly and names no checkout path,
  so the service does not depend on which checkout ran `up`.
- **2026-12-06 — killing a hand-started `code serve-web` leaves its children running.**
  `pkill -f "serve-web --host 127.0.0.1 --port 18002"` stopped the parent only; its `code-server` and
  `server-main.js` children kept running. Several such orphans from the hand tests remain on the host
  (one started with `--without-connection-token`, on a private unix socket). The runbook's
  troubleshooting table says how to find them.

- **2026-12-06 — GO: the full intended flow works.** From the iPad's Rex terminal,
  `rex open "https://<host>/?tkn=…&folder=$PWD"` → VS Code in Rex's in-app browser → "Open in Safari"
  → VS Code in Safari. The user reported "that worked" for the HTTPS checklist (load in the right
  folder, terminal, staying connected, Copilot Chat, Markdown preview). This is the flow `rcode .` automates.

- **2026-12-06 — plain HTTP over the tailnet: VS Code page loads, but the server refuses its live
  connections, so the terminal is dead.** `tailscale serve --bg --http=18080 18002`, opened with
  `rex open "http://<host>:18080/?tkn=…&folder=$PWD"`. remoteagent.log: 30× "Unauthorized client
  refused" from 11:06:10 on. Probable cause (unverified): serve-web's client signs its connections
  with a key derived in the browser through Web Crypto, which browsers only provide on HTTPS or
  localhost pages. Verdict: plain HTTP is not viable; HTTPS is required (confirms decision 1).

- **2026-12-06 — Rex's in-app browser has a working "Open in Safari" button.** The user confirmed the
  button exists and moved the test page to Safari. So `rex open` + one tap reaches real Safari.

- **2026-12-06 — Rex in-app browser: new pages open, but in the same single view (no tabs).**
  Non-VS Code test page (python http.server on 127.0.0.1:18010, `rex open http://localhost:18010/`).
  The user reports all four (target=_blank link, window.open, normal link, external target=_blank)
  "worked". Server log: target=_blank → loaded with history.length=2, opener=false; window.open
  returned a window and the page loaded with history.length=2, opener=true. history=2 means each
  opened page replaced the test page in the same view instead of a fresh tab (a new tab would show 1).
  This is consistent with the user's "no tabs" hypothesis, and explains VS Code sign-in: the pop-up
  takes over the view and VS Code is gone.

- **2026-12-06 — GO: Tailscale HTTPS works end to end from iPad Safari.** HTTPS certs enabled
  (CertDomains = kashifs-m5max.tail433b66.ts.net). serve-web on 127.0.0.1:18002 with
  `--connection-token-file` (random token, outside the workspace) + `tailscale serve --bg --https=443 18002`.
  Checked from the Mac: no token → 403, with token → 302. On the iPad, the user opened
  `https://<host>/?tkn=…&folder=…`: VS Code loaded in the right folder, the token cookie was kept, the
  terminal worked and stayed connected, and Copilot GitHub sign-in completed. The user had to close one
  extra page that opened when tapping the profile icon (a sign-in tab).
  Open design issue: on iPad `rex open` opens Rex's in-app browser, not Safari, so `rcode` delivery
  needs a way to land in Safari (or the user taps "open in Safari").

- **2026-12-06 — Rex forwarding does NOT hold VS Code in real Safari.** Token-less test server on
  127.0.0.1:18002. Safari loaded VS Code (connected 10:49:03); the server logged "The client has
  disconnected" at 10:49:42 and saw no reconnect, and the terminal never started (no ptyhost). Most
  likely iOS suspends the Rex app in the background and the localhost forward dies. Verdict: Rex
  forwarding works only inside Rex's in-app browser (editor and terminal OK; sign-in pop-ups break).
  Real Safari needs a direct tailnet path (Tailscale serve HTTPS, or plain HTTP).

- **2026-12-06 — real iPad Safari reaches the Mac through Rex's forwarding, but the token cookie is
  not kept.** Typing `http://localhost:18002/?tkn=…&folder=…` in Safari (Rex in the background)
  got a response from the Mac's serve-web, so the forward works from Safari. The server accepted the
  token, set `vscode-tkn` (SameSite=Lax/Strict, not Secure) and redirected to `/?folder=…`; the
  redirected request was refused with "Forbidden: missing or invalid connection token". So Safari did
  not send the cookie back. Cause not yet known (Private tab / Block All Cookies / Safari + localhost).

- **2026-12-06 — CORRECTION: on iPad, `rex open` opens an in-app browser embedded in the Rex app,
  not Safari.** Tests 1–3 therefore ran inside Rex's in-app browser. "Survives switching between
  Safari and Rex" (test 2) is NOT yet shown for real Safari with Rex in the background. iOS may
  suspend Rex and drop the localhost forward. GitHub sign-in in the in-app browser: VS Code uses the
  device-code flow, and the page it opens stays blank.

- **2026-12-06 — `rex open` works from the Rex iPad app.** In the iPad app, in a terminal
  attached to kashifs-m5max, `rex open https://example.com` opened Safari on the iPad.
  So the zero-tap `rcode .` delivery (design point 2) works on iPad.
- **2026-12-06 — Rex localhost forwarding works on iPad for a plain page.** From the iPad
  terminal, `python3 -m http.server 18001 &` + `rex open http://localhost:18001` loaded in
  Safari, and still loaded after switching between Safari and Rex several times.
  Caveat: a static page only. Not yet shown: VS Code's long-lived WebSocket through the forward.
- **2026-12-06 — test 3: real `code serve-web` through Rex forwarding works on iPad.**
  `code serve-web --host 127.0.0.1 --port 18002 --connection-token … &` + `rex open
  "http://localhost:18002/?tkn=…&folder=$PWD"`: VS Code loaded, the integrated terminal worked.
  It opened in `~` because `$PWD` was `~` at that time. A second `rex open
  "http://localhost:18002/?folder=$PWD"` after `cd` opened the right folder, so `?folder=`
  works (the server also keeps it when it removes `tkn`).
- **2026-12-06 — the later "terminal failed" was a UI problem: the user saw no button to open one.**
  The missing `ptyhost.log` matches that: no terminal was ever requested. On iPad the open
  path is ≡ menu → Terminal → New Terminal (Ctrl+` needs a hardware keyboard). Original notes: Server logs
  (`~/.vscode-server/data/logs/<ts>/`): the 10:13 session has `ptyhost.log`; the 10:16/10:17/10:19
  sessions have none (the pty host never started) and show "Unknown reconnection token". The
  main session also briefly ran a second `serve-web` (port 18003, same data dir) at about 10:16 to
  inspect the page. That may have disturbed the shared server and needs to be ruled out.
  Afterwards nothing was listening on 18002, but one `server-main.js` node process was left running.
- **Superseded — pending:** real `code serve-web` through `rex open http://localhost:<port>` on the iPad —
  terminal, file editing, survives app switching. If yes, Rex forwarding can replace
  `tailscale serve` + HTTPS certificates (design open question 1 becomes moot).
