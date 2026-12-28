"""Blender 4.3 sidebar, with a small window-local catalogue browser."""
import bpy
from bpy.app.handlers import persistent
from bpy.props import BoolProperty, EnumProperty, IntProperty, PointerProperty, StringProperty
import bpy.utils.previews
from . import library as lib, viewmodel

_PICS = None
_RANGES = {}
PER_PAGE = 6


def state(context):
    return context.window_manager.archive16


def inputs(p):
    stock = lib.storage(p.folder)
    hits = stock.search(p.query, p.category, p.available)
    uid = p.uid if p.uid in hits else hits[0] if hits else ""
    if not uid:
        return stock, hits, "", ""
    entry = lib.INDEX[uid]
    options = stock.available.get(uid, {})
    variant = p.variant if p.variant in entry["paths"] else next(iter(options or entry["paths"]))
    if variant not in options and options and p.available:
        variant = next(iter(options))
    return stock, hits, uid, variant


def reset_search(self, context):
    self.page = 0
    self.uid = ""


def current(scene):
    return getattr(scene, "session_uid", scene.as_pointer())


def picture(uid, variant, alt=False):
    group = "glow" if variant == "fx" or (alt and uid.startswith("V")) else "thumbs"
    key = group+"/"+uid
    if key not in _PICS:
        img = lib.BASE / (key+".webp")
        if not img.is_file():
            return 0
        _PICS.load(key, str(img), 'IMAGE')
    return _PICS[key].icon_id


class ARCHIVE16_PG_search(bpy.types.PropertyGroup):
    folder: StringProperty(name="根目录", description="选择解压后的 Archive16 文件夹，可留空以检测当前工程所在目录",
                           subtype='DIR_PATH', update=reset_search, options={'SKIP_SAVE'})
    query: StringProperty(name="搜索", description="按编号、名称、别名或年份检索。空格可组合关键词",
                          update=reset_search, options={'TEXTEDIT_UPDATE','SKIP_SAVE'})
    category: EnumProperty(items=lib.GROUPS, name="分类", update=reset_search, options={'SKIP_SAVE'})
    uid: StringProperty(default="A002", options={'SKIP_SAVE'})
    variant: StringProperty(default="model", options={'SKIP_SAVE'})
    page: IntProperty(default=0, min=0, options={'SKIP_SAVE'})
    available: BoolProperty(name="仅本地", description="选择根目录后，仅显示已安装的编号和版本",
                            default=True, update=reset_search, options={'SKIP_SAVE'})
    at_cursor: BoolProperty(name="放在 3D 游标处", description="关闭时放在场景原点",
                            default=True, options={'SKIP_SAVE'})
    expand: BoolProperty(name="更多信息", default=False, options={'SKIP_SAVE'})
    results: BoolProperty(name="列表", default=True, options={'SKIP_SAVE'})
    alt: BoolProperty(name="技能图", default=False, options={'SKIP_SAVE'})


class ARCHIVE16_OT_scan(bpy.types.Operator):
    bl_idname = "archive16.refresh"
    bl_label = "刷新本地文件"
    bl_description = "重新核对本地文件夹层级。仅在取用时计算单件摘要"

    def execute(self, context):
        p = state(context)
        store = lib.storage(p.folder, True)
        reset_search(p,context)
        if not store.available:
            self.report({'WARNING'},"没有找到素材，请指向解压后的 Archive16 文件夹")
        else:
            self.report({'INFO'},"检测到 %d 个编号" % len(store.available))
        return {'FINISHED'}


