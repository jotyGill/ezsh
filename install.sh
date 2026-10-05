#!/bin/bash

# Flags to determine if the arguments were passed
cp_hist_flag=false
noninteractive_flag=false

usage() {
    echo "Usage: ./install.sh [-c|--cp-hist] [-n|--non-interactive]"
    echo "  -c, --cp-hist          copy ~/.bash_history into ~/.zsh_history (only use this the first time)"
    echo "  -n, --non-interactive  don't change the default shell or run omz update at the end"
    echo "  -h, --help             show this help"
}

# Loop through all arguments
for arg in "$@"
do
    case $arg in
        --cp-hist|-c)
            cp_hist_flag=true
            ;;
        --non-interactive|-n)
            noninteractive_flag=true
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo -e "Unknown option: $arg\n" >&2
            usage >&2
            exit 1
            ;;
    esac
done

# Run from the script's directory so the config files below are found regardless of where install.sh is invoked from
# (keep the absolute path; the working directory changes when existing plugins are updated below)
ezsh_dir="$(cd "$(dirname "$0")" && pwd)" || { echo -e "ERROR: cannot cd to the ezsh directory. Aborting.\n"; exit 1; }
cd "$ezsh_dir"

if [ "$(id -u)" = 0 ]; then
    echo -e "NOTE: running as root, the setup will be installed for the root user\n"
fi

# Check required commands and tell the user exactly how to install any that are missing
missing=()
for cmd in zsh git wget curl tar; do
    command -v "$cmd" &> /dev/null || missing+=("$cmd")
