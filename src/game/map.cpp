#include "game/map.h"

#include "resource/asset_manager.h"
#include "utils/logger.h"

#include "compiled/warning_off.h"
#include <cmath>
#include <nlohmann/json.hpp>
#include <utility>
#include <vector>
#include "compiled/warning_on.h"

namespace smallcap
{
namespace
{
std::string ValueToString(const nlohmann::json &value)
{
    if (value.is_string())
    {
        return value.get<std::string>();
    }
    if (value.is_boolean())
    {
        return value.get<Bool>() ? "true" : "false";
    }
    if (value.is_number_integer())
    {
        return std::to_string(value.get<Int64>());
    }
    if (value.is_number())
    {
        return std::to_string(value.get<Double>());
    }
    return value.dump();
}

// Object type for each game component of an editor scene entity (see resources/scenes/templates)
constexpr std::pair<const char *, const char *> OBJECT_COMPONENTS[] = {
    {"Spawn", "spawn"},   {"Warp", "warp"},     {"Portal", "portal"}, {"Stump", "stump"},
    {"Trigger", "trigger"}, {"Npc", "npc"},     {"Enemy", "enemy"},   {"Sign", "sign"},
    {"Chest", "chest"},   {"Pickup", "pickup"}, {"Door", "door"},     {"Pot", "pot"},
    {"Block", "block"},   {"Switch", "switch"}, {"Bush", "bush"},     {"Torch", "torch"},
};
constexpr Int32 MAX_HIERARCHY_DEPTH = 64;

// "../maps/woods.json" next to game://scenes/woods.scene.json -> game://maps/woods.json
std::string ResolveScenePath(const std::string &path)
{
    if (path.find("://") != std::string::npos)
    {
        return path;
    }
    std::vector<std::string> parts{"scenes"};
    size_t start = 0;
    while (start <= path.size())
    {
        const size_t end = std::min(path.find('/', start), path.size());
        const std::string part = path.substr(start, end - start);
        if (part == "..")
        {
            if (!parts.empty())
            {
                parts.pop_back();
            }
        }
        else if (!part.empty() && part != ".")
        {
            parts.push_back(part);
        }
        start = end + 1;
    }
    std::string resolved = "game://";
    for (size_t i = 0; i < parts.size(); ++i)
    {
        resolved += (i == 0 ? "" : "/") + parts[i];
    }
    return resolved;
}

std::pair<Float, Float> ReadVec2(
    const nlohmann::json &component, const char *field, const std::pair<Float, Float> &fallback
)
{
    const auto it = component.find(field);
    if (it == component.end() || !it->is_array() || it->size() < 2 || !(*it)[0].is_number() ||
        !(*it)[1].is_number())
    {
        return fallback;
    }
    return {(*it)[0].get<Float>(), (*it)[1].get<Float>()};
}

std::string ReadText(const nlohmann::json &component, const char *field)
{
    const auto it = component.find(field);
    return it != component.end() && it->is_string() ? it->get<std::string>() : std::string();
}

// Sum of the local positions up the hierarchy (map objects are never rotated or scaled)
std::pair<Float, Float> WorldPosition(
    const nlohmann::json &entity,
    const std::unordered_map<Int64, const nlohmann::json *> &entities_by_id
)
{
    Float x = 0.0f;
    Float y = 0.0f;
    const nlohmann::json *current = &entity;
    for (Int32 depth = 0; current && depth < MAX_HIERARCHY_DEPTH; ++depth)
    {
        if (const auto components = current->find("components"); components != current->end())
        {
            const auto transform = components->find("Transform");
            if (transform != components->end())
            {
                const auto [lx, ly] = ReadVec2(*transform, "localPosition", {0.0f, 0.0f});
                x += lx;
                y += ly;
            }
        }
        const auto parent = entities_by_id.find(current->value("parent", Int64{0}));
        current = parent == entities_by_id.end() ? nullptr : parent->second;
    }
    return {x, y};
}

// An entity with one of the game's object components, as the object the world spawns from
Bool ReadSceneObject(
    const nlohmann::json &entity,
    const std::unordered_map<Int64, const nlohmann::json *> &entities_by_id, MapObject &out
)
{
    const auto components = entity.find("components");
    if (components == entity.end() || !components->is_object())
    {
        return false;
    }
    const nlohmann::json *type_component = nullptr;
    for (const auto &[component, type] : OBJECT_COMPONENTS)
    {
        if (const auto it = components->find(component); it != components->end())
        {
            out.type = type;
            type_component = &*it;
            break;
        }
    }
    if (!type_component)
    {
        return false;
    }
    out.id = static_cast<Int32>(entity.value("id", Int64{0}));
    for (const char *source : {"", "Conditions"})
    {
        const nlohmann::json *fields = type_component;
        if (*source)
        {
            const auto it = components->find(source);
            if (it == components->end())
            {
                continue;
            }
            fields = &*it;
        }
        for (const auto &[key, value] : fields->items())
        {
            const std::string text = ValueToString(value);
            if (!text.empty())
            {
                out.props[key] = text;
            }
        }
    }
    if (out.type == "spawn")
    {
        out.name = out.Prop("name");
        out.props.erase("name");
    }

    std::pair<Float, Float> half_extents{8.0f, 8.0f};
    std::pair<Float, Float> center{0.0f, 8.0f};
    if (const auto area = components->find("Area"); area != components->end())
    {
        half_extents = ReadVec2(*area, "halfExtents", half_extents);
        center = ReadVec2(*area, "center", center);
    }
    // Scene positions are game pixels with y up; the pivot sits at the bottom of the area
    const auto [x, y] = WorldPosition(entity, entities_by_id);
    out.w = half_extents.first * 2.0f;
    out.h = half_extents.second * 2.0f;
    out.x = x + center.first - half_extents.first;
    out.y = -(y + center.second) - half_extents.second;
    return true;
}

Music MusicFromName(const std::string &name)
{
    if (name == "village")
        return Music::VILLAGE;
    if (name == "woods")
        return Music::WOODS;
    if (name == "tiny")
        return Music::TINY;
    if (name == "dungeon")
        return Music::DUNGEON;
    if (name == "boss")
        return Music::BOSS;
    return Music::NONE;
}
} // namespace

const std::string &MapObject::Prop(const std::string &key) const
{
    static const std::string empty;
    const auto it = props.find(key);
    return it == props.end() ? empty : it->second;
}

Bool LoadTileInfo(TileInfo &info)
{
    auto json =
        resource::AssetManager::GetInstance()->Read<nlohmann::json>(
            resource::AssetPath("game://textures/tileset.json")
        );
    if (!json.has_value())
    {
        LOGERROR("Missing tileset.json");
        return false;
    }
    const nlohmann::json &tileset = *json->Get();
    const auto count = tileset["tilecount"].get<size_t>();
    info.solid.assign(count, 0);
    info.water.assign(count, 0);
    info.animPartner.assign(count, 0);
    for (const auto &[key, props] : tileset["properties"].items())
    {
        const auto id = static_cast<size_t>(std::stoi(key));
        if (id >= count)
        {
            continue;
        }
        info.solid[id] = props.value("solid", false) ? 1 : 0;
        info.water[id] = props.value("water", false) ? 1 : 0;
        if (props.contains("anim"))
        {
            info.animPartner[id] = props["anim"].get<UInt16>();
        }
    }
    return true;
}

Bool LoadMap(const std::string &name, const TileInfo &info, Renderer2D &renderer, Map &out)
{
    auto scene_json = resource::AssetManager::GetInstance()->Read<nlohmann::json>(
        resource::AssetPath("game://scenes/" + name + ".scene.json")
    );
    if (!scene_json.has_value() || !scene_json->Get()->contains("entities"))
    {
        LOGERROR("Missing scene %s", name.c_str());
        return false;
    }
    const nlohmann::json &entities = (*scene_json->Get())["entities"];
    std::unordered_map<Int64, const nlohmann::json *> entities_by_id;
    for (const auto &entity : entities)
    {
        entities_by_id[entity.value("id", Int64{0})] = &entity;
    }

    out = Map{};
    out.name = name;
    std::string tilemap;
    for (const auto &entity : entities)
    {
        const auto components = entity.find("components");
        if (components == entity.end())
        {
            continue;
        }
        if (const auto map_info = components->find("MapInfo"); map_info != components->end())
        {
            tilemap = ReadText(*map_info, "tilemap");
            out.title = ReadText(*map_info, "title");
            out.musicName = ReadText(*map_info, "music");
            out.music = MusicFromName(out.musicName);
            out.rooms = map_info->value("rooms", false);
            continue;
        }
        MapObject object;
        if (ReadSceneObject(entity, entities_by_id, object))
        {
            out.objects.push_back(std::move(object));
        }
    }
    if (tilemap.empty())
    {
        LOGERROR("Scene %s has no MapInfo with a tilemap", name.c_str());
        return false;
    }

    auto json = resource::AssetManager::GetInstance()->Read<nlohmann::json>(
        resource::AssetPath(ResolveScenePath(tilemap))
    );
    if (!json.has_value())
    {
        LOGERROR("Missing tile map %s for scene %s", tilemap.c_str(), name.c_str());
        return false;
    }
    const nlohmann::json &data = *json->Get();
    out.width = data["width"].get<Int32>();
    out.height = data["height"].get<Int32>();

    const size_t cells = static_cast<size_t>(out.width * out.height);
    out.ground.assign(cells, 0);
    out.solid.assign(cells, 0);
    for (const auto &layer : data["layers"])
    {
        const std::string type = layer["type"].get<std::string>();
        if (type == "tilelayer")
        {
            const auto &tiles = layer["data"];
            for (size_t i = 0; i < cells && i < tiles.size(); ++i)
            {
                const auto gid = tiles[i].get<UInt32>();
                const UInt16 id = gid == 0 ? 0 : static_cast<UInt16>(gid - 1);
                out.ground[i] = id;
                if (id < info.solid.size() && info.solid[id])
                {
                    out.solid[i] = 1;
                }
            }
        }
    }
    out.layer = renderer.BuildTileLayer(out.ground, out.width, out.height, info.animPartner);
    LOGINFO("Loaded map %s (%dx%d, %zu objects)", name.c_str(), out.width, out.height,
            out.objects.size());
    return true;
}

Bool IsSolidTile(const Map &map, const Int32 tx, const Int32 ty)
{
    if (tx < 0 || ty < 0 || tx >= map.width || ty >= map.height)
    {
        return true;
    }
    return map.solid[static_cast<size_t>(ty * map.width + tx)] != 0;
}

Bool BoxHitsTiles(const Map &map, const Float x0, const Float y0, const Float x1, const Float y1)
{
    const auto tx0 = static_cast<Int32>(std::floor(x0 / TILE));
    const auto ty0 = static_cast<Int32>(std::floor(y0 / TILE));
    const auto tx1 = static_cast<Int32>(std::floor((x1 - 0.001f) / TILE));
    const auto ty1 = static_cast<Int32>(std::floor((y1 - 0.001f) / TILE));
    for (Int32 ty = ty0; ty <= ty1; ++ty)
    {
        for (Int32 tx = tx0; tx <= tx1; ++tx)
        {
            if (IsSolidTile(map, tx, ty))
            {
                return true;
            }
        }
    }
    return false;
}
} // namespace smallcap
