#!/usr/bin/env python3
"""Combine STL parts into one multi-part, multi-colour 3MF.

Each object is a group of STL parts that share a coordinate system. The 3MF
holds one mesh per part and one assembly object per group, so a slicer loads
each group as a single object whose parts can be given different filaments.

    make_3mf.py OUT.3mf --object shell main=a.stl accent=b.stl \\
                        --object panel main=c.stl accent=d.stl

The part name picks the filament: "main" is filament 1, "accent" filament 2.
Bambu Studio and OrcaSlicer read the filament assignments from
Metadata/model_settings.config. Other slicers ignore that file and use the
standard 3MF objects and base materials.
"""

from __future__ import annotations

import argparse
import struct
import sys
import zipfile
from pathlib import Path
from xml.sax.saxutils import quoteattr

FILAMENTS = {"main": (1, "#EFE6CF"), "accent": (2, "#1F8A8A")}

CORE_NS = "http://schemas.microsoft.com/3dmanufacturing/core/2015/02"
# Bambu Studio and OrcaSlicer only read per-part filaments from model_settings.config
# when the application name starts with "BambuStudio-".
APPLICATION = "BambuStudio-compatible (sensr-air-case make_3mf.py)"

CONTENT_TYPES = """<?xml version="1.0" encoding="UTF-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
 <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
 <Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>
 <Default Extension="config" ContentType="text/xml"/>
</Types>
"""

RELS = """<?xml version="1.0" encoding="UTF-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
 <Relationship Target="/3D/3dmodel.model" Id="rel-1" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>
</Relationships>
"""


def read_stl(
    path: Path,
) -> tuple[list[tuple[float, float, float]], list[tuple[int, int, int]]]:
    """Read a binary or ASCII STL and return welded vertices and triangles."""
    data = path.read_bytes()
    corners: list[tuple[float, float, float]] = []
    count = struct.unpack_from("<I", data, 80)[0] if len(data) >= 84 else 0
    if len(data) == 84 + 50 * count:
        for i in range(count):
            values = struct.unpack_from("<9f", data, 84 + 50 * i + 12)
            corners += [values[0:3], values[3:6], values[6:9]]
    else:
        for line in data.decode("ascii", "replace").splitlines():
            words = line.split()
            if words[:1] == ["vertex"]:
                corners.append((float(words[1]), float(words[2]), float(words[3])))
    if not corners or len(corners) % 3:
        raise ValueError(f"{path}: no triangles found")

    index: dict[tuple[float, float, float], int] = {}
    vertices: list[tuple[float, float, float]] = []
    triangles: list[tuple[int, int, int]] = []
    for i in range(0, len(corners), 3):
        tri = []
        for corner in corners[i : i + 3]:
            key = (round(corner[0], 5), round(corner[1], 5), round(corner[2], 5))
            if key not in index:
                index[key] = len(vertices)
                vertices.append(key)
            tri.append(index[key])
        if len(set(tri)) == 3:
            triangles.append((tri[0], tri[1], tri[2]))
    return vertices, triangles


def open_edges(triangles: list[tuple[int, int, int]]) -> int:
    """Count edges that are not shared by exactly two opposing triangles."""
    edges: dict[tuple[int, int], int] = {}
    for a, b, c in triangles:
        for edge in ((a, b), (b, c), (c, a)):
            edges[edge] = edges.get(edge, 0) + 1
    return sum(1 for (a, b), n in edges.items() if n != 1 or edges.get((b, a)) != 1)


def fmt(value: float) -> str:
    return f"{value:.5f}".rstrip("0").rstrip(".")


