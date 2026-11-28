package game.objects;

import game.Request.RequestType;

/** Walking in moves the player to "map"/"spawn" **/
class Warp extends Entity {
	public function new() {
		super(Warp);
	}

	override function update(world:World):Void {
		var p = world.player;
		if (world.request.type == RequestType.None && world.touchesPlayer(box()) && p.state != Dead) {
			world.request.type = RequestType.Warp;
			world.request.map = prop("map");
			world.request.spawn = prop("spawn");
		}
	}
}
