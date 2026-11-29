package game.systems;

import components.Persistent;
import components.Trigger;
import game.Nodes;
import game.Request.RequestType;

/** Triggers show their "text" once, when walked into while "requires" holds **/
class TriggerSystem extends GameSystem {
	override function added():Void {
		if (!fresh) {
			return;
		}
		for (trigger in Trigger.all()) {
			if (world.hasFlag(Persistent.on(trigger.entity).flag)) {
				trigger.entity.destroy();
			}
		}
	}

	override function update(dt:Float):Void {
		if (world.scrolling) {
			return;
		}
		for (node in TriggerNode.all()) {
			var e = node.entity;
			if (!world.live(e) || world.request.type != RequestType.None) {
				continue;
			}
			if (world.touchesPlayer((e : Body).box()) && world.checkCondition(node.trigger.requires)) {
				world.kill(e);
				world.setFlag(node.persistent.flag);
				world.request.type = RequestType.Dialog;
				world.request.pages = Text.splitPages(node.trigger.text);
			}
		}
	}
}
