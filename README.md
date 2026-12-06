# wt — shell Git worktree helper

A Git worktree helper built with **Bash** and small **Bash/Zsh** shell integrations. No Go, TOML parser, Node.js, or Python dependency. Settings live in `git config`.

> **Attribution:** This project is independently implemented in shell and is heavily inspired by [timvw/wt](https://github.com/timvw/wt), the original MIT-licensed Go worktree manager by Tim Van Wassenhove. Its command names, worktree strategies, and user experience informed this project. This is **not** an official fork or affiliated project; see the [original project's license](https://github.com/timvw/wt/blob/main/LICENSE).

## Install

Run the configurable installer from the cloned repository:

```bash
./install.sh
```

Edit the variables at the top of `install.sh`, or override them with environment variables:

```bash
BIN_DIR="$HOME/.local/bin/wt" \
BASH_COMPL_DIR="$HOME/.local/share/bash-completion/completions" \
ZSH_COMPL_DIR="$HOME/.local/share/zsh-completion/completions" \
MAN_DIR="$HOME/.local/share/man/man1" \
./install.sh
```

The installer creates the destination directories, installs the executable as mode 755, and copies the Bash and Zsh shell integration files and manual page as mode 644. It adds a quoted `source` line to `~/.bashrc` and `~/.zshrc` if the exact line is not already present. Both shell startup file paths are configurable using `BASH_RC` and `ZSH_RC`. Re-running the installer updates the installed files without duplicating its startup lines. Restart your shell to activate integration.

`BIN_DIR` is the **full filename** (for example `~/.local/bin/wt`), while the completion and manual settings are directories. If `~/.local/bin` is not on your `PATH`, add it to your shell configuration. If `man wt` cannot find the page, configure `MANPATH` or open it directly with `man -l man/wt.1`.

The completion destinations are for sourcing the shell integration scripts, not automatic discovery by completion managers. The installer sources both scripts explicitly because they also provide the `wt` function for automatic directory navigation.

Without shell integration, the commands still work but cannot change the calling shell's working directory; `wt cd` prints the destination.

## Manual installation (without `install.sh`)

Run the following commands from the root of your cloned `wt` repository. You can change the destination directories to suit your setup.

**1. Install the executable and shell integration scripts:**

```bash
mkdir -p "$HOME/.local/bin" \
  "$HOME/.local/share/bash-completion/completions" \
  "$HOME/.local/share/zsh-completion/completions"

install -m 755 wt "$HOME/.local/bin/wt"
install -m 644 shell/wt.bash "$HOME/.local/share/bash-completion/completions/wt.bash"
install -m 644 shell/wt.zsh "$HOME/.local/share/zsh-completion/completions/wt.zsh"
```

**2. Enable the shell integration and tab completion.** Add the appropriate lines to your shell's startup file, **only if they are not already present**:

For **Bash**, add to `~/.bashrc`:

```bash
export PATH="$HOME/.local/bin:$PATH"
source "$HOME/.local/share/bash-completion/completions/wt.bash"
```

For **Zsh**, add to `~/.zshrc`:

```zsh
export PATH="$HOME/.local/bin:$PATH"
autoload -Uz compinit
compinit
source "$HOME/.local/share/zsh-completion/completions/wt.zsh"
```

The `PATH` line is only necessary if `~/.local/bin` is not already on your `PATH`. In Zsh, if your configuration already initializes completion with `compinit` (for example through a framework), do **not** initialize it a second time; simply source `wt.zsh` **after** completion initialization. The Bash and Zsh scripts provide both shell navigation (`wt cd` changes directories) and command/branch/worktree-name tab completion. Merely copying them into a completions directory does not enable these functions: they must be sourced.

**3. Install the manual page:**

```bash
mkdir -p "$HOME/.local/share/man/man1"
install -m 644 man/wt.1 "$HOME/.local/share/man/man1/wt.1"
```

Restart your shell, then verify:

```bash
command -v wt
wt --help
man wt
```

If `man wt` cannot find the page, check your `MANPATH` or view the repository copy using `man -l man/wt.1`. You can skip the Bash or Zsh installation steps for shells you do not use.

## Manual page

The repository includes a standard section 1 man page at [`man/wt.1`](man/wt.1), covering commands, configuration, directory strategies, shell integration, and safety notes.

Install it for your user account:

```bash
mkdir -p ~/.local/share/man/man1
install -m 644 man/wt.1 ~/.local/share/man/man1/wt.1
man wt
```

If `man wt` cannot find it, add `~/.local/share/man` to your `MANPATH`, or view it directly with `man -l man/wt.1`. On Linux, you may need `mandb` to refresh the manual index.

## Commands

```text
wt config [--global|--local]  Interactive wizard; Enter/spaces selects displayed default
wt config show|get|set|unset Inspect or modify wt.* Git config keys
wt clone [--name NAME] OWNER/REPO [DEST] Clone under configured repo root
wt create [--name NAME] BRANCH [BASE] Create new branch/worktree
wt create --detach NAME [BASE]  Create a detached worktree (defaults to HEAD)
wt create --detach --name NAME [BASE] Same, using the name flag
wt co [--name NAME] [BRANCH] Check out an existing branch into a worktree
wt name NAME [TARGET]     Set a permanent name without moving a worktree
wt cd [BRANCH|NAME|PATH]  Switch to an existing worktree (never creates)
wt sw                     Alias for wt cd
wt ls                     List names with branch and path on the next line
wt status                 Multiline name (state), branch, upstream and path
wt rm [BRANCH|NAME|PATH]  Remove worktree (Git refuses dirty worktrees)
wt rename [OLD] NEW        Rename a checked-out branch and its worktree directory
wt pr [--name NAME] [NUMBER|URL] GitHub pull request (requires gh)
wt mr [--name NAME] NUMBER|URL   GitLab merge request (requires glab and jq)
wt copy [--name NAME] [BRANCH|NAME|PATH] Copy configured untracked/ignored files
wt migrate [--dry-run]    Move nonprimary worktrees to configured layout
wt cleanup --stale        Report inactive or upstream-gone worktrees
wt prune                  Git maintenance
wt info                   Show effective path settings
```

`wt cd`, `wt sw`, `wt switch`, `wt copy`, and `wt rm` (also `wt remove`) accept a permanent name, checked-out branch (`fix/do-thing`), worktree folder (`fix-do-thing`), or absolute path. Their Bash/Zsh tab completion suggests permanent names, branch names and folder names. For example, `wt cd fix<Tab>` can suggest `fix/do-thing` and `fix-do-thing`. Ambiguous names are rejected; use the full path. `wt co`/`wt checkout` continue to complete Git branch names, including branches without a worktree. Source the shell integration and restart your shell to enable updated completion.

### Permanent worktree names

A name identifies a worktree independently of its checked-out branch. Use `--name NAME` after a creation command, or name an existing worktree in place:

```bash
wt create --name workspace1 feat/a2
wt co --name review existing-branch
wt create --detach --name scratch
wt clone --name primary owner/repo
wt pr --name pr-review 123
wt mr --name mr-review 42
wt copy --name local-review workspace1
wt name workspace1 local-review
wt cd workspace1
git switch another-branch
wt ls
```

The list command displays each worktree name on its own line, followed by an indented branch and path. An asterisk marks the current worktree:

```text
* main
      main: /home/user/repos
  review
      (detached): /home/user/worktrees/review
  feat/a1
      feat/a1: /home/user/worktrees/feat-a1
  workspace1
      feat/a2: /home/user/worktrees/workspace1
```

The status command uses a similar multiline format, adding the clean, dirty or missing state and upstream ahead/behind counts. If no upstream comparison is available, it displays `(none)`:

```text
* main (clean)
      branch: main
      upstream: behind: 0, ahead: 0
      path: /home/user/repos
  review (clean)
      branch: (detached)
      upstream: (none)
      path: /home/user/worktrees/review
  feat/a1 (dirty)
      branch: feat/a1
      upstream: (none)
      path: /home/user/worktrees/feat-a1
  workspace1 (clean)
      branch: feat/a2
      upstream: (none)
      path: /home/user/worktrees/workspace1
```

Unnamed attached worktrees use their current branch as their displayed name; unnamed detached worktrees use their directory basename. Names persist across Git branch changes, detaching HEAD and worktree moves; they are stored in the worktree's Git administrative directory, not tracked files or shared Git configuration. Names use branch-style syntax and duplicate explicit names in one repository are rejected. If a name conflicts with another branch or directory alias, use the full path.

New named worktrees substitute the name for `{.branch}` in the configured layout (and use the configured separator). Named clones use it in the clone template; an explicit destination overrides the template. Naming an existing target via `co`, `pr`, `mr`, `copy` or `wt name` changes its name without moving it. `wt name NAME` acts on the current worktree. `wt rename` changes the checked-out branch but keeps a named worktree's path; `wt migrate` uses its permanent name, including named detached worktrees. Removing the worktree removes its stored name.

### Creating a detached worktree

Use a detached worktree to inspect or test a commit without creating or checking out a branch:

```bash
wt create --detach scratch            # Current worktree's HEAD
wt create --detach release-test v1.0  # Tag, branch, or commit SHA
wt cd scratch
wt rm scratch
```

The name is permanent and is also a layout name, not a Git branch. It follows the configured strategy, separator, and `{.branch}` template variable, using branch-style names. The destination must not already exist. With shell integration, creation automatically changes to the new directory. Configured file copying/linking and the global `--no-copy` option work as usual.

Omitting BASE uses the current checkout's HEAD (unlike ordinary `wt create`, which defaults to the repository's default branch). Detached worktrees appear as `(detached)` as the branch in `wt ls` and `wt status`; select them by name, directory name or absolute path. They can be copied to and removed normally; `wt rename` rejects them, `wt cleanup --stale` skips them, and `wt migrate` uses their permanent name when present. To retain commits made while detached, create a branch or tag before removing the worktree.

