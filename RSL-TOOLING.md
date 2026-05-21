# RSL Tooling

This workspace uses Docker to run the RAISE/RSL tools on macOS.

## Entry Point

Use `./raise.sh` from this directory.

Examples:

```bash
./raise.sh rsltc -version
./raise.sh rsltc some-file.rsl
./raise.sh rsltc -m some-file.rsl
./raise.sh sml some-file.sml
./raise.sh shell
```

## What Is Installed

- `tools/RAISE-tools`: vendored upstream Docker-based RAISE tool setup
- `raise.sh`: local wrapper that runs `rsltc` and `sml` inside Docker

## Notes

- Docker Desktop must be running.
- The wrapper auto-builds the image if it is missing.
- The RSL checker runs under emulation on Apple Silicon because the upstream toolchain is 32-bit Linux.
