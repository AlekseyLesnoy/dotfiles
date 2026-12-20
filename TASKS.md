# Implementation Tasks

## Foundation
- [x] Init repo, push to GitHub, create TASKS.md + README skeleton
- [x] Create packages/common.yaml, packages/gaming.yaml, packages/work.yaml

## Bootstrap — Unix
- [x] bootstrap/bootstrap.sh (platform detect, build tools, brew, op, yq, chezmoi, handoff)
- [x] bootstrap/lib/install-op.sh
- [x] bootstrap/lib/install-chezmoi.sh
- [x] bootstrap/lib/state.sh

## Bootstrap — Windows
- [x] bootstrap/bootstrap.ps1 (Phase 1: pwsh 7 install + re-launch; Phase 2: elevation + all phases)
- [x] bootstrap/lib/install-op.ps1
- [x] bootstrap/lib/install-chezmoi.ps1
- [x] bootstrap/lib/state.ps1

## chezmoi Config
- [x] .chezmoi.toml.tmpl (profile/hostname/email prompts, 1Password integration)
- [x] .chezmoiignore (platform exclusions)

## Dotfiles
- [x] home/dot_zshrc.tmpl
- [x] home/dot_gitconfig.tmpl + dot_gitconfig_work.tmpl
- [x] home/dot_config/starship/starship.toml
- [ ] home/dot_config/nvim/ (init.lua + lazy.nvim plugins)
- [x] home/dot_config/alacritty/alacritty.toml.tmpl
- [x] home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1.tmpl
- [x] home/AppData/.../WindowsTerminal/settings.json.tmpl
- [ ] home/AppData/.../wsl/wsl.conf

## run_onchange_ Scripts
- [x] .chezmoiscripts/run_once_00-backup-settings.ps1
- [x] .chezmoiscripts/run_once_00-backup-settings.sh
- [x] .chezmoiscripts/run_once_05-backup-bitlocker-keys.ps1.tmpl
- [x] .chezmoiscripts/run_onchange_10-system-settings.sh.tmpl
- [x] .chezmoiscripts/run_onchange_10-system-settings.ps1.tmpl
- [x] .chezmoiscripts/run_onchange_20-install-packages.sh.tmpl
- [x] .chezmoiscripts/run_onchange_20-install-packages.ps1.tmpl
- [x] Install Hex on Windows via its official installer
- [x] Configure Hex's multilingual speech model and recording indicator
- [ ] Move Hex into the package list when a WinGet package becomes available
- [x] .chezmoiscripts/run_onchange_30-configure-shell.sh
- [x] .chezmoiscripts/run_onchange_99-report.sh.tmpl

## Testing
- [x] tests/stubs/op (fake op binary)
- [x] tests/stubs/chezmoi-ci.toml
- [x] tests/docker/Dockerfile.ubuntu-bootstrap + entrypoint
- [x] tests/docker/Dockerfile.chezmoi-template + entrypoint

## CI / Automation
- [x] .github/workflows/ci.yml
- [x] .github/workflows/ci-skip.yml
- [x] .github/workflows/staleness.yml
- [x] .github/workflows/dependabot-auto-merge.yml
- [x] .github/dependabot.yml
- [x] .github/scripts/validate-winget-ids.ps1
- [x] .github/scripts/validate-brew-ids.sh
- [x] .github/scripts/validate-apt-ids.sh
- [ ] Split CI into fast per-push checks and scheduled full runs
  - Measured: Docker bootstrap test is ~3.5 of ~4 min per push; macOS dry-run sometimes waits ~15 min for a runner
  - Cost is not a constraint: public repo, standard runners are free (billed $0; busiest month was 733 min ≈ $9.40 list)
  - Plan:
    1. Every push: shell/PS lint, YAML validation, Windows dry-run (~1 min)
    2. Docker bootstrap test only when `bootstrap/`, `home/.chezmoiscripts/`, `packages/`, or `tests/docker/` change
    3. macOS dry-run only on macOS-relevant changes (`.sh`/`.zshrc`/brew/alacritty) plus the schedule
    4. Weekly full run (all jobs) alongside `staleness.yml`, opening an issue on failure
    5. Gate job treats skipped jobs as passing; this replaces `ci-skip.yml`
  - Scheduled workflows in public repos auto-disable after 60 days of no repo activity: make sure the weekly run stays alive
- [ ] Weekly real-install job on fresh runners (real winget/brew installs + `chezmoi apply` twice to check idempotency)
  - Windows and Linux weekly; macOS monthly or manual
  - Expect flakiness from large installers; allow skipping known-bad packages in CI