done
if [ ${#missing[@]} -gt 0 ]; then
    echo -e "Missing required commands: ${missing[*]}\n"
    if command -v apt &> /dev/null; then pm_cmd="apt install -y"
    elif command -v pacman &> /dev/null; then pm_cmd="pacman -S"
    elif command -v dnf &> /dev/null; then pm_cmd="dnf install -y"
    elif command -v yum &> /dev/null; then pm_cmd="yum install -y"
    elif command -v brew &> /dev/null; then pm_cmd="brew install"
    elif command -v pkg &> /dev/null; then pm_cmd="pkg install"
    else pm_cmd=""
    fi
    if [ -n "$pm_cmd" ]; then
        sudo_prefix="sudo "
        if [ "$(id -u)" = 0 ] || [ "${pm_cmd%% *}" = "brew" ]; then sudo_prefix=""; fi
        echo -e "Install them with: ${sudo_prefix}${pm_cmd} ${missing[*]}\nThen re-run this script.\n"
    else
        echo -e "Please install: ${missing[*]} using your system's package manager, then re-run this script.\n"
    fi
    exit 1
fi
echo -e "zsh, git, wget, curl and tar are already installed\n"

if [ -f "$HOME/.zshrc" ]; then # backup .zshrc; timestamped so same-day re-runs never overwrite an existing backup
    zshrc_backup="$HOME/.zshrc-backup-$(date +"%Y-%m-%d_%H%M%S")"
    mv "$HOME/.zshrc" "$zshrc_backup" || { echo -e "ERROR: failed to back up your current .zshrc. Aborting, nothing else was changed.\n"; exit 1; }
    echo -e "Backed up the current .zshrc to $zshrc_backup\n"
fi

echo -e "The setup will be installed in '~/.config/ezsh'\n"
echo -e "Place your personal zshrc config files under '~/.config/ezsh/zshrc/'\n"
mkdir -p ~/.config/ezsh/zshrc    # PLACE YOUR ZSHRC CONFIGURATIONS OVER THERE

if [ -d ~/.quickzsh ]; then
    echo -e "\n PREVIOUS SETUP FOUND AT '~/.quickzsh'. PLEASE MANUALLY MOVE ANY FILES YOU'D LIKE TO '~/.config/ezsh' \n"
fi

echo -e "Installing oh-my-zsh\n"
if [ -d ~/.config/ezsh/oh-my-zsh ]; then
    echo -e "oh-my-zsh is already installed\n"
    git -C ~/.config/ezsh/oh-my-zsh remote set-url origin https://github.com/ohmyzsh/ohmyzsh.git
elif [ -d ~/.oh-my-zsh ]; then
    echo -e "oh-my-zsh is already installed at '~/.oh-my-zsh'. Moving it to '~/.config/ezsh/oh-my-zsh'"
    export ZSH="$HOME/.config/ezsh/oh-my-zsh"
    mv ~/.oh-my-zsh ~/.config/ezsh/oh-my-zsh
    git -C ~/.config/ezsh/oh-my-zsh remote set-url origin https://github.com/ohmyzsh/ohmyzsh.git
else
    git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git ~/.config/ezsh/oh-my-zsh
fi

sleep 1
if [ ! -f "$HOME/.config/ezsh/oh-my-zsh/oh-my-zsh.sh" ]; then    # .zshrc sources this file; abort instead of copying it and leaving a broken shell
    echo -e "ERROR: oh-my-zsh did not install correctly. Aborting; any previous .zshrc is preserved as ~/.zshrc-backup-*\n"
    exit 1
fi

cp -f .zshrc ~/
cp -f ezshrc.zsh ~/.config/ezsh/
cp -f p10k.zsh ~/.config/ezsh/

mkdir -p ~/.cache/zsh/                # this will be used to store .zcompdump zsh completion cache files which normally clutter $HOME
mkdir -p ~/.fonts                     # Create .fonts if doesn't exist

if [ -f ~/.zcompdump ]; then
    mv ~/.zcompdump* ~/.cache/zsh/
fi

if [ -d ~/.config/ezsh/oh-my-zsh/plugins/zsh-autosuggestions ]; then
    cd ~/.config/ezsh/oh-my-zsh/plugins/zsh-autosuggestions && git pull
else
    git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions ~/.config/ezsh/oh-my-zsh/plugins/zsh-autosuggestions
fi

if [ -d ~/.config/ezsh/oh-my-zsh/custom/plugins/zsh-syntax-highlighting ]; then
    cd ~/.config/ezsh/oh-my-zsh/custom/plugins/zsh-syntax-highlighting && git pull
else
    git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.config/ezsh/oh-my-zsh/custom/plugins/zsh-syntax-highlighting
fi

if [ -d ~/.config/ezsh/oh-my-zsh/custom/plugins/zsh-history-substring-search ]; then
    cd ~/.config/ezsh/oh-my-zsh/custom/plugins/zsh-history-substring-search && git pull
else
    git clone --depth=1 https://github.com/zsh-users/zsh-history-substring-search ~/.config/ezsh/oh-my-zsh/custom/plugins/zsh-history-substring-search
fi


# INSTALL FONTS

echo -e "Installing Nerd Fonts version of Hack, Roboto Mono, DejaVu Sans Mono\n"

wget -q --show-progress -N https://github.com/ryanoasis/nerd-fonts/raw/master/patched-fonts/Hack/HackNerdFont-Regular.ttf -P ~/.fonts/
wget -q --show-progress -N https://github.com/ryanoasis/nerd-fonts/raw/master/patched-fonts/RobotoMono/RobotoMonoNerdFont-Regular.ttf -P ~/.fonts/
wget -q --show-progress -N https://github.com/ryanoasis/nerd-fonts/raw/master/patched-fonts/DejaVuSansMono/DejaVuSansMNerdFont-Regular.ttf -P ~/.fonts/

fc-cache -fv ~/.fonts

if [ -d ~/.config/ezsh/oh-my-zsh/custom/themes/powerlevel10k ]; then
    cd ~/.config/ezsh/oh-my-zsh/custom/themes/powerlevel10k && git pull
else
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git ~/.config/ezsh/oh-my-zsh/custom/themes/powerlevel10k
fi

if [ -d ~/.config/ezsh/fzf ]; then
    cd ~/.config/ezsh/fzf && git pull
    ~/.config/ezsh/fzf/install --all --key-bindings --completion --no-update-rc
else
    git clone --depth 1 https://github.com/junegunn/fzf.git ~/.config/ezsh/fzf
    ~/.config/ezsh/fzf/install --all --key-bindings --completion --no-update-rc
fi

if [ -d ~/.config/ezsh/oh-my-zsh/custom/plugins/k ]; then
    cd ~/.config/ezsh/oh-my-zsh/custom/plugins/k && git pull
else
    git clone --depth 1 https://github.com/supercrabtree/k ~/.config/ezsh/oh-my-zsh/custom/plugins/k
fi

if [ -d ~/.config/ezsh/oh-my-zsh/custom/plugins/fzf-tab ]; then
    cd ~/.config/ezsh/oh-my-zsh/custom/plugins/fzf-tab && git pull
else
    git clone --depth 1 https://github.com/Aloxaf/fzf-tab ~/.config/ezsh/oh-my-zsh/custom/plugins/fzf-tab
fi

if [ -d ~/.config/ezsh/marker ]; then
    cd ~/.config/ezsh/marker && git pull
else
    git clone --depth 1 https://github.com/jotyGill/marker ~/.config/ezsh/marker
fi

if ~/.config/ezsh/marker/install.py; then
    echo -e "Installed Marker\n"
else
    echo -e "Marker Installation Had Issues\n"
fi

# if git clone --depth 1 https://github.com/todotxt/todo.txt-cli.git ~/.config/ezsh/todo; then :
# else
#     cd ~/.config/ezsh/todo && git fetch --all && git reset --hard origin/master
# fi
# mkdir ~/.config/ezsh/todo/bin ; cp -f ~/.config/ezsh/todo/todo.sh ~/.config/ezsh/todo/bin/todo.sh # cp todo.sh to ./bin so only it is included in $PATH
# #touch ~/.todo/config     # needs it, otherwise spits error , yeah a bug in todo
# ln -s ~/.config/ezsh/todo ~/.todo
if [ ! -e ~/.config/ezsh/bin/todo.sh ]; then    # -e follows symlinks, so a dangling link is also treated as not installed
    echo -e "Installing todo.sh in ~/.config/ezsh/todo\n"
    mkdir -p ~/.config/ezsh/bin
    mkdir -p ~/.config/ezsh/todo
    if wget -q --show-progress "https://github.com/todotxt/todo.txt-cli/releases/download/v2.12.0/todo.txt_cli-2.12.0.tar.gz" -P ~/.config/ezsh/ && tar xvf ~/.config/ezsh/todo.txt_cli-2.12.0.tar.gz -C ~/.config/ezsh/todo --strip 1; then
        rm -f ~/.config/ezsh/todo.txt_cli-2.12.0.tar.gz
        ln -s -f ~/.config/ezsh/todo/todo.sh ~/.config/ezsh/bin/todo.sh     # so only .../bin is included in $PATH
        ln -s -f ~/.config/ezsh/todo/todo.cfg ~/.todo.cfg     # it expects it there or ~/todo.cfg or ~/.todo/config
    else
        echo -e "todo.sh download or extraction failed, not creating symlinks\n"
    fi
else
    echo -e "todo.sh is already installed in ~/.config/ezsh/bin/\n"
fi
if [ "$cp_hist_flag" = true ]; then
    echo -e "\nCopying bash_history to zsh_history\n"
    py_bin=""
    command -v python3 &> /dev/null && py_bin=python3
    if [ -z "$py_bin" ] && command -v python &> /dev/null; then py_bin=python; fi
    if [ -n "$py_bin" ] && [ -f "$HOME/.bash_history" ]; then
        # Convert bash history and place it BEFORE the existing zsh history, with
        # timestamps ending just before the oldest existing zsh entry
        first_zsh_ts=$(sed -n '1s/^: \([0-9]\{1,\}\):.*/\1/p' "$HOME/.zsh_history" 2>/dev/null)
        [ -z "$first_zsh_ts" ] && first_zsh_ts=$(date +%s)
        zsh_hist_tmp=$(mktemp)
        if "$py_bin" "$ezsh_dir/bash-to-zsh-hist.py" "$first_zsh_ts" < "$HOME/.bash_history" > "$zsh_hist_tmp"; then
            if [ -f "$HOME/.zsh_history" ]; then
                cat "$HOME/.zsh_history" >> "$zsh_hist_tmp"
            fi
            mv "$zsh_hist_tmp" "$HOME/.zsh_history"
            echo -e "Copied bash history into ~/.zsh_history, with bash entries first\n"
        else
            echo -e "ERROR: bash to zsh history conversion failed\n"
            rm -f "$zsh_hist_tmp"
        fi
    elif [ -z "$py_bin" ]; then
        echo -e "Python is not installed, can't copy bash_history to zsh_history\n"
    else
        echo -e "~/.bash_history not found, nothing to copy\n"
    fi
else
    echo -e "\nNot copying bash_history to zsh_history, as --cp-hist or -c is not supplied\n"
fi

zsh_bin="$(command -v zsh)"
if [ "$noninteractive_flag" = true ]; then
    echo -e "Installation complete, exit terminal and enter a new zsh session\n"
    echo -e "Make sure to change zsh to default shell by running: chsh -s $zsh_bin"
    echo -e "In a new zsh session manually run: build-fzf-tab-module"
else
    # source ~/.zshrc
    echo -e "\nSudo access is needed to change default shell\n"

    if chsh -s "$zsh_bin"; then
        "$zsh_bin" -i -c 'omz update' || echo -e "\nNOTE: 'omz update' did not succeed (network issue?), you can run it again later\n"
        echo -e "Installation complete, exit terminal and enter a new zsh session"
        echo -e "In a new zsh session manually run: build-fzf-tab-module"
    else
        echo -e "ERROR: could not change the default shell. Run this manually, then start a new zsh session:\n sudo chsh -s $zsh_bin\n"
    fi
fi
exit
