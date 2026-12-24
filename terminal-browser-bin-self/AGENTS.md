# Agent Workflow: Updating terminal-browser-bin-self

This guide tells an AI coding agent how to update the `terminal-browser-bin-self`
AUR package when a new version of [Terminal Browser](https://terminal-browser.sh)
is released.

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
> ask the user to download the file / provide the checksum (hand the task back
> to them). `https://codeload.github.com/...` serves byte-identical content and
> may work as a fallback, but if it also fails, delegate to the user.


## 1. Find the latest version

The `PKGBUILD` downloads pre-built binaries from
`https://terminal-browser.sh/install/dl/stable/v${pkgver}/...`.

Check the release feed for the latest tag and compare it against `pkgver` in
`PKGBUILD`. If they match, no update is needed.

---

## 2. Update PKGBUILD

1. Update `pkgver` to the new version number (without the leading `v`).
2. Reset `pkgrel` to `1`.
3. **Do not** touch `sha256sums_*` yet — the current values are pre-set and must
   be verified, not cleared.

---

## 3. Download and compute checksums

Download both tarballs directly and compute their checksums by hand (required
in an Alpine VM; on Arch/Omarchy `makepkg -o` is an alternative):

```bash
curl -fL "https://terminal-browser.sh/install/dl/stable/v${pkgver}/terminal-browser-linux-x64.tar.gz" -o "terminal-browser-linux-x64.tar.gz"
curl -fL "https://terminal-browser.sh/install/dl/stable/v${pkgver}/terminal-browser-linux-arm64.tar.gz" -o "terminal-browser-linux-arm64.tar.gz"
sha256sum terminal-browser-linux-x64.tar.gz
sha256sum terminal-browser-linux-arm64.tar.gz
```

If `terminal-browser.sh` is unreachable, ask the user to download them and send the checksums.

Update `sha256sums_x86_64` and (if on aarch64) `sha256sums_aarch64` in PKGBUILD.

---

## 4. Build

Verify with `makepkg -s`: in an Alpine VM, ask the user to run it on their Arch
machine (**never run `makepkg` yourself**); on Arch/Omarchy you may run it
yourself, but ask the user before `makepkg -si`.

The binary is installed to `/opt/terminal-browser/bin/terminal-browser` and
exposed via `/usr/bin/terminal-browser`.

---

## Failure handling

| Situation | Action |
|---|---|
| Release feed fails | Ask the user |
| `makepkg -o` fails | Stop. Asset naming or URL may have changed. |
| `makepkg -s` fails | Stop. Show the error. |

---

## Notes

- **Never commit/push** unless the user explicitly asks.
- Never guess a version number — always confirm from the upstream feed first.
