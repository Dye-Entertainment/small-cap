#include "game/game_scene.h"

#include "core/application.h"
#include "graphics/renderer.h"
#include "utils/logger.h"

#include "compiled/warning_off.h"
#include <stb/stb_image_write.h>
#include "compiled/warning_on.h"

#include "compiled/warning_off.h"
#include <algorithm>
#include <cstdlib>
#include <sstream>
#include "compiled/warning_on.h"

namespace smallcap
{
namespace
{
UInt32 Mask(const Controls &controls, const Bool Button::*field)
{
    const Button *buttons[] = {&controls.left,  &controls.right,  &controls.up,   &controls.down,
                               &controls.sword, &controls.action, &controls.roll, &controls.start};
    UInt32 mask = 0;
    for (UInt32 i = 0; i < 8; ++i)
    {
        if (buttons[i]->*field)
        {
            mask |= 1u << i;
        }
    }
    return mask;
}
} // namespace

GameScene::GameScene(Renderer2D *renderer, GameUi *ui)
{
    running = script.Initialize(renderer, ui);
    if (const char *input = std::getenv("SMALLCAP_INPUT"))
    {
        std::stringstream stream(input);
        std::string token;
        while (stream >> token)
        {
            const size_t colon = token.find(':');
            if (colon == std::string::npos)
            {
                continue;
            }
            inputSteps.push_back({token.substr(0, colon), std::atoi(token.c_str() + colon + 1)});
        }
    }
    if (const char *shots = std::getenv("SMALLCAP_SHOTS"))
    {
        std::stringstream stream(shots);
        std::string token;
        while (std::getline(stream, token, ','))
        {
            shotTicks.push_back(std::atoi(token.c_str()));
        }
    }
}

GameScene::~GameScene()
{
    script.Shutdown();
}

void GameScene::ApplyInputSteps()
{
    if (inputIndex >= inputSteps.size())
    {
        return;
    }
    const InputStep &step = inputSteps[inputIndex];
    const auto set = [&](Button &b, const char *name) {
        const Bool down = step.buttons.find(name) != std::string::npos;
        b.pressed = down && (inputFrame == 0 || !b.down);
        b.released = !down && b.down;
        b.down = down;
    };
    set(controls.left, "left");
    set(controls.right, "right");
    set(controls.up, "up");
    set(controls.down, "down");
    set(controls.sword, "sword");
    set(controls.action, "action");
    set(controls.roll, "roll");
    set(controls.start, "start");
    if (++inputFrame >= step.frames)
    {
        inputFrame = 0;
        inputIndex++;
    }
}

void GameScene::Update(const double elapsed_seconds)
{
    if (!running)
    {
        return;
    }
    script.PollReload();
    if (inputSteps.empty())
    {
        PollControls(controls);
    }
    accumulator += std::min(elapsed_seconds, 0.1);
    Int32 steps = 0;
    while (accumulator >= TICK && steps < 4)
    {
        if (!inputSteps.empty())
        {
            ApplyInputSteps();
        }
        totalTicks++;
        script.Tick(Mask(controls, &Button::down), Mask(controls, &Button::pressed));
        ConsumePresses(controls);
        accumulator -= TICK;
        ++steps;
    }
}

void GameScene::HandleShots()
{
    for (auto it = pendingShots.begin(); it != pendingShots.end();)
    {
        if (it->second.wait_for(std::chrono::seconds(0)) != std::future_status::ready)
        {
            ++it;
            continue;
        }
        resource::RawTexture shot = it->second.get();
        stbi_flip_vertically_on_write(1);
        stbi_write_png(it->first.c_str(), shot.width, shot.height, shot.nrOfChannels,
                       shot.pixels.data(), shot.width * shot.nrOfChannels);
        LOGINFO("Saved %s", it->first.c_str());
        it = pendingShots.erase(it);
    }
    if (!shotTicks.empty())
    {
        if (shotTicks.front() >= 0 && totalTicks >= shotTicks.front())
        {
            const char *prefix = std::getenv("SMALLCAP_SHOT_PREFIX");
            const std::string path =
                std::string(prefix ? prefix : "shot") + "_" + std::to_string(shotTicks.front()) + ".png";
            pendingShots.emplace_back(path, graphics::Renderer::GetInstance()->RequestScreenshot());
            shotTicks.erase(shotTicks.begin());
            if (shotTicks.empty())
            {
                shotTicks.push_back(-1);
            }
        }
    }
    if (shotTicks.size() == 1 && shotTicks.front() == -1 && pendingShots.empty())
    {
        core::Application::GetInstance()->Quit();
    }
}

void GameScene::Render()
{
    if (!shotTicks.empty() || !pendingShots.empty())
    {
        HandleShots();
    }
    if (running)
    {
        script.Render();
    }
}
} // namespace smallcap
