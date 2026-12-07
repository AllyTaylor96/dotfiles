### What is this?

This is a place where I can keep config files for various stuff - terminal settings, vim preferences, whatever comes to mind!

### Installation

Run `./install.sh` to link the dotfiles. Existing configurations are moved to
`~/.dotfiles_backup_<timestamp>_<suffix>`.

### VS Code

`vscode/settings.json` contains the shared user settings. On macOS the
installer links it to `~/Library/Application Support/Code/User/settings.json`;
on Linux it links it to `~/.config/Code/User/settings.json`. On WSL it also
copies the settings to Windows VS Code's `%APPDATA%\Code\User\settings.json`,
because Windows VS Code cannot reliably follow a WSL symlink. Run the installer
again after changing the file to refresh the Windows copy. If Windows AppData
cannot be found, the installer warns and skips the copy.

These are user settings, not workspace settings. VS Code running remotely in
WSL uses the Windows UI's user settings for its appearance; remote-specific
settings are separate. Existing settings are backed up rather than merged.

### JetBrains Mono font

The regular, bold, italic and bold italic faces of JetBrains Mono 2.304 are
bundled in `fonts/JetBrainsMono`, together with their SIL Open Font License.
The installer links them into the current user's font directory on macOS and
Linux and refreshes the Linux font cache when `fc-cache` is available. Existing
files at those paths are backed up.

On WSL, the installer also installs the fonts for the current Windows user,
which is necessary for Windows VS Code. It leaves conflicting Windows fonts
untouched and warns if Windows installation is unavailable or fails. In that
case, install the four bundled `.ttf` files from Windows manually. Restart
VS Code if it does not immediately recognize the font.

### Python completion in Vim

In classic Vim with `+python3`, run `:Pyac` in a trusted Python buffer to
enable member completion when typing `.`. Run `:Pyac` again to turn it off.
The opt-in applies only to that buffer and starts off in other buffers.
Only enable it for trusted code: completion can execute Python imports.

If you activate a venv before starting Vim, `:Pyac` also searches its
`site-packages`. The venv and Vim's embedded Python must use the same major
and minor version. To switch venvs, start a new Vim process from the shell.

### Optional Vim plugins

The Vim configuration works without plugins. To enable the plugins listed in
`.vim/plugins.vim`, start Vim with this configuration and run:

```vim
:VundleSetup
:PluginInstall
```

Restart Vim afterward. `:VundleSetup` requires Git, downloads Vundle only when
it is absent, and loads the plugin configuration immediately. It will not
overwrite an existing destination that does not contain Vundle.

Alternatively, install Vundle manually:

```sh
git clone https://github.com/VundleVim/Vundle.vim.git ~/.vim/bundle/Vundle.vim
```

Then start Vim, run `:PluginInstall`, and restart Vim.
Use `:PluginUpdate` to update installed plugins manually.

The configured plugins are `tpope/vim-sensible` (defaults),
`tpope/vim-commentary` (`gcc` to toggle a line comment), and
`tpope/vim-surround` (for example, `cs"'` to change surrounding double quotes
to single quotes). Our options and mappings load after sensible's defaults.

Downloads live in `~/.vim/bundle`, not in this repository. The installer links
`.vimrc`, which finds the modular configuration itself.
Machines without Vundle quietly skip the plugin setup; startup never downloads
or updates plugins.
