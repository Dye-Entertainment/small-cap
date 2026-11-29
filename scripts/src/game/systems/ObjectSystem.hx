package game.systems;

import components.Actor;
import components.Area;
import components.Conditions;
import components.Dead;
import components.Hidden;
import components.Home;
import components.Persistent;
import components.Spawn;
import game.Nodes;

/**
	What every object of a scene file has. Setting up: objects whose "hideIf" holds are left out;
	the others get their persistent flag ("map:id", for opened chests, killed dungeon enemies, ...),
	their home (where they started) and an Actor. Every tick: hidden objects appear once their
	"showIf" holds, and the others' animation clocks run.

	Runs before the systems of the object kinds, which set up and update their own.
**/
class ObjectSystem extends GameSystem {
	override function added():Void {
		if (!fresh) {
			return;
		}
		var fileIds = new Map<Int, String>();
		for (id => entity in scene.fileIds) {
			fileIds.set(entity, id);
		}
		for (area in Area.all()) {
			var e = area.entity;
			var id = fileIds.get(e);
			if (id == null || e.has(Spawn.ID)) {
				continue;
			}
			var conditions = Conditions.of(e);
			if (conditions != null && conditions.hideIf != "" && world.checkCondition(conditions.hideIf)) {
				e.destroy();
				continue;
			}
			Persistent.add(e).flag = world.mapName + ":" + id;
			var body:Body = e;
			var home = Home.add(e);
			home.x = body.x;
			home.y = body.y;
			Actor.add(e);
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in ObjectNode.all()) {
			var e = node.entity;
			if (!e.valid || e.has(Dead.ID)) {
				continue;
			}
			if (e.has(Hidden.ID)) {
				var conditions = node.conditions;
				if (conditions != null && world.checkCondition(conditions.showIf)) {
					e.remove(Hidden.ID);
					world.sync(e);
					var body:Body = e;
					world.spawnEffect("poof", body.x, body.y - 8.0, 0.32);
					Sfx.play("secret");
				}
				continue;
			}
			node.actor.anim += dt;
		}
	}
}
