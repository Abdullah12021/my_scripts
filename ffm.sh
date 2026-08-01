#!/usr/bin/env bash

# Config file location
CONFIG_FILE="$HOME/.config/fastfetch/manager_config"

# Check if gum is installed
if ! command -v gum &> /dev/null; then
    echo "Error: 'gum' is not installed. Please install it first."
    exit 1
fi

# Load existing config if available
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

# Prompt user for the assets directory if not configured or if it doesn't exist
if [ -z "$ASSETS_DIR" ] || [ ! -d "$ASSETS_DIR" ]; then
    echo "Assets directory is not configured or path is invalid."
    default_suggest="$HOME/.config/fastfetch/assets"

    while true; do
        ASSETS_DIR=$(gum input --value "$default_suggest" --placeholder "Enter your Fastfetch assets directory path...")
        if [ -z "$ASSETS_DIR" ]; then
            echo "Error: Fastfetch assets directory is required."
            exit 1
        fi
        ASSETS_DIR="${ASSETS_DIR/#\~/$HOME}"

        if [ ! -d "$ASSETS_DIR" ]; then
            if gum confirm "Directory '$ASSETS_DIR' does not exist. Create it?"; then
                mkdir -p "$ASSETS_DIR"
                break
            fi
        else
            break
        fi
    done

    mkdir -p "$(dirname "$CONFIG_FILE")"
    cat <<EOF > "$CONFIG_FILE"
ASSETS_DIR="$ASSETS_DIR"
DEFAULT_URL="$DEFAULT_URL"
EOF
fi

SYMLINK_PATH="$ASSETS_DIR/current_logo"

