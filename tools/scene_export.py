"""Writes a map's objects as an evogine editor scene (format "evogine-scene", version 1).

Every Tiled-style object becomes an entity whose Transform sits on the object's pivot (the middle
of its bottom edge) in game pixels with y up, an Area with its size, one component naming its
type (Spawn, Warp, Enemy, ...) with the object's properties, and an engine Sprite (plus
SpriteAnimator) that only previews it in the editor. Entity ids keep the object ids, which the
game uses to remember opened chests, killed enemies and so on.
"""
import json
import os

ATLAS = "../textures/sprites.json"
ROOT_ID = 1000

# Component name and the properties it holds, per object type (game/map.cpp reads them back)
COMPONENTS = {
    "spawn": ("Spawn", ["dir"]),
    "warp": ("Warp", ["map", "spawn"]),
    "portal": ("Portal", ["map", "spawn"]),
    "stump": ("Stump", ["map", "spawn", "text"]),
    "trigger": ("Trigger", ["requires", "text"]),
    "npc": ("Npc", ["npc", "text", "after", "afterIf", "give", "setFlag", "moveIf", "moveX",
                    "moveY", "wander"]),
    "enemy": ("Enemy", ["kind", "color"]),
    "sign": ("Sign", ["text"]),
    "chest": ("Chest", ["item"]),
    "pickup": ("Pickup", ["item"]),
    "door": ("Door", ["kind"]),
    "pot": ("Pot", ["drop"]),
    "block": ("Block", ["lock"]),
    "switch": ("Switch", ["target", "heavy"]),
    "bush": ("Bush", []),
    "torch": ("Torch", []),
}
CONDITIONS = ["showIf", "hideIf", "openIf"]
INT_FIELDS = {"moveX", "moveY"}
BOOL_FIELDS = {"wander", "heavy"}


def field_value(key, value):
    if key in INT_FIELDS:
        return int(value)
    if key in BOOL_FIELDS:
        return value if isinstance(value, bool) else str(value) == "true"
    return str(value)

GROUPS = [
    ("Spawns", {"spawn"}),
    ("Warps", {"warp", "portal", "stump"}),
    ("Triggers", {"trigger"}),
    ("NPCs", {"npc"}),
    ("Enemies", {"enemy"}),
    ("Objects", {"sign", "chest", "pickup", "door", "pot", "block", "switch", "torch"}),
    ("Bushes", {"bush"}),
]

ENEMY_ANIMATIONS = {"beetle": "beetle_down", "ant": "ant_down", "bat": "bat", "boss": "boss_down"}
PICKUP_SPRITES = {"key": "key", "bigkey": "bigkey", "heart": "heart", "heartc": "heart_container"}


def preview(otype, props, w, h):
    """(sprite, animation, tint, flipX) shown by the editor, or None."""
    if otype in ("bush", "pot", "sign", "block"):
        return otype, "", None, False
    if otype == "chest":
        return "chest_closed", "", None, False
    if otype == "switch":
        return "switch_up", "", None, False
    if otype == "torch":
        return "torch_0", "torch", None, False
    if otype == "portal":
        return "portal_0", "portal", None, False
    if otype == "door":
        return "door_%s_%s" % (props.get("kind", "locked"), "h" if h > w else "v"), "", None, False
    if otype == "npc":
        npc = props.get("npc", "elder")
        return npc + "_down_0", npc + "_idle_down", None, False
    if otype == "enemy":
        kind = props.get("kind", "blob")
        if kind == "pod":
            return "pod_down_0", "", None, False
        if kind in ENEMY_ANIMATIONS:
            sprite = "bat_0" if kind == "bat" else kind + "_down_0"
            return sprite, ENEMY_ANIMATIONS[kind], None, False
        color = props.get("color") or "g"
        return "blob_%s_0" % color, "blob_" + color, None, False
    if otype == "pickup":
        item = props.get("item", "")
        if item.startswith("gem_"):
            return item + "_0", item, None, False
        if item == "sunstone":
            return "sunstone_0", "sunstone", None, False
        if item in PICKUP_SPRITES:
            return PICKUP_SPRITES[item], "", None, False
        return None
    if otype == "spawn":
        direction = props.get("dir", "down")
        facing = "right" if direction in ("left", "right") else direction
        return "hero_%s_0" % facing, "", [1.0, 1.0, 1.0, 0.45], direction == "left"
    return None


