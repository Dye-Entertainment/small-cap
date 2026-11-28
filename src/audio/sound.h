#pragma once
#include "platform/types.h"

#include "compiled/warning_off.h"
#include <string_view>
#include "compiled/warning_on.h"

namespace smallcap
{
enum class Sfx : UInt8
{
    SWORD,
    SPIN,
    CHARGE,
    HIT,
    ENEMY_DIE,
    HURT,
    CUT,
    POT,
    GEM,
    HEART,
    KEY,
    CHEST,
    ITEM,
    TEXT,
    DOOR,
    UNLOCK,
    SHUTTER,
    PUSH,
    SWITCH,
    SECRET,
    SHRINK,
    GROW,
    ROLL,
    SHOOT,
    BOUNCE,
    BOSS_ROAR,
    BOSS_HIT,
    BOSS_DIE,
    THUD,
    MENU,
    DIE,
    COUNT
};

enum class Music : UInt8
{
    NONE,
    TITLE,
    VILLAGE,
    WOODS,
    TINY,
    DUNGEON,
    BOSS,
    ENDING,
    COUNT
};

Bool InitializeAudio();
void ShutdownAudio();
void PlaySfx(Sfx sfx, Float volume = 1.0f, Float pitch = 1.0f);
void PlayMusic(Music music);
// By file name (resources/sounds/<name>.wav, resources/music/<name>.flac), as the scripts use them.
// Unknown sound effects are ignored; "none" or an unknown track stops the music.
void PlaySfx(std::string_view name, Float volume = 1.0f, Float pitch = 1.0f);
void PlayMusic(std::string_view name);
} // namespace smallcap
