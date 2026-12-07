#!/bin/bash

# Dotfiles installation script
# This script creates symlinks from home directory to dotfiles in this repo
# Can be used to set up new systems/servers

set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$(mktemp -d "$HOME/.dotfiles_backup_$(date +%Y%m%d_%H%M%S)_XXXXXX")"

echo "Installing dotfiles from $DOTFILES_DIR"

# Function to create symlink with backup
create_symlink() {
    local source="$1"
    local target="$2"
    local backup_name="${3:-$(basename "$target")}"

    # If target exists and is not a symlink to our dotfile
    if [ -e "$target" ] || [ -L "$target" ]; then
        if [ "$(readlink "$target")" != "$source" ]; then
            echo "Backing up existing $target"
            mv "$target" "$BACKUP_DIR/$backup_name"
        fi
    fi

    # Create parent directory if needed
    mkdir -p "$(dirname "$target")"

    # Create symlink
    if [ ! -L "$target" ]; then
        echo "Linking $target -> $source"
        ln -sf "$source" "$target"
    else
        echo "Already linked: $target"
    fi
}

create_copy() {
    local source="$1"
    local target="$2"
    local backup_name="$3"

    if [ -e "$target" ] || [ -L "$target" ]; then
        if cmp -s "$source" "$target"; then
            echo "Already up to date: $target"
            return
        fi
        echo "Backing up existing $target"
        mv "$target" "$BACKUP_DIR/$backup_name"
    fi

    mkdir -p "$(dirname "$target")"
    echo "Copying $source -> $target"
    cp "$source" "$target"
}

# Install dotfiles
echo ""
echo "Creating symlinks..."

# Symlink .zshrc
if [ -f "$DOTFILES_DIR/.zshrc" ]; then
    create_symlink "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
fi

# Symlink .vimrc
if [ -f "$DOTFILES_DIR/.vimrc" ]; then
    create_symlink "$DOTFILES_DIR/.vimrc" "$HOME/.vimrc"
fi

# Symlink nvim config directory
if [ -d "$DOTFILES_DIR/nvim" ]; then
    create_symlink "$DOTFILES_DIR/nvim" "$HOME/.config/nvim"
fi

# Install the bundled font for the current user.
font_source="$DOTFILES_DIR/fonts/JetBrainsMono"
case "$(uname -s)" in
    Darwin) font_dir="$HOME/Library/Fonts" ;;
    Linux) font_dir="$HOME/.local/share/fonts/JetBrainsMono" ;;
    *) font_dir="" ;;
esac
if [ -n "$font_dir" ] && [ -d "$font_source" ]; then
    for font in "$font_source"/JetBrainsMono-{Regular,Bold,Italic,BoldItalic}.ttf; do
        if [ -f "$font" ]; then
            create_symlink "$font" "$font_dir/$(basename "$font")" "font-$(basename "$font")"
        fi
    done
    if [ "$(uname -s)" = Linux ] && command -v fc-cache >/dev/null 2>&1; then
        fc-cache -f "$font_dir"
    fi
fi

# Install VS Code user settings for the current platform.
if [ -f "$DOTFILES_DIR/vscode/settings.json" ]; then
    case "$(uname -s)" in
        Darwin)
            create_symlink "$DOTFILES_DIR/vscode/settings.json" \
                "$HOME/Library/Application Support/Code/User/settings.json" "vscode-macos-settings.json"
            ;;
        Linux)
            create_symlink "$DOTFILES_DIR/vscode/settings.json" \
                "$HOME/.config/Code/User/settings.json" "vscode-linux-settings.json"

            if grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
                if command -v cmd.exe >/dev/null 2>&1 && command -v wslpath >/dev/null 2>&1 \
                    && windows_appdata="$(cmd.exe /c 'echo %APPDATA%')" \
                    && windows_appdata="$(printf '%s' "$windows_appdata" | tr -d '\r')" \
                    && [ -n "$windows_appdata" ] \
                    && windows_appdata="$(wslpath -u "$windows_appdata")" \
                    && [ -n "$windows_appdata" ] && [ -d "$windows_appdata" ]; then
                    create_copy "$DOTFILES_DIR/vscode/settings.json" \
                        "$windows_appdata/Code/User/settings.json" "vscode-windows-settings.json"
                else
                    echo "Warning: could not locate Windows AppData; skipping Windows VS Code settings." >&2
                fi
            fi
            ;;
    esac
fi

if [ "$(uname -s)" = Linux ] && grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null \
    && [ -d "$font_source" ]; then
    if command -v powershell.exe >/dev/null 2>&1 && command -v wslpath >/dev/null 2>&1 \
        && windows_font_script="$(wslpath -w "$DOTFILES_DIR/fonts/install-windows.ps1")" \
        && windows_font_source="$(wslpath -w "$font_source")" \
        && powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
            -File "$windows_font_script" -FontDir "$windows_font_source"; then
        :
    else
        echo "Warning: Windows font installation failed; install the bundled fonts in Windows manually." >&2
    fi
fi

echo ""
echo "Dotfiles installation complete!"
echo ""

# Check if backup directory is empty
if [ -z "$(ls -A "$BACKUP_DIR")" ]; then
    rmdir "$BACKUP_DIR"
    echo "No backups were needed."
else
    echo "Previous dotfiles backed up to: $BACKUP_DIR"
fi

