#!/bin/bash

set -eu

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

step() { echo ""; echo -e "${BLUE}➜${NC} $1"; }
success() { echo -e "${GREEN}✓${NC} $1"; }
warn() { echo -e "${YELLOW}⚠${NC} $1"; }
error() { echo -e "${RED}✗${NC} $1"; exit 1; }

echo ""
step "Setting up your Mac..."
echo ""

step "Installing Oh My Zsh"
if [ ! -d ~/.oh-my-zsh ]; then
    rm -rf ~/.oh-my-zsh
    curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh | sh -s -- --unattended || warn "Oh My Zsh installation failed"
fi
success "Oh My Zsh installed"

step "Configuring Git"
if [ ! -f ~/.gitconfig ]; then
  cp ~/.dotfiles/.gitconfig ~/.gitconfig
fi
ln -sf ~/.dotfiles/.gitignore_global ~/.gitignore_global
success "Git configured"

# Removes .zshrc from $HOME (if it exists) and symlinks the .zshrc file from the .dotfiles
step "Creating symlinks"
rm -rf "$HOME/.zshrc"
ln -sw "$HOME/.dotfiles/.zshrc" "$HOME/.zshrc"
ln -sw "$HOME/.dotfiles/.aliases" "$HOME/.aliases"

step "Setting up SSH"
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
ln -sw "$HOME/.dotfiles/ssh/config" "$HOME/.ssh/config"
chmod 600 "$HOME/.ssh/config"

ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519"
eval "$(ssh-agent -s)"
ssh-add -K ~/.ssh/id_ed25519
success "SSH set up"
echo "run 'pbcopy < ~/.ssh/id_ed25519.pub' and paste that into GitHub"

step "Installing Homebrew"
if ! command -v brew &>/dev/null; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi
success "Homebrew installed"

# Install all packages from Brewfile
step "Installing packages from Brewfile"
brew bundle --file=~/.dotfiles/Brewfile || warn "Some packages failed (likely already installed)"
success "Brewfile processed"

# Global Composer packages
step "Installing global Composer packages"
composer global require laravel/pint || warn "pint already installed or failed"
success "Composer packages processed"

step "Setting macos defaults"
# Disable the sound effects on boot
sudo nvram SystemAudioVolume=" "

# Expand save panel by default
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true

# Save to disk (not to iCloud) by default
defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false

# Disable Resume system-wide
defaults write NSGlobalDomain NSQuitAlwaysKeepsWindows -bool false

# Disable smart quotes as they’re annoying when typing code
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false

# Disable smart dashes as they're annoying when typing code
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
success "Defaults set"

step "Switching remote to ssh"
# Switch the dotfiles remote from HTTPS to SSH now that 1Password is installed
dotfiles_remote="$(git -C "$HOME/.dotfiles" remote get-url origin)"
if [[ "$dotfiles_remote" == https://github.com/* ]]; then
  git -C "$HOME/.dotfiles" remote set-url origin "git@github.com:${dotfiles_remote#https://github.com/}"
fi
success "All done."
