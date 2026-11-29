package game.systems;

import components.Solid;
import components.Torch;
import game.Nodes;
import render.Gfx;

/** Torches: solid, and flickering **/
class TorchSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (torch in Torch.all()) {
			Solid.add(torch.entity);
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in TorchNode.all()) {
			var e = node.entity;
			if (world.live(e)) {
				var body:Body = e;
				Gfx.sortKey(body.y);
				Gfx.drawAnimation("torch", World.tickTime(world.tickCount), body.x, body.y + 2.0, world.drawOptions(e));
			}
		}
	}
}
