# Adding Packages <!-- omit in toc -->

This guide explains how to add, update, remove, and upgrade packages from the dotfiles setup.

## Table of Contents <!-- omit in toc -->
- [Package file locations](#package-file-locations)
- [Adding a package](#adding-a-package)
  - [1. Find the correct package ID](#1-find-the-correct-package-id)
  - [2. Add to the appropriate YAML file](#2-add-to-the-appropriate-yaml-file)
  - [3. Apply the change](#3-apply-the-change)
- [Removing a package (flagged removal)](#removing-a-package-flagged-removal)
- [Upgrading packages](#upgrading-packages)
- [Profile-specific packages](#profile-specific-packages)
- [Staleness checks](#staleness-checks)

## Package file locations

```
packages/
├── common.yaml   # Installed on every machine
├── gaming.yaml   # Added when is_gaming = true
├── personal.yaml # Added when is_work = false (home machines)
└── work.yaml     # Added when is_work = true
```

Profiles stack: `common` always installs, `work` and `gaming` are independent add-ons. `personal` installs automatically on every non-work machine, for apps that belong at home but aren't gaming (e.g. Dropbox).

[↑ Back to top](#table-of-contents)

---

## Adding a package

### 1. Find the correct package ID

**Homebrew formula:**
```bash
brew search <name>
brew info <name>
```

**Homebrew cask:**
```bash
brew search --cask <name>
brew info --cask <name>
```

**apt (Ubuntu/Debian):**
```bash
apt-cache search <name>
apt-cache show <name>
```

**winget (Windows):**
```powershell
winget search <name>
winget show --id <exact-id> --exact
```

### 2. Add to the appropriate YAML file

Edit `packages/common.yaml`, `packages/personal.yaml`, `packages/gaming.yaml`, or `packages/work.yaml`.

**Example — adding `ripgrep` to common:**
```yaml
brew:
  formulae:
    - ripgrep    # ← add here

apt:
  packages:
    - ripgrep    # ← add here (same name on Ubuntu)

winget:
  packages:
    - id: BurntSushi.ripgrep.MSVC   # ← add here (exact winget ID)
```

### 3. Apply the change

The `run_onchange_20-install-packages` scripts embed a SHA hash of the YAML files.
When the YAML changes, chezmoi detects the hash change and re-runs the install script automatically:

```bash
chezmoi apply
```

Or to preview first:
```bash
chezmoi diff
```

[↑ Back to top](#table-of-contents)

---

## Removing a package (flagged removal)

Packages are **never auto-removed**. Instead, add them to the `remove` list to flag them:

```yaml
winget:
  remove:
    - id: SomeApp.Publisher   # printed in post-apply report
```

The `run_onchange_99-report.sh` script will print these as manual action items after every apply.

To actually remove: uninstall manually, then delete the entry from the `remove` list.

[↑ Back to top](#table-of-contents)

---

## Upgrading packages

`chezmoi apply` only installs missing packages — it does not upgrade existing ones.

To upgrade all packages manually:

```powershell
# Windows
winget upgrade --all --accept-package-agreements --accept-source-agreements
```

```bash
# macOS / Linux
brew upgrade
```

[↑ Back to top](#table-of-contents)

---

## Profile-specific packages

`gaming.yaml` and `work.yaml` are **additive** add-ons to `common.yaml`. Turn on either or both:

```bash
chezmoi edit-config   # Set data.is_gaming = true (and/or data.is_work = true)
chezmoi apply         # installs the newly enabled YAML on top of common.yaml
```

[↑ Back to top](#table-of-contents)

---

## Staleness checks

The weekly GitHub Actions workflow (`.github/workflows/staleness.yml`) validates
that all package IDs still resolve. If a package ID changes (e.g. winget publisher
renames a package), the staleness job will file a GitHub Issue with details.

Run manually:
```
GitHub → Actions → Staleness Check → Run workflow
```

[↑ Back to top](#table-of-contents)
