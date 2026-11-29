package game.systems;

import components.Actor;
import components.Area;
import components.Collider;
import components.Conditions;
import components.Dead;
import components.Hidden;
import components.Interacted;
import components.Pushed;
import components.Room;
import components.SwordHit;
import game.Nodes;

/**
	Colliders in the physics2d world. Setting up, after the object kinds have: each object gets the
	dungeon room it is in, is hidden while its "showIf" does not hold, and gets its collider. At the
	end of every tick: dead entities go, events nobody took are dropped, and every collider follows
	its entity.
**/
class CollisionSystem extends GameSystem {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (actor in Actor.all()) {
			var e = actor.entity;
			if (!e.has(Area.ID) || e.has(Collider.ID)) {
				continue;
			}
			var body:Body = e;
			Room.add(e).room = world.rooms ? world.roomAt(body.x, body.y - 4.0) : -1;
			var conditions = Conditions.of(e);
			if (conditions != null && conditions.showIf != "" && !world.checkCondition(conditions.showIf)) {
				Hidden.add(e);
			}
			world.addCollider(e);
		}
	}

	override function update(dt:Float):Void {
		for (dead in Dead.all()) {
			world.removeCollider(dead);
			dead.entity.destroy();
		}
		for (hit in SwordHit.all()) {
			hit.entity.remove(SwordHit.ID);
		}
		for (interacted in Interacted.all()) {
			interacted.entity.remove(Interacted.ID);
		}
		for (pushed in Pushed.all()) {
			pushed.entity.remove(Pushed.ID);
		}
		for (node in ColliderNode.all()) {
			world.sync(node.entity);
		}
	}
}
