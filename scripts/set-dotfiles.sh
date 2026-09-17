#!/bin/bash

# Use this script after cloning the repo
# It saves the original dotfiles in ./saved-dotfiles
# and symlinks the files to replace them

set -e

# Symlinks all the dotfiles of the home directory to the saving dir
make-symlinks() {
    echo "## Create symlinks"
    failed_creations=()
    success_creations=0

    while read -r line; do
        # ignore empty lines and comments in files_list
        [[ -z $line  ]] && continue
        [[ "$line" =~ ^#.*$  ]] && continue

        dest_path="$HOME/.$line"
        containing_directory=$(dirname "$dest_path")
        origin_path=$(readlink -m "$CUR_DIR/../$line")

        if [ ! -e "$origin_path" ]; then
            echo "WARN: $line is listed in files_list but $origin_path doesn't exist"
            failed_creations+=("$origin_path")
            continue
        fi

        {
            mkdir -p "$containing_directory"
            ln -s "$origin_path" "$dest_path"
            success_creations=$((success_creations + 1))
        } || {
            failed_creations+=("$origin_path")
        }
    done < "$FILES"

    echo "$success_creations success creations"

    if [ ${#failed_creations[@]} -ne 0 ]; then
        echo "Creation failed for the following files"
        for index in "${!failed_creations[@]}"
        do
            echo "- ${failed_creations[index]}"
        done
    fi
}

# Makes a copy of dotfiles in home directory
save-dotfiles() {
    DATE=$(date +%y%m%d_%H%M%S)
    SAVE_DIR=$SAVE_DIR/$DATE

    echo "## Save current dotfiles"

    if [ -d "$SAVE_DIR" ]; then
        echo "Saving directory already exists: $SAVE_DIR"
        echo "This should not happen, stopping here"
        exit 1
    fi

    echo "Creating saving directory: $SAVE_DIR"
    mkdir -p "$SAVE_DIR"

    failed_save=()
    success_save=0


    while read -r line; do
        # ignore empty lines and comments in files_list
        [[ -z $line  ]] && continue
        [[ "$line" =~ ^#.*$  ]] && continue

        # Create the parent directory if needed
        # (e.g to save `config/dunst` we need to create `config/` first)
        containing_directory="$SAVE_DIR/$(dirname $line)"
        mkdir -p "$containing_directory"

        if [ -d ~/."$line" ]; then
            {
                cp -Lr ~/."$line" "$SAVE_DIR"/"$line"
                rm -rf ~/."$line"
                success_save=$((success_save + 1))
            } || {
                failed_save+=("$line")
            }
        elif [ -f ~/."$line" ]; then
            {
                cat ~/."$line" > "$SAVE_DIR"/"$line"
                rm -f ~/."$line"
                success_save=$((success_save + 1))
            } || {
                failed_save+=("$line")
            }
        else
            failed_save+=("$line")
        fi
    done < "$FILES"

    echo "$success_save successfully saved"

    if [ ${#failed_save[@]} -ne 0 ]; then
        echo "Save failed for the following files"
        for index in "${!failed_save[@]}"
        do
            echo "- ${failed_save[index]}"
        done
    fi
}

# Enable user's systemd services
enable-systemd-services() {
    # See config/systemd/monitor_battery.timer
    systemctl --user enable --now monitor_battery.timer
    systemctl --user start monitor_battery.timer
}

# Get the files needed to work
CUR_DIR=$(cd  $(dirname "$0");pwd)
SAVE_DIR=$CUR_DIR/../saved-dotfiles
FILES=$CUR_DIR/files_list

# make a save of the current dotfiles
save-dotfiles
echo ""

# creating symlinks
make-symlinks
echo ""
