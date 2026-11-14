# Supplying Sony HB-F1 BIOS files to the openMSX CI

The CI can run the Sony HB-F1 page-3 slot diagnostic without committing or publishing BIOS ROMs.

## GitHub Actions secrets

In the repository, open **Settings → Secrets and variables → Actions → New repository secret** and create all five secrets below.

Each secret must contain the Base64 encoding of the corresponding ROM file (Base64 text only, without a filename or quotes).

| Secret name | Local ROM filename | Expected SHA-1 |
|---|---|---|
| `HB_F1_BASIC_BIOS2_B64` | `hb-f1_basic-bios2.rom` | `0081ea0d25bc5cd8d70b60ad8cfdc7307812c0fd` |
| `HB_F1_MSX2SUB_B64` | `hb-f1_msx2sub.rom` | `b8e30d604d319d511cbfbc61e5d8c38fbb9c5a33` |
| `HB_F1_FIRMWARE1_B64` | `hb-f1_firmware1.rom` | `9db72bb78792595a12499c821048504dc96ef848` |
| `HB_F1_FIRMWARE2_B64` | `hb-f1_firmware2.rom` | `aa78fc9bcd2343f84cf790310a768ee47f90c841` |
| `HB_F1_FIRMWARE3_B64` | `hb-f1_firmware3.rom` | `58accf41a90693874b86ce98d8d43c27beb8b6dc` |

The workflow decodes the secrets into the runner's temporary openMSX systemroms directory and checks every SHA-1 before starting the emulator. It does not upload the BIOS files as artifacts.

## Generate the Base64 values on Windows PowerShell

Run the following command for each ROM, changing the filename as needed:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\Documents\openMSX\share\systemroms\hb-f1_basic-bios2.rom")) | Set-Clipboard
```

Then paste the clipboard contents directly into the GitHub secret value field. Repeat for the other four files, using the matching secret names in the table.

Do not paste the Base64 values into chat, issues, commits, workflow logs, or artifacts.

## Run the diagnostic

After all five secrets have been created:

1. Open **Actions → SMS2MSX Toolchain CI**.
2. Select **Run workflow** on the `main` branch.
3. Open the run summary and download its artifact.

If one or more secrets are absent, the build and compile checks still run, but the Sony HB-F1 emulator test is explicitly marked **SKIPPED**.

The page-3 test result files and openMSX log are included in the artifact. The BIOS files themselves are not.
