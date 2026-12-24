# Agent Workflow: Updating watt-toolkit-bin-self

This guide tells an AI coding agent how to update the `watt-toolkit-bin-self`
AUR package when a new version of
[Watt Toolkit (Steam++)](https://github.com/BeyondDimension/SteamTools) is
released.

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

1. Fetch the latest release from the GitHub API:
   ```bash
   curl -sSf "https://api.github.com/repos/BeyondDimension/SteamTools/releases/latest" | jq -r '.tag_name'
   ```
2. The output will look like `3.2.0`. Use this as `_tag` and `pkgver`
   (replace dots — e.g. `3.2.0` → `3.2.0`).
3. Compare it against the current `_tag` and `pkgver` in `PKGBUILD`.
4. If the version has **not** changed, stop and tell the user:
   *"Watt Toolkit is already at the latest version `<VERSION>`."*
5. If the version **has** changed, proceed.

> **Important**: If the API call fails, **stop** and tell the user.

---

## 2. Update PKGBUILD

1. Update `_tag` with the new tag (e.g. `3.2.0`).
2. Update `pkgver` — set to `${_tag//-/.}` (same pattern).
3. Reset `pkgrel` to `1`.
4. Update `source_x86_64` URL to match the new tag.
   Pattern: `https://github.com/BeyondDimension/SteamTools/releases/download/${_tag}/Steam++_v${_tag}_linux_x64.tgz`
5. Set `sha256sums_x86_64` to `'SKIP'` initially, then update after downloading.

---

## 3. Download the source

Download the `.tgz` directly (required in an Alpine VM; on Arch/Omarchy
`makepkg -o` is an alternative):

```bash
curl -fL "https://github.com/BeyondDimension/SteamTools/releases/download/${_tag}/Steam++_v${_tag}_linux_x64.tgz" -o "Steam++_<NEW_VERSION>_x86_64.tar.gz"
```

If `github.com` is unreachable (see the network note), use the
`https://codeload.github.com/...` fallback; if that also fails, ask the user to
download it and send the checksum.

---

## 4. Compute sha256sums

```bash
sha256sum Steam++_<NEW_VERSION>_x86_64.tar.gz
```

Update `sha256sums_x86_64` with the real hash. Also update the other
`sha256sums` entries if any local files changed.

---

## 5. Build and verify

Verify the build: in an Alpine VM, ask the user to run `makepkg -si` on their
Arch machine (**never run `makepkg` yourself**); on Arch/Omarchy you may run
`makepkg` yourself (e.g. `makepkg -cf`), but ask the user before `makepkg -si`.

---

## 6. Update .SRCINFO (if present)

Regenerate it by hand, or use `makepkg --printsrcinfo > .SRCINFO`: in an Alpine
VM ask the user to run that on their Arch machine; on Arch/Omarchy you may run
it yourself.

---

## Failure handling — ⚠️ STOP and ask the user

| Situation | Action |
|---|---|
| GitHub API fails | Ask the user |
| `makepkg -o` fails (404, download error) | **Stop.** The URL pattern may have changed. |
| `makepkg -si` fails | **Stop.** Show the user the full error. |

---

## Notes

- **Never commit/push** unless the user explicitly asks.
- The `provides` and `conflicts` fields must remain as-is (`steam++`, `watt-toolkit`).
- The `set-cap.hook` uses `Target=watt-toolkit-bin-self` — keep it correct.
- `.gitignore` uses `*` (exclude all) with `!PKGBUILD !.SRCINFO !.gitignore` whitelist.
