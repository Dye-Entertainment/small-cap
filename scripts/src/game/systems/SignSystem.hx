package game.systems;

import components.Interactable;
import components.Interacted;
import components.Sign;
import components.Solid;
import game.Nodes;
import game.Request.RequestType;
import render.Gfx;

/** Signs show their "text" **/
class SignSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (sign in Sign.all()) {
			Solid.add(sign.entity);
			Interactable.add(sign.entity).prompt = "Read";
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in SignNode.all()) {
			var e = node.entity;
			if (world.live(e) && e.has(Interacted.ID)) {
				e.remove(Interacted.ID);
				world.request.type = RequestType.Dialog;
				world.request.pages = Text.splitPages(node.sign.text);
			}
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in SignNode.all()) {
			var e = node.entity;
			if (world.live(e)) {
				var body:Body = e;
				Gfx.sortKey(body.y);
				Gfx.draw("sign", body.x, body.y, world.drawOptions(e));
			}
		}
	}
}
