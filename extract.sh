#!/usr/bin/env bash

extract(){


    # check if user gave any file name
    # using '' with STOP, bash treats as absolute literal text
    # so we cant print argument using '$1'
    if (( $# == 0 )); then
        cat >&2 << 'STOP'
Usage: extract <filename>
STOP
        return 1

    # check if file exists
    elif [ ! -f "$1" ]; then
        cat >&2 << STOP
Error: File '$1' not found!
STOP
        return 1
    fi

    # We can add OPTIONS or Flags HERE if we want

    case "$1" in
        *.tar.gz|*.tgz)
            tar -xzvf "$1"
            ;;
        *.tar.xz)
            tar -xJvf "$1"
            ;;
        *.zip)
            unzip "$1"
            ;;
        *.tar)
            tar -xvf "$1"
            ;;
        *)
            echo "Error: Don't knowN how to extract '$1'" >&2  # we fix this later
            ;;
    esac
}

extract "$@"









# LEARNT
# $# ---> number of args
# $@ ---> args themselves
