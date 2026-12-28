set quiet

BOLD := `printf "\033[1m"`
RED := `printf "\033[31m"`
RESET := `printf "\033[0m"`

[private]
default:
    just --list

# Install dependencies and link the dotfiles
[group('setup')]
install: stow githooks shell terminal nvim claude # the pre-push hook runs lint and test, which need shell, terminal and nvim
    brew install gh
    brew install betterleaks # run by hooks/pre-push and .config/git/hooks/pre-push
    brew install shellcheck # run by `just lint`
    brew install bats-core # runs `just test` and `just health`
    brew install lazygit # opened by prefix g g and prefix g l in .tmux.conf
    brew install git-delta # diff renderer for .config/lazygit
    [ -x ~/.local/share/nvim/mason/bin/stylua ] || nvim --headless -c 'MasonInstall stylua' -c qa # install stylua for `just lint`; otherwise it is missing until Neovim is first opened

# Install stow and link the dotfiles into $HOME
[group('setup')]
stow:
    brew install stow
    stow -R --no-folding --target ~ . # link file by file, so files that programs create in $HOME stay out of the repo

# Install the zsh prompt and plugins, and the tools .zshrc aliases
[group('setup')]
[private]
shell:
    brew install starship zoxide zsh-autosuggestions zsh-syntax-highlighting
    brew install fzf # sourced by .zshrc; also used by the tmux pickers and the zsh functions
    brew install fzf-tab # sourced by .zshrc; Tab completion through fzf
    brew install eza # aliased to ls, ll, and llt
    brew install cloc # wrapped by the cloc function

# Install Ghostty, the Nerd Font, and tmux
[group('setup')]
[private]
terminal:
    brew install --cask ghostty # configured by .config/ghostty/config
    brew install --cask font-hack-nerd-font # set in .config/ghostty/config; draws the icons in Neovim and eza
    brew install tmux

# Install Claude Code
[group('setup')]
[private]
claude: jq
    curl -fsSL https://claude.ai/install.sh | bash # installs to ~/.local/bin, which .zprofile puts on PATH

# Install jq
[group('setup')]
[private]
jq:
    brew install jq # runs .claude/statusline.jq; also used by conform.lua

# Install Git hooks
[group('setup')]
[private]
githooks:
    git config core.hooksPath hooks

# Install Neovim and its external dependencies
[group('setup')]
[private]
nvim: go jq
    brew install neovim
    brew install tree-sitter-cli # builds the parsers nvim-treesitter installs
    brew install ripgrep # Telescope file search and live grep
    brew install node # Mason installs prettier, sql-formatter and two language servers with npm
    brew install openjdk # runs jdtls, which Mason installs

# Install Go
[group('setup')]
[private]
go:
    brew install go # Mason builds gopls and goimports with it

# Run tests
[group('dev')]
test:
    echo "{{RED}}{{BOLD}}Running tests...{{RESET}}"
    bats --pretty --timing --print-output-on-failure test

# Check this machine's setup
[group('dev')]
health:
    echo "{{RED}}{{BOLD}}Checking this machine...{{RESET}}"
    bats --pretty --timing --print-output-on-failure health

# Update packages, plugins and tools, then check this machine
[group('setup')]
update:
    echo "{{RED}}{{BOLD}}Updating packages, plugins and tools...{{RESET}}"
    brew upgrade --yes
    nvim --headless -c PackUpdate -c qa
    echo # nvim's output ends without a newline
    nvim --headless -c "lua require('nvim-treesitter').update():wait()" -c qa # the PackChanged hook's :TSUpdate is async, so qa above cuts it off
    echo
    nvim --headless -c MasonToolsUpdateSync -c qa
    echo
    just health

# Download the latest Kickstart init.lua, then restore the personal edits
[group('dev')]
kickstart:
    echo "{{RED}}{{BOLD}}Downloading Kickstart...{{RESET}}"
    curl -fsSL https://raw.githubusercontent.com/nvim-lua/kickstart.nvim/master/init.lua -o .config/nvim/init.lua
    git checkout -p .config/nvim/init.lua # y restores a personal edit, n keeps the Kickstart change

# Lint shell scripts and Lua
[group('dev')]
lint:
    echo "{{RED}}{{BOLD}}Linting shell scripts and Lua...{{RESET}}"
    git ls-files '*.sh' '*.bash' '*.bats' '*hooks/*' '.local/bin/*' | xargs shellcheck # every tracked shell script
    printf '%s\n' .zshrc .zprofile .config/tmux/* | xargs -n1 zsh -n
    ~/.local/share/nvim/mason/bin/stylua --check .config/nvim # Mason's copy; stylua is not on PATH
    ~/.local/share/nvim/mason/bin/stylua --check scripts
