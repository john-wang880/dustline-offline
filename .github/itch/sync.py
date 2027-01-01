"""Publish the Windows build linked at the top of the Dustline README."""
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import time
import zipfile
from pathlib import Path

REPO = "john-wang880/dustline-offline"
LATEST = "https://api.itch.io/wharf/latest?game_id=5878495&channel_name=windows-x64"
# This build is already on the public page as a manual ZIP. Do not duplicate
# it on a scheduled check or a documentation-only push before migration.
MANUAL_BUILD = "3.0.10+d5bb8fbcd91bf6649f26b345e7ca2b0650f6f46f"
VERSION = r"\d+\.\d+\.\d+"
REQUIRED = {
    "Dustline.exe", "Dustline.pck", "PLAY.txt", "GODOT-COPYRIGHT.txt",
    "GODOT-LICENSE.txt", "OFL.txt", "armory/a.dlm", "armory/people.dlm",
}


def github(path):
    return json.loads(subprocess.check_output(["gh", "api", f"repos/{REPO}/{path}"]))


def summary(line):
    print(line, flush=True)
    if "GITHUB_STEP_SUMMARY" in os.environ:
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as out:
            print(line, file=out)


def recommended(readme):
    # Older links and Stage3D builds below the introduction are never candidates.
    intro = readme.split("\n## ", 1)[0]
    base = f"https://codeload.github.com/{REPO}/zip/refs/heads/windows-v"
    links = re.findall(re.escape(base) + rf"({VERSION})\)", intro)
    if len(links) != 1:
        raise ValueError("Expected one windows-vX.Y.Z download in the README introduction")
    return links[0]


def resolve():
    import base64
    readme = github("contents/README.md?ref=main")
    version = recommended(base64.b64decode(readme["content"]).decode("utf-8-sig"))
    ref = github(f"git/ref/heads/windows-v{version}")
    sha = ref["object"]["sha"]
    if ref["object"]["type"] != "commit" or not re.fullmatch("[0-9a-f]{40}", sha):
        raise ValueError("Invalid Windows release commit")
    return f"{version}+{sha}"


def latest():
    reply = subprocess.check_output([
        "curl", "-sSL", "--retry", "3", "--max-time", "30", "-w", "\n%{http_code}", LATEST
    ]).decode()
    body, status = reply.rsplit("\n", 1)
    result = json.loads(body)
    if status == "404" and result.get("errors") == ["invalid channel"]:
        return None
    if status != "200" or not result.get("latest"):
        raise RuntimeError(f"Unable to read the itch.io Windows version (HTTP {status})")
    return result["latest"]


def label(build):
    version, commit = build.split("+")
    return f"{version}+{commit[:12]}"


def changed(build, previous):
    if previous is None:
        if build == MANUAL_BUILD and os.environ.get("GITHUB_EVENT_NAME") == "workflow_dispatch":
            return True
        previous = label(MANUAL_BUILD)
    if not re.fullmatch(VERSION + r"(?:\+[a-f0-9]{12})?", previous):
        raise ValueError("Unexpected channel version, check the destination manually")
    def numbers(value):
        return tuple(map(int, value.split("+")[0].split(".")))
    if numbers(build) < numbers(previous):
        raise ValueError("Older Windows version than the public build. Refusing rollback.")
    return label(build) != previous


def unpack(archive, tree, build, dest):
    version, sha = build.split("+")
    if tree["truncated"] or tree["sha"] != sha:
        raise ValueError("Incomplete Git tree or incorrect revision")
    files = {}
    for item in tree["tree"]:
        if item["type"] == "tree":
            continue
        path = item["path"]
        if item["mode"] not in {"100644", "100755"} or not re.fullmatch(
            r"Dustline\.(?:exe|pck)|[A-Za-z0-9_-]+\.(?:txt|md)|"
            r"(?:Routes|Tactics)/[\w.-]+\.(?:jpg|png)|armory/[\w.-]+\.dlm", path
        ):
            raise ValueError(f"Unrecognized release entry: {path!r}. Review before publishing.")
        files[path] = item
    if not REQUIRED.issubset(files) or len({p.casefold() for p in files}) != len(files):
        raise ValueError("Missing game files or duplicate Windows filenames")

    with zipfile.ZipFile(archive) as z:
        if z.comment.decode() != sha:
            raise ValueError("Unexpected archive commit")
        for entry in z.infolist():
            if entry.is_dir():
                continue
            name = entry.filename.split("/", 1)[-1]
            record = files.pop(name)
            if not entry.file_size or entry.file_size != record["size"]:
                raise ValueError(f"Invalid size for {name}")
            data = z.read(entry)
            digest = hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()
            if digest != record["sha"]:
                raise ValueError(f"Git blob mismatch: {name}")
            target = dest / name
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
    if files:
        raise ValueError("Archive is missing files from Git")
    with (dest / "Dustline.exe").open("rb") as exe:
        exe.seek(60)
        exe.seek(struct.unpack("<I", exe.read(4))[0])
        if exe.read(6) != b"PE\0\0\x64\x86":
            raise ValueError("Expected Windows x64 EXE")
    with (dest / "Dustline.pck").open("rb") as pck:
        if pck.read(4) != b"GDPC":
            raise ValueError("Invalid Godot PCK")
    title = (dest / "PLAY.txt").read_text(encoding="utf-8-sig").splitlines()[0]
    if not re.search(rf"(?<![\d.]){re.escape(version)}(?![\d.])", title):
        raise ValueError("PLAY.txt version does not match the Windows branch")


def main(command):
    if command == "plan":
        build = resolve()
        update = changed(build, latest())
        summary(f"Recommended Windows build: **{label(build)}**. Update needed: {update}.")
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as out:
            print(f"build={build}\nchanged={str(update).lower()}", file=out)
        return
    build = os.environ["BUILD"]
    if not re.fullmatch(VERSION + r"\+[a-f0-9]{40}", build):
        raise ValueError("Invalid build ID")
    sha = build.split("+")[1]
    if command == "prepare":
        root = Path(os.environ["RUNNER_TEMP"])
        archive = root / "windows.zip"
        dest = root / "game"
        dest.mkdir()
        tree = github(f"git/trees/{sha}?recursive=1")
        subprocess.run(["curl", "-fsSL", "--retry", "3", "--max-time", "420",
                        "-o", str(archive), f"https://codeload.github.com/{REPO}/zip/{sha}"], check=True)
        unpack(archive, tree, build, dest)
        summary(f"All game files verified against [Windows commit {sha[:12]}](https://github.com/{REPO}/commit/{sha}).")
    elif command == "recheck":
        if resolve() != build:
            raise RuntimeError("The recommended release changed. Run again for the newer build.")
        changed(build, latest())
        with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as out:
            print(f"ITCH_VERSION={label(build)}", file=out)
    elif command == "verify":
        for _ in range(40):
            if latest() == label(build):
                summary(f"Confirmed **{label(build)}** on [itch.io](https://john-wang880.itch.io/dustline).")
                return
            time.sleep(15)
        raise RuntimeError("itch.io has not confirmed the new version. Check channel processing.")
    else:
        raise ValueError(command)


if __name__ == "__main__":
    main(sys.argv[1])
