from concurrent.futures import ThreadPoolExecutor
import os
import requests

OUTPUT_DIR = "xy_spr"
os.makedirs(OUTPUT_DIR, exist_ok=True)

print("Fetching Pokémon names from PokéAPI...")
response = requests.get("https://pokeapi.co/api/v2/pokemon?limit=1025")
pokemon_list = [p["name"] for p in response.json().get("results", [])]


def download_sprite(name):
  url = f"https://www.smogon.com/dex/media/sprites/xy/{name}.gif"
  file_path = os.path.join(OUTPUT_DIR, f"{name}.gif")

  # Skip if already downloaded (-nc equivalent)
  if os.path.exists(file_path):
    return

  try:
    res = requests.get(url, timeout=10)
    if res.status_code == 200:
      with open(file_path, "wb") as f:
        f.write(res.content)
  except Exception as e:
    pass


print(f"Downloading {len(pokemon_list)} sprites in parallel...")

# ThreadPoolExecutor acts like xargs -P 20 for Python
with ThreadPoolExecutor(max_workers=20) as executor:
  executor.map(download_sprite, pokemon_list)

print(f"Download complete! Check the '{OUTPUT_DIR}' folder.")