def display_name(otype, name, props):
    if otype == "spawn":
        return "Spawn " + name
    if otype in ("warp", "portal", "stump"):
        return "%s to %s/%s" % (otype.capitalize(), props.get("map", "?"), props.get("spawn", "?"))
    if otype == "enemy":
        kind = props.get("kind", "blob")
        return "%s %s" % (kind.capitalize(), props["color"]) if props.get("color") else kind.capitalize()
    if otype == "npc":
        return props.get("npc", "npc").capitalize()
    if otype in ("chest", "pickup"):
        return "%s (%s)" % (otype.capitalize(), props.get("item", ""))
    if otype == "door":
        return "Door (%s)" % props.get("kind", "")
    if otype == "pot" and props.get("drop"):
        return "Pot (%s)" % props["drop"]
    return otype.capitalize()


def object_entity(o, parent):
    otype = o["type"]
    props = {p["name"]: p["value"] for p in o.get("properties", [])}
    w, h = float(o["width"]), float(o["height"])
    component, fields = COMPONENTS[otype]
    unknown = set(props) - set(fields) - set(CONDITIONS)
    if unknown:
        raise SystemExit("%s object %d has unsupported properties %s" % (otype, o["id"], unknown))
    components = {
        "Transform": {"localPosition": [o["x"] + w / 2.0, -(o["y"] + h), 0.0]},
        "Area": {"halfExtents": [w / 2.0, h / 2.0], "center": [0.0, h / 2.0]},
    }
    values = {k: field_value(k, props[k]) for k in fields if k in props}
    if otype == "spawn":
        values = {"name": o["name"], **values}
    components[component] = values
    conditions = {k: str(props[k]) for k in CONDITIONS if k in props}
    if conditions:
        components["Conditions"] = conditions
    shown = preview(otype, props, w, h)
    if shown:
        sprite, animation, tint, flip_x = shown
        components["Sprite"] = {"atlas": ATLAS, "sprite": sprite, "pixelsPerUnit": 1.0,
                                "tint": tint or [1.0, 1.0, 1.0, 1.0], "flipX": flip_x}
        if animation:
            components["SpriteAnimator"] = {"animation": animation, "playing": True, "speed": 1.0}
    return {"id": o["id"], "name": display_name(otype, o["name"], props), "parent": parent,
            "components": components}


def write_scene(scene_dir, name, tilemap, title, music, rooms, objects, overwrite):
    path = os.path.join(scene_dir, name + ".scene.json")
    if os.path.exists(path) and not overwrite:
        return False
    entities = [{"id": ROOT_ID, "name": title, "parent": 0, "components": {
        "Transform": {"localPosition": [0.0, 0.0, 0.0]},
        "MapInfo": {"tilemap": tilemap, "title": title, "music": music, "rooms": rooms},
    }}]
    next_id = ROOT_ID + 1
    for group, types in GROUPS:
        members = [o for o in objects if o["type"] in types]
        if not members:
            continue
        entities.append({"id": next_id, "name": group, "parent": ROOT_ID,
                         "components": {"Transform": {"localPosition": [0.0, 0.0, 0.0]}}})
        entities.extend(object_entity(o, next_id) for o in members)
        next_id += 1
    grouped = {t for _, types in GROUPS for t in types}
    missing = {o["type"] for o in objects} - grouped
    if missing:
        raise SystemExit("no scene group for object types %s" % missing)
    os.makedirs(scene_dir, exist_ok=True)
    with open(path, "w") as f:
        json.dump({"format": "evogine-scene", "version": 1, "entities": entities}, f, indent=2)
        f.write("\n")
    return True