- [ ] Add secret-leak protection beyond GitHub push protection
  - Already on: GitHub secret scanning + push protection (provider patterns only)
  - Plan:
    1. gitleaks pre-commit hook via `core.hooksPath` (blocks before the commit exists locally)
    2. gitleaks CI job on every push/PR (catches commits made without the hook)
    3. Enable `secret_scanning_non_provider_patterns` (generic passwords, private keys) in repo settings
    4. CI check: every `onepasswordRead` in a `.tmpl` sits inside an `env "CI"` guard, and no
       non-`.tmpl` file under `home/` contains values that a template would pull from 1Password
       (catches `chezmoi add`/`re-add` of a rendered file such as `.gitconfig`)
    5. Bootstrap sets `core.hooksPath` on every clone: `autoCommit`/`autoPush` machines push without review

## Docs
- [x] docs/adding-packages.md
- [x] docs/secrets.md
- [x] docs/new-machine.md
- [x] README.md (finalize with one-liner install commands)

## Total Commander
- [x] create_wincmd.ini.tmpl (Dracula colors, VS Code editor, profile-conditional DirMenu)
- [x] create_DEFAULT.BAR (VS Code diff button)
- [x] create_lsplugin.ini (CudaLister plugin settings)
- [x] run_once_21-remove-existing-totalcmd-config.ps1
- [x] run_once_25-install-totalcmd-plugins.ps1 (CudaLister from GitHub releases)

## PowerToys
- [x] Add Microsoft.PowerToys to packages/common.yaml
- [x] run_once_22-remove-existing-powertoys-config.ps1 (stops PowerToys, clears managed files)
- [x] 14 create_ settings files for non-default modules (AdvancedPaste, AlwaysOnTop, FancyZones, FindMyMouse, Measure Tool, MouseJump, Peek, PowerToys Run, QuickAccent, Shortcut Guide)
- [x] CmdPal settings (Packages/Microsoft.CommandPalette_8wekyb3d8bbwe/LocalState) with Shift+Backspace hotkey
- [x] CmdPal plugins: WorkspaceLauncherForVSCode + EdgeFavorites (common), VisualStudio (work)
- [ ] Review CmdPal "Include in global results" for all extension fallback commands
- [ ] Add ZoomIt configuration (`home/AppData/Local/Microsoft/PowerToys/ZoomIt/create_settings.json`)

## Packages to consider adding

