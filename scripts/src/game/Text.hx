package game;

class Text {
	/** "a|b|c" -> ["a", "b", "c"]; a trailing empty page is dropped **/
	public static function splitPages(text:String):Array<String> {
		var pages = text.split("|");
		if (pages[pages.length - 1] == "") {
			pages.pop();
		}
		return pages;
	}
}
