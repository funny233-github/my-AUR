# Strata (packaged install)

This is a source build of [Strata](https://github.com/Niko1221/Strata): the CUDA
engine (C++) and the Terminal (`strata launch`). Models are not part of the
package — `strata launch` downloads the one you pick, after showing its size.

## What is where

| Path | What |
|---|---|
| `/usr/bin/strata` | the launcher (sets the paths below, then runs the Terminal) |
| `/usr/lib/strata/` | the Terminal: `strata.py`, `setup.py`, `strata_control`, `strata_cli`, `serve`, `tools`, `data`, `third_party` |
| `/usr/lib/strata/components/engine/<version>-linux-x86_64-cuda-cuda13/` | the engine package Control verifies and starts |
| `/usr/lib/strata/components/shapes/q4_lite/engine/…` | the same engine built for the Qwen4 `q4_lite` shape (`strata-q4-lite`): Qwen4-35B-A3B and the other `qwen4exp` builds need it, normal models do not. It holds two programs: `strata` (the q4_lite engine; the Unsloth GGUF builds, and the "main route" of a `.strata` tier) and `strata-q4-lite` (the standalone host of a `.strata` tier) |
| `~/.local/share/strata/install/` | your run configs (`strata-<model>.json`), logs |
| the data folder chosen at first start | the models, packs and draft layers |

`~/.local/share` is `$XDG_DATA_HOME`; run configs go to the same folder the
desktop app uses.

## First start

```sh
strata launch
```

Pick a family, a size, a context and the model storage folder. The engine of this
package is already installed, so nothing is compiled or downloaded for it.

Other useful commands: `strata launch --status`, `strata connect`,
`strata launch --stop`, `strata doctor`, `strata models list`.

## Graphics card architecture

The engine is compiled for the CUDA architecture(s) in `STRATA_CUDA_ARCHS`
(default `86`, i.e. RTX 30 / a 3080; it also carries `compute_86` PTX, which a
newer card can compile at load time). A card of another generation wants its own
build:

```sh
STRATA_CUDA_ARCHS="86;89" makepkg -si            # RTX 30 + RTX 40
STRATA_CUDA_ARCHS="75;86;89;120" makepkg -si     # every supported RTX generation
```

The CUDA toolkit (`cuda`) must be 13.x: the package records driver `580.65` as
the oldest one the engine runs on, and links the 13.x runtime libraries.

## Updating

Pacman owns the engine and the Terminal, so an update is a package rebuild:

```sh
cd <this repository>/strata-self && ./update-available.sh && makepkg -si
```

`strata update` is the upstream updater (it installs signed engine and Control
components into the user's own component folder); it is not used here — the
component folder of this package is under `/usr`, which only pacman writes.

## Notes

- The package carries **two** engines: the normal one (`flash_next`) and the Qwen4 one (`q4_lite`). Both are built here; `STRATA_Q4LITE=0 makepkg -si` skips the second one (it is two more full engine compiles: the q4_lite engine and the `strata-q4-lite` host) for a leaner package.
- Qwen4-35B-A3B and the other `qwen4exp` builds need the `q4_lite` engine: without it `strata launch` says the engine for your graphics card would be downloaded first. A Qwen4 `.strata` tier (Compact / Balanced / Ultra) runs on the standalone `strata-q4-lite` or, where the tier does not fit the card, on the q4_lite engine's "main route" (`STRATA_QWEN4_ON_MAIN`); the component carries both programs so either route works.

- `strata launch` writes only to your home directory. `STRATA_CONTROL_INSTALL=1`
  is set by the launcher so the installer downloads and prepares a model, and
  never installs a Python package, an engine, or runs a compiler.
- The picture reader (`strata-vision`) is built and shipped with the engine;
  without it a model would answer text only.
- The packages the Terminal needs are Arch packages (`python-numpy`,
  `python-pillow`, `python-jinja`, `python-jsonschema`, `python-textual`, ...),
  not a pip virtualenv.
