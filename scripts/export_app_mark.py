"""Export the project-authored SVG app mark to platform icon formats."""
from pathlib import Path
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]
source = root / "upstream/assets/modern/app_mark.svg"
rect, *polygons = ET.parse(source).getroot()


def render(maskable=False):
    scale = 4
    image = Image.new("RGBA", (512 * scale, 512 * scale))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle(
        (0, 0, 512 * scale - 1, 512 * scale - 1),
        radius=0 if maskable else int(rect.attrib["rx"]) * scale,
        fill=rect.attrib["fill"],
    )
    # Keep all rays within the central 80% diameter for circular masks.
    factor = 0.75 if maskable else 1
    for polygon in polygons:
        points = [
            tuple(round((256 + (int(v) - 256) * factor) * scale) for v in pair.split(","))
            for pair in polygon.attrib["points"].split()
        ]
        draw.polygon(points, fill=polygon.attrib["fill"])
    return image.resize((512, 512), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    icon = render()
    icon.save(root / "upstream/windows/runner/resources/modern_app_icon.ico",
              sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
    icon.save(root / "upstream/web/modern_app_icon.png")
    render(maskable=True).save(root / "upstream/web/modern_app_maskable.png")
    print("Exported app mark to native ICO and web PNG icons.")
