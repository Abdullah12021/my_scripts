#!/usr/bin/env bash

move_files() {
    local currentpath="$1"
    local newpath="$2"

    if ls $currentpath >/dev/null 2>&1; then
        if [[ ! -d "$newpath" ]]; then
            echo "Creating directory: $newpath"
            mkdir -p "$newpath"
        fi

        for file in $currentpath; do
            if [[ -f "$file" ]]; then
                echo "Moving: $file ---> $newpath"

                if [[ "$file" == *.AppImage ]]; then
                    chmod +x "$file"
                fi

                mv "$file" "$newpath/"
            fi
        done
    else
        echo "No files found matching: $(basename "$currentpath")"
    fi
}


move_files "$HOME/Downloads/*.AppImage" "$HOME/Applications"                         
move_files "$HOME/Downloads/*_doc.pdf" "$HOME/Documents" 












# if ls $HOME/Downloads/*.AppImage >/dev/null 2>&1; then
#     if [[ -d "$HOME/Applications" ]]; then
#         for file in $HOME/Downloads/*.AppImage; do
#             echo "Moving: $file to $HOME/Applications"
#             chmod +x "$file"
#             mv "$file" "$HOME/Applicatons"
#         done
#     else
#         echo "Error: ~/Applications folder not found! Skipping AppImages."
#     fi
# else 
#     echo "No AppImages found."
# fi

    # • 2 = Standard Error (the channel where programs send error       
    # messages).
    # • > = Redirect (send the output of the left side to the right     
    # side).
    # • & = File Descriptor indicator (tells Bash the number after it is
    # a stream ID, not a filename named "1").
    # • 1 = Standard Output (the channel where programs send normal     
    # text).