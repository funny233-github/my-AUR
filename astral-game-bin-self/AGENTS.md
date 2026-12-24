# Agent Workflow: Updating astral-game-bin-self

This guide tells an AI coding agent how to update the `astral-game-bin-self`
AUR package when a new version of [Astral Game](https://github.com/AstralNext/AstralGame)
is released.

> **Project split (important):** the Astral project now lives in the
> `AstralNext` organization and ships **two** apps:
> - **Astral Game** (this package) → https://github.com/AstralNext/AstralGame
> - **Astral 通用版** (separate package `astral-bin-self`) → https://github.com/AstralNext/Astral
>
> Upstream even ships a prebuilt `astral-game-bin-<ver>-1-x86_64.pkg.tar.zst`
> in each release — download it and inspect its layout as a reference when
> something changes (it is the packaging design the upstream team uses).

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
curl -sSf "https://api.github.com/repos/AstralNext/AstralGame/releases/latest" | jq -r '.tag_name'
```

Strip the `v` prefix for `pkgver`. Compare against `PKGBUILD`.
`releases/latest` skips prereleases automatically.

The release also carries a `digest: sha256:...` field per asset — use it to
cross-check your hand-computed checksum.

---

## 2. Update PKGBUILD

1. Update `pkgver`.
2. Reset `pkgrel` to `1`.
3. Update the source URL (asset naming is `astral-game-<pkgver>-linux-x64.tar.gz`,
   tag prefixed with `v`).
4. Set the tarball `sha256sums_*` entry to the downloaded file's checksum;
   keep the local `.desktop` checksum in sync if that file changed.

Note: upstream ships **linux-x64 only** — `arch=('x86_64')`, no aarch64 source.

---

## 3. Download and compute checksums

Download the asset directly and compute its checksum by hand (required in an
Alpine VM; on Arch/Omarchy `makepkg -o` is an alternative):

```bash
curl -fL "https://github.com/AstralNext/AstralGame/releases/download/v${pkgver}/astral-game-${pkgver}-linux-x64.tar.gz" -o "astral-game-${pkgver}-linux-x64.tar.gz"
sha256sum "astral-game-${pkgver}-linux-x64.tar.gz"
```

If `github.com` is unreachable, ask the user to download it and send the
checksum.

Update the corresponding entry in `PKGBUILD` **and** `.SRCINFO`.

Verify the tarball layout still matches what `package()` expects (flat layout:
`astral_game`, `data/`, `lib/` at the root; icon at
`data/flutter_assets/assets/logo.png`). If upstream renames anything, update
`package()`, the `.desktop` `Exec=` line, and `astral-game-bin-self.install`
(setcap target) accordingly.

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
- The tarball is extracted to `/opt/astral-game/`; the binary is
  `/opt/astral-game/astral_game`, symlinked as `/usr/bin/astral-game`.
- Desktop file, icon, and `StartupWMClass` use the GTK application id
  `fan.astral.next.game` (`linux/CMakeLists.txt` APPLICATION_ID). The desktop
  file also declares `MimeType=x-scheme-handler/astralgame;` so invite links
  open the app (`Exec=astral-game %u`).
- `astral-game-bin-self.install` grants `cap_net_admin,cap_net_raw+ep` to the
  binary after install/upgrade (pacman drops file capabilities on replace).
  **Do not remove the `/etc/ld.so.conf.d/astral-game.conf` file**: with file
  capabilities the binary runs in secure-execution mode where glibc ignores
  `DT_RUNPATH` (`$ORIGIN/lib`), so the bundled libs must be in `ld.so.cache`.
- License is GPL-3.0-only (repo `LICENSE` + README; see also
  `ADDITIONAL-TERMS.md` / `THIRD-PARTY-NOTICES.md` upstream).
- `clean.sh` has a **strict safety guard**: it refuses to delete anything
  unless it runs from a `*-self` directory that contains a `PKGBUILD` and
  whose parent directory is the my-AUR project root (checked via the root
  `update-available.sh` + `AGENTS.md`). Do not weaken these checks.