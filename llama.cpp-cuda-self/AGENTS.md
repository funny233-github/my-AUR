# Agent Workflow: Updating llama.cpp-cuda

This guide tells an AI coding agent how to update the `llama.cpp-cuda` AUR package.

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

1. Fetch the latest **pre-release** tag from GitHub:
   ```bash
   curl -sSf "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=5" \
       | jq -r '[.[] | select(.prerelease == true)][0].tag_name // empty' 2>/dev/null
   ```
   The output will look like `b10680` (prefixed with `b`). Use this as `pkgver`.
2. Compare it against the current `pkgver` in `PKGBUILD`.
3. If the version has **not** changed, stop and tell the user:
   *"llama.cpp-cuda is already at the latest version `<VERSION>`."*
4. If the version **has** changed, proceed.

> **Important**: If the API call fails, **stop** and tell the user.

---

## 2. Update PKGBUILD

1. Update `pkgver` with the new tag (e.g. `b10680`).
2. Reset `pkgrel` to `1`.
3. Update `source[0]` URL:
   ```
   ${pkgname}-${pkgver}.tar.gz::https://github.com/ggml-org/llama.cpp/archive/refs/tags/${pkgver}.tar.gz
   ```
4. Set `sha256sums` to `'SKIP'` initially, then update after downloading.

---

## 3. Download the source

Download the tarball directly (required in an Alpine VM; on Arch/Omarchy
`makepkg -o` is an alternative):

```bash
curl -fL "https://github.com/ggml-org/llama.cpp/archive/refs/tags/${pkgver}.tar.gz" \
  -o "${pkgname}-${pkgver}.tar.gz"
```

If `github.com` is unreachable (see the network note), use the
`https://codeload.github.com/...` fallback; if that also fails, ask the user to
download it and send the checksum.

---

## 4. Compute sha256sums

```bash
sha256sum llama.cpp-cuda-b<NEW_VERSION>.tar.gz llama.cpp.conf llama.cpp.service
```

Update `sha256sums` array with the real hashes. Also update `.SRCINFO`.

---

## 5. Build and verify

Verify the build: in an Alpine VM, ask the user to run `makepkg -si` on their
Arch machine (**never run `makepkg` yourself**); on Arch/Omarchy you may run
`makepkg` yourself (e.g. `makepkg -cf`), but ask the user before `makepkg -si`.

---

## 6. Update .nvchecker.toml (if needed)

The upstream repo is `ggml-org/llama.cpp`, but the nvchecker source was originally
`ggerganov/llama.cpp`. The current `.nvchecker.toml` already points to
`ggml-org/llama.cpp` — verify it matches the actual upstream.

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
- The `provides` and `conflicts` fields must remain as-is (`llama.cpp`, `libggml`, `ggml`).
- This is a build-from-source package (not binary), so `sha256sums` validation is critical.
- Architecture support: x86_64, armv7h, aarch64.
