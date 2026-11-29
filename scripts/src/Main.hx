import evogine.HotReload;
import game.Game;

/**
	Small Cap's gameplay. The C++ side (src/script/game_script.cpp) runs this file on QuickJS and
	calls smallcap.game.tick(down, pressed) at 60 Hz and smallcap.game.render() every frame; the
	scripts draw, play sounds and fill in the UI through the smallcap.* natives.

	The game starts on the first tick, not while the file loads: during a hot reload the new
	scripts load while the old ones still run, and must not touch the shared C++ state (the scene,
	the map, the collision world) until they take over in the restore hook, where the new systems
	start on the entities as they are.
**/
class Main {
	static var game:Game = null;

	static function main() {
		var exports = {
			tick: (down:Int, pressed:Int) -> current().tick(down, pressed),
			render: () -> current().render(),
		};
		js.Syntax.code("smallcap.game = {0}", exports);
		HotReload.onSave(() -> game == null ? null : game.save());
		HotReload.onRestore(state -> game = new Game(false, state));
	}

	static function current():Game {
		if (game == null) {
			game = new Game(true);
		}
		return game;
	}
}
