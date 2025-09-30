#!/usr/bin/env bash

# Capitalizes the first letter of a given string.
capitalize() {
    local str="${1:?Error: No string provided to capitalize function}"
    printf "%s" "${str^}"
}

# Converts a kebab-case string into a Title Case string.
# Replaces hyphens with spaces and capitalizes the first letter of each word.
# Usage: title_case "kebab-case-string"
title_case() {
    local str="${1:?Error: No string provided to title_case function}"
    local result=""
    local str_with_spaces="${str//-/ }"

    # Loop over each word in the string and capitalize the first letter
    for word in ${str_with_spaces}; do
        result+="${word^} "
    done

    printf "%s" "${result% }"
}

# Reads the current branch name and suggests standardized string, suitable for pull request title
# It handles two branch naming conventions:
#
# Convention 1 (with ticket ID):
#   Branch:   bugfix/ABC-101/fix-example-bug
#   Output:   bugfix [ABC-101]: Fix Example Bug
#
# Convention 2 (without ticket ID):
#   Branch:   bugfix/fix-example-bug
#   Output:   bugfix: Fix Example Bug
main() {
    set -eo pipefail

    local current_branch
    # Get the current git branch name, redirecting errors to /dev/null.
    current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)

    if [[ -z ${current_branch} ]]; then
        printf "Error: Could not determine git branch. Are you in a git repository?\n" >&2
        return 1
    fi

    # Split the branch name into an array using '/' as the delimiter.
    IFS='/' read -r -a parts <<<"${current_branch}"

    local type_part ticket_part description_part description_kebab

    # Handle singular branch names like "main" or "fix-the-bug"
    if [[ "${#parts[@]}" -eq 1 ]]; then
        description_part=$(title_case "${parts[0]}")
        printf "%s\n" "${description_part}"
        return
    fi

    # The first part is always the type (e.g., "feature", "bugfix").
    type_part=$(capitalize "${parts[0]}")

    # Regex to identify a ticket ID, e.g., ABC-123.
    # Looks for 2+ uppercase letters, a hyphen, and 1+ digits.
    local ticket_regex='^[A-Z]{2,}-[0-9]+$'

    local description_parts

    # Check if the second part of the branch name matches the ticket ID format.
    if [[ "${#parts[@]}" -gt 1 && "${parts[1]}" =~ ${ticket_regex} ]]; then
        # Convention 1: Branch name includes a ticket ID
        ticket_part="[${parts[1]}]"

        # Slice the array from the third element onwards
        description_parts=("${parts[@]:2}")

        # Rejoin the parts with a hyphen
        description_kebab=$(printf '%s-' "${description_parts[@]}")
        description_kebab="${description_kebab%-}" # Remove trailing hyphen
        description_part=$(title_case "${description_kebab}")

        printf "%s %s: %s\n" "${type_part}" "${ticket_part}" "${description_part}"
        return
    fi

    # Convention 2: Branch name does not have a ticket ID
    # The description starts from the second element
    local description_parts=("${parts[@]:1}")

    # Rejoin the parts with a hyphen
    description_kebab=$(printf '%s-' "${description_parts[@]}")
    description_kebab="${description_kebab%-}" # Remove trailing hyphen
    description_part=$(title_case "${description_kebab}")

    printf "%s: %s\n" "${type_part}" "${description_part}"
}

main "$@"
