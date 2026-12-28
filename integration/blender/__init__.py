"""Archive 16, native Blender append panel."""

bl_info = {
    "name": "Archive 16 · 素材取用",
    "author": "Archive 16",
    "version": (1, 0, 0),
    "blender": (4, 3, 0),
    "location": "3D View > Sidebar > Archive 16",
    "description": "在本机按编号查找和追加单件、光效、持械与角色，预览选定动作",
    "category": "Import-Export",
}

from .panel import register, unregister
