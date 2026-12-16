from pathlib import Path
import sys

def insert_plugin(path: Path, line: str) -> None:
    if not path.exists():
        raise SystemExit(f"Missing generated Gradle file: {path}")
    text = path.read_text(encoding="utf-8")
    if "com.google.gms.google-services" in text:
        return
    lines = text.splitlines()
    for index, current in enumerate(lines):
        if current.strip() == "plugins {":
            lines.insert(index + 1, "    " + line)
            path.write_text("\n".join(lines) + "\n", encoding="utf-8")
            return
    raise SystemExit(f"No top-level plugins block found in {path}")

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
