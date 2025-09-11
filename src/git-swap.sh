#!/usr/bin/env bash

git_get_current_branch() {
    git rev-parse --abbrev-ref HEAD || echo -n ''
}

memory_get_memorized_branch() {
    git config --get "${GIT_CONFIG_STORAGE_KEY}" || echo -n ''
}

memory_save_branch() {
    git config "${GIT_CONFIG_STORAGE_KEY}" "${1:?}"
}

memory_remove_memorized_branch() {
    git config --unset "${GIT_CONFIG_STORAGE_KEY}"
}

git_checkout_and_memorize() {
    local target_branch="${1:?Target branch is required}"
    local remember_branch="${2:?Branch to be remembered is required}"

    printf "Branch swap '%s' -> '%s'\n" "${remember_branch}" "${target_branch}"

    if git checkout "${target_branch}"; then
        # If checkout was successful update memory
        if memory_save_branch "${remember_branch}"; then
            return
        fi

        printf "Error occurred while memorizing branch '%s'\n" "${remember_branch}"
    fi

    return 1
}

do_switch_to_branch_from_memory() {
    local target_branch
    target_branch="$(memory_get_memorized_branch)"

    if [[ -z ${target_branch} ]]; then
        printf "> Error: There is no previous branch in memory\n"
        return 1
    fi

    printf "Last branch retrieved from memory: %s\n" "${target_branch}"

    local remember_branch
    remember_branch="$(git_get_current_branch)"

    if [[ -z ${remember_branch} ]]; then
        printf "Unexpected error occurred while retrieving remember_branch\n"
        return 1
    fi

    # Check that previously memorized and current branch are not same
    if [[ ${remember_branch} == "${target_branch}" ]]; then
        printf "Current '%s' and last memorized '%s' branch are the same\n" "${remember_branch}" "${target_branch}"
        return 1
    fi

    git_checkout_and_memorize "${target_branch}" "${remember_branch}" || return 1
}

view_target_branch() {
    local target_branch
    target_branch="$(memory_get_memorized_branch)"

    if [[ -z ${target_branch} ]]; then
        printf "Error: No previous branch\n"
        return 1
    fi

    printf "%s\n" "${target_branch}"
    return 0
}

main() {
    # If not .git repo, error will be shown and script will exit with error code 1
    if ! git rev-parse --is-inside-work-tree >>/dev/null; then
        return 1
    fi

    GIT_CONFIG_STORAGE_KEY="${XZ_GIT_SWAP_BRANCH_KEY:-com.n0rthernl1ghts.branch_swap.last}"
    export GIT_CONFIG_STORAGE_KEY

    local target_branch="${1:-}"

    if [[ ${target_branch} == "--view" ]]; then
        view_target_branch
        return
    fi

    if [[ ${target_branch} == "--reset" ]]; then
        printf "Resetting memory...\n"
        memory_remove_memorized_branch
        return
    fi

    local remember_branch
    remember_branch="$(git_get_current_branch)"

    if [[ ${remember_branch} == "${target_branch}" ]]; then
        echo "Error: Target and current branch cannot be the same"
        return 1
    fi

    # If target branch is not defined, we want to check if we have branch in the memory
    if [[ -z ${target_branch} ]]; then
        printf "Switching to memorized branch...\n"
        do_switch_to_branch_from_memory
        return
    fi

    git_checkout_and_memorize "${target_branch}" "${remember_branch}" && return 0

    printf "Unknown error occurred\n"
    return 1
}

main "$@"
