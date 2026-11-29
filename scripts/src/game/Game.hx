package game;

import components.Actor;
import components.Boss;
import components.Player;
import components.Room;
import evogine.Engine;
import game.Request.RequestType;
import game.systems.BossSystem;
import native.NativeCamera;
import native.NativeFlags;
import native.NativeUi;
import render.DrawOptions;
import render.Gfx;

enum abstract Phase(Int) {
	var Title;
	var Play;
	var Dialog;
	var ItemGet;
	var FadeOut;
	var FadeIn;
	var Shrink;
	var Grow;
	var GameOver;
	var Pause;
	var Ending;
}

typedef ItemDef = {sprite:String, text:String};

/**
	The game around the area being played (World, whose scene's systems run the gameplay): title,
	dialogs, item fanfares, warps, game over and the ending.
**/
class Game {
	static inline var FADE_TIME = 0.3;
	static inline var LINE_CHARS = 34;
	static inline var PAGE_LINES = 3;
	static inline var TYPE_SPEED = 55.0;
	static inline var TICK = World.TICK;

	static final ITEMS:Map<String, ItemDef> = [
		"sword" => {
			sprite: "item_sword",
			text: "You got Elder Bram's old sword!|Press Z to swing it. Hold Z to charge, then let go for a spin attack!|Press C to roll."
		},
		"key" => {sprite: "key", text: "You found a small key!|It opens a locked door somewhere in this dungeon."},
		"bigkey" => {sprite: "bigkey", text: "You got the Big Key!|It opens the great door of Root Hollow's master."},
		"heartc" => {sprite: "heart_container", text: "You got a Heart Container!|Your life grew by one heart, and you are fully healed."},
		"gems20" => {sprite: "gem_r_0", text: "You found 20 gems!"},
		"gems50" => {sprite: "gem_r_0", text: "You found 50 gems! What a haul!"},
		"sunstone" => {sprite: "sunstone_0", text: "You got the Sunstone!|Its warm light pours through the roots of the hollow..."},
	];

	public var world = new World();

	final controls = new Controls();
	final noControls = new Controls();
	var phase:Phase = Title;
	var phaseTime = 0.0;
	var brightness = 1.0;
	var playTime = 0.0;

	// Dialog
	var pages:Array<String> = [];
	var page = 0;
	var typed = 0.0;

	// What happens once the current dialog closes
	var pendingItem = "";
	var pendingShrink = false;
	var pendingEnding = false;
	var warpMap = "";
	var warpSpawn = "";
	var currentItem = "";

	/**
		At the title screen; `autostart` lets the test hooks skip it (SMALLCAP_AUTOSTART,
		SMALLCAP_MAP). With `saved` (a hot reload, see save) the game goes on where it was instead.
	**/
	public function new(autostart:Bool, ?saved:Dynamic) {
		if (saved != null && restore(saved)) {
			return;
		}
		world.enterMap("village", "start");
		Sfx.music("title");
		if (autostart && (Engine.getEnv("SMALLCAP_AUTOSTART") != null || Engine.getEnv("SMALLCAP_MAP") != null)) {
			newGame();
		}
	}

	/** The player's Player component **/
	var player(get, never):Player;

	inline function get_player():Player {
		return Player.on(world.player);
	}

	function newGame():Void {
		NativeFlags.clear();
		world.gems = 0;
		world.keys = 0;
		world.bigKey = false;
		world.hasSword = false;
		world.hp = 6;
		world.maxHp = 6;
		playTime = 0.0;
		pendingItem = "";
		pendingShrink = false;
		pendingEnding = false;

		// Test hooks: jump straight into an area
		var map = Engine.getEnv("SMALLCAP_MAP");
		var spawn = Engine.getEnv("SMALLCAP_SPAWN");
		if (Engine.getEnv("SMALLCAP_SWORD") != null) {
			world.applyItem("sword");
		}
		var flags = Engine.getEnv("SMALLCAP_FLAGS");
		if (flags != null) {
			for (flag in flags.split(",")) {
				if (flag == "") {
					continue;
				}
				world.setFlag(flag);
				if (flag == "bigkey")
					world.bigKey = true;
				if (flag == "key")
					world.keys++;
			}
		}
		world.peaceful = Engine.getEnv("SMALLCAP_PEACE") != null;
		world.enterMap(map != null ? map : "village", spawn != null ? spawn : "start");
		var pos = Engine.getEnv("SMALLCAP_POS");
		if (pos != null && pos.split(",").length == 2) {
			var parts = pos.split(",");
			(world.player : Body).moveTo(Std.parseFloat(parts[0]) * World.TILE, Std.parseFloat(parts[1]) * World.TILE);
			world.enterRoomAtPlayer();
		}
		updateMusic();
		setPhase(FadeIn);
		if (map == null) {
			world.request.type = RequestType.Dialog;
			world.request.pages = Text.splitPages("Capo: Pip! Psst, Pip! Wake up, sleepyhead!|Capo: Yes, it's me, Capo, the smartest hat in Hearthwood. Elder Bram wants to see us in the village square!|Capo: Use the arrow keys to walk. Press X to talk to folks. Let's go!");
		}
		if (Engine.getEnv("SMALLCAP_ENDING") != null) {
			world.request = new Request();
			setPhase(Ending);
			Sfx.music("ending");
		}
	}

