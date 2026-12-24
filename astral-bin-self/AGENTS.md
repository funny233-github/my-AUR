# Agent Workflow: Updating astral-bin-self

This guide tells an AI coding agent how to update the `astral-bin-self`
AUR package when a new version of [Astral](https://github.com/AstralNext/Astral)
(the 通用版 / general edition, multi-instance) is released.

> **Project split (important):** the Astral project now lives in the
> `AstralNext` organization and ships **two** apps:
> - **Astral 通用版** (this package) → https://github.com/AstralNext/Astral, versions 1.0.x
> - **Astral Game** (separate package `astral-game-bin-self`) → https://github.com/AstralNext/AstralGame
>
> The old repo `ldoubil/astral` (v2.9.x) is **archived history** — never track it.

---

> ## ⚠️ Environment & network — read before starting
>
> **Step 0: detect the actual system before doing any work.** Never assume which
> environment you are in. Run `cat /etc/os-release` and `command -v makepkg`:
>
> - `ID=alpine` (and/or `makepkg` not found) → **Alpine VM**: fetch sources with
>   `curl`/`axel` and compute checksums by hand (`sha256sum`/`sha512sum`); do
>   **not** use `makepkg -o` to download. Edit `PKGBUILD` and `.SRCINFO`
>   manually. Ask the user to run `makepkg` on their Arch machine to verify.
>   **Never run `makepkg` yourself.**
> - `ID=arch` / `ID_LIKE=arch` with `makepkg` available → **Arch / Omarchy**:
>   you may use `makepkg -o` to download and `makepkg --printsrcinfo` to refresh
>   `.SRCINFO`, and verify builds with `makepkg` — but **ask the user before
>   `makepkg -si`** (it installs the package on their machine).
> - If the result is ambiguous, ask the user which machine you are on before
>   proceeding.
>
> **GitHub (and sometimes the AUR) may be unreachable** — the user is in
> mainland China. If a download, clone, or API call times out, 502s, or 403s:
> do **not** guess a version or fabricate a checksum. Report the exact error and
> ask the user to download the file / provide the checksum (hand the task back to
> them). `https://codeload.github.com/...` serves byte-identical content and
> may work as a fallback, but if it also fails, delegate to the user.


## 1. Find the latest version

```bash
curl -sSf "https://api.github.com/repos/AstralNext/Astral/releases/latest" | jq -r '.tag_name'
```

Strip the `v` prefix for `pkgver`. Compare against `PKGBUILD`.

The release also carries a `digest: sha256:...` field per asset — use it to
cross-check your hand-computed checksum.

---

## 2. Update PKGBUILD

1. Update `pkgver`.
2. Reset `pkgrel` to `1`.
3. Update the source URL (asset naming is `astral-<pkgver>-linux-x64.tar.gz`,
   tag prefixed with `v`).
4. Set the tarball `sha256sums_*` entry to the downloaded file's checksum;
   keep the local `.desktop` checksum in sync if that file changed.

Note: upstream ships **linux-x64 only** — `arch=('x86_64')`, no aarch64 source.
If upstream ever adds an arm64 linux asset, re-add `arch=('x86_64' 'aarch64')`
with `source_aarch64` / `sha256sums_aarch64`.

---

## 3. Download and compute checksums

Download the asset directly and compute its checksum by hand (required in an
Alpine VM; on Arch/Omarchy `makepkg -o` is an alternative):

```bash
curl -fL "https://github.com/AstralNext/Astral/releases/download/v${pkgver}/astral-${pkgver}-linux-x64.tar.gz" -o "astral-${pkgver}-linux-x64.tar.gz"
sha256sum "astral-${pkgver}-linux-x64.tar.gz"
```

If `github.com` is unreachable, ask the user to download it and send the
checksum.

Update the corresponding entry in `PKGBUILD` **and** `.SRCINFO`.

Verify the tarball layout still matches what `package()` expects (flat layout:
`astral`, `astral-core`, `data/`, `lib/` at the root; icon at
`data/flutter_assets/assets/logo.png`). If upstream renames anything, update
`package()` accordingly.

---

## 4. Build

Verify with `makepkg -s`: in an Alpine VM, ask the user to run it on their Arch
machine (**never run `makepkg` yourself**); on Arch/Omarchy you may run it
yourself, but ask the user before `makepkg -si`.

---

## Failure handling

| Situation | Action |
|---|---|
| GitHub API fails | Ask the user |
| Asset download fails | Ask the user to download it |
| `makepkg -s` fails | Stop. Show the error. |

---

## Notes

- **Never commit/push** unless the user explicitly asks.
- The tarball is extracted to `/opt/astral/`; the binary is `/opt/astral/astral`,
  the bundled core service binary is `/opt/astral/astral-core`.
- Desktop file and icon use the GTK application id `com.astralnext.astral`
  (`linux/CMakeLists.txt` APPLICATION_ID) — keep the `.desktop` filename,
  `Icon=`, and icon path in sync with it.
- The app runs `astral-core` as a **systemd user service** (staged under
  `~/.local/share/...`); there is **no built-in polkit/capability prompt** in
  this app (unlike Astral Game). On systems where `/dev/net/tun` is not
  user-accessible or `CAP_NET_ADMIN` is missing, the user must grant the
  capability to the staged `astral-core` binary manually
  (`sudo setcap cap_net_admin,cap_net_raw+ep <staged astral-core path>`).
- License: the new repo ships **no LICENSE file**; the package keeps
  `LicenseRef-PolyForm-Noncommercial-1.0.0` from the old `ldoubil/astral`
  repo. If upstream restores a license file, update `license=()` accordingly.
- `clean.sh` has a **strict safety guard**: it refuses to delete anything
  unless it runs from a `*-self` directory that contains a `PKGBUILD` and
  whose parent directory is the my-AUR project root (checked via the root
  `update-available.sh` + `AGENTS.md`). Do not weaken these checks.