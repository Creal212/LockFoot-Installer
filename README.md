# LockFoot Public Offline Installer Distribution

This repository hosts the public installation scripts, offline integrity verification documentation, and reproducible Windows release packaging pipeline for **LockFoot (Sovereign PQC)**, engineered in the companion source repository at https://github.com/Creal212/PQC-Tool.

## Distribution Architecture

Keeping compiled public installers separated from active Rust source engineering allows clinics, hospitals, law firms, financial custodians, and individual workstation owners to download signed offline release archives cleanly through GitHub Releases without pulling development history or build toolchains. Every public Windows release archive includes the standalone `spqc.exe` appliance binary, zero administrator local installation and removal scripts, open wire and compliance documentation, a `SHA384SUMS.txt` digest file, and optional ML-DSA-87 signed `.pqc-update` bundles for air gapped workstation upgrades.

| Component | Path | Purpose |
| :--- | :--- | :--- |
| Windows Workstation Installer | `installer/install-lockfoot.cmd` | Installs `spqc.exe` into `%LOCALAPPDATA%\LockFoot\bin`, executes the hardware `VirtualLock` and FIPS 203 and 204 self test, and creates the local `127.0.0.1` console launcher |
| Safe Binary Uninstaller | `installer/uninstall-lockfoot.cmd` | Removes installed binaries and desktop shortcuts while preserving encrypted user vaults intact |
| Release Packager Pipeline | `scripts/build-public-installer.ps1` | Builds or imports `spqc.exe` from a local `PQC-Tool` checkout, gates on `spqc.exe selftest`, generates `SHA384SUMS.txt`, builds the distributable `.zip` installer, and optionally signs an offline `.pqc-update` release bundle |

## Packaging a Public Windows Release

Run the packager script from Windows PowerShell against your local `PQC-Tool` checkout to generate a release archive ready for upload to GitHub Releases:

```powershell
.\scripts\build-public-installer.ps1 -SourceRepoPath ..\sovereign-pqc -Version 0.2.0
```

To also emit an ML-DSA signed offline `.pqc-update` bundle and public release authority `.pqc-id` card for air gapped fleets, supply your signing authority vault directory and passphrase:

```powershell
.\scripts\build-public-installer.ps1 -SourceRepoPath ..\sovereign-pqc -Version 0.2.0 -ReleaseSeq 2 -SigningVault C:\SecureReleaseAuthority\vault -SigningPassphrase "<AuthorityPassphrase>"
```

## Offline Air Gap Verification

Before executing any downloaded installer or update archive on a sensitive or disconnected workstation, verify the SHA-384 digest in PowerShell (`Get-FileHash -Algorithm SHA384`) against `SHA384SUMS.txt`, and for `.pqc-update` bundles verify the detached ML-DSA signature and monotonic anti rollback sequence number using `spqc.exe update verify --bundle <file.pqc-update> --authority-card <release_authority.pqc-id> --min-seq <seq>`.
