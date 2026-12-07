# Essential 8 Knowledge Base — Web

[![Build container](https://github.com/MaddogWarner/E8-Knowledgebase-Web/actions/workflows/build-container.yml/badge.svg)](https://github.com/MaddogWarner/E8-Knowledgebase-Web/actions/workflows/build-container.yml)
[![Latest release](https://img.shields.io/github/v/release/MaddogWarner/E8-Knowledgebase-Web?sort=semver)](https://github.com/MaddogWarner/E8-Knowledgebase-Web/releases)
[![Container: GHCR](https://img.shields.io/badge/ghcr.io-e8--knowledgebase--web-2496ed?logo=docker&logoColor=white)](https://github.com/MaddogWarner/E8-Knowledgebase-Web/pkgs/container/e8-knowledgebase-web)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

A **self-hostable, offline web version** of the
[Essential 8 Knowledge Base iOS app](https://maddogwarner.com) by **MadDogWarner** —
a quick technical reference for system administrators implementing the **ASD
Essential Eight** using built-in Windows OS tooling. It ships as a single hardened
Docker container so a team can stand it up internally (a NOC screen, an internal
server) instead of reaching for a phone.

## Purpose

Pick one of the eight mitigations, choose a Maturity Level (ML1, ML2 or ML3), and
read the specific configuration changes — Group Policy paths, registry keys,
PowerShell, `wbadmin`, `icacls`, `vssadmin` — required to meet that level. A quick
reference for use next to a console, not a learning resource.

The optional **M365 Additional Controls** page lets you select a Microsoft 365
licensing mode so maturity-level pages show separate Microsoft 365 / Microsoft
Defender additions without mixing them into the built-in Windows guidance.

The web app can also act as a lightweight implementation tracker. Manual step
statuses are stored only in the browser, and CSV evidence from the
`e8-hardening-audit-policy-compliance-checker` is held in memory for the current
session only.

## Scope

- Covers the **November 2023** release of the ASD Essential Eight Maturity Model.
- Documents only configuration achievable with **built-in Windows OS tooling** (Group Policy, registry, AppLocker / WDAC, Microsoft Defender / ASR, Windows Update for Business, Windows LAPS, Windows Hello for Business, Windows Server Backup, ReFS, Credential Guard, etc.).
- Where a level needs capability beyond Windows built-ins, the gap is called out under **"Beyond Windows built-in tooling"**.
- M365 additions are hidden by default; when enabled they show as additional/partial supports for **E3 + Entra ID P1**, **E3 + Entra ID P2**, or **E5**.
- Always verify against the current ASD Maturity Model before implementing.

## Mitigations covered

1. Application Control · 2. Patch Applications · 3. Configure Microsoft Office
Macros · 4. User Application Hardening · 5. Restrict Administrative Privileges ·
6. Patch Operating Systems · 7. Multi-factor Authentication · 8. Regular Backups

Each control also surfaces an **ML0** baseline ("no controls implemented").

## Features

- Desktop-first layout: sidebar of all eight mitigations + Windows Audit Policy + M365 + About, with a wide content pane (responsive to mobile).
- Per-control overview, ML0 baseline, and ML1/ML2/ML3 maturity tabs with numbered, copy-able command / GPO / registry blocks.
- Per-step implementation status: Not Implemented, Implemented or Not Applicable with an optional local reason.
- Compliance dashboard with a target-scoped progress ring and per-mitigation stacked bars.
- **Global search** across every control, step, ISM control ID, technical detail, Windows Audit Policy entry and ATT&CK technique or mapping note.
- **Deep-link URLs** per control and maturity level (e.g. `/control/3/ml2`) for bookmarking and sharing.
- **Print / Save as PDF** for clean runbook output.
- **Dark mode** toggle (remembered locally).
- ISM control capsules on mapped implementation steps.
- Windows Audit Policy reference page with grouped recommendations.
- Exportable compliance report as CSV, plus printable report output.
- MITRE ATT&CK® technique chips, detail dialogs and target/scope coverage at `/attack`, using the same evidence-adjusted status as the compliance dashboard.
- Optional Deep Audit Mode records up to 200 timestamped status changes per step, with local notes; off by default.
- Backup & Restore exports one or all profiles as iOS schema v2 JSON, imports v1/v2 iOS backups, and confirms before a full restore. Backups are capped at 5 MB and exclude CSV evidence and theme settings.
- Environment profiles for separate systems or teams; progress, target maturity, hide-completed and M365 licence mode are isolated per profile.
- Client-side CSV evidence upload for the E8 hardening audit and policy
  compliance checker. Only cleanly mapped E8 rows are used; MDE and audit-policy
  rows are ignored, and host/user/IP/raw CSV data is not persisted.
- Home-page target maturity selector with an option to hide mitigations already
  complete for the selected target.
- No accounts, no analytics, no data sent to the developer — entirely client-side and offline.

MITRE ATT&CK® and ATT&CK® are registered trademarks of The MITRE Corporation.

## Screenshots

| Home — overview, progress & CSV evidence upload | Control detail — progress bar, step ticks & type chips |
| --- | --- |
| ![Home overview with per-card progress, target-maturity selector and CSV evidence upload](screenshots/01-home.png) | ![Application Control ML1 with progress bar, step checkboxes and command / GPO / registry chips](screenshots/02-application-control-ml1.png) |

| CSV audit evidence mapped to steps | Maturity level with Microsoft 365 additions |
| --- | --- |
| ![Restrict Administrative Privileges showing Evidence provided and Audit: non-compliant badges from an uploaded CSV](screenshots/08-evidence.png) | ![Application Control with Microsoft 365 E5 additions](screenshots/03-maturity-with-m365-additions.png) |

| Global search | Microsoft 365 licensing modes |
| --- | --- |
| ![Search across controls, commands and registry keys](screenshots/07-search.png) | ![Microsoft 365 Additional Controls](screenshots/04-m365-settings-nested.png) |

| Dark mode |
| --- |
| ![Dark mode](screenshots/05-dark-mode.png) |

## Architecture

A single hardened container: a React + TypeScript + Vite SPA built and served by
nginx, which terminates TLS, redirects HTTP→HTTPS, and sets a strict
Content-Security-Policy and other security headers. There is **no backend and no
database** — all content is static, and the only stored state (theme, profile
names, target maturity, hide-complete preference, M365 licensing mode and manual
step statuses / N/A reasons) lives in the browser's `localStorage`. CSV-derived
evidence remains in memory only and clears on refresh or profile switch.

```text
[ browser ] ──HTTPS──▶ [ nginx (TLS + security headers) ] ──▶ static SPA (dist/)
```

## Deploy

Requires Docker + Docker Compose.

### Option A — run the published image (GHCR)

```bash
docker run -d --name e8-kb \
  -p 80:80 -p 443:443 \
  -v "$PWD/certs:/etc/nginx/certs" \
  ghcr.io/maddogwarner/e8-knowledgebase-web:latest
```

### Option B — build from source with Compose

```bash
git clone https://github.com/MaddogWarner/E8-Knowledgebase-Web.git
cd E8-Knowledgebase-Web
cp .env.example .env          # optional: set HTTP_PORT / HTTPS_PORT
docker compose up --build -d
```

Browse to `https://localhost` (or the host's address). On first run nginx
generates a **self-signed certificate**, so your browser will warn once — expected
for an internal tool.

### Runs as a non-root user

nginx runs as the image's `nginx` user, **UID/GID 101**, and still listens on 80
and 443: Docker sets `net.ipv4.ip_unprivileged_port_start=0` inside each
container, so no root or extra capability is needed. The container also works with
`--cap-drop ALL --security-opt no-new-privileges`, and with `--read-only` when
`/tmp`, `/var/cache/nginx`, `/etc/nginx/certs` and `/etc/nginx/tls` are given
writable tmpfs mounts owned by UID 101. On runtimes that do not set that sysctl
(for example Kubernetes), set `net.ipv4.ip_unprivileged_port_start=0` for the pod.

### How the certificate is chosen

At start-up the container checks `/etc/nginx/certs` (the `./certs` mount), in order:

1. **`server.crt` and `server.key` are present** — they are used, whoever made them.
   Both must be readable by UID 101, or the container stops with an error telling
   you which file to fix.
2. **No pair, folder writable by UID 101** — a self-signed certificate is generated
   there and reused on every start. A named volume or a folder you have run
   `sudo chown 101:101 certs` on behaves like this.
3. **No pair, folder not writable** — for example `./certs` created by Docker as
   root because it did not exist. A self-signed certificate is generated inside the
   container instead (the log says so). It survives restarts but is replaced if the
   container is recreated, so browsers will warn again after an upgrade.

### Use your own certificate

Drop a `server.crt` and `server.key` into `./certs/`, make them readable by UID 101,
and restart:

```bash
cp your-cert.crt certs/server.crt
cp your-cert.key certs/server.key
sudo chown 101:101 certs/server.crt certs/server.key
docker compose restart web   # or: docker restart e8-kb
```

### Upgrading from a root-running image

Earlier images ran as root and wrote a self-signed `server.key` that only root can
read. Before upgrading, hand the existing pair to UID 101 (or delete it to have a
new one generated):

```bash
sudo chown 101:101 certs/server.crt certs/server.key
```

### Container smoke test

`scripts/container-smoke-test.sh <image>` (Linux + Docker, uses ports 8080/8443)
checks the redirect, deep links, security headers, non-root processes and every
certificate case above. CI runs it, then the Playwright suite against the container
with `E2E_BASE_URL=https://127.0.0.1:8443`.

### Access control

The app ships with **no built-in authentication** — the Essential Eight is public
reference material. For internal deployments, place it behind your existing
network controls (VPN, SSO reverse proxy, IP allow-listing) as needed.

## Develop

```bash
cd services/web
npm install
npm run dev          # http://localhost:5173
npm run test         # unit tests (Vitest)
npm run test:e2e     # end-to-end tests (Playwright)
npm run build        # production build → dist/
npm run lint
npm run typecheck
```

### Regenerate Swift-derived data

The TypeScript data modules under `services/web/src/data/` are generated verbatim
from the original iOS Swift source. Point the generator at a local checkout of the
iOS project:

```bash
node scripts/generate-data.mjs --swift-root="/path/to/Essential 8 Knowledge Base"
```

Alternatively set the `E8KB_SWIFT_SOURCE` environment variable to the Swift source
directory.

### Regenerate screenshots

With the app running locally:

```bash
cd services/web
BASE_URL=http://localhost:5173 node scripts/capture-screenshots.mjs
```

## Privacy

This tool does not collect, record, store, transmit or share any user data, and
makes no external network calls. The licensing-mode, theme, target maturity,
hide-complete preference, profile names and manual implementation statuses are
kept only in your browser. CSV audit evidence is parsed locally, mapped to the
small set of KB steps it cleanly covers, and cleared when the page is refreshed
or the active profile changes. Exported reports contain KB content, profile name,
target maturity, step status, local N/A reason and evidence outcome only; they do
not include hostnames, IP addresses, usernames or raw audit rows.

## Contributors

- **MadDogWarner** — creator and maintainer; author of the original Essential 8 Knowledge Base iOS app this is ported from. [maddogwarner.com](https://maddogwarner.com) · [GitHub](https://github.com/MaddogWarner)
- **Claude** (Anthropic) — plan, architecture, content-parity and security review.
- **Codex** — implementation (SPA, Docker, nginx, tests).

## Disclaimer

The content is a **reference**, not authoritative guidance. Changes — particularly
to AppLocker / WDAC, Credential Guard, ASR rules and `SmartcardLogonRequired` — can
lock users out or break business-critical software. Test in a representative
non-production environment first, and validate against the current ASD Essential
Eight Maturity Model and Microsoft documentation before applying in production.

## Licence

MIT — see [LICENSE](LICENSE).
