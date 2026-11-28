package native;

/** The RmlUi document (resources/ui/game.rml); field names follow UiState in src/ui/game_ui.h. **/
@:native("smallcap.ui")
extern class NativeUi {
	static function commit(state:Dynamic):Void;
}
