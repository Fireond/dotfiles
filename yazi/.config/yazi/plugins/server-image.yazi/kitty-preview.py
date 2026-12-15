"""Fit an image into Yazi's preview and encode a lossless Kitty transfer."""

import base64
import io
import math
import sys

from PIL import Image, ImageOps


def main():
    path, columns, rows = sys.argv[1:]
    cell_width, cell_height = 12, 24
    preview_size = int(columns) * cell_width, int(rows) * cell_height
    with Image.open(path) as source:
        source.draft("RGB", preview_size)
        image = ImageOps.exif_transpose(source)
        image.thumbnail(preview_size, Image.Resampling.LANCZOS)
        image = image.convert("RGBA" if "A" in image.getbands() or "transparency" in image.info else "RGB")

    payload = io.BytesIO()
    image.save(payload, format="PNG", compress_level=3)
    print(math.ceil(image.width / cell_width), math.ceil(image.height / cell_height))
    print(base64.standard_b64encode(payload.getbuffer()).decode("ascii"))


if __name__ == "__main__":
    main()