	inline function setPhase(next:Phase):Void {
		phase = next;
		phaseTime = 0.0;
	}

	function updateMusic():Void {
		var desired = world.map != null ? world.map.music : "none";
		if (world.rooms) {
			var room = world.playerRoom();
			for (boss in Boss.all()) {
				if (world.live(boss.entity) && Room.on(boss.entity).room == room) {
					desired = Actor.on(boss.entity).state == BossSystem.DYING ? "none" : "boss";
				}
			}
			if (world.hasFlag("boss_dead") && room == 1) {
				desired = "none";
			}
		}
		Sfx.music(desired);
	}

	function openDialog(sourcePages:Array<String>):Void {
		pages = [];
		for (text in sourcePages) {
			var lines = evogine.Text.wrap(text, LINE_CHARS);
			var i = 0;
			while (i < lines.length) {
				pages.push(lines.slice(i, i + PAGE_LINES).join("\n"));
				i += PAGE_LINES;
			}
		}
		if (pages.length == 0) {
			finishDialog();
			return;
		}
		page = 0;
		typed = 0.0;
		setPhase(Dialog);
	}

	function advanceDialog():Void {
		var total = pages[page].length;
		if (typed < total) {
			typed = total;
			return;
		}
		Sfx.play("menu", 0.5);
		page++;
		typed = 0.0;
		if (page >= pages.length) {
			finishDialog();
		}
	}

	function finishDialog():Void {
		setPhase(Play);
		var p = player;
		if ((p.state : PState) == PState.Hold) {
			p.state = PState.Normal;
		}
		p.holdItem = "";
		if (pendingItem != "") {
			var item = pendingItem;
			pendingItem = "";
			startItemGet(item);
			return;
		}
		if (pendingShrink) {
			pendingShrink = false;
			setPhase(Shrink);
			p.state = PState.Shrink;
			Sfx.play("shrink");
			Sfx.music("none");
			return;
		}
		if (pendingEnding) {
			pendingEnding = false;
			setPhase(Ending);
			Sfx.music("ending");
		}
	}

	function startItemGet(item:String):Void {
		var def = ITEMS.get(item);
		setPhase(ItemGet);
		currentItem = item;
		var p = player;
		p.state = PState.Hold;
		p.dir = Dir.Down;
		p.charging = false;
		p.holdItem = def != null ? def.sprite : "gem_r_0";
		world.applyItem(item);
		Sfx.play("item");
	}

	function startWarp(map:String, spawn:String):Void {
		warpMap = map;
		warpSpawn = spawn;
		setPhase(FadeOut);
		Sfx.play("door", 0.5);
	}

	function handleRequest():Void {
		var request = world.request;
		world.request = new Request();
		switch (request.type) {
			case Dialog:
				pendingItem = request.afterItem;
				openDialog(request.pages);
			case Item:
				startItemGet(request.item);
			case Warp:
				startWarp(request.map, request.spawn);
			case Shrink:
				warpMap = request.map;
				warpSpawn = request.spawn;
				pendingShrink = true;
				if (request.pages.length > 0) {
					openDialog(request.pages);
				} else {
					finishDialog();
				}
			case Grow:
				warpMap = request.map;
				warpSpawn = request.spawn;
				setPhase(Grow);
				player.state = PState.Grow;
				Sfx.play("grow");
				Sfx.music("none");
			case GameOver:
				setPhase(GameOver);
			default:
		}
	}

	inline function anyPressed(c:Controls):Bool {
		return c.start.pressed || c.sword.pressed || c.action.pressed;
	}

