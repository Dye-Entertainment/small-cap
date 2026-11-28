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

	/** Word-wraps each paragraph to `width` characters **/
	public static function wrap(text:String, width:Int):Array<String> {
		var lines = [];
		var paragraphs = text.split("\n");
		if (paragraphs[paragraphs.length - 1] == "") {
			paragraphs.pop();
		}
		for (paragraph in paragraphs) {
			var line = "";
			for (word in ~/\s+/g.split(paragraph)) {
				if (word == "") {
					continue;
				}
				if (line != "" && line.length + 1 + word.length > width) {
					lines.push(line);
					line = "";
				}
				line += (line == "" ? "" : " ") + word;
			}
			lines.push(line);
		}
		return lines;
	}

	public static function pad(value:Int, digits:Int):String {
		var text = Std.string(value);
		while (text.length < digits) {
			text = "0" + text;
		}
		return text;
	}
}
