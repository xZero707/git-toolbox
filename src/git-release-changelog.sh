#!/usr/bin/env bash

set -e

# Compare current branch with the target branch (default: master)
main() {
    # If not .git repo, error will be shown and script will exit with error code 1
    if ! git rev-parse --is-inside-work-tree >>/dev/null; then
        exit 1
    fi

    local against_branch="${1:-master}"
    local current_branch

    current_branch="$(git rev-parse --abbrev-ref HEAD)"

    if [ -z "${current_branch}" ]; then
        printf "Error: Unable to determine the current branch.\n"
        return 1
    fi

    if [[ ${current_branch} == "${against_branch}" ]]; then
        printf "Error: Nothing to compare. Target and the source cannot be the same\n"
        return 1
    fi

    printf "Comparing %s <- %s\n" "${against_branch}" "${current_branch}"
    sleep 0.5

    # git log master..development --oneline
    git log --graph --pretty=oneline --abbrev-commit --first-parent "${against_branch}..${current_branch}"
}

main "$@"