# ─────────────────────────────────────────────
# Change active logo
# ─────────────────────────────────────────────
change_logo() {
    files=$(find "$ASSETS_DIR" -maxdepth 1 -type f \( -name "*.gif" -o -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" -o -name "*.webp" \) -printf "%f\n" | sort)

    if [ -z "$files" ]; then
        echo "No image/gif files found in $ASSETS_DIR"
        return 1
    fi

    selected=$(echo "$files" | gum filter --placeholder "Select an image/gif for fastfetch...")

    if [ -n "$selected" ]; then
        ln -sf "$ASSETS_DIR/$selected" "$SYMLINK_PATH"
        echo "Successfully updated logo to: $selected"
        source ~/.bashrc 2>/dev/null || true

        if command -v fastfetch &> /dev/null; then
            if command -v kitten &> /dev/null; then
                kitten icat -n --place 24x24@4x4 --scale-up --align left "$SYMLINK_PATH" | fastfetch --logo-width 26 --raw -
            else
                fastfetch
            fi
        fi
    else
        echo "Cancelled logo change."
    fi
}

# ─────────────────────────────────────────────
# Download logos from URL
# ─────────────────────────────────────────────
download_logo() {
    clear
    url=""

    # Prompt to choose between default URL or entering a new one
    choice=$(gum choose "Use Default URL" "Enter New URL" "Back" --header "Choose download option:")

    if [ "$choice" = "Back" ] || [ -z "$choice" ]; then
        return 0
    elif [ "$choice" = "Use Default URL" ]; then
        if [ -z "$DEFAULT_URL" ]; then
            clear
            echo "No default URL is saved yet. Please enter a new URL first."
            echo ""
            choice="Enter New URL"
        else
            url="$DEFAULT_URL"
        fi
    fi

    if [ "$choice" = "Enter New URL" ]; then
        echo "Tip: Use full Pinterest URLs (pinterest.com/...) not short links (pin.it/...)"
        echo ""
        url=$(gum input --placeholder "Paste Pinterest board or pin URL...")

        if [ -z "$url" ]; then
            echo "Cancelled."
            return 0
        fi

        # Save this URL as the default for next sessions
        DEFAULT_URL="$url"
        mkdir -p "$(dirname "$CONFIG_FILE")"
        cat <<EOF > "$CONFIG_FILE"
ASSETS_DIR="$ASSETS_DIR"
DEFAULT_URL="$DEFAULT_URL"
EOF
        echo "Default URL updated."
        sleep 1
    fi

    if ! command -v gallery-dl &> /dev/null; then
        echo "Error: 'gallery-dl' is not installed. Install it with: pip install gallery-dl"
        return 1
    fi

    # Permanent SQLite database archive
    ARCHIVE_FILE="$HOME/.config/fastfetch/gdl_archive.db"
    if [ ! -f "$ARCHIVE_FILE" ]; then
        mkdir -p "$(dirname "$ARCHIVE_FILE")"
        if command -v sqlite3 &> /dev/null; then
            sqlite3 "$ARCHIVE_FILE" "CREATE TABLE archive (entry TEXT PRIMARY KEY) WITHOUT ROWID; CREATE TABLE saved_names (filename TEXT PRIMARY KEY, entry TEXT);" 2>/dev/null
        fi
    else
        # Ensure saved_names table exists
        if command -v sqlite3 &> /dev/null; then
            sqlite3 "$ARCHIVE_FILE" "CREATE TABLE IF NOT EXISTS saved_names (filename TEXT PRIMARY KEY, entry TEXT);" 2>/dev/null
        fi
    fi

    # --- AUTO-CLEANUP DELETED FILES FROM ARCHIVE ---
    # Check if files saved in the past have been deleted from the assets directory.
    # If they were deleted, we remove their IDs from the database so they can download again.
    if [ -f "$ARCHIVE_FILE" ] && command -v sqlite3 &> /dev/null; then
        echo "Syncing database with deleted assets..."
        # Query all tracked filenames and their corresponding archive keys
        mapfile -t saved_mappings < <(sqlite3 "$ARCHIVE_FILE" "SELECT filename, entry FROM saved_names;" 2>/dev/null)
        
        for mapping in "${saved_mappings[@]}"; do
            # Split by | separator
            filename="${mapping%%|*}"
            entry="${mapping#*|}"
            
            if [ -n "$filename" ] && [ ! -f "$ASSETS_DIR/$filename" ]; then
                echo "  Detected deleted asset '$filename'. Removing from download archive..."
                sqlite3 "$ARCHIVE_FILE" "DELETE FROM archive WHERE entry = '$entry';" 2>/dev/null
                sqlite3 "$ARCHIVE_FILE" "DELETE FROM saved_names WHERE filename = '$filename';" 2>/dev/null
            fi
        done
    fi

    # --- INSTANT DEDUPLICATION FOR SINGLE PINS ---
    # gallery-dl bypasses archive check for single direct pin URLs.
    if [[ "$url" =~ /pin/([0-9]+) ]]; then
        pin_id="${BASH_REMATCH[1]}"
        if [ -f "$ARCHIVE_FILE" ] && command -v sqlite3 &> /dev/null; then
            exists=$(sqlite3 "$ARCHIVE_FILE" "SELECT 1 FROM archive WHERE entry = 'pinterest$pin_id' OR entry LIKE '%_$pin_id';" 2>/dev/null)
            if [ "$exists" = "1" ]; then
                clear
                echo "This pin ($pin_id) was already downloaded & processed. Skipping download!"
                sleep 2
                return 0
            fi
        fi
    fi

    # Temporary staging files for this session
    tmp_dir="/tmp/ffm_download"
    rm -rf "$tmp_dir"
    mkdir -p "$tmp_dir"

    clear
    echo "Downloading images from: $url"
    echo "Please wait..."
    echo ""

    # Let gallery-dl write directly to our archive file.
    # This guarantees that gallery-dl handles all extraction types (boards/pins/etc.) natively.
    gallery-dl --download-archive "$ARCHIVE_FILE" -d "$tmp_dir" "$url"
    exit_code=$?

    if [ $exit_code -ne 0 ]; then
        echo "gallery-dl failed (exit $exit_code)."
        rm -rf "$tmp_dir"
        return 1
    fi

    # Find all downloaded image files
    mapfile -t files < <(find "$tmp_dir" -type f \( -name "*.gif" -o -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" -o -name "*.webp" \) | sort)

    if [ ${#files[@]} -eq 0 ]; then
        clear
        echo "No new images to process (all files from this board/pin are already processed)."
        rm -rf "$tmp_dir"
        sleep 2
        return 0
    fi

    total=${#files[@]}
    last_saved=""
    i=0
    quit_early=0

    for filepath in "${files[@]}"; do
        i=$((i + 1))
        original_name=$(basename "$filepath")
        ext="${original_name##*.}"

        clear

        # Display image preview in top left with padding
        if command -v kitten &> /dev/null; then
            kitten icat --clear 2>/dev/null
            kitten icat --place 30x18@2x2 --scale-up --align left "$filepath" 2>/dev/null
        fi

        # Move cursor down past image
        printf '\n%.0s' {1..23}

        echo "  [ $i / $total ]    Type name + Enter = save    Enter (blank) = skip    Esc = quit"
        echo "  ============================================================================="
        echo "  Original file: $original_name"
        echo ""

        # Prompt for new name
        new_name=$(gum input --placeholder "Enter new name (without extension)...")
        exit_status=$?

        # Extract extractor name and image ID to construct the exact SQLite archive entry
        relative_path="${filepath#$tmp_dir/}"
        extractor_name="${relative_path%%/*}"
        img_id=$(echo "$original_name" | grep -o -E '[0-9]+')
        
        archive_entry=""
        if [ -n "$extractor_name" ] && [ -n "$img_id" ]; then
            archive_entry="${extractor_name}${img_id}"
        fi

        if [ $exit_status -ne 0 ]; then
            echo "  Quitting..."
            quit_early=1
            break
        elif [ -z "$new_name" ]; then
            echo "  Skipped."
            # Already marked in the archive by gallery-dl during download!
        else
            final_name="${new_name}.${ext}"
            mv "$filepath" "$ASSETS_DIR/$final_name"
            echo "  Saved as: $final_name"
            last_saved="$ASSETS_DIR/$final_name"
            
            # Record mapping of the saved file name to its archive entry ID 
            # so we can track if it is deleted in the future.
            if [ -n "$archive_entry" ] && command -v sqlite3 &> /dev/null; then
                sqlite3 "$ARCHIVE_FILE" "INSERT OR REPLACE INTO saved_names (filename, entry) VALUES ('$final_name', '$archive_entry');" 2>/dev/null || true
            fi
        fi
    done

    # If the user quit early, delete the database entries of all unprocessed remaining files
    if [ $quit_early -eq 1 ] && [ -f "$ARCHIVE_FILE" ] && command -v sqlite3 &> /dev/null; then
        echo "  Reverting database records for unprocessed files..."
        mapfile -t remaining_files < <(find "$tmp_dir" -type f \( -name "*.gif" -o -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" -o -name "*.webp" \) 2>/dev/null)
        for filepath in "${remaining_files[@]}"; do
            rem_name=$(basename "$filepath")
            rem_id=$(echo "$rem_name" | grep -o -E '[0-9]+')
            if [ -n "$rem_id" ]; then
                sqlite3 "$ARCHIVE_FILE" "DELETE FROM archive WHERE entry LIKE '%_$rem_id' OR entry = 'pinterest$rem_id';" 2>/dev/null || true
            fi
        done
    fi

    # Clean up /tmp completely
    rm -rf "$tmp_dir"
    clear

    # If user saved any files, let them choose which one to activate
    if [ -n "$last_saved" ]; then
        all_assets=$(find "$ASSETS_DIR" -maxdepth 1 -type f \( -name "*.gif" -o -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" -o -name "*.webp" \) -printf "%f\n" | sort)
        echo "Which image do you want to set as the active logo?"
        echo ""
        selected=$(echo "$all_assets" | gum filter --placeholder "Select active logo...")

        if [ -n "$selected" ]; then
            ln -sf "$ASSETS_DIR/$selected" "$SYMLINK_PATH"
            echo "Active logo set to: $selected"
            source ~/.bashrc 2>/dev/null || true

            if command -v fastfetch &> /dev/null; then
                if command -v kitten &> /dev/null; then
                    kitten icat -n --place 24x24@4x4 --scale-up --align left "$SYMLINK_PATH" | fastfetch --logo-width 26 --raw -
                else
                    fastfetch
                fi
            fi
        else
            echo "No logo set as active."
        fi
    else
        echo "No new files were added to assets."
    fi
}

# ─────────────────────────────────────────────
# Main Menu
# ─────────────────────────────────────────────
while true; do
    choice=$(gum choose "Change Logo" "Download Logo" "Exit" --header "Fastfetch Logo Manager")

    case "$choice" in
        "Change Logo")
            change_logo
            echo ""
            ;;
        "Download Logo")
            download_logo
            echo ""
            ;;
        "Exit"|*)
            echo "Exiting..."
            exit 0
            ;;
    esac
done
