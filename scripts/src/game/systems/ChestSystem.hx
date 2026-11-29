package game.systems;

import components.Actor;
import components.Chest;
import components.Interactable;
import components.Interacted;
import components.Persistent;
import components.Solid;
import game.Nodes;
import game.Request.RequestType;
import render.Gfx;

/** Chests are opened from below; they give their "item" and stay open (their persistent flag) **/
class ChestSystem extends GameSystem implements Drawer {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (chest in Chest.all()) {
			var e = chest.entity;
			Solid.add(e);
			var opened = world.hasFlag(Persistent.on(e).flag);
			Actor.on(e).state = opened ? 1 : 0;
			var interactable = Interactable.add(e);
			interactable.prompt = opened ? "" : "Open";
			interactable.facing = "up";
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in ChestNode.all()) {
			var e = node.entity;
			if (!world.live(e) || !e.has(Interacted.ID)) {
				continue;
			}
			e.remove(Interacted.ID);
			node.actor.state = 1;
			node.interactable.prompt = "";
			world.setFlag(node.persistent.flag);
			Sfx.play("chest");
			world.request.type = RequestType.Item;
			world.request.item = node.chest.item;
		}
	}

	public function draw(layer:Layer):Void {
		if (layer != Layer.Sorted) {
			return;
		}
		for (node in ChestNode.all()) {
			var e = node.entity;
			if (world.live(e)) {
				var body:Body = e;
				Gfx.sortKey(body.y);
				Gfx.draw(node.actor.state == 0 ? "chest_closed" : "chest_open", body.x, body.y, world.drawOptions(e));
			}
		}
	}
}
