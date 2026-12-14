# VIStudio development / Développement

This folder is for maintainers, not end users. / Ce dossier est réservé au développement.

| Directory | Role |
| --- | --- |
| `distribution/` | Current packaging manifest and release tools |
| `ci/` | Existing build and test scripts |
| `baseline/` | Historical reference files required by incremental tests |
| `release/` | Incremental update payload and metadata |
| `riptide/` | Experimental component source and build scripts |
| `support/` | Read-only diagnostic scripts |
| `archive/workflows/` | Historical GitHub Actions, preserved but inactive |

## Active development

The installed launcher is in [../launcher](../launcher). Keep its internal relative paths intact. Change reviewed application files there, update the version and matching update metadata together, and test the upgrade from the previous release. Do not copy old baseline code over the current launcher.

- [Portable packaging](../.github/workflows/portable-release.yml): builds a clean ZIP from the manifest, verifies syntax, performs a mandatory on-demand Defender scan, then tests the extracted launcher. Publishing requires manual dispatch with publish enabled after review. No compiler required.
- [Release procedure](distribution/RELEASES.md): maintainer steps.
- [Optional installer](../.github/workflows/build-full-from-source.yml): requires Inno Setup and its own security checks.
- [Incremental pipeline](../.github/workflows/studio-release.yml): historical payload-based update generator. Must be adapted and tested for the next numeric release rather than reusing old metadata.
- [Legacy 59.0.17 verification](../.github/workflows/polished-update.yml): existing tests and community service validation.

Historical workflows are retained verbatim for reference, not automatically executed. Previous releases, tags and Git history are preserved. The community service remains in [../community](../community) to avoid changing its deployment path.

For maintainer-only local testing, download the source archive, extract it and start `00-START-VIStudio.cmd` from its root. The public should use the portable release asset after validation.
