from pathlib import Path

def insert_plugin(path: Path, line: str) -> None:
    if not path.exists():
        raise SystemExit(f"Missing generated Gradle file: {path}")
    text = path.read_text(encoding="utf-8")
    if "com.google.gms.google-services" in text:
        return
    lines = text.splitlines()
    start = next((i for i, current in enumerate(lines) if current.strip() == "plugins {"), None)
    if start is None:
        raise SystemExit(f"No top-level plugins block found in {path}")

    depth = 0
    closing = None
    for index in range(start, len(lines)):
        depth += lines[index].count("{") - lines[index].count("}")
        if index > start and depth == 0:
            closing = index
            break
    if closing is None:
        raise SystemExit(f"Unclosed plugins block in {path}")

    # Add after the Flutter plugin loader and the existing Android/Kotlin plugins.
    lines.insert(closing, "    " + line)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")

root = Path("android")
settings = next((root / name for name in ("settings.gradle.kts", "settings.gradle") if (root / name).exists()), None)
app = next((root / "app" / name for name in ("build.gradle.kts", "build.gradle") if (root / "app" / name).exists()), None)
if settings is None or app is None:
    raise SystemExit("Flutter Android Gradle files were not generated.")

if settings.suffix == ".kts":
    insert_plugin(settings, 'id("com.google.gms.google-services") version "4.4.4" apply false')
    insert_plugin(app, 'id("com.google.gms.google-services")')
else:
    insert_plugin(settings, "id 'com.google.gms.google-services' version '4.4.4' apply false")
    insert_plugin(app, "id 'com.google.gms.google-services'")

if not (root / "app" / "google-services.json").exists():
    raise SystemExit("android/app/google-services.json is missing.")
print("Firebase Google Services Gradle plugin configured.")

# Add Bluetooth permissions to the generated Android manifest.
manifest = root / "app" / "src" / "main" / "AndroidManifest.xml"
if not manifest.exists():
    raise SystemExit(f"Missing generated Android manifest: {manifest}")
manifest_text = manifest.read_text(encoding="utf-8")
permissions = [
    '    <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />',
    '    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />',
    '    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />',
]
for permission in permissions:
    permission_name = permission.split('"')[1]
    if permission_name not in manifest_text:
        close = manifest_text.find(">", manifest_text.find("<manifest"))
        manifest_text = manifest_text[:close + 1] + "\\n" + permission + manifest_text[close + 1:]
manifest.write_text(manifest_text, encoding="utf-8")
print("Bluetooth permissions configured.")
