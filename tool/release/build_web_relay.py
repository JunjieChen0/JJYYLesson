"""构建中转版网页，并加入自带字体。

网页引擎默认在用到汉字时才从谷歌下载字体，下载完之前显示方块；这里把常用汉字
裁剪成一个字体随网页一起加载。只影响网页，不增加安卓安装包体积。

    python tool/release/build_web_relay.py --flutter <flutter> --out <目录>

需要 fonttools；--font 为 Noto Sans SC 可变字体（SIL OFL 1.1 许可）。
"""

import argparse
import json
import subprocess
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = Path(__file__).resolve().parents[2]
FAMILY = "JJYY Sans SC"  # lib/services/relay_client.dart: relayFontFallback
DEFAULT_FONT = Path("C:/Windows/Fonts/NotoSansSC-VF.ttf")


def wanted_characters() -> set[int]:
    """GB2312 plus every character the app itself contains."""
    chars = set()
    for high in range(0xA1, 0xF8):
        for low in range(0xA1, 0xFF):
            try:
                chars.update(bytes([high, low]).decode("gb2312"))
            except UnicodeDecodeError:
                pass
    sources = [*ROOT.glob("lib/**/*.dart"), *ROOT.glob("lib/l10n/*.arb"),
               *ROOT.glob("assets/**/*.json")]
    for path in sources:
        chars.update(path.read_text(encoding="utf-8"))
    return {ord(c) for c in chars if ord(c) > 0x7F}


def build_font(source: Path, target: Path) -> None:
    font = instancer.instantiateVariableFont(TTFont(source), {"wght": 400})
    options = subset.Options(hinting=False, layout_features=["kern", "locl"],
                             notdef_outline=True)
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=wanted_characters())
    subsetter.subset(font)
    font.save(target)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--flutter", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--font", type=Path, default=DEFAULT_FONT)
    args = parser.parse_args()

    subprocess.run(
        [args.flutter, "build", "web", "--release", "--no-web-resources-cdn",
         "--dart-define=WEB_RELAY=true", "--output", str(args.out.resolve())],
        cwd=ROOT, check=True)

    assets = args.out / "assets"
    build_font(args.font, assets / "fonts" / "JJYYSansSC.ttf")
    manifest_path = assets / "FontManifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    entry = {"family": FAMILY, "fonts": [{"asset": "fonts/JJYYSansSC.ttf"}]}
    manifest_path.write_text(json.dumps([*manifest, entry]), encoding="utf-8")


if __name__ == "__main__":
    main()
