#include "script/game_bindings.h"

#include "audio/sound.h"

namespace smallcap
{
namespace
{
constexpr UInt32 FLIP_X = 1;
constexpr UInt32 FLIP_Y = 2;
constexpr UInt32 SCREEN = 4;

// draw(sprite, x, y, flags, scale, flash, r, g, b, a): the options start at `first`
DrawOptions ReadOptions(const script::Arguments &arguments, const UInt32 first)
{
    DrawOptions options;
    const auto flags = static_cast<UInt32>(arguments.GetInt(first));
    options.flipX = (flags & FLIP_X) != 0;
    options.flipY = (flags & FLIP_Y) != 0;
    options.screen = (flags & SCREEN) != 0;
    options.scale = arguments.GetFloat(first + 1, 1.0f);
    options.flash = arguments.GetFloat(first + 2, 0.0f);
    options.tint = {arguments.GetFloat(first + 3, 1.0f), arguments.GetFloat(first + 4, 1.0f),
                    arguments.GetFloat(first + 5, 1.0f), arguments.GetFloat(first + 6, 1.0f)};
    return options;
}
script::Value MapToScript(const script::Runtime &runtime, const Map &loaded)
{
    script::Value result = runtime.NewObject();
    result.Set("name", runtime.String(loaded.name));
    result.Set("title", runtime.String(loaded.title));
    result.Set("music", runtime.String(loaded.musicName.empty() ? "none" : loaded.musicName));
    result.Set("rooms", runtime.Boolean(loaded.rooms));
    result.Set("width", runtime.Number(loaded.width));
    result.Set("height", runtime.Number(loaded.height));
    script::Value objects = runtime.NewArray();
    for (size_t i = 0; i < loaded.objects.size(); ++i)
    {
        const MapObject &o = loaded.objects[i];
        script::Value object = runtime.NewObject();
        object.Set("id", runtime.Number(o.id));
        object.Set("type", runtime.String(o.type));
        object.Set("name", runtime.String(o.name));
        object.Set("x", runtime.Number(o.x));
        object.Set("y", runtime.Number(o.y));
        object.Set("w", runtime.Number(o.w));
        object.Set("h", runtime.Number(o.h));
        script::Value props = runtime.NewObject();
        for (const auto &[key, value] : o.props)
        {
            props.Set(key, runtime.String(value));
        }
        object.Set("props", props);
        objects.Set(static_cast<UInt32>(i), object);
    }
    result.Set("objects", objects);
    return result;
}

void CommitUi(GameUi *ui, const script::Value &state)
{
    if (!ui || !state.IsObject())
    {
        return;
    }
    UiState &s = ui->State();
    const auto text = [&](const char *key, std::string &out) {
        const script::Value value = state.Get(key);
        if (!value.IsUndefined())
        {
            out = ToUiText(value.ToString());
        }
    };
    const auto flag = [&](const char *key, Bool &out) {
        const script::Value value = state.Get(key);
        if (!value.IsUndefined())
        {
            out = value.ToBool();
        }
    };
    const auto number = [&](const char *key, Int32 &out) {
        const script::Value value = state.Get(key);
        if (!value.IsUndefined())
        {
            out = value.ToInt();
        }
    };
    text("screen", s.screen);
    flag("blink", s.blink);
    number("bob", s.bob);
    text("startText", s.startText);
    text("helpLine1", s.helpLine1);
    text("helpLine2", s.helpLine2);
    const script::Value hearts = state.Get("hearts");
    if (hearts.IsArray())
    {
        s.hearts.clear();
        for (UInt32 i = 0; i < hearts.Length(); ++i)
        {
            s.hearts.push_back(hearts.Get(i).ToString());
        }
    }
    text("gems", s.gems);
    flag("dungeon", s.dungeon);
    number("keys", s.keys);
    flag("bigKey", s.bigKey);
    text("prompt", s.prompt);
    flag("dialog", s.dialog);
    flag("dialogTop", s.dialogTop);
    text("speaker", s.speaker);
    text("text", s.text);
    flag("more", s.more);
    number("arrowFrame", s.arrowFrame);
    flag("paused", s.paused);
    text("controlsText", s.controlsText);
    text("time", s.time);
    flag("gameOver", s.gameOver);
    flag("retry", s.retry);
    text("retryText", s.retryText);
    number("endingLines", s.endingLines);
    text("stats", s.stats);
    ui->Commit();
}

} // namespace

void RegisterGameBindings(script::Runtime &runtime, GameBindings &bindings)
{
    using script::Arguments;
    using script::Value;

    runtime.Register("smallcap.map.load", [&runtime, &bindings](const Arguments &arguments) {
        const std::string name = arguments.GetString(0);
        if (!LoadMap(name, bindings.tileInfo, *bindings.renderer, bindings.map))
        {
            return runtime.Null();
        }
        // A fresh collision world with the solid tiles; the scripts add the objects
        bindings.collision.Clear();
        bindings.collision.AddTileGrid(
            bindings.map.solid.data(), bindings.map.width, bindings.map.height,
            static_cast<Float>(TILE), TILE_CATEGORY, true
        );
        bindings.camera.SetBounds(bindings.map.PixelWidth(), bindings.map.PixelHeight());
        return MapToScript(runtime, bindings.map);
    });
    runtime.Register("smallcap.map.roomAt", [&runtime, &bindings](const Arguments &arguments) {
        return runtime.Number(RoomAt(bindings.map, arguments.GetFloat(0), arguments.GetFloat(1)));
    });
    runtime.Register("smallcap.map.roomBounds", [&runtime, &bindings](const Arguments &arguments) {
        const primitive::AxisAlignedRectangle bounds = RoomBounds(bindings.map, arguments.GetInt(0));
        Value result = runtime.NewArray();
        result.Set(0U, runtime.Number(bounds.min.x));
        result.Set(1U, runtime.Number(bounds.min.y));
        result.Set(2U, runtime.Number(bounds.max.x));
        result.Set(3U, runtime.Number(bounds.max.y));
        return result;
    });

    runtime.Register("smallcap.flags.set", [&bindings](const Arguments &arguments) {
        bindings.flags.Set(arguments.GetString(0));
        return Value();
    });
    runtime.Register("smallcap.flags.has", [&runtime, &bindings](const Arguments &arguments) {
        return runtime.Boolean(bindings.flags.Has(arguments.GetString(0)));
    });
    runtime.Register("smallcap.flags.check", [&runtime, &bindings](const Arguments &arguments) {
        return runtime.Boolean(bindings.flags.Check(arguments.GetString(0)));
    });
    runtime.Register("smallcap.flags.clear", [&bindings](const Arguments &) {
        bindings.flags.Clear();
        return Value();
    });

    runtime.Register("smallcap.camera.set", [&bindings](const Arguments &arguments) {
        bindings.camera.Set(arguments.GetFloat(0), arguments.GetFloat(1));
        return Value();
    });
    runtime.Register("smallcap.camera.follow", [&bindings](const Arguments &arguments) {
        bindings.camera.Follow(arguments.GetFloat(0), arguments.GetFloat(1));
        return Value();
    });
    runtime.Register("smallcap.camera.scrollTo", [&bindings](const Arguments &arguments) {
        bindings.camera.ScrollTo(arguments.GetFloat(0), arguments.GetFloat(1), arguments.GetFloat(2));
        return Value();
    });
    runtime.Register("smallcap.camera.update", [&bindings](const Arguments &arguments) {
        bindings.camera.Update(arguments.GetFloat(0));
        return Value();
    });
    runtime.Register("smallcap.camera.isScrolling", [&runtime, &bindings](const Arguments &) {
        return runtime.Boolean(bindings.camera.IsScrolling());
    });
    runtime.Register("smallcap.camera.shake", [&bindings](const Arguments &arguments) {
        bindings.camera.Shake(arguments.GetFloat(0));
        return Value();
    });
    runtime.Register("smallcap.camera.x", [&runtime, &bindings](const Arguments &) {
        return runtime.Number(bindings.camera.X());
    });
    runtime.Register("smallcap.camera.y", [&runtime, &bindings](const Arguments &) {
        return runtime.Number(bindings.camera.Y());
    });
    runtime.Register("smallcap.camera.maxX", [&runtime, &bindings](const Arguments &) {
        return runtime.Number(bindings.camera.MaxX());
    });
    runtime.Register("smallcap.camera.apply", [&bindings](const Arguments &arguments) {
        bindings.camera.Apply(*bindings.renderer, static_cast<UInt32>(arguments.GetNumber(0)));
        return Value();
    });

    runtime.Register("smallcap.render.beginFrame", [&bindings](const Arguments &arguments) {
        bindings.renderer->BeginFrame(arguments.GetFloat(0, 1.0f));
        return Value();
    });
    runtime.Register("smallcap.render.beginSorted", [&bindings](const Arguments &) {
        bindings.renderer->BeginSorted();
        return Value();
    });
    runtime.Register("smallcap.render.sortKey", [&bindings](const Arguments &arguments) {
        bindings.renderer->SetSortKey(arguments.GetFloat(0));
        return Value();
    });
    runtime.Register("smallcap.render.endSorted", [&bindings](const Arguments &) {
        bindings.renderer->EndSorted();
        return Value();
    });
    runtime.Register("smallcap.render.setCamera", [&bindings](const Arguments &arguments) {
        bindings.renderer->SetCamera(arguments.GetFloat(0), arguments.GetFloat(1));
        return Value();
    });
    runtime.Register("smallcap.render.drawTileLayer", [&bindings](const Arguments &arguments) {
        bindings.renderer->DrawTileLayer(bindings.map.layer, arguments.GetInt(0));
        return Value();
    });
    runtime.Register("smallcap.render.draw", [&bindings](const Arguments &arguments) {
        const DrawOptions options = ReadOptions(arguments, 3);
        const Float x = arguments.GetFloat(1);
        const Float y = arguments.GetFloat(2);
        if (arguments[0].IsNumber())
        {
            const SpriteId id = arguments.GetInt(0, NO_SPRITE);
            if (id != NO_SPRITE)
            {
                bindings.renderer->Draw(id, x, y, options);
            }
        }
        else
        {
            bindings.renderer->Draw(arguments.GetString(0), x, y, options);
        }
        return Value();
    });
    runtime.Register("smallcap.render.drawAnimation", [&bindings](const Arguments &arguments) {
        bindings.renderer->DrawAnimation(arguments.GetString(0), arguments.GetFloat(1), arguments.GetFloat(2),
                                arguments.GetFloat(3), ReadOptions(arguments, 4));
        return Value();
    });
    runtime.Register("smallcap.render.animationFrame", [&runtime, &bindings](const Arguments &arguments) {
        return runtime.Number(bindings.renderer->AnimationFrame(arguments.GetString(0), arguments.GetFloat(1)));
    });
    runtime.Register("smallcap.render.animationDuration", [&runtime, &bindings](const Arguments &arguments) {
        return runtime.Number(bindings.renderer->AnimationDuration(arguments.GetString(0)));
    });
    runtime.Register("smallcap.render.findSprite", [&runtime, &bindings](const Arguments &arguments) {
        return runtime.Number(bindings.renderer->Find(arguments.GetString(0)));
    });
    runtime.Register("smallcap.render.fillRect", [&bindings](const Arguments &arguments) {
        bindings.renderer->FillRect(arguments.GetFloat(0), arguments.GetFloat(1), arguments.GetFloat(2), arguments.GetFloat(3),
                           {arguments.GetFloat(4, 1.0f), arguments.GetFloat(5, 1.0f), arguments.GetFloat(6, 1.0f),
                            arguments.GetFloat(7, 1.0f)},
                           arguments.GetBool(8, true));
        return Value();
    });

    runtime.Register("smallcap.audio.playSfx", [](const Arguments &arguments) {
        PlaySfx(arguments.GetString(0), arguments.GetFloat(1, 1.0f), arguments.GetFloat(2, 1.0f));
        return Value();
    });
    runtime.Register("smallcap.audio.playMusic", [](const Arguments &arguments) {
        PlayMusic(arguments.GetString(0));
        return Value();
    });

    runtime.Register("smallcap.ui.commit", [&bindings](const Arguments &arguments) {
        CommitUi(bindings.ui, arguments[0]);
        return Value();
    });
}
} // namespace smallcap
