import evogine.HotReload;
import game.Game;

/**
	Small Cap's gameplay. The C++ side (src/script/game_script.cpp) runs this file on QuickJS and
	calls smallcap.game.tick(down, pressed) at 60 Hz and smallcap.game.render() every frame; the
	scripts draw, play sounds and fill in the UI through the smallcap.* natives.
**/
class Main {
	static var game:Game;

	static function main() {
		game = new Game();
		var exports = {
			tick: (down:Int, pressed:Int) -> game.tick(down, pressed),
			render: () -> game.render(),
		};
		js.Syntax.code("smallcap.game = {0}", exports);
		HotReload.onSave(() -> game.save());
		HotReload.onRestore(state -> game.restore(state));
	}
}
