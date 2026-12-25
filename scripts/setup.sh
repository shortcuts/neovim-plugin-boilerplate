#!/usr/bin/env bash

set -euo pipefail

USAGE="\033[0;37m[INFO] - usage: USERNAME=my-github-username PLUGIN_NAME=my-awesome-plugin REPOSITORY_NAME=my-awesome-plugin.nvim make setup\n\033[0m"

USERNAME=${USERNAME:-}
REPOSITORY_NAME=${REPOSITORY_NAME:-}
PLUGIN_NAME=${PLUGIN_NAME:-}

fail() {
    echo -e "\033[1;31m[ERROR] - $1\033[0m" >&2
    exit 1
}

echo -e "$USAGE"

[[ -d lua/your-plugin-name ]] || fail "lua/your-plugin-name not found, the setup has already been run."

if [[ -z "$USERNAME" ]]; then
    echo -e "\t> No USERNAME provided, what's your GitHub/GitLab username?"
    read -r USERNAME
fi

if [[ -z "$REPOSITORY_NAME" ]]; then
    REPOSITORY_NAME=$(basename -s .git "$(git config --get remote.origin.url || pwd)")

    read -rp $'\t> No REPOSITORY_NAME provided, is \033[1;32m'"$REPOSITORY_NAME"$'\033[0m good? [Y/n]\n' yn
    case $yn in
        [Yy]* | "") ;;
        [Nn]*)
            echo -e "\t> Enter your repository name"
            read -r REPOSITORY_NAME
            ;;
        *) fail "expected y or n, got '$yn'." ;;
    esac
fi

if [[ -z "$PLUGIN_NAME" ]]; then
    PLUGIN_NAME=${REPOSITORY_NAME%.nvim}
    read -rp $'\t> No PLUGIN_NAME provided, defaulting to \033[1;32m'"$PLUGIN_NAME"$'\033[0m, continue? [Y/n]\n' yn
    case $yn in
        [Yy]* | "") ;;
        [Nn]*)
            echo -e "\t> Enter your plugin name"
            read -r PLUGIN_NAME
            ;;
        *) fail "expected y or n, got '$yn'." ;;
    esac
fi

# the names end up in file paths, Lua identifiers and a user command, which don't accept other characters.
[[ "$USERNAME" =~ ^[A-Za-z0-9_-]+$ ]] || fail "invalid USERNAME '$USERNAME'."
[[ "$REPOSITORY_NAME" =~ ^[A-Za-z0-9._-]+$ ]] || fail "invalid REPOSITORY_NAME '$REPOSITORY_NAME'."
[[ "$PLUGIN_NAME" =~ ^[A-Za-z][A-Za-z0-9-]*$ ]] || fail "invalid PLUGIN_NAME '$PLUGIN_NAME', use letters, digits and dashes, starting with a letter."

echo -e "Username:    \033[1;32m$USERNAME\033[0m\nRepository:  \033[1;32m$REPOSITORY_NAME\033[0m\nPlugin:      \033[1;32m$PLUGIN_NAME\033[0m\n\n\tRenaming placeholder files..."

rm -rf doc CHANGELOG.md FUNDING.yml site .github/workflows/pages.yml
mv plugin/your-plugin-name.lua "plugin/$PLUGIN_NAME.lua"
mv lua/your-plugin-name "lua/$PLUGIN_NAME"
mv README_TEMPLATE.md README.md
mv .github/CODEOWNERS_TEMPLATE .github/CODEOWNERS
mv .github/ISSUE_TEMPLATE/Bug_report_template.yml .github/ISSUE_TEMPLATE/Bug_report.yml

echo -e "\tReplacing placeholder names..."

PASCAL_CASE_PLUGIN_NAME=$(echo "$PLUGIN_NAME" | perl -pe 's/(^|-)./uc($&)/ge;s/-//g')

export USERNAME REPOSITORY_NAME PLUGIN_NAME PASCAL_CASE_PLUGIN_NAME

# `perl -i` behaves the same on macOS and Linux, `sed -i` does not.
find README.md .github plugin tests lua -type f -exec perl -pi -e '
    s/YourPluginName/$ENV{PASCAL_CASE_PLUGIN_NAME}/g;
    s/your-plugin-name/$ENV{PLUGIN_NAME}/g;
    s/YOUR_GITHUB_USERNAME/$ENV{USERNAME}/g;
    s/YOUR_REPOSITORY_NAME/$ENV{REPOSITORY_NAME}/g;
' {} +

# the length of the plugin name changes where lines wrap, which the CI checks.
if command -v stylua >/dev/null; then
    stylua . -g '*.lua' -g '!deps/'
else
    echo -e "\tstylua not found, run \`make lint\` before you push."
fi

echo -e "\n\033[1;32mOK.\033[0m"

echo -e "\tFetching dependencies (tests and documentation generator)..."

make deps

echo -e "\n\033[1;32mOK.\033[0m"

echo -e "\tGenerating docs..."

make documentation

echo -e "\n\033[1;32mOK.\033[0m"

echo -e "\tRunning tests..."

make test

echo -e "\n\033[1;32mOK.\033[0m"
