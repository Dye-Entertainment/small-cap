package game.systems;

import components.Player;
import game.Nodes;

/** Walking into a warp moves the player to its "map"/"spawn" **/
class WarpSystem extends GameSystem {
	override function update(dt:Float):Void {
		if (world.scrolling || (Player.on(world.player).state : PState) == PState.Dead) {
			return;
		}
		for (node in WarpNode.all()) {
			var e = node.entity;
			var warp = node.warp;
			if (world.live(e) && world.request.type == game.Request.RequestType.None && world.touchesPlayer((e : Body).box())) {
				world.request.type = game.Request.RequestType.Warp;
				world.request.map = warp.map;
				world.request.spawn = warp.spawn;
			}
		}
	}
}
