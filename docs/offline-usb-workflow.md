# Offline USB Workflow (Rocky 8/9)

## Goal
Build a local DNF/YUM repository on an online machine, move it via USB, and install packages on an offline machine.

## Online machine
1. Prepare package list
2. Download RPMs with dependencies
3. Build repo metadata

```bash
./scripts/collect_rpms.sh -l packages/base.names -o out --exclude "java-1.8.0-openjdk*"
./scripts/build_repo.sh -i out/rpms -o out/repo
