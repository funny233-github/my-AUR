# Agent Guide: Updating AUR Packages

This repository contains multiple AUR packages. Each subdirectory has its own
`AGENTS.md` file with detailed instructions for updating that specific package.

## Environment & network — read before starting

**Step 0: detect the actual system before doing any work.** Never assume which
environment you are in. Run:

```sh
cat /etc/os-release
command -v makepkg
```

- `ID=alpine` (and/or `makepkg` not found) → you are in an **Alpine VM**.
- `ID=arch` / `ID_LIKE=arch` with `makepkg` available → you are on **Arch /
  Omarchy** (the user's real machine).
- If the result is ambiguous, or you cannot run the commands, ask the user which
  machine you are on before proceeding.

**Alpine VM rules** (no Arch tooling available):

- Fetch sources with `curl`/`axel` and compute checksums by hand
  (`sha256sum`/`sha512sum`). Do **not** rely on `makepkg -o` to download.
- Edit `PKGBUILD` and `.SRCINFO` manually (regenerate `.SRCINFO` by hand, or ask
  the user to run `makepkg --printsrcinfo` on their Arch machine).
- Ask the user to run `makepkg` / `makepkg -si` on their Arch machine to verify
  the build. **Never run `makepkg` yourself** — it is not installed anyway.

**Arch / Omarchy rules** (real Arch machine, `makepkg` available):

- You may use `makepkg` to download sources (`makepkg -o`) and regenerate
  `.SRCINFO` (`makepkg --printsrcinfo`).
- You may verify the build by running `makepkg` (e.g. `makepkg -cf`), but
  **ask the user before running `makepkg -si`**, since that installs the package
  on their machine.

**GitHub (and sometimes the AUR) may be unreachable** — the user is in mainland
China. If a download, clone, or API call times out, returns 502/403, or otherwise
fails: do **not** guess a version or fabricate a checksum. Report the exact error
and ask the user to download the file / provide the checksum (hand the task back
to them). `https://codeload.github.com/...` serves byte-identical content and may
work as a fallback, but if it also fails, delegate to the user.

## Workflow

When asked to update an AUR package:

1. **Check the environment** — detect whether you are on Arch/Omarchy or an
   Alpine VM, per "Environment & network" above, and apply the matching rules.
2. **Identify the package** — determine which subdirectory to update.
3. **Read its AGENTS.md** — each subfolder contains a step-by-step guide for
   that package's update process.
4. **Follow the guide** — execute the steps exactly as described. Do not skip
   steps, guess version numbers, or make assumptions.
5. **On failure** — stop and report to the user. Do not take corrective action
   unless the guide explicitly allows it.

## Packages

| Directory | Package | AGENTS.md |
|---|---|---|
| `astral-bin-self/` | astral-bin-self (Astral 通用版, AstralNext/Astral) | [astral-bin-self/AGENTS.md](astral-bin-self/AGENTS.md) |
| `astral-game-bin-self/` | astral-game-bin-self (Astral Game, AstralNext/AstralGame) | [astral-game-bin-self/AGENTS.md](astral-game-bin-self/AGENTS.md) |
| `cubiomes-viewer-self/` | cubiomes-viewer-self | [cubiomes-viewer-self/AGENTS.md](cubiomes-viewer-self/AGENTS.md) |
| `ddnet-self/` | ddnet-self | [ddnet-self/AGENTS.md](ddnet-self/AGENTS.md) |
| `llama.cpp-cuda-self/` | llama.cpp-cuda-self (llama.cpp CUDA build, from source) | [llama.cpp-cuda-self/AGENTS.md](llama.cpp-cuda-self/AGENTS.md) |
| `mindustry-self/` | mindustry-self | [mindustry-self/AGENTS.md](mindustry-self/AGENTS.md) |
| `strata-self/` | strata-self | [strata-self/AGENTS.md](strata-self/AGENTS.md) |
| `terminal-browser-bin-self/` | terminal-browser-bin-self (Terminal Browser) | [terminal-browser-bin-self/AGENTS.md](terminal-browser-bin-self/AGENTS.md) |
| `watt-toolkit-bin-self/` | watt-toolkit-bin-self | [watt-toolkit-bin-self/AGENTS.md](watt-toolkit-bin-self/AGENTS.md) |
| `wechat-bin-self/` | wechat-bin-self | [wechat-bin-self/AGENTS.md](wechat-bin-self/AGENTS.md) |

## Important Notes

- **Never commit/push** unless the user explicitly asks.
- **Never guess** a version number — always fetch from the upstream source.
- If a package's `AGENTS.md` does not exist or is missing, ask the user for
  guidance before proceeding.
- **When creating or modifying a PKGBUILD**, you must manually expand and
  verify every variable reference in your head (口算). Common pitfalls:
  - `${pkgname%-self}` strips `-self` suffix → leaves `xxx-bin` or `xxx`
  - Local source filenames (`.desktop`, `.sh`, `.png`) must match the
    expanded variable exactly — check that the file on disk has the same name
  - SHA256/sha512 arrays must have the same count as their corresponding
    `source_*` arrays
  - Architecture-mapping variables like `${CARCH}` inside `package()` are
    not expanded at parse time — the logic must work for all declared arches
  - If you are unsure about any expansion, write it out explicitly rather
    than relying on shell parameter substitution that could be wrong
