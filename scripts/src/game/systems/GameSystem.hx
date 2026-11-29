package game.systems;

import evogine.ecs.System;

/** A Small Cap system: works on the current World's entities **/
class GameSystem extends System {
	var world(get, never):World;

	inline function get_world():World {
		return World.current;
	}

	/**
		The scene was just loaded and its entities need setting up (added); false after a hot
		reload, when they are as the old systems left them
	**/
	var fresh(get, never):Bool;

	inline function get_fresh():Bool {
		return !scene.resumed;
	}
}