def build(objects: list[tuple[str, list[tuple[str, Path]]]], title: str) -> tuple[str, str]:
    """Return the 3dmodel.model and model_settings.config documents."""
    model = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        f'<model unit="millimeter" xml:lang="en-US" xmlns="{CORE_NS}">',
        f' <metadata name="Title">{title}</metadata>',
        f' <metadata name="Application">{APPLICATION}</metadata>',
        " <resources>",
        '  <basematerials id="1">',
    ]
    for name, (_, colour) in FILAMENTS.items():
        model.append(f'   <base name="{name}" displaycolor="{colour}"/>')
    model.append("  </basematerials>")

    config = ['<?xml version="1.0" encoding="UTF-8"?>', "<config>"]
    next_id = 2
    assemblies: list[int] = []
    for object_name, parts in objects:
        part_ids: list[tuple[int, str, int]] = []
        for part_name, path in parts:
            if part_name not in FILAMENTS:
                raise ValueError(f"part name must be one of {sorted(FILAMENTS)}: {part_name}")
            vertices, triangles = read_stl(path)
            bad = open_edges(triangles)
            if bad:
                raise ValueError(f"{path}: mesh is not watertight ({bad} bad edges)")
            filament = FILAMENTS[part_name][0]
            label = quoteattr(f"{object_name}-{part_name}")
            model.append(
                f'  <object id="{next_id}" type="model" name={label}'
                f' pid="1" pindex="{filament - 1}">'
            )
            model.append("   <mesh>")
            model.append("    <vertices>")
            model += [
                f'     <vertex x="{fmt(x)}" y="{fmt(y)}" z="{fmt(z)}"/>' for x, y, z in vertices
            ]
            model.append("    </vertices>")
            model.append("    <triangles>")
            model += [f'     <triangle v1="{a}" v2="{b}" v3="{c}"/>' for a, b, c in triangles]
            model.append("    </triangles>")
            model.append("   </mesh>")
            model.append("  </object>")
            part_ids.append((next_id, part_name, filament))
            print(
                f"  {object_name}-{part_name}: {len(triangles)} triangles",
                file=sys.stderr,
            )
            next_id += 1

        model.append(f'  <object id="{next_id}" type="model" name={quoteattr(object_name)}>')
        model.append("   <components>")
        model += [f'    <component objectid="{pid}"/>' for pid, _, _ in part_ids]
        model.append("   </components>")
        model.append("  </object>")

        config.append(f'  <object id="{next_id}">')
        config.append(f'    <metadata key="name" value={quoteattr(object_name)}/>')
        config.append('    <metadata key="extruder" value="1"/>')
        for pid, part_name, filament in part_ids:
            config.append(f'    <part id="{pid}" subtype="normal_part">')
            config.append(
                f'      <metadata key="name" value={quoteattr(object_name + "-" + part_name)}/>'
            )
            config.append(f'      <metadata key="extruder" value="{filament}"/>')
            config.append("    </part>")
        config.append("  </object>")
        assemblies.append(next_id)
        next_id += 1

    model.append(" </resources>")
    model.append(" <build>")
    model += [f'  <item objectid="{oid}"/>' for oid in assemblies]
    model.append(" </build>")
    model.append("</model>")
    config.append("</config>")
    return "\n".join(model) + "\n", "\n".join(config) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("output", type=Path)
    parser.add_argument(
        "--object",
        nargs="+",
        action="append",
        required=True,
        metavar=("NAME", "PART=FILE"),
        help="object name followed by one or more part=file.stl pairs",
    )
    args = parser.parse_args()

    objects = []
    for spec in args.object:
        name, pairs = spec[0], spec[1:]
        if not pairs or any("=" not in pair for pair in pairs):
            parser.error(f"--object {name} needs part=file.stl pairs")
        objects.append((name, [(p.split("=", 1)[0], Path(p.split("=", 1)[1])) for p in pairs]))

    model, config = build(objects, args.output.stem)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    stamp = (2026, 1, 1, 0, 0, 0)  # fixed, so rebuilding gives identical bytes
    with zipfile.ZipFile(args.output, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, text in (
            ("[Content_Types].xml", CONTENT_TYPES),
            ("_rels/.rels", RELS),
            ("3D/3dmodel.model", model),
            ("Metadata/model_settings.config", config),
        ):
            archive.writestr(zipfile.ZipInfo(name, stamp), text, zipfile.ZIP_DEFLATED)
    print(f"wrote {args.output}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
