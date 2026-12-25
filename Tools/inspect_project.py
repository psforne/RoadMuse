from pathlib import Path
import json, plistlib, subprocess, xml.etree.ElementTree as ET

project = Path("RoadMuse.xcodeproj")
data = json.loads(subprocess.check_output(["plutil", "-convert", "json", "-o", "-", str(project / "project.pbxproj")]))
objects = data["objects"]
targets = {o["name"]:o for o in objects.values() if o["isa"]=="PBXNativeTarget"}
assert set(targets) == {"RoadMuse", "RoadMuseWidget", "RoadMuseUITests"}

def files(target, phase):
    selected = [objects[p] for p in target["buildPhases"] if objects[p]["isa"] == phase]
    return {objects[objects[file]["fileRef"]]["path"] for item in selected for file in item["files"]}

art = {"coast.png","pup.png","summit.png","pulse.png","orbit.png","berry.png","cloud.png","desert.png","diner.png"}
for name,tgt in targets.items():
    if name == "RoadMuseUITests":
        assert files(tgt, "PBXSourcesBuildPhase")=={"RoadMuseUITests.swift"}
        continue
    is_app = name=="RoadMuse"
    src = [Path("Shared"),Path("App" if is_app else "Widget")]
    assert files(tgt, "PBXSourcesBuildPhase")=={p.name for d in src for p in d.glob("*.swift")}
    media = files(tgt, "PBXResourcesBuildPhase")
    assert art <= media
    if is_app:
        assert {"aero.wav","ignition.wav","latch.wav","icon.png","PrivacyInfo.xcprivacy","Assets.xcassets"} <= media
        assert files(tgt, "PBXCopyFilesBuildPhase") == {"RoadMuseWidget.appex"}
        assert any(objects[objects[d]["target"]]["name"] == "RoadMuseWidget" for d in tgt["dependencies"])
    for key in objects[tgt["buildConfigurationList"]]["buildConfigurations"]:
        cfg = objects[key]["buildSettings"]
        assert cfg["PRODUCT_BUNDLE_IDENTIFIER"] == ("$(ROAD_BUNDLE_ID)" if is_app else "$(ROAD_BUNDLE_ID).widget")
        assert cfg["CODE_SIGN_ENTITLEMENTS"]=="Config/RoadMuse.entitlements"
        info = plistlib.loads(Path(cfg["INFOPLIST_FILE"]).read_bytes())
        assert info["RoadMuseGroup"]=="$(ROAD_GROUP)"
        if not is_app:
            assert info["NSExtension"]["NSExtensionPointIdentifier"]=="com.apple.widgetkit-extension"

scheme = ET.parse(project/"xcshareddata/xcschemes/RoadMuse.xcscheme")
for item in scheme.iter("BuildableReference"):
    assert objects[item.attrib["BlueprintIdentifier"]]["name"] in {"RoadMuse","RoadMuseUITests"}
print("PASS — targets, sources, assets, extension embedding, scheme and shared group")
