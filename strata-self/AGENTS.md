# Agent Workflow: Maintaining `strata-self`

Source build of [Strata](https://github.com/Niko1221/Strata): the CUDA engine
(`engine/`) and the Terminal (`terminal/`). The desktop app (`app/`, Tauri + Node)
is deliberately **not** packaged.

---

> ## ⚠️ Environment & network — read before starting
>
> **Step 0: detect the actual system before doing any work.** Never assume which
> environment you are in. Run `cat /etc/os-release` and `command -v makepkg`:
>
> - `ID=alpine` (and/or `makepkg` not found) → **Alpine VM**: this package also
>   needs a CUDA toolkit + GPU, and `cuda`/`nvcc` are not present, so do
>   **not** try to build here. Verify what you can with the source tree
>   (`git clone`, reading `engine/CMakeLists.txt`, `terminal/`,
>   `tools/packaging/`) and by hand-editing `PKGBUILD` / `.SRCINFO`. Ask the
>   user to run `makepkg -si` on their Arch machine. **Never run `makepkg`
>   yourself.**
> - `ID=arch` / `ID_LIKE=arch` with `makepkg` available → **Arch / Omarchy**:
>   you may use `makepkg -o` to download and `makepkg --printsrcinfo` to refresh
>   `.SRCINFO`; building still needs a CUDA toolkit + GPU (`nvcc`), so if those
>   are missing, fall back to the Alpine-VM flow. Ask the user before
>   `makepkg -si`.
> - If the result is ambiguous, ask the user which machine you are on before
>   proceeding.
>
> **GitHub may be unreachable** — the user is in mainland China. If a clone or
> API call times out, 502s, or 403s: do **not** guess a version. Report the exact
> error and hand the task back to the user.

## Where the version comes from

There are **two** versions, and they move independently:

| Version | Source | Used for |
|---|---|---|
| `pkgver` (e.g. `0.2.29`) | git tag `v<pkgver>` of the repository | package version, `source=`, `VERSION` file |
| engine version (e.g. `0.1.78`) | `project(strata VERSION …)` in `engine/CMakeLists.txt` | engine component folder name and manifest; **read at build time**, never hardcode it |

So updating `pkgver` does not require touching the engine version — `package()`
reads it from the source. Only check that the engine version is still `>=`
`MIN_ENGINE` in `terminal/setup.py` (the cut-off for the Terminal that ships
with it).

## 1. Find the new version

```bash
curl -sSf https://api.github.com/repos/Niko1221/Strata/releases/latest | jq -r '.tag_name'
# or, when the API is unavailable:
git ls-remote --tags https://github.com/Niko1221/Strata.git | awk '{print $2}' | sed 's|refs/tags/||' | grep -v '\^{}' | sort -V | tail -1
```

Strip the leading `v`. If it equals the current `pkgver`, stop and say the
package is already at the latest version.

## 2. Update `PKGBUILD` and `.SRCINFO`

1. `pkgver=<new version>`, `pkgrel=1`.
2. `.SRCINFO`: bump `pkgver`, `pkgrel`, and the `#tag=v…` in `source`.
3. Nothing else in `source` changes: it is a git checkout, so `sha256sums` stays
   `'SKIP'`.

## 3. Check for packaging changes in the source

After cloning the tag, re-read these and adjust the `package()` section if they
changed:

- `tools/packaging/package_terminal.py` — what a Terminal install contains
  (`PAYLOAD`, `INSTALLER_TOOLS`, `INSTALLER_SCRIPTS`, `INSTALLER_THIRD_PARTY`).
  `PKGBUILD` copies whole directories, so only a *new top-level folder* matters.
- `tools/packaging/build_cuda_linux.sh` — the release engine's CMake flags
  (compare with `build()`), including the `SHAPE=q4_lite` run for the Qwen4
  engine (`-DSTRATA_GEOMETRY=q4_lite`, a separate component in
  `<components>/shapes/q4_lite/engine/`). Since upstream 0.2.32 (one engine)
  the CUDA `q4_lite` component carries `strata` alone: every Qwen4 `.strata`
  tier runs on it (the main route, with the `strata_on_main` / `strata_q4s_tier`
  / `strata_spec_long_ctx` features `package_engine.py` derives automatically),
  and the standalone `strata-q4-lite` host (`engine/src/q4lite`) is no longer
  built or packaged — `package_engine.py` refuses it with `--shape q4_lite`.
  Also note the BUILD.json `kqp_fix` key (`tools/packaging/kqp_fix.py`): the
  package writes it when the source carries the KQP fix, so Control can turn
  its KQP default on.
- `terminal/requirements.txt` + the imports under `terminal/serve`,
  `terminal/strata_control`, `terminal/strata_cli` — the Python `depends`.
  A new third-party import means a new `python-*` package; the pinned versions
  in `requirements.txt` are *not* used on Arch (system packages are).
- `engine/cmake/backends/cuda.cmake` — the CUDA version floor, and the sm
  architectures the kernels accept.
- `terminal/setup.py` — `MIN_ENGINE`, and whether the CONTROL-mode behaviour
  (`STRATA_CONTROL_INSTALL=1`) still means "no pip, no engine fetch, no
  compiler".

```bash
git clone --depth 1 --branch v<pkgver> https://github.com/Niko1221/Strata.git Strata
```
(codeload fallback: `https://codeload.github.com/Niko1221/Strata/tar.gz/refs/tags/v<pkgver>`)

## 4. Ask the user to build

```bash
makepkg -si          # GPU build; a CUDA architecture of 86 by default
```

## Things that break, and why

| Symptom | Cause / fix |
|---|---|
| `qsa_decode_attn.cu:2924:...: error: insufficient contextual information to determine type` (only the q4_lite build) | v0.2.37 upstream bug (#10693, fixed by PR #10740): the `attn_pf_dev()` probe calls `attn_chunk_kernel_pre75<1, 8, false, 16>` but the template is `<KV_MODE, NC_, DPP_, SWAP_XZ, VC_>`, so `16` lands on the bool `SWAP_XZ`. Fixed upstream (present by v0.2.41); the `prepare()` patch was dropped from the PKGBUILD in the 0.2.41 update. If an older version ever needs it: patch the launch site to `<1, 8, false, false, 16>`. |
| `nvcc fatal : unsupported GNU version` | Arch's gcc is newer than CUDA supports. `build()` already passes `-allow-unsupported-compiler`; if the *compilation* then fails, ask the user to report the error — do not paper over it. (Observed working: CUDA 13.5.37 + gcc 16.2.1, engine and `strata-vision` both built.) |
| engine configure fails on `CMAKE_CUDA_ARCHITECTURES` being below 75 | the kernels need Ampere+ (or `STRATA_EXPERIMENTAL_SM60` with CUDA 12); `_cuda_archs` must be `75` or higher. |
| `package_engine.py` refuses: "…needs libX.so, which is neither bundled nor an OS / GPU driver library" | the engine started linking a library that Arch does not ship by default. Add `--allow-lib <soname>` **and** the matching `depends` (`numactl`, `gcc-libs`, …). |
| `package_engine.py --verify` says "strata needs libcudart.so.13, which is neither bundled nor…" | **expected, do not run `--verify` on this package**: its dependency audit ignores `--allow-lib`, while the CUDA libraries are the `cuda` package's on purpose. `package()` verifies the manifest's hashes with `strata_control.engine_component.verify(..., full=True)` instead. |
| nvcc warnings in the build log (`loop is not reachable`, `declared but never referenced`) | upstream kernel warnings, harmless. The build prints hundreds of them. |
| `package_engine.py` refuses: "looks for libraries in a folder of the build machine (RUNPATH)" | `build()` passes `-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON -DCMAKE_INSTALL_RPATH=`; keep it. `/opt/cuda/lib64` is resolved through `/etc/ld.so.conf.d/cuda.conf`. |
| `strata: no usable Python found` | `/usr/bin/strata` pins `STRATA_PYTHON=/usr/bin/python3`; if it is overridden, the launcher takes the first `python3` on `PATH`. |
| `The screens need a Python package this install does not have yet (rich)` (then plain-text questions) | the CLI is running on another Python (observed: mise's `~/.local/share/mise/installs/python/latest/bin/python3`), not on the one that has `python-rich`/`python-textual`. Check `strata --version` — the interpreter path is printed there. `/usr/bin/strata` pins `STRATA_PYTHON`, so this only happens with an overwritten environment; a user can run `STRATA_PYTHON=/usr/bin/python3 strata launch`. |
| at start: "No engine for this PC was found" | `STRATA_COMPONENTS_DIR` is set by `/usr/bin/strata`. Check with `strata components engines`; the manifest's `archs` must cover the card (`sm_86` for a 3080). |
| a Qwen4 model's plan says "The engine for your graphics card is downloaded first" | Qwen4-35B-A3B and the other `qwen4exp` builds run on the `q4_lite` shape engine (`strata-q4-lite`, in `<components>/shapes/q4_lite/engine/`, holding `strata` alone since 0.2.32), not on the normal engine. `build()` compiles it too; if the package was made with `STRATA_Q4LITE=0`, the components folder under `/usr` cannot receive the download — run with `STRATA_COMPONENTS_DIR=$HOME/.local/share/strata/components` or rebuild without the opt-out. |
| at start: engine integrity failure | the manifest hashes files under `/usr/lib/strata/components/engine/…`; a partially written install (or a modified file) is refused. Reinstall the package. |

## Do not

- Do not add the desktop app, `node`, `rust` or `npm` to this package.
- Do not bundle the CUDA libraries to drop the `cuda` dependency.
- Do not set `STRATA_COMPONENTS_DIR` to a user-writable folder, and do not let
  the launcher install a bundled Python: the code lives in `/usr/lib/strata` and
  the per-user state in `$XDG_DATA_HOME/strata`.
- Do not commit or push anything unless the user asks.
