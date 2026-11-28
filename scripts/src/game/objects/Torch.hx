package game.objects;

import native.NativeMap.MapObjectData;
import render.Gfx;

class Torch extends Entity {
	public function new() {
		super(Torch);
	}

	override function setup(world:World, object:MapObjectData):Bool {
		hh = 5.0;
		hw = 6.0;
		return true;
	}

	override function blocksMovement():Bool {
		return true;
	}

	override function draw(world:World):Void {
		Gfx.drawAnimation("torch", Entity.tickTime(world.tickCount), x, y + 2.0, drawOptions(world));
	}
}
