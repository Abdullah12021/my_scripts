#!/usr/bin/env bash

OUTPUT_DIR="xy_spr"
mkdir -p "$OUTPUT_DIR"

echo "Fetching Pokémon names and downloading in parallel..."

# Use curl to get names, pipe them into xargs running 20 parallel wget streams (-P 20)
curl -s "https://pokeapi.co/api/v2/pokemon?limit=1025" | 
grep -o '"name":"[^"]*"' | 
cut -d'"' -f4 | 
xargs -P 20 -I {} wget -q -nc -P "$OUTPUT_DIR" "https://www.smogon.com/dex/media/sprites/xy/{}.gif"

echo "Download complete! Check the '$OUTPUT_DIR' folder."