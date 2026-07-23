#!/usr/bin/env bash

sync2phone() {
    declare FOLDER_NAME="rclone"
    declare REMOTE_FOLDER="gdrive:$FOLDER_NAME"

    if [ "$1" == --share ]; then
        MODE="share"
        FILE="$2"
    elif [ "$1" == --get ]; then
        MODE="get"
        FILE="$2"
    elif [ "$1" == --upload ]; then
        MODE="upload"
        FILE="$2"
    fi


    if [ -z "$FILE" ]; then
        echo "Error: No file specified."
        echo "Usage: sync2phone <filename> OR sync2phone --share <filename>"
        return 1
    fi


    if [ "$MODE" == "upload" ] || [ "$MODE" == "share" ]; then
        if [ ! -f "$FILE" ]; then
            echo "Error: File '$FILE' not found locally!"
            return 1
        fi
    fi
    


    if [ "$MODE" == "upload" ]; then
        echo "Syncing '$FILE' to the cloud..."
        rclone copy "$FILE" "$REMOTE_FOLDER" -P
        if [ $? -eq 0 ]; then echo "Done! Check the $FOLDER_NAME folder on your phone."; fi
    
    elif [ "$MODE" == "share" ]; then
        echo "Syncing '$FILE' to the cloud and generating a shareable link..."
        rclone copy "$FILE" "$REMOTE_FOLDER" -P
        
        JUST_FILENAME=$(basename "$FILE")
        REMOTE_PATH="$REMOTE_FOLDER/$JUST_FILENAME"
        rclone link "$REMOTE_PATH"
        if [ $? -eq 0 ]; then echo "Link generated successfully!"; fi
    
    elif [ "$MODE" == "get" ]; then
        echo "Downloading '$FILE' from the cloud..."
        rclone copy "$REMOTE_FOLDER/$FILE" . -P
        if [ $? -eq 0 ]; then echo "Done! Check your current folder."; fi
    fi

}

sync2phone "$@"