	/** One fixed 60 Hz tick **/
	public function tick(downMask:Int, pressedMask:Int):Void {
		controls.set(downMask, pressedMask);
		phaseTime += TICK;
		switch (phase) {
			case Title:
				world.time += TICK;
				world.tickCount++;
				// Slow pan across the village behind the title
				var pan = Math.sin(phaseTime * 0.12) * 0.5 + 0.5;
				NativeCamera.set(pan * NativeCamera.maxX(), 96.0);
				brightness = Math.min(1.0, phaseTime * 2.0);
				if (phaseTime > 0.5 && anyPressed(controls)) {
					Sfx.play("menu");
					newGame();
				}
			case Play:
				brightness = 1.0;
				playTime += TICK;
				if (controls.start.pressed && (player.state : PState) != PState.Dead) {
					setPhase(Pause);
					Sfx.play("menu");
					return;
				}
				world.tick(controls);
				updateMusic();
				if (world.request.type != RequestType.None) {
					handleRequest();
				}
			case Dialog:
				var before = typed;
				var total = pages[page].length;
				typed = Math.min(total, typed + TYPE_SPEED * TICK);
				// A blip every third letter
				if (Std.int(Std.int(before) / 3) != Std.int(Std.int(typed) / 3) && typed < total) {
					Sfx.play("text", 0.35);
				}
				if (phaseTime > 0.15 && anyPressed(controls)) {
					advanceDialog();
				}
			case ItemGet:
				world.time += TICK;
				if (phaseTime >= 1.1) {
					var def = ITEMS.get(currentItem);
					if (currentItem == "sunstone") {
						pendingEnding = true;
					}
					// The hold pose stays while the text is up
					openDialog(Text.splitPages(def != null ? def.text : "You found something!"));
				}
			case FadeOut:
				brightness = Math.max(0.0, 1.0 - phaseTime / FADE_TIME);
				if (phaseTime >= FADE_TIME) {
					world.enterMap(warpMap, warpSpawn);
					updateMusic();
					setPhase(FadeIn);
				}
			case FadeIn:
				brightness = Math.min(1.0, phaseTime / FADE_TIME);
				if (phaseTime >= FADE_TIME) {
					setPhase(Play);
					brightness = 1.0;
					if (world.request.type != RequestType.None) {
						handleRequest();
					}
				}
			case Shrink:
				world.time += TICK;
				world.tickCount++;
				var body:Body = world.player;
				player.scale = Math.max(0.12, 1.0 - phaseTime / 1.3 * 0.88);
				if (world.tickCount % 5 == 0) {
					var a = phaseTime * 9.0;
					world.spawnEffect("sparkle", body.x + Math.cos(a) * 12.0, body.y - 8.0 + Math.sin(a) * 10.0, 0.3);
				}
				world.tick(noControls);
				if (phaseTime >= 1.7) {
					startWarp(warpMap, warpSpawn);
				}
			case Grow:
				world.time += TICK;
				var body:Body = world.player;
				player.scale = 1.0 + Math.min(1.0, phaseTime / 1.2) * 1.6;
				if (world.tickCount % 5 == 0) {
					var a = phaseTime * 9.0;
					world.spawnEffect("sparkle", body.x + Math.cos(a) * 16.0, body.y - 12.0 + Math.sin(a) * 12.0, 0.3);
				}
				world.tick(noControls);
				if (phaseTime >= 1.5) {
					startWarp(warpMap, warpSpawn);
				}
			case GameOver:
				brightness = Math.max(0.35, 1.0 - phaseTime);
				if (phaseTime > 1.2 && anyPressed(controls)) {
					Sfx.play("menu");
					world.hp = Std.int(Math.min(world.maxHp, 6));
					warpMap = world.spawnMap;
					warpSpawn = world.spawnName;
					world.enterMap(warpMap, warpSpawn);
					updateMusic();
					setPhase(FadeIn);
				}
			case Pause:
				if (controls.start.pressed && phaseTime > 0.1) {
					setPhase(Play);
					Sfx.play("menu");
				}
			case Ending:
				brightness = 1.0;
				world.time += TICK;
				world.tickCount++;
				if (phaseTime > 8.0 && anyPressed(controls)) {
					setPhase(Title);
					NativeFlags.clear();
					world.enterMap("village", "start");
					Sfx.music("title");
				}
		}
	}

	public function render():Void {
		Gfx.beginFrame(phase == Ending ? 1.0 : brightness);
		if (phase == Ending) {
			renderEnding();
		} else {
			world.render();
		}
		NativeUi.commit(uiState());
	}

	function renderEnding():Void {
		Gfx.fillRect(0.0, 0.0, World.SCREEN_W, World.SCREEN_H, 0.07, 0.06, 0.16, 1.0);
		var o = new DrawOptions();
		o.screen = true;
		var t = phaseTime;
		for (i in 0...14) {
			var a = t * 0.4 + i * 0.449;
			var sparkleTime = (world.tickCount + 6 * i + 0.5) * TICK * (4.0 / 6.0);
			Gfx.drawAnimation("sparkle", sparkleTime, 120.0 + Math.cos(a) * (60.0 + 10.0 * Math.sin(t + i)), 62.0 + Math.sin(a) * 34.0, o);
		}
		Gfx.drawAnimation("sunstone", World.tickTime(world.tickCount), 120.0, 64.0, o);
		Gfx.draw("capo_small", 106.0, 84.0 + Math.sin(t * 3.0) * 1.5, o);
		Gfx.draw("hero_down_0", 126.0, 86.0, o);
	}

	static function clock(seconds:Int):String {
		return Std.int(seconds / 60) + ":" + StringTools.lpad(Std.string(seconds % 60), "0", 2);
	}

	/** What the UI document shows (UiState in src/ui/game_ui.h) **/
	function uiState():Dynamic {
		var hearts = [];
		for (i in 0...Std.int(world.maxHp / 2)) {
			var value = world.hp - i * 2;
			hearts.push(value >= 2 ? "hud-heart-full" : (value == 1 ? "hud-heart-half" : "hud-heart-empty"));
		}
		var seconds = Std.int(playTime);
		var state:Dynamic = {
			screen: phase == Title ? "title" : (phase == Ending ? "ending" : "play"),
			blink: Std.int(phaseTime * 2.0) % 2 == 0,
			bob: Math.round(Math.sin(phaseTime * 2.0) * 2.0),
			hearts: hearts,
			gems: StringTools.lpad(Std.string(world.gems), "0", 3),
			dungeon: world.rooms,
			keys: world.keys,
			bigKey: world.bigKey,
			prompt: world.prompt == "" ? "" : "X " + world.prompt,
			dialog: phase == Dialog,
			dialogTop: false,
			speaker: "",
			text: "",
			more: false,
			arrowFrame: 0,
			paused: phase == Pause,
			controlsText: "Move     Arrows/WASD\nSword    Z / J\nSpin     hold Z\nAction   X / K\nRoll     C / Shift",
			time: "Time " + clock(seconds),
			gameOver: phase == GameOver,
			retry: phaseTime > 1.2,
			endingLines: 0,
			stats: "",
		};

		// Dialog: typed out letter by letter; a leading "Name:" is the speaker, in gold
		if (phase == Dialog) {
			state.dialogTop = (world.player : Body).y - NativeCamera.y() > 100.0;
			var text = pages[page];
			var shown = Std.int(Math.min(Std.int(typed), text.length));
			var visible = text.substr(0, shown);
			var colon = text.indexOf(":");
			var firstBreak = text.indexOf("\n");
			if (colon >= 0 && colon < 12 && (firstBreak < 0 || colon < firstBreak) && text.substr(0, colon).indexOf(" ") < 0) {
				var speakerLength = Std.int(Math.min(colon + 1, visible.length));
				state.speaker = visible.substr(0, speakerLength);
				visible = visible.substr(speakerLength);
			}
			state.text = visible;
			state.more = shown >= text.length;
			state.arrowFrame = Std.int(world.tickCount / 15) % 2;
		}

		// Ending: the lines appear one by one, then the stats
		if (phase == Ending) {
			for (i in 0...6) {
				if (phaseTime > 0.8 + i * 0.7) {
					state.endingLines = i + 1;
				}
			}
			if (phaseTime > 6.0) {
				state.stats = "Time " + clock(seconds) + "   Gems " + world.gems;
			}
		}
		return state;
	}

	// Hot reload: the entities (and their colliders) stay in C++ as they are, like the story flags;
	// the new scripts start the scene's systems again on them and take over what is kept here.

	public function save():Dynamic {
		var playing = phase != Title && phase != Ending && world.scene != null;
		return {
			playing: playing,
			scene: playing ? world.scene.path : "",
			systems: playing ? world.scene.systemNames() : [],
			gems: world.gems,
			keys: world.keys,
			bigKey: world.bigKey,
			hasSword: world.hasSword,
			hp: world.hp,
			maxHp: world.maxHp,
			spawnMap: world.spawnMap,
			spawn: world.spawnName,
			room: world.room,
			tickCount: world.tickCount,
			time: world.time,
			playTime: playTime,
			random: world.rng.state,
		};
	}

	/** Goes on playing where a save left off; false when it was not playing **/
	function restore(state:Dynamic):Bool {
		if (state == null || state.playing != true) {
			return false;
		}
		world.gems = state.gems;
		world.keys = state.keys;
		world.bigKey = state.bigKey;
		world.hasSword = state.hasSword;
		world.hp = state.hp;
		world.maxHp = state.maxHp;
		world.spawnMap = state.spawnMap;
		world.spawnName = state.spawn;
		world.room = state.room;
		world.tickCount = state.tickCount;
		world.time = state.time;
		world.rng.state = state.random;
		playTime = state.playTime;
		if (!world.resume(state.scene, state.systems)) {
			return false;
		}
		var p = player;
		var current:PState = p.state;
		// Whatever the player was in the middle of (a dialog, a warp) is over
		if (current == PState.Hold || current == PState.Shrink || current == PState.Grow) {
			p.state = PState.Normal;
			p.scale = 1.0;
			p.holdItem = "";
		}
		world.enterRoomAtPlayer();
		updateMusic();
		setPhase(Play);
		return true;
	}
}
