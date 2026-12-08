"""Install the pinned Godot Android template and add the updater bridge."""
import shutil
import sys
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "android" / "build"
VERSION = "4.5.1.stable"
ANDROID = "http://schemas.android.com/apk/res/android"
TOOLS = "http://schemas.android.com/tools"

template = Path(sys.argv[1]) if len(sys.argv) > 1 else (
    Path.home() / ".local/share/godot/export_templates" / VERSION / "android_source.zip"
)
BUILD.mkdir(parents=True, exist_ok=True)
with zipfile.ZipFile(template) as archive:
    archive.extractall(BUILD)
(BUILD.parent / ".build_version").write_text(VERSION, encoding="utf-8")
(BUILD / "gradlew").chmod(0o755)
(BUILD.parent / ".gdignore").touch()

ET.register_namespace("android", ANDROID)
ET.register_namespace("tools", TOOLS)
manifest_path = BUILD / "AndroidManifest.xml"
manifest = ET.parse(manifest_path)
application = manifest.find("application")
assert application is not None
permission = ET.Element("uses-permission", {f"{{{ANDROID}}}name": "android.permission.REQUEST_INSTALL_PACKAGES"})
manifest.getroot().insert(0, permission)
ET.SubElement(application, "meta-data", {
    f"{{{ANDROID}}}name": "org.godotengine.plugin.v2.MeiAnymenUpdater",
    f"{{{ANDROID}}}value": "com.godot.game.MeiAnymenUpdater",
})
provider = ET.SubElement(application, "provider", {
    f"{{{ANDROID}}}name": "com.godot.game.MeiAnymenUpdater$UpdateProvider",
    f"{{{ANDROID}}}authorities": "${applicationId}.updates",
    f"{{{ANDROID}}}exported": "false",
    f"{{{ANDROID}}}grantUriPermissions": "true",
})
ET.SubElement(provider, "meta-data", {
    f"{{{ANDROID}}}name": "android.support.FILE_PROVIDER_PATHS",
    f"{{{ANDROID}}}resource": "@xml/update_paths",
})
ET.indent(manifest)
manifest.write(manifest_path, encoding="utf-8", xml_declaration=True)

for filename, directory in [
    ("MeiAnymenUpdater.java", BUILD / "src/com/godot/game"),
    ("update_paths.xml", BUILD / "res/xml"),
]:
    directory.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(ROOT / "android_plugin" / filename, directory / filename)