class ARCHIVE16_OT_select(bpy.types.Operator):
    bl_idname = "archive16.choose"
    bl_label = "选取条目"
    bl_description = "切换预览，不会更改工程"

    uid: StringProperty()
    variant: StringProperty()
    page: IntProperty(default=-1)
    direct: BoolProperty(default=False)

    def execute(self, context):
        p = state(context)
        if self.page >= 0:
            hits = inputs(p)[1]
            p.page = min(self.page,max(0,(len(hits)-1)//PER_PAGE))
            if hits:
                p.uid = hits[p.page*PER_PAGE]
            return {'FINISHED'}
        if self.uid not in lib.INDEX:
            return {'CANCELLED'}
        if self.direct:
            p.query = ""
            p.category = "ALL"
            if self.uid not in lib.storage(p.folder).available:
                p.available = False
            p.page = inputs(p)[1].index(self.uid)//PER_PAGE
        p.uid = self.uid
        if self.variant:
            p.variant = self.variant
        return {'FINISHED'}


class ARCHIVE16_OT_from_selection(bpy.types.Operator):
    bl_idname = "archive16.from_selection"
    bl_label = "从选中物定位"
    bl_description = "从本插件追加的任一物件追溯到编号与版本"

    def execute(self, context):
        item = lib.anchor_for(context.active_object)
        if not item and context.scene.get("archive16_id") in lib.INDEX:
            item = context.scene
        if not item:
            self.report({'INFO'},"请先选中本面板追加的模型或它的根节点")
            return {'CANCELLED'}
        return bpy.ops.archive16.choose(uid=item["archive16_id"], variant=item["archive16_variant"], direct=True)


class ARCHIVE16_OT_place(bpy.types.Operator):
    bl_idname = "archive16.append"
    bl_label = "加入当前场景"
    bl_description = "带入当前工程并选中总控空物体，不带摄影棚。不会覆盖正在编辑的文件"
    bl_options = {'REGISTER','UNDO'}

    uid: StringProperty(options={'HIDDEN'})
    variant: StringProperty(options={'HIDDEN'})
    new_scene: BoolProperty(default=False, options={'HIDDEN'})
    use_foreground: BoolProperty(default=False, options={'HIDDEN'})

    @classmethod
    def poll(cls, context):
        return context.mode=='OBJECT' and context.scene is not None

    @classmethod
    def description(cls, context, properties):
        if properties.use_foreground:
            return "追加透明背景的第一人称副本，隐藏头部和身体，添加按握持位置校准的主观镜头"
        if properties.new_scene:
            return "追加独立场景并切换到该场景，保留原帧率、摄影棚和相机"
        return cls.bl_description

    def execute(self, context):
        p = state(context)
        stock = lib.storage(p.folder)
        current_uid, current_type = inputs(p)[2:]
        uid = self.uid or current_uid
        variant = self.variant or current_type
        if not uid or variant not in lib.INDEX.get(uid, {}).get("paths", {}):
            self.report({'WARNING'},"请选择一个素材版本")
            return {'CANCELLED'}
        try:
            if self.use_foreground:
                if variant!="gear":
                    raise ValueError("需要人物持械场景")
                profile = viewmodel.read(uid)
                scene = lib.append_scene(context,stock,uid,variant)
                viewmodel.configure(scene,uid,profile)
                viewmodel.switch(context,scene,"hip")
            elif self.new_scene:
                lib.append_scene(context,stock,uid,variant)
            else:
                lib.append_asset(context,stock,uid,variant,p.at_cursor)
        except (OSError, ValueError, RuntimeError) as error:
            self.report({'ERROR'},str(error))
            return {'CANCELLED'}
        self.report({'INFO'},lib.name_for(uid,variant)+" 已追加")
        return {'FINISHED'}


class ARCHIVE16_OT_lens(bpy.types.Operator):
    bl_idname = "archive16.lens"
    bl_label = "查看主观镜头"
    bl_description = "切换这个主观动作场景的相机"
    bl_options = {'UNDO'}

    slot: StringProperty(default="hip")

    @classmethod
    def poll(cls, context):
        return bool(context.scene and context.scene.get("archive16_fps"))

    def execute(self, context):
        try:
            viewmodel.switch(context,context.scene,self.slot)
        except ValueError as error:
            self.report({'ERROR'},str(error))
            return {'CANCELLED'}
        return {'FINISHED'}


class ARCHIVE16_OT_range(bpy.types.Operator):
    bl_idname = "archive16.preview"
    bl_label = "预览动作"
    bl_description = "设置场景的预览区间并跳到首帧。保留渲染起止帧和原工程帧率"
    bl_options = {'UNDO'}

    uid: StringProperty()
    variant: StringProperty()
    key: StringProperty()
    frame: IntProperty(min=0,default=0)

    def execute(self, context):
        scene = context.scene
        sid = current(scene)
        if self.key == "reset":
            if sid not in _RANGES:
                self.report({'INFO'},"本次未设置预览区间")
                return {'CANCELLED'}
            prior, a, b, time, sub = _RANGES.pop(sid)
            scene.use_preview_range = True
            scene.frame_preview_end = max(a,b,scene.frame_preview_end)
            scene.frame_preview_start = a
            scene.frame_preview_end = b
            scene.use_preview_range = prior
            scene.frame_set(time, subframe=sub)
            return {'FINISHED'}
        if self.uid not in lib.INDEX or not lib.has_asset(scene,self.uid,self.variant):
            self.report({'WARNING'},"此场景未追加该版本")
            return {'CANCELLED'}
        try:
            a,b = lib.cuts(self.uid,self.variant,self.key)
        except ValueError as error:
            self.report({'WARNING'},str(error))
            return {'CANCELLED'}
        _RANGES.setdefault(sid,(scene.use_preview_range,scene.frame_preview_start,
                               scene.frame_preview_end,scene.frame_current,scene.frame_subframe))
        scene.use_preview_range = True
        scene.frame_preview_end = max(scene.frame_preview_end,b)
        scene.frame_preview_start = a
        scene.frame_preview_end = b
        scene.frame_set(self.frame if a<=self.frame<=b else a)
        return {'FINISHED'}

def choose(layout, uid, text, *, variant="", on=False, jump=False):
    button = layout.operator("archive16.choose", text=text, depress=on)
    button.uid = uid
    button.variant = variant
    button.direct = jump


def preview(layout, uid, variant, key, text, frame=0):
    button = layout.operator("archive16.preview", text=text)
    button.uid = uid
    button.variant = variant
    button.key = key
    button.frame = frame


def fold(layout, p, key, label):
    header = layout.row(align=True)
    header.prop(p,key,text=label,icon='TRIA_DOWN' if getattr(p,key) else 'TRIA_RIGHT',emboss=False)
    return getattr(p,key)


def wrapped(box, text, length):
    # CJK ideographs occupy about twice as much horizontal space as ASCII.
    buf, w = "", 0
    for c in text:
        n = 1 if c.isascii() else 2
        if w+n>length and buf:
            box.label(text=buf)
            buf, w = "", 0
        buf += c
        w += n
    if buf:
        box.label(text=buf)


def draw_results(out, p, stock, hits, uid):
    n = len(hits)
    i = min(p.page,(n-1)//PER_PAGE)
    group = out.column(align=True)
    for code in hits[i*PER_PAGE:(i+1)*PER_PAGE]:
        line = group.row(align=True)
        text = code+"   "+lib.INDEX[code]["name"]
        choose(line, code,text,on=uid==code)
        if not p.available and code in stock.available:
            line.label(text="",icon='CHECKMARK')
    if n > PER_PAGE:
        row = out.row(align=True)
        row.alignment = 'CENTER'
        for left in (True,False):
            if not left:
                row.label(text="%d / %d"%(i+1, (n-1)//PER_PAGE+1))
            cell = row.row(align=True)
            cell.enabled = (i>0) if left else ((i+1)*PER_PAGE<n)
            op = cell.operator("archive16.choose",text="",icon='TRIA_LEFT' if left else 'TRIA_RIGHT')
            op.page = i+(-1 if left else 1)


def draw_detail(out,p,uid,variant,record,available,context):
    box = out.box()
    box.label(text=uid+"   "+record["name"],icon='OUTLINER_COLLECTION')
    head = box.row(align=True)
    if uid[0] in 'PV':
        head.label(text=record["section"]+"  /  "+record["term"])
        if uid.startswith("V"):
            head.prop(p,"alt",toggle=1)
    else:
        head.label(text=record["section"]+"  /  "+record["year"])
    values = record["paths"]
    if len(values)>1:
        buttons = box.row(align=True)
        for mode in values:
            cell = buttons.row(align=True)
            if p.available and available:
                cell.enabled = mode in available
            choose(cell, uid, lib.LABEL[mode], variant=mode,on=mode==variant)
    img = picture(uid,variant,p.alt)
    if img:
        frame = box.row()
        frame.alignment = 'CENTER'
        factor = max(5.0,min(13.0,context.region.width/23.0/context.preferences.system.ui_scale))
        frame.template_icon(icon_value=img, scale=factor)
    if variant == "fx":
        box.label(text="24 FPS   /   "+record["effect"]+"    1–48")
    elif "takes" in record and variant in {"cast","gear"}:
        box.label(text="24 FPS    /    %s 帧    /    %s 段" % (record["takes"][-1][3],len(record["takes"])))
    width = max(18, int(context.region.width/context.preferences.system.ui_scale/7.5)-6)
    if fold(box,p,"expand","资料和配套"):
        small = box.column(align=True)
        small.scale_y = 0.93
        if record.get("note"):
            wrapped(small,record["note"],width)
        if record.get("effect") and variant!="fx":
            wrapped(small,"技能  "+record["effect"] if uid.startswith("V") else "光效  "+record["effect"],width)
        if record.get("stats"):
            kind, mag, reserve, reload_time, accuracy, damage = record["stats"]
            if mag:
                small.label(text=kind+"    "+mag+" / "+reserve)
            if reload_time:
                small.label(text="装填  "+reload_time+" 秒")
            if accuracy:
                small.label(text="精准  "+accuracy)
            if damage:
                small.label(text="无甲身伤试算  "+damage)
        partner = record.get("partner")
        if partner in lib.INDEX:
            choose(box,partner,"配套   "+partner+"   "+lib.INDEX[partner]["name"],
                   variant="cast" if partner[0] in 'PV' else "gear",jump=True)
        small = box.column(align=True)
        wrapped(small,"独立设计。资料名称供检索，参数含估计。",width)
    if variant not in available:
        missing = out.box()
        missing.label(text="需要以下源文件",icon='INFO')
        wrapped(missing,record["paths"][variant][0],width)
        if variant == "model":
            missing.label(text="也可使用分册或总工程")
        return
    out.prop(p,"at_cursor")
    op = out.column(align=True)
    op.scale_y = 1.33
    add = op.operator("archive16.append",text="加入当前场景",icon='APPEND_BLEND')
    add.uid,add.variant = uid,variant
    if available[variant].startswith(("action/","cast/","studio/","equipped/")):
        separate = op.operator("archive16.append",text="作为新场景",icon='SCENE_DATA')
        separate.uid,separate.variant,separate.new_scene = uid,variant,True
        if variant=="gear":
            fp = op.operator("archive16.append",text="新建第一人称场景",icon='CAMERA_DATA')
            fp.uid,fp.variant,fp.use_foreground = uid,variant,True
    if context.mode != 'OBJECT':
        out.label(text="请先回到物体模式",icon='INFO')
    return


class ARCHIVE16_PT_shelf(bpy.types.Panel):
    bl_label = "素材取用"
    bl_idname = "ARCHIVE16_PT_shelf"
    bl_space_type = 'VIEW_3D'
    bl_region_type = 'UI'
    bl_category = "Archive 16"

    def draw(self, context):
        p = state(context)
        out = self.layout
        stock, hits, uid, variant = inputs(p)
        folder = out.row(align=True)
        folder.prop(p,"folder",text="")
        folder.operator("archive16.refresh",text="",icon='FILE_REFRESH')
        if not stock.available:
            out.label(text="选择解压后的 Archive16 目录",icon='INFO')
        row = out.row(align=True)
        row.prop(p,"category",text="")
        row.prop(p,"available",toggle=1)
        line = out.row(align=True)
        line.prop(p,"query",text="",icon='VIEWZOOM')
        line.operator("archive16.from_selection",text="",icon='EYEDROPPER')
        if not uid:
            out.label(text="没有匹配的编号")
            return
        caption="匹配 %d    /    本地 %d" % (len(hits),len(stock.available))
        if fold(out,p,"results",caption):
            draw_results(out,p,stock,hits,uid)
        record = lib.INDEX[uid]
        available = stock.available.get(uid,{})
        draw_detail(out,p,uid,variant,record,available,context)


class ARCHIVE16_PT_takes(bpy.types.Panel):
    bl_label = "动作预览"
    bl_idname = "ARCHIVE16_PT_takes"
    bl_category = "Archive 16"
    bl_space_type = 'VIEW_3D'
    bl_region_type = 'UI'

    def draw(self, context):
        out = self.layout
        sc = context.scene
        if sc.get("archive16_fps"):
            row = out.row(align=True)
            for slot, label in viewmodel.SLOTS.items():
                active = bool(sc.camera and sc.camera.get("archive16_slot")==slot)
                row.operator("archive16.lens",text=label,depress=active).slot = slot
        if current(sc) in _RANGES:
            preview(out,"","","reset","恢复原预览区间和帧号")
        stock, hits, uid, variant = inputs(state(context))
        if not uid:
            return
        series = lib.spans(uid,variant)
        if not series:
            out.label(text="请选择光效、持械或角色")
            return
        ok = lib.has_asset(sc,uid,variant)
        if ok:
            out.label(text=uid+"    选段后按空格播放",icon='PLAY')
            fps = sc.render.fps/sc.render.fps_base
            if abs(fps-24)>0.01:
                out.label(text="本场景为 %.2f FPS，原片 24 FPS"%fps,icon='INFO')
        else:
            out.label(text="追加到场景后可定位片段",icon='INFO')
        area = out.column(align=True)
        area.enabled = ok
        if variant == "fx":
            preview(area,uid,variant,"*","光效展示    17",17)
        elif variant=="cast" and uid[0]=="V":
            n = lib.SKILL_FRAMES[int(uid[1:])-1]
            preview(area,uid,variant,"*","技能展示    %d"%n,n)
        if len(series)>1:
            preview(area,uid,variant,"*","全程    1–%d" % series[-1][3])
        for key, name, a, b in series:
            preview(area,uid,variant,key,"%s    %d–%d" % (name,a,b))


CLASSES = (ARCHIVE16_PG_search, ARCHIVE16_OT_scan, ARCHIVE16_OT_select,
           ARCHIVE16_OT_from_selection, ARCHIVE16_OT_place, ARCHIVE16_OT_lens, ARCHIVE16_OT_range,
           ARCHIVE16_PT_shelf, ARCHIVE16_PT_takes)


@persistent
def load_post(_):
    _RANGES.clear()
    lib._storage = None


def register():
    global _PICS
    for c in CLASSES:
        bpy.utils.register_class(c)
    bpy.types.WindowManager.archive16 = PointerProperty(type=ARCHIVE16_PG_search)
    _PICS = bpy.utils.previews.new()
    bpy.app.handlers.load_post.append(load_post)


def unregister():
    global _PICS
    if load_post in bpy.app.handlers.load_post:
        bpy.app.handlers.load_post.remove(load_post)
    del bpy.types.WindowManager.archive16
    if _PICS is not None:
        bpy.utils.previews.remove(_PICS)
        _PICS = None
    load_post(None)
    for c in reversed(CLASSES):
        bpy.utils.unregister_class(c)