### Renaming an existing worktree

Use `wt rename` to change the Git branch name and relocate an unnamed linked worktree to its configured layout. Named worktrees retain their name and path:

```bash
wt rename fix/do-thing fix/other-thing
wt rename fix-do-thing fix/other-thing  # Existing worktree directory as OLD
```

From inside the worktree being renamed, you can omit `OLD`:

```bash
wt rename fix/other-thing
```

If the Bash or Zsh integration is sourced, the shell follows the relocated worktree when you rename the one you are currently inside. Tab completion suggests existing worktree branches and directory names for `OLD`. The command preserves uncommitted changes, does not push or rename a remote branch, and does not automatically update upstream tracking settings. It refuses to rename the primary checkout, detached worktrees, or branches whose new name or target directory already exists. It attempts to restore the previous directory if Git cannot complete the branch rename; cross-device worktree moves remain subject to Git's filesystem restrictions.

Without arguments, `co`, `cd`, and `rm` use `fzf` if installed, or a numbered prompt. `pr` uses the GitHub CLI for listing/metadata. For generated paths, the script supports the same seven strategy names as the original project.

## Interactive Git configuration

Run `wt config` for a wizard. Empty answers or answers containing only whitespace use the displayed default. The default is the value already set in the selected scope, or the built-in default on first run. `--local` stores settings for just the current Git repository.

