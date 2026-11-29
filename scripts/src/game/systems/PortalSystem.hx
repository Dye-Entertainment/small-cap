package game.systems;

import components.Interactable;
import components.Interacted;
import components.Portal;
import game.Nodes;
import game.Request.RequestType;
import render.Gfx;

/** The portal grows tiny Pip back to full size at "map"/"spawn" **/
class PortalSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (portal in Portal.all()) {
			var interactable = Interactable.add(portal.entity);
			interactable.prompt = "Grow";
			interactable.inside = true;
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in PortalNode.all()) {
			var e = node.entity;
			var portal = node.portal;
			if (!world.live(e) || !e.has(Interacted.ID)) {
				continue;
			}
			e.remove(Interacted.ID);
			var r = world.request;
			r.type = RequestType.Grow;
			r.map = portal.map;
			r.spawn = portal.spawn;
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Flat) {
			return;
		}
		for (node in PortalNode.all()) {
			var e = node.entity;
			if (world.live(e)) {
				var body:Body = e;
				Gfx.drawAnimation("portal", World.tickTime(world.tickCount), body.x, body.y - body.hh);
			}
		}
	}
}
