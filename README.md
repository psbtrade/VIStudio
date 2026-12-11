# VIStudio — development and update pipeline

Private development repository for the independent VIStudio launcher extension. It is not a full game or engine distribution.

- `baseline/`: the 13 launcher files from the V58 bootstrap, with the corrected psbtrade/VIStudio endpoint. The original complete launcher is not yet in this repository.
- `riptide/`: experimental patch sources targeting upstream Riptide commit aae539fdd650d60de25a70258be27c0e8875ed30.
- `ci/`, `release/`: incremental update package tooling, path allowlist and sample version-only smoke test.
- `.github/workflows/`: Windows runner check, Riptide compilation, launcher package generation, optional draft release creation.

## Updating

Edit the baseline source files, prepare the changed files under `release/payload/`, set exact prior file hashes and base version in `release/targets.json`, and run the launcher package workflow. Pushes run a smoke package with default 58.0.0 -> 58.0.1 parameters; later versions need matching inputs. Draft release generation is opt-in. Test the Windows installer and rollback on a real installation before publishing.

The local V58 bootstrap installs into an existing V57 installation, preserves engines and saves, verifies SHA-256 and expected file hashes, tests WPF and attempts rollback. The updater requires a publicly accessible release endpoint; it does not embed credentials or personal tokens. The repository is intentionally private during development. Public stable distribution requires license review, verified game compatibility and publisher signing.

No game binaries, proprietary assets, leaked material, private credentials, user settings or saves are to be committed. Upstream license and third-party notices must accompany redistribution. No affiliation with Rockstar Games, Take-Two or other third parties.
