"""Render the self-contained, offline card library from the game's actual data."""
import argparse
import base64
import json
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def encoded(filename):
    return base64.b64encode((ROOT / "assets" / filename).read_bytes()).decode("ascii")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", nargs="?", type=Path, default=ROOT / "build" / "卡牌图鉴.html")
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    args = parser.parse_args()
    result = subprocess.run(
        [args.godot, "--headless", "-s", "scripts/export_catalogue.gd"],
        cwd=ROOT, check=True, stdout=subprocess.PIPE, encoding="utf-8",
    )
    prefix = "CATALOGUE "
    line = next(line for line in result.stdout.splitlines() if line.startswith(prefix))
    data = json.loads(line[len(prefix):])
    cards, presets, groups, _, _, categories, grades = data
    if len(categories) != len(groups) or len(grades) != 5:
        raise ValueError("Invalid category or rarity table")
    slots = [cards[k]["slot"] for category in groups for k in category]
    if len(slots) != len(cards) - 1 or sorted(slots) != list(range(len(slots))):
        raise ValueError("Invalid illustration slots")
    data.append(json.loads((ROOT / "docs/种族机制.json").read_text(encoding="utf-8")))
    sheets = []
    names = [f"folio{i}.png" for i in range((len(slots) + 7) // 8)]
    names.extend(["chronicle/legends.png", "chronicle/witnesses.png"])
    variants = sorted(c["story_slot"] for c in cards if "story_slot" in c)
    if variants != list(range(len(slots), len(names) * 8)):
        raise ValueError("Missing story illustration")
    for i, name in enumerate(names):
        image = encoded(name)
        sheets.append(f'.a{i}{{background-image:url("data:image/png;base64,{image}");'
                      f'background-size:400% 200%}}')
    html = (ROOT / "docs/图鉴模板.html").read_text(encoding="utf-8")
    html = html.replace("@TOTAL@", str(len(slots))).replace("@SETS@", str(len(presets)))
    html = html.replace("@MAT@", encoded("damask.png")).replace("@SHEETS@", "".join(sheets))
    html = html.replace("@CRESTS@", encoded("professions.svg")).replace("@BADGES@", encoded("board_badges.png"))
    html = html.replace("@DATA@", json.dumps(data, ensure_ascii=False).replace("</", "<\\/"))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(html, encoding="utf-8")
    print(args.output)


if __name__ == "__main__":
    main()
