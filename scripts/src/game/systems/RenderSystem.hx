package game.systems;

import native.NativeCamera;
import render.Gfx;

/** Draws the area: the camera, the tiles, then every Drawer system layer by layer **/
class RenderSystem extends GameSystem {
	static final LAYERS = [Layer.Flat, Layer.Under, Layer.Sorted, Layer.Overlay];

	override function render():Void {
		NativeCamera.apply(world.tickCount);
		Gfx.drawTileLayer(Std.int(world.time * 2.0));
		var drawers:Array<Drawer> = [];
		for (system in scene.systems) {
			if (Std.isOfType(system, Drawer)) {
				drawers.push(cast system);
			}
		}
		for (layer in LAYERS) {
			if (layer == Layer.Sorted) {
				Gfx.beginSorted();
			}
			for (drawer in drawers) {
				drawer.draw(layer);
			}
			if (layer == Layer.Sorted) {
				Gfx.endSorted();
			}
		}
	}
}