- [ ] Add WinMerge (`WinMerge.WinMerge`) to common.yaml as an optional package
- [x] Add cjpais.Handy (`winget install cjpais.Handy`) to packages/common.yaml — already added 2026-03-28
- [ ] X-Mouse Button Control (optional in gaming.yaml): recreate the PoE scroll-wheel rapid-click app profile (none saved: `XMBCSettings.xml` has 0 app profiles, no `.xmbcp` exports), then capture `%APPDATA%\Highresolution Enterprises\XMouseButtonControl\XMBCSettings.xml` as a `create_` file
- [x] Review installed-but-unmanaged winget apps (`winget export` vs packages/*.yaml) and bring over what fits
- [ ] Uninstall support: install script runs `winget uninstall` for `remove:` entries (with confirmation, plus `WOULD UNINSTALL` in `dotfiles-packages`); unpicked optional packages stay reminder-only

## Pending
- [ ] Install and integrate mise (runtime version manager)
- [ ] home/dot_config/nvim/ (init.lua + lazy.nvim plugins)
- [ ] home/AppData/Local/Packages/.../wsl.conf
- [ ] Work gitconfig full setup (dot_gitconfig_work.tmpl)
- [ ] SSH key setup
- [ ] Move Windows Terminal settings.json to run_once_ script (currently uses [apply] force = true as workaround)
- [ ] Add NVIDIA App to gaming profile once winget package is available (removed Nvidia.GeForceExperience — discontinued, replaced by NVIDIA App which has no winget ID yet)
- [x] MonaspiceNE Nerd Font Windows install (GitHub release download in install script)
- [x] Total Commander: fix CompareTool and Editor to use VS Code (code CLI doesn't work directly in TC, %LOCALAPPDATA% path didn't work either — needs investigation)

## PowerShell Profile
- [ ] Review and improve PowerShell profile (`home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1.tmpl`)

## Starship Transient Prompt
- [x] Implement transient prompt for Starship in both profiles
  - Transient prompt replaces the previous prompt line with a minimal version after a command runs,
    keeping scrollback clean (only the current prompt is full-featured)
  - Starship supports this via `[transient_prompt]` in the TOML config
  - Needs to be enabled in the shell init too:
    - zsh: `enable-starship-transience` function or `starship init zsh --print-full-init` with transience flag
    - pwsh: `Enable-TransientPrompt` after `Invoke-Expression (&starship init powershell)`
  - Add to both `starship-al.toml` and `starship-minimal.toml`
  - Test that `prompt-al` / `prompt-minimal` switcher functions re-enable transience after switching

## GitHub Repo Command Palette Extension
- [x] Scaffold `CmdPal-GitHubRepoSearch` project at `C:/_Projects/CmdPal-GitHubRepoSearch`
  - Based on [PowerToysRun-GitHubRepo](https://github.com/8LWXpg/PowerToysRun-GitHubRepo) by 8LWXpg (MIT) — credited in every file header + README
  - Three projects: `GitHubRepoSearch` (MSIX app), `GitHubRepoSearch.Core` (testable logic), `GitHubRepoSearch.Tests` (xUnit)
- [x] Implement `GitHubService` — per-user HttpClient, auth tokens, `RepoQueryAsync` + `UserReposAsync`
- [x] Implement `SettingsService` — local JSON at `%LOCALAPPDATA%\CmdPal-GitHubRepoSearch\settings.json`
- [x] Implement `GitHubSearchPage` — `DynamicListPage`, 4 search modes, context commands
- [x] Implement `GitHubRepoCommandsProvider` + `GitHubRepoSearchExtension` + `Program.cs` COM server
- [x] `Package.appxmanifest` — `internetClient` + `runFullTrust`, `com.microsoft.commandpalette`
- [x] xUnit tests for `GitHubService` and `SettingsService` (using MockHttp, no network)
- [x] GitHub Actions CI — build Core + run tests + build MSIX artifact
- [ ] Add Dependabot config (`.github/dependabot.yml`) — **defer until extension is working**
- [ ] Generate/copy placeholder MSIX assets PNGs into `GitHubRepoSearch/Assets/`
- [ ] First sideload + smoke test on local machine
- [ ] Create GitHub remote repo and push
- [ ] Remove PowerToys Run config from dotfiles once migration is complete (delete `home/AppData/Local/Microsoft/PowerToys/PowerToys Run/create_settings.json`, remove from cleanup script)

## Claude Code Config Dotfiles
- [ ] Add `home/dot_claude/settings.json.tmpl` — template the `ANTHROPIC_BASE_URL` (proxy IP) and the Windows-only `hooks.Stop` block
- [ ] Add `home/dot_claude/statusline-command.sh` — plain bash script, portable as-is
- [ ] Decide how to handle `ANTHROPIC_BASE_URL` — chezmoi `promptStringOnce` variable or `.chezmoi.toml.tmpl` key
- [ ] Check if `~/.claude/CLAUDE.md` (global user instructions) exists and is worth adding
- [ ] Remove `~/.claude/` from `.gitignore` (currently ignores the whole dir at repo root)

## Benchmark CI baselines
- [ ] Set up CI-captured baselines for regression detection
  - Currently: local baselines committed to repo, but CI runners are faster so thresholds never fire
  - Currently: `--no-regression` flag disables issue creation from CI
  - Plan:
    1. Add `update-baselines` job (manual `workflow_dispatch` only) that downloads artifacts
       from a completed bench run and commits them to `tests/benchmark/baselines/ci/`
    2. Change CI summarize steps to compare against `ci/` baselines (without `--no-regression`)
    3. `open-issue` job fires when summarize exits 1 (regression vs CI baseline detected)
  - Local baselines in `tests/benchmark/baselines/` stay for local `prompt-al`/`prompt-minimal` comparison
- [ ] Tell "our change is slower" apart from "runner/tools got slower"
  - Problem: runner image, starship, and hyperfine versions drift between runs and noise is high
    (macOS git dir 43.9 ±14.3 ms), so a worse number vs any stored baseline is ambiguous
  - Plan:
    1. In each bench job, also benchmark the parent commit (`git worktree add` of `HEAD^`) on the same runner
    2. Add a head-vs-parent comparison to `summarize.py`: head slower → our change; both slower → re-baseline
    3. Record `hyperfine_version` and runner image (`ImageOS`/`ImageVersion`) in the results JSON
  - Roughly doubles bench job time; bench only runs on starship/profile/zshrc changes
  - Could replace the stored-baseline plan above for regression detection
