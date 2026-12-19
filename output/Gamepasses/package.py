"""Rebuild the local Studio model from six sources. Python 3.10+."""
from pathlib import Path
import xml.etree.ElementTree as ET

BASE = Path(__file__).resolve().parent
SOURCES = {
    "ReplicatedStorage": ["ReplicatedStorage/NeuroPassCatalog.luau"],
    "ServerScriptService": [
        "ServerScriptService/PassLogic.luau",
        "ServerScriptService/NeuroPasses.luau",
        "ServerScriptService/PassEconomy.luau",
        "ServerScriptService/StartNeuroPasses.server.luau",
    ],
    "StarterPlayerScripts": ["StarterPlayer/StarterPlayerScripts/NeuroShop.client.luau"],
}


def build():
    root = ET.Element("roblox", version="4")
    for value in ("null", "nil"):
        ET.SubElement(root, "External").text = value
    count = 0
    expected = {}

    def item(parent, kind, name, source=None):
        nonlocal count
        count += 1
        node = ET.SubElement(parent, "Item", {"class": kind, "referent": f"RBX{count}"})
        props = ET.SubElement(node, "Properties")
        ET.SubElement(props, "string", name="Name").text = name
        if source is not None:
            ET.SubElement(props, "ProtectedString", name="Source").text = source
            expected[(kind, name)] = source
        if kind in {"Script", "LocalScript"}:
            ET.SubElement(props, "bool", name="Disabled").text = "false"
        return node

    container = item(root, "Folder", "NeuroPassKit")
    for destination, paths in SOURCES.items():
        folder = item(container, "Folder", destination)
        for relative in paths:
            path = BASE / "src" / relative
            name = path.name.split(".")[0]
            kind = {".server": "Script", ".client": "LocalScript"}.get(
                Path(path.stem).suffix, "ModuleScript"
            )
            item(folder, kind, name, path.read_text(encoding="utf-8"))
    ET.indent(root, "  ")
    result = ET.tostring(root, encoding="utf-8")
    parsed = ET.fromstring(result)
    entries = {
        (node.attrib["class"], node.findtext("Properties/string")):
            node.findtext("Properties/ProtectedString")
        for node in parsed.findall(".//Item") if node.attrib["class"] != "Folder"
    }
    assert len(entries) == 6 and entries == expected
    return result


if __name__ == "__main__":
    path = BASE / "Gamepasses.rbxmx"
    path.write_bytes(build())
    print(f"Built {path.name} from 6 verified sources")
