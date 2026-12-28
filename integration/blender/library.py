"""Offline catalogue and native Blender append operations."""
from pathlib import Path
import json
import hashlib
import re
import unicodedata

import bpy

BASE = Path(__file__).resolve().parent
DATA = json.loads((BASE / "archive16.json").read_text(encoding="utf-8"))
INDEX = DATA["records"]
LABEL = {"model": "单件", "fx": "光效", "gear": "持械", "cast": "角色"}
GROUPS = [
    ("ALL", "全部", ""), ("A", "主武器", ""), ("B", "副武器", ""),
    ("C", "近战", ""), ("D", "投掷", ""), ("E", "模式装备", ""),
    ("F", "随身道具", ""), ("H", "附加形态", ""), ("P", "独立人物", ""),
    ("V", "终极变异", "")
]
SKILL_FRAMES = [459, 517, 484, 474, 513, 466, 507, 596]
_storage = None


def normalized(s):
    return "".join(c for c in unicodedata.normalize("NFKC", s).casefold() if c.isalnum())


def keywords(uid, row):
    values = [uid, row["name"], row["section"], row["note"], row["term"], row["year"], row["effect"]]
    if row.get("actor"):
        values.append(row["actor"])
    return normalized(" ".join(values))


SEARCH = {uid: keywords(uid, row) for uid, row in INDEX.items()}


def resolve_base(text):
    if not text.strip():
        if not bpy.data.filepath:
            return None
        folder = Path(bpy.data.filepath).resolve().parent
    else:
        folder = Path(bpy.path.abspath(text)).expanduser().resolve()
    if not folder.is_dir():
        return None
    top = ("studio", "cast", "equipped", "action", "library", "complete")

    def possible(p):
        return any((p/d).is_dir() for d in top) or (p/"Archive16.blend").is_file()

    if possible(folder):
        return folder
    if possible(folder/"Archive16"):
        return folder/"Archive16"
    for p in (folder, folder.parent):
        if p.name in top and possible(p.parent):
            return p.parent
    if folder.name == "blender" and folder.parent.name == "integration" and possible(folder.parent.parent):
        return folder.parent.parent
    return None


class Storage:
    """Each entry points only to predeclared .blend files, never to downloaded code."""

    def __init__(self, folder):
        self.path = resolve_base(folder)
        self.files = {}
        self.available = {}
        if not self.path:
            return
        for relative in DATA["files"]:
            p = self.path / relative
            if relative == "complete/Archive16.blend" and not p.is_file():
                p = self.path / "Archive16.blend"
            if p.is_file():
                self.files[relative] = p
        for uid, row in INDEX.items():
            present = {}
            for key, paths in row["paths"].items():
                for p in paths:
                    if p in self.files:
                        present[key] = p
                        break
            if present:
                self.available[uid] = present

    def search(self, text="", category="ALL", local=False):
        parts = [normalized(s) for s in text.split()]
        ids = self.available if local and self.available else INDEX
        return [uid for uid in ids
                if (category == "ALL" or uid.startswith(category)) and
                all(p in SEARCH[uid] for p in parts)]

    def file(self, uid, variant):
        name = self.available.get(uid, {}).get(variant)
        if name is None:
            raise ValueError("未找到对应的 Blender 文件，请检查根目录和已下载的包")
        return self.files[name], name


def storage(folder, refresh=False):
    global _storage
    key = folder, bpy.data.filepath
    if refresh or _storage is None or _storage[0] != key:
        _storage = key, Storage(folder)
    return _storage[1]


def checksum(f):
    h = hashlib.sha256()
    with f.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def verify(path, relative):
    if (path.suffix != ".blend" or not path.is_file() or
            relative not in DATA["files"] or checksum(path) != DATA["files"][relative]):
        raise ValueError("文件与本版摘要不符。请保留自己的修改，改用原包追加")
    if bpy.data.filepath and path.resolve() == Path(bpy.data.filepath).resolve():
        raise ValueError("正在编辑同一源文件。请在另一份工程中追加")


def collection_names(names, uid, variant):
    if variant == "model":
        choices = [c for c in names if c.startswith(uid+" · ")]
        expected = 1
    else:
        prefixes = ("01 · ", "02 · ", "03 · ") if variant == "gear" else ("01 · ", "02 · ")
        choices = sorted(c for c in names if c.startswith(prefixes))
        expected = len(prefixes)
    if len(choices) != expected:
        raise ValueError("集合数量异常，请检查编号 "+uid)
    return choices


