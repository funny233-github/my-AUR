# Agent Workflow: Updating mindustry-self

This guide tells an AI coding agent how to update the `mindustry-self` AUR package
when a new version of [Mindustry](https://github.com/Anuken/Mindustry) is released.

This package builds from source and produces two subpackages:
- `mindustry-self` — the desktop game
- `mindustry-server-self` — the dedicated server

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
   curl -sSf "https://api.github.com/repos/Anuken/Mindustry/releases/latest" | jq -r '.tag_name'
   ```
2. The output will look like `v160`. Strip the leading `v` to get the version
   number (e.g. `160`).
3. Compare it against the current `pkgver` in `PKGBUILD`.
4. If the version has **not** changed, stop and tell the user:
   *"Mindustry is already at the latest version `<VERSION>`."* — do **not**
   make any changes.
5. If the version **has** changed (i.e., a newer release exists), proceed.

> **Important**: If the API call fails (network error, rate limit, etc.), **stop**
> and tell the user what happened. Do **not** guess or fabricate a version number.

---

## 2. Update PKGBUILD

1. Locate `pkgver=...` and replace with the new version.
2. Reset `pkgrel` to `1`.
3. Update `_build` to match the new version (e.g. `160`). This is used in
   source URLs and build scripts.
4. Update the `sha256sums` — set both entries to `'SKIP'` initially, then
   update after downloading (see Step 4).

**Only make these changes if the version is actually newer.**

---

## 3. Download the source

Download both tarballs directly (required in an Alpine VM; on Arch/Omarchy
`makepkg -o` is an alternative):

```bash
curl -fL "https://github.com/Anuken/Mindustry/archive/v${pkgver}.tar.gz" -o "industry-${pkgver}.tar.gz"
curl -fL "https://github.com/Anuken/Arc/archive/refs/tags/v${pkgver}.tar.gz" -o "industry-arc-${pkgver}.tar.gz"
```

If `github.com` is unreachable (see the network note), use the
`https://codeload.github.com/...` fallback; if that also fails, ask the user to
download them and send the checksums.

---

## 4. Compute sha256sums

After the source is downloaded:

```bash
sha256sum mindustry-self-<NEW_VERSION>.tar.gz
sha256sum mindustry-self-arc-<NEW_VERSION>.tar.gz
```

Update the two `sha256sums` entries in `PKGBUILD` with the real hashes.

---

## 5. Build and verify

Verify the build: in an Alpine VM, ask the user to run `makepkg -si` on their
Arch machine (**never run `makepkg` yourself**); on Arch/Omarchy you may run
`makepkg` yourself (e.g. `makepkg -cf`), but ask the user before `makepkg -si`.


This will build both `mindustry-self` and `mindustry-server-self`.

---

## 6. Update .SRCINFO (if present)

Regenerate it by hand, or ask the user to run
`makepkg --printsrcinfo > .SRCINFO` on their Arch machine.

---

## Failure handling — ⚠️ STOP and ask the user

| Situation | Action |
|---|---|
| `curl` / GitHub API fails | Ask the user |
| `makepkg -o` fails | **Stop.** The source URL pattern may have changed. |
| `makepkg -si` fails (Gradle error, missing deps) | **Stop.** Show the user the full error. |

---

## Notes

- **Never commit/push** unless the user explicitly asks.
- The package builds from source via Gradle — `java-environment=17` is required.
- Two subpackages are produced: `mindustry-self` and `mindustry-server-self`.
