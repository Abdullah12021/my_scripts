#!/bin/bash

# ==============================================================================
# Script Name: gitcheck.sh
# Description: Recursively scans a directory to find Git repositories that have
#              unpushed local commits, untracked changes, or missing remotes.
# Usage:       ./gitcheck.sh [/path/to/target/directory]
# ==============================================================================

# Target directory defaults to current directory if not provided
TARGET_DIR="${1:-.}"

echo "Scanning for unsaved and unpushed Git work in: $(realpath "$TARGET_DIR")"
echo "--------------------------------------------------------"

# Find all directories containing a .git folder
find "$TARGET_DIR" -type d -name ".git" | while read -r gitdir; do
    # Get the actual repository folder path
    repo_dir=$(dirname "$gitdir")

    # Enter the repository folder safely
    cd "$repo_dir" || continue

    # Check if an upstream remote tracking branch exists to compare against
    if git rev-parse --verify @{u} >/dev/null 2>&1; then
        # Count commits that exist locally but not on the remote tracking branch
        unpushed_count=$(git rev-list --count @{u}..HEAD 2>/dev/null)

        if [ "$unpushed_count" -gt 0 ]; then
            echo "UNPUSHED COMMITS ($unpushed_count): $repo_dir"
        fi
    else
        # Fallback: Flag local repositories that have no remote tracking branch set up
        if git rev-parse --verify HEAD >/dev/null 2>&1; then
            echo "NO REMOTE TRACKING BRANCH SET UP: $repo_dir"
        fi
    fi

    # Check for local uncommitted changes (staged, unstaged, or untracked files)
    if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
        echo "UNCOMMITTED CHANGES: $repo_dir"
    fi

    # Return back to original folder to continue the loop safely
    cd - > /dev/null || exit
done

echo "--------------------------------------------------------"
echo "Scan complete!"
