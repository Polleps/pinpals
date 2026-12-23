"""Bundle the portable Luau game without the engine or local build outputs."""
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


def package_game():
    root = Path("warp")
    output = Path("build/pinpals-warp.zip")
    with ZipFile(output, "w", ZIP_DEFLATED) as bundle:
        for path in sorted(root.rglob("*")):
            if path.suffix in {".luau", ".json", ".toml"}:
                bundle.write(path, Path("pinpals") / path.relative_to(root))
        bundle.write("LICENSE", "pinpals/LICENSE")
    print(output)


if __name__ == "__main__":
    package_game()
