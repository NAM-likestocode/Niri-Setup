#!/usr/bin/env python3
"""Render component themes from wallpaper-palette's stable JSON schema."""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import string
import tempfile
import tomllib


def atomic_write(path: pathlib.Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    descriptor, temporary_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    temporary = pathlib.Path(temporary_name)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as handle:
            handle.write(content)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
    finally:
        temporary.unlink(missing_ok=True)


def mapping_from_palette(palette: dict[str, object]) -> dict[str, str]:
    if palette.get("schema_version") != 1:
        raise ValueError(f"unsupported palette schema: {palette.get('schema_version')!r}")
    colors = palette.get("colors")
    ansi = palette.get("ansi")
    image = palette.get("image")
    if not isinstance(colors, dict) or not isinstance(ansi, list) or len(ansi) != 16 or not isinstance(image, str):
        raise ValueError("palette is missing colors, image, or its 16 ANSI entries")

    required = ("base", "surface", "surface_high", "outline", "text", "muted", "primary", "secondary", "tertiary", "error")
    result: dict[str, str] = {"image": image}
    for name in required:
        value = colors.get(name)
        if not isinstance(value, str) or len(value) != 7 or not value.startswith("#"):
            raise ValueError(f"invalid palette color {name}: {value!r}")
        result[name] = value
        result[f"{name}_stripped"] = value[1:]
    for index, value in enumerate(ansi):
        if not isinstance(value, str) or len(value) != 7 or not value.startswith("#"):
            raise ValueError(f"invalid ANSI color {index}: {value!r}")
        result[f"ansi{index}"] = value
    return result


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("palette", type=pathlib.Path)
    parser.add_argument("--root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parent.parent)
    arguments = parser.parse_args()

    root = arguments.root.resolve()
    config_path = root / "config/theme/config.toml"
    with config_path.open("rb") as handle:
        config = tomllib.load(handle)
    with arguments.palette.open(encoding="utf-8") as handle:
        palette = json.load(handle)

    values = mapping_from_palette(palette)
    generated = root / "themes/generated"
    for name, specification in config["templates"].items():
        template_path = root / "config/theme" / specification["input"]
        output_path = generated / specification["output"]
        template = string.Template(template_path.read_text(encoding="utf-8"))
        rendered = template.substitute(values)
        atomic_write(output_path, rendered)

    atomic_write(generated / "palette.json", json.dumps(palette, indent=2) + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
