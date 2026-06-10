# EG-PMS2 Containerized Control

This repository packages Gembird / Energenie `EG-PMS2` control for Linux as:

- a local Docker-based CLI wrapper
- a reusable GitHub composite action
- a small discovery utility for serial and selector lookup
- a publish helper for creating a standalone action repository

The intended target is a self-hosted Linux runner that has the USB device
attached or forwarded.

## Quick Start

Build and use the local wrapper:

```bash
./run-eg-pms2.sh discover
./run-eg-pms2.sh print-env > .env
./run-eg-pms2.sh status all
./run-eg-pms2.sh on 1
./run-eg-pms2.sh off 1
```

The first run builds the container image. Later runs reuse the cached image.

## Discovery Utilities

Use `discover` to list attached EG-PMS2 devices, their USB address, and their
reported serial number:

```bash
./run-eg-pms2.sh discover
```

Use `print-env` to print a ready-to-copy `.env` snippet for the detected
device:

```bash
./run-eg-pms2.sh print-env
./run-eg-pms2.sh print-env 0
./run-eg-pms2.sh print-env 01:01:4b:6e:5e
./run-eg-pms2.sh print-env 001:002
```

If there is exactly one matching device, `print-env` works without arguments.
If multiple devices are attached, pass either the device index, the serial, or
the `BUS:DEVICE` selector.

`scan` is still available if you want the raw `sispmctl -s` output:

```bash
./run-eg-pms2.sh scan
```

## Local CLI Commands

```bash
./run-eg-pms2.sh status all
./run-eg-pms2.sh on 1
./run-eg-pms2.sh off 1
./run-eg-pms2.sh toggle 2
./run-eg-pms2.sh test-all
./run-eg-pms2.sh test-all 0.5 2
```

`test-all` toggles each outlet twice in sequence, so every outlet is exercised
and the final state matches the initial state. The first optional argument is
the delay between transitions in seconds. The second optional argument is the
number of test rounds.

If you have multiple identical devices, pin the exact USB address:

```bash
EG_PMS2_USB=001:002 ./run-eg-pms2.sh on 1
```

For runner usage, serial pinning is usually the most stable option:

```bash
EG_PMS2_SERIAL=01:01:4b:6e:5e ./run-eg-pms2.sh status all
```

## GitHub Action

This repository exposes a composite action from the repository root.

If you use the action from the same repository, check out the repository first
and then reference it locally:

```yaml
jobs:
  power-cycle:
    runs-on: [self-hosted, linux]
    steps:
      - uses: actions/checkout@v4

      - name: Discover attached devices
        uses: ./
        with:
          operation: discover

      - name: Turn outlet 2 off
        uses: ./
        with:
          operation: off
          outlet: "2"
          serial: ${{ vars.EG_PMS2_SERIAL }}
```

If you use the action from another repository:

```yaml
jobs:
  power-cycle:
    runs-on: [self-hosted, linux]
    steps:
      - name: Exercise all outlets
        uses: Szendvics/energenie-eg-pms2-action@v1
        with:
          operation: test-all
          delay_seconds: "1"
          rounds: "1"
          serial: ${{ vars.EG_PMS2_SERIAL }}
```

The action accepts these inputs:

- `operation`: `scan`, `discover`, `print-env`, `status`, `on`, `off`, `toggle`, or `test-all`
- `outlet`: outlet number `1..4`, or `all` for `status`
- `selector`: used by `print-env`; accepts device index, serial, or `BUS:DEVICE`
- `delay_seconds`: used by `test-all`
- `rounds`: used by `test-all`
- `serial`: optional stable device selector
- `usb`: optional `BUS:DEVICE` selector such as `001:002`
- `vidpid`: USB filter, defaults to `04b4:fd15`

The action also returns:

- `command`: the wrapper command that was executed
- `stdout`: the captured command output

## Sample Workflow

A ready-to-use manual sample workflow is included at
`.github/workflows/manual-example.yml`.

It is triggered with `workflow_dispatch`, runs on `[self-hosted, linux]`, uses
the local action via `uses: ./`, and supports `discover`, `print-env`, `status`,
`on`, `off`, `toggle`, and `test-all`.

## Runner Setup

- The runner user must be allowed to run `docker`.
- The host must expose `/dev/bus/usb`.
- GitHub-hosted runners are not suitable for this setup.
- Rootless Docker is often awkward for USB passthrough. A regular Docker daemon
  is usually simpler for this use case.
- Store the stable serial in a repository or organization variable such as
  `EG_PMS2_SERIAL` after you discover it once.

## Repository Validation

Run the local validation bundle with:

```bash
./scripts/check.sh
```

The same validation is wired into `.github/workflows/validate.yml`.

## Publishing This As A Separate Action Repository

The repository includes a helper script that can initialize git, create the
initial commit, add the remote, push `main`, and create the `v1.0.0` plus `v1`
tags in one go:

```bash
./scripts/publish-repo.sh git@github.com:Szendvics/energenie-eg-pms2-action.git
```

For a specific version:

```bash
./scripts/publish-repo.sh git@github.com:Szendvics/energenie-eg-pms2-action.git v1.1.0
```

More detail is in `RELEASE.md`.

## Files

- `action.yml`: composite GitHub Action definition
- `run-eg-pms2.sh`: host-side Docker wrapper
- `scripts/eg-pms2`: container entrypoint with control and discovery commands
- `scripts/github-action-entrypoint.sh`: action entrypoint
- `scripts/check.sh`: local validation bundle
- `scripts/publish-repo.sh`: helper to initialize, commit, tag, and push a standalone repo
- `.env.example`: template for local selector pinning