```bash
git config --global wt.root ~/.worktrees
git config --global wt.strategy global
git config --global wt.separator -
git config --global --add wt.copy .env
```

`wt config` also sets `wt.repoRoot`, `wt.repoPattern`, and `wt.copyIgnored`, plus multi-valued `wt.copy`, `wt.link`, and `wt.exclude`. A repo can check in `.worktreeinclude` with paths to copy. `wt.pattern` can override standard layouts, and is used by the `custom` strategy.

## Limitations / differences from timvw/wt

- **No hooks, hook trust system, TOML, or Fish integration** (intentionally omitted).
- The source is Bash (macOS system Bash 3.2 or newer), and the Zsh integration invokes the Bash CLI.
- Only common shell path-template variables are implemented (`{.worktreeRoot}`, `{.repo.Main}`, `{.repo.Name}`, `{.branch}`, `{.env.NAME}`, `{.env.NAME:-fallback}`). Clone placement supports `repoRoot`, host, owner, name, and default branch.
- File copy/linking is a small subset of the original. Worktree selection and glob matching use shell rules, not the original's full gitignore matcher; copying does not use reflinks. `wt mr` currently needs an MR argument. JSON output and built-in CI dashboard are not implemented.
- Destination checks prevent writing into the filesystem root, Git metadata, protected user/system configuration paths, or existing checkouts. The script resolves existing and dangling symlinks, rejects already-present destination paths, revalidates after creating parent directories, and confines auto-generated clone paths to `wt.repoRoot`.
- Failed/interrupted `create`/`co` operations attempt to remove **only the newly registered worktree** (including partially copied files). A branch created by that operation is deleted only if its commit hasn't changed. Pre-existing branches are preserved. `migrate` validates its complete plan and attempts to reverse earlier moves if a later move fails.
- **Limits:** These checks do not make filesystem operations atomic or race-free. Concurrent path/symlink changes can defeat preflight checks, and a failed rollback may require manual inspection. Git hooks/config inclusions and all sensitive filesystem paths are not fully audited; this is not a security sandbox or complete replacement for the original Go tool's hardening. Clone failures rely on Git's own cleanup; use trusted configuration and avoid running against actively changing worktrees.

## Testing

```bash
bash tests/test.sh
bash tests/safety.sh
bash tests/completion.sh
bash tests/rename.sh
bash tests/install.sh
```

## License

MIT. See [LICENSE](LICENSE). Credit to timvw/wt above is retained as attribution to the original design.