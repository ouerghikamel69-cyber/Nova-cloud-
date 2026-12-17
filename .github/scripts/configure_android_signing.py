import base64
import os
from pathlib import Path

required = [
    "NOVA_ANDROID_KEYSTORE_BASE64",
    "NOVA_ANDROID_KEYSTORE_PASSWORD",
    "NOVA_ANDROID_KEY_ALIAS",
    "NOVA_ANDROID_KEY_PASSWORD",
]
values = {name: os.environ.get(name, "") for name in required}
github_env = Path(os.environ.get("GITHUB_ENV", "/tmp/nova-github-env"))

if not all(values.values()):
    app = Path("android") / "app"
    gradle = next((app / name for name in ("build.gradle.kts", "build.gradle") if (app / name).exists()), None)
    if gradle is None:
        raise SystemExit("Android app Gradle file not found.")
    source = gradle.read_text(encoding="utf-8")
    source = "\n".join(
        line for line in source.splitlines()
        if line.strip() not in {
            'signingConfig = signingConfigs.getByName("debug")',
            "signingConfig signingConfigs.debug",
            "signingConfig = signingConfigs.debug",
        }
    ) + "\n"
    gradle.write_text(source, encoding="utf-8")
    with github_env.open("a", encoding="utf-8") as stream:
        stream.write("NOVA_APK_SIGNING=unsigned\n")
    print("No release keystore configured; debug signing was removed and the APK will be unsigned.")
    raise SystemExit(0)

android = Path("android")
app = android / "app"
keystore = app / "nova-release.keystore"
raw = "".join(values["NOVA_ANDROID_KEYSTORE_BASE64"].split())
try:
    raw += "=" * ((4 - len(raw) % 4) % 4)
    keystore.write_bytes(base64.b64decode(raw, validate=True))
except Exception as exc:
    raise SystemExit("NOVA keystore secret is not valid Base64.") from exc
keystore.chmod(0o600)

import subprocess
password = values["NOVA_ANDROID_KEYSTORE_PASSWORD"]
alias = values["NOVA_ANDROID_KEY_ALIAS"]
key_password = values["NOVA_ANDROID_KEY_PASSWORD"]
for command, label in [
    (["keytool", "-list", "-keystore", str(keystore), "-storepass", password], "Keystore/password"),
    (["keytool", "-list", "-keystore", str(keystore), "-storepass", password, "-alias", alias], "Alias"),
    (["keytool", "-certreq", "-alias", alias, "-keystore", str(keystore), "-storepass", password, "-keypass", key_password, "-file", str(keystore.with_suffix(".check.csr"))], "Private key/password"),
]:
    result = subprocess.run(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if result.returncode:
        raise SystemExit(f"{label} validation failed; check the NOVA signing secrets.")
check_csr = keystore.with_suffix(".check.csr")
if check_csr.exists():
    check_csr.unlink()
gradle = next((app / name for name in ("build.gradle.kts", "build.gradle") if (app / name).exists()), None)
if gradle is None:
    raise SystemExit("Android app Gradle file not found.")
source = gradle.read_text(encoding="utf-8")

if gradle.suffix == ".kts":
    if 'signingConfigs.create("novaRelease")' not in source:
        block = '''    signingConfigs {
        create("novaRelease") {
            storeFile = file(System.getenv("NOVA_KEYSTORE_PATH") ?: error("Missing keystore path"))
            storePassword = System.getenv("NOVA_KEYSTORE_PASSWORD") ?: error("Missing keystore password")
            keyAlias = System.getenv("NOVA_KEY_ALIAS") ?: error("Missing key alias")
            keyPassword = System.getenv("NOVA_KEY_PASSWORD") ?: error("Missing key password")
        }
    }

'''
        marker = "    buildTypes {"
        if marker not in source:
            raise SystemExit("Could not find Android buildTypes block for release signing.")
        source = source.replace(marker, block + marker, 1)
    source = source.replace(
        'signingConfig = signingConfigs.getByName("debug")',
        'signingConfig = signingConfigs.getByName("novaRelease")'
    )
else:
    if "novaRelease" not in source:
        block = """    signingConfigs {
        novaRelease {
            storeFile file(System.getenv('NOVA_KEYSTORE_PATH'))
            storePassword System.getenv('NOVA_KEYSTORE_PASSWORD')
            keyAlias System.getenv('NOVA_KEY_ALIAS')
            keyPassword System.getenv('NOVA_KEY_PASSWORD')
        }
    }

"""
        marker = "    buildTypes {"
        if marker not in source:
            raise SystemExit("Could not find Android buildTypes block for release signing.")
        source = source.replace(marker, block + marker, 1)
    source = source.replace("signingConfig signingConfigs.debug", "signingConfig signingConfigs.novaRelease")
    source = source.replace("signingConfig = signingConfigs.debug", "signingConfig = signingConfigs.novaRelease")

if "novaRelease" not in source or "signingConfigs" not in source:
    raise SystemExit("Release signing configuration could not be applied.")
gradle.write_text(source, encoding="utf-8")
with github_env.open("a", encoding="utf-8") as stream:
    stream.write("NOVA_APK_SIGNING=signed\n")
    stream.write("NOVA_KEYSTORE_PATH=android/app/nova-release.keystore\n")
print("Android release signing configured without exposing key material.")