def get_groups(path, uid, variant):
    with bpy.data.libraries.load(str(path), link=False) as (source, loaded):
        names = collection_names(source.collections, uid, variant)
        loaded.collections = names
    groups = loaded.collections
    if not groups or not all(groups):
        raise ValueError("未能读入完整集合")
    return groups


def name_for(uid, variant):
    return uid+" · "+INDEX[uid]["name"]+" · "+LABEL[variant]


def annotate(data, uid, variant, relative):
    data["archive16_id"] = uid
    data["archive16_variant"] = variant
    data["archive16_file"] = relative
    data["archive16_sha256"] = DATA["files"][relative]


def append_asset(context, source, uid, variant, at_cursor=True):
    """Append all interdependent collections in a single library transaction."""
    path, relative = source.file(uid, variant)
    verify(path, relative)
    groups = get_groups(path, uid, variant)
    objects = list(dict.fromkeys(obj for c in groups for obj in c.all_objects))
    roots = [o for o in objects if o.parent is None]
    if not roots or any(o.parent and o.parent not in objects for o in objects):
        raise ValueError("父子关系不完整，未将模型加入场景")
    if variant == "model":
        if len(roots) != 1 or roots[0].type != 'EMPTY':
            raise ValueError("找不到静态模型的根节点")
        # The sheet versions use the same authored meshes with an extra
        # display-only scale and translation on the outermost object.
        obj = roots[0]
        obj.location = (0, 0, 0)
        obj.scale = (1, 1, 1)
        groups[0].instance_offset = (0, 0, 0)
        if "展板缩放" in obj:
            del obj["展板缩放"]
    label = name_for(uid, variant)
    container = bpy.data.collections.new("A16  "+label)
    anchor = bpy.data.objects.new("A16  "+label, None)
    anchor.empty_display_type = 'PLAIN_AXES'
    anchor.empty_display_size = 0.18 if variant in {"gear","cast"} else 0.055
    container.objects.link(anchor)
    annotate(container, uid, variant, relative)
    annotate(anchor, uid, variant, relative)
    for group in groups:
        container.children.link(group)
    for ob in roots:
        ob.parent = anchor
        ob.matrix_parent_inverse.identity()
    if at_cursor:
        anchor.location = context.scene.cursor.location
    context.scene.collection.children.link(container)
    context.view_layer.update()
    for obj in context.selected_objects:
        obj.select_set(False)
    anchor.select_set(True)
    context.view_layer.objects.active = anchor
    return anchor, container


def append_scene(context, source, uid, variant):
    path, relative = source.file(uid, variant)
    if not relative.startswith(("cast/","studio/","action/","equipped/")):
        raise ValueError("分册和总工程请用「加入当前场景」追加单件")
    verify(path, relative)
    with bpy.data.libraries.load(str(path), link=False) as (src, dst):
        if len(src.scenes) != 1:
            raise ValueError("需要单场景的源文件")
        dst.scenes = list(src.scenes)
    scene = dst.scenes[0]
    if not scene:
        raise ValueError("无法读取场景")
    annotate(scene, uid, variant, relative)
    if context.window:
        context.window.scene = scene
    return scene


def spans(uid, variant):
    if variant == "fx":
        return [("fx", "光效全段", 1, 48)]
    if variant in {"gear", "cast"}:
        return INDEX[uid].get("takes", [])
    return []


def cuts(uid, variant, key):
    takes = spans(uid, variant)
    if not takes:
        raise ValueError("当前模型没有动作")
    if key == "*":
        return 1, takes[-1][3]
    for action, _name, a, b in takes:
        if action == key:
            return a, b
    raise ValueError("找不到动作片段")


def anchor_for(obj):
    while obj:
        if obj.get("archive16_id") in INDEX:
            return obj
        obj = obj.parent
    return None


def has_asset(scene, uid, variant):
    def hit(target):
        return target.get("archive16_id") == uid and target.get("archive16_variant") == variant
    return hit(scene) or any(o.type == "EMPTY" and hit(o) for o in scene.objects)
