# workflows

Shared GitHub Actions workflows for the LetsGaming repos. One release workflow, one image
workflow, and two small actions. Each repo keeps its own build and its own checks.

## Adopt it in a repo

Copy [`templates/release.yml`](templates/release.yml) to `.github/workflows/release.yml`. That
file is all a repo needs:

```yaml
name: Release

on:
  push:
    tags: ["v[0-9]+.[0-9]+.[0-9]+*"]
  workflow_dispatch:

permissions:
  contents: read

jobs:
  release:
    permissions:
      contents: write
    uses: LetsGaming/workflows/.github/workflows/release.yml@v1
```

Then:

- `git tag v1.2.3 && git push origin v1.2.3` publishes the release.
- A tag with a hyphen, such as `v1.2.3-rc1`, publishes a prerelease.
- "Run workflow" on the Actions page is a trial run. It publishes nothing and writes the
  title, the notes and the asset list to the run summary.

Release notes come from the section of the version in `CHANGELOG.md` (`## [1.2.3]` or
`## 1.2.3`). Without such a section, GitHub generates the notes.

## Release workflow

`LetsGaming/workflows/.github/workflows/release.yml@v1`. The calling job must grant
`contents: write`. All inputs are optional.

| Input | Default | Meaning |
|---|---|---|
| `version-file` | empty | One or more files, separated by spaces, whose version must equal the tag. Read as JSON with a `version` key unless `version-regex` is set. Empty means no check. |
| `version-regex` | empty | Extended regular expression with one group that holds the version, for a file that is not JSON, such as `^APP_VERSION="(.*)"$`. |
| `notes` | `auto` | `auto`: changelog section, else generated notes. `changelog`: fail without a section. `generated`: always generated. `artifact`: `notes.md` from the artifact. |
| `changelog` | `CHANGELOG.md` | Path of the changelog. |
| `artifact` | empty | Name of an artifact from an earlier job. Its files become release assets. |
| `append-generated-notes` | `false` | Put GitHub's generated notes after the changelog or artifact notes. |
| `title` | `{tag}` | Release title. `{tag}` and `{version}` are replaced. |
| `verify-only` | `false` | Check the tag, the version file and the changelog, then stop. The calling job needs only `contents: read`. Use it as a job that must pass before an image is pushed. |

### Run the repo's checks first

A called workflow cannot start a workflow of the calling repo, so the gate is a job in the
caller. The repo's `ci.yml` needs the trigger `workflow_call`.

```yaml
jobs:
  checks:
    uses: ./.github/workflows/ci.yml

  release:
    needs: checks
    permissions:
      contents: write
    uses: LetsGaming/workflows/.github/workflows/release.yml@v1
    with:
      version-file: package.json
      notes: changelog
```

### Attach files

The build stays in the repo. A job builds the files and uploads them as one artifact. The
release job attaches every file of that artifact.

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - run: ./build.sh dist
      - uses: actions/upload-artifact@v7
        with:
          name: release-files
          path: dist/

  release:
    needs: build
    permissions:
      contents: write
    uses: LetsGaming/workflows/.github/workflows/release.yml@v1
    with:
      artifact: release-files
```

A job that needs the published release, such as an upload to another site, sets
`needs: release` and `if: github.ref_type == 'tag'`.

## Image workflow

`LetsGaming/workflows/.github/workflows/image.yml@v1` builds one image and pushes it to GHCR
on a tag. A trial run builds and pushes nothing. The calling job must grant `packages: write`.

| Input | Default | Meaning |
|---|---|---|
| `image` | `ghcr.io/<owner>/<repo>` | Image name with registry. |
| `dockerfile` | `Dockerfile` | |
| `context` | `.` | |
| `platforms` | `linux/amd64` | For example `linux/amd64,linux/arm64`. |
| `tags` | `type=semver,pattern={{version}}` | Tag rules of docker/metadata-action. The default gives `1.2.3` and `latest` for `v1.2.3`, and only `1.2.3-rc1` for `v1.2.3-rc1`. |
| `build-args` | empty | One `NAME=value` per line. |
| `push` | `true` | Set to `false` to build on a tag without a push. |

```yaml
jobs:
  image:
    permissions:
      contents: read
      packages: write
    uses: LetsGaming/workflows/.github/workflows/image.yml@v1

  release:
    needs: image
    permissions:
      contents: write
    uses: LetsGaming/workflows/.github/workflows/release.yml@v1
```

## Actions

- `LetsGaming/workflows/actions/notes@v1`: writes the changelog section of a version to a file.
- `LetsGaming/workflows/actions/ci-passed@v1`: reports whether a check run of the commit
  already succeeded, so that a release does not run the same tests twice. The job needs
  `checks: read`.

## Versions

Repos reference the moving tag `v1`. A change that keeps every input and behavior moves `v1`:

```sh
git tag -f v1 && git push -f origin v1
```

A change that breaks a caller gets a new tag `v2`. Third-party actions in these workflows are
pinned to a commit. Change the commit and the version comment together.
