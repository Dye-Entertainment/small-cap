#include "game/map.h"

#include "ecs/components/map_info.h"
#include "ecs/core/scene_view.h"
#include "resource/asset_manager.h"
#include "utils/logger.h"

#include "compiled/warning_off.h"
#include <algorithm>
#include <cmath>
#include <nlohmann/json.hpp>
#include <vector>
#include "compiled/warning_on.h"

namespace smallcap
{
namespace
{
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

Bool LoadMap(
    const std::string &name, ecs::Scene &scene, const TileInfo &info, Renderer2D &renderer, Map &out
)
{
    out = Map{};
    out.name = name;
    std::string tilemap;
    for (const auto entity : ecs::SceneView<ecs::components::MapInfo>(scene))
    {
        const auto *map_info = scene.Get<ecs::components::MapInfo>(entity);
        tilemap = map_info->tilemap;
        out.title = map_info->title;
        out.musicName = map_info->music;
        out.music = MusicFromName(out.musicName);
        out.rooms = map_info->rooms;
        break;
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
    LOGINFO("Loaded map %s (%dx%d)", name.c_str(), out.width, out.height);
    return true;
}

namespace
{
Int32 RoomColumns(const Map &map)
{
    return std::max(1, map.width / 15);
}
} // namespace

Int32 RoomAt(const Map &map, const Float x, const Float y)
{
    const auto column = static_cast<Int32>(std::floor(x / SCREEN_W));
    const auto row = static_cast<Int32>(std::floor(y / SCREEN_H));
    return row * RoomColumns(map) + column;
}

primitive::AxisAlignedRectangle RoomBounds(const Map &map, const Int32 room)
{
    const Int32 columns = RoomColumns(map);
    const Float x = static_cast<Float>(room % columns) * SCREEN_W;
    const Float y = static_cast<Float>(room / columns) * SCREEN_H;
    return {{x, y}, {x + SCREEN_W, y + SCREEN_H}};
}
} // namespace smallcap
