package game;

import components.Actor;
import components.Area;
import components.Bat;
import components.Blob;
import components.Block;
import components.Boss;
import components.Bush;
import components.Chest;
import components.Collider;
import components.Conditions;
import components.Door;
import components.Effect;
import components.Enemy;
import components.Health;
import components.Hittable;
import components.Home;
import components.Interactable;
import components.Lifetime;
import components.Motion;
import components.Npc;
import components.Persistent;
import components.Pickup;
import components.Pod;
import components.Portal;
import components.Pot;
import components.Room;
import components.Seed;
import components.Sign;
import components.Solid;
import components.Stump;
import components.Switch;
import components.Torch;
import components.Transform;
import components.Trigger;
import components.Walker;
import components.Warp;
import evogine.ecs.Node;

/*
	The node lists the systems loop over: `BlobNode.all()` is every entity with a Transform, an
	Area, an Enemy, a Blob, an Actor and a Motion. @:optional components are null when missing.
	Systems set up the runtime components (Actor, Motion, Hittable, ...) in added(), so these lists
	are complete from the first tick.
*/

/** Every object of a scene file (ObjectSystem sets them up) **/
class ObjectNode implements Node {
	var transform:Transform;
	var actor:Actor;
	@:optional var conditions:Conditions;
}

class ColliderNode implements Node {
	var collider:Collider;
}

class InteractableNode implements Node {
	var transform:Transform;
	var interactable:Interactable;
}

// Enemies

class EnemyNode implements Node {
	var transform:Transform;
	var area:Area;
	var enemy:Enemy;
	var health:Health;
	var hittable:Hittable;
	var actor:Actor;
	var room:Room;
	@:optional var boss:Boss;
}

class BlobNode implements Node {
	var transform:Transform;
	var area:Area;
	var enemy:Enemy;
	var blob:Blob;
	var actor:Actor;
	var motion:Motion;
}

class WalkerNode implements Node {
	var transform:Transform;
	var area:Area;
	var walker:Walker;
	var actor:Actor;
}

class BatNode implements Node {
	var transform:Transform;
	var area:Area;
	var bat:Bat;
	var actor:Actor;
	var motion:Motion;
}

class PodNode implements Node {
	var transform:Transform;
	var area:Area;
	var pod:Pod;
	var actor:Actor;
	var room:Room;
}

class SeedNode implements Node {
	var transform:Transform;
	var seed:Seed;
	var motion:Motion;
	var lifetime:Lifetime;
	var room:Room;
}

class BossNode implements Node {
	var transform:Transform;
	var area:Area;
	var boss:Boss;
	var health:Health;
	var hittable:Hittable;
	var actor:Actor;
	var room:Room;
}

// Objects

class BushNode implements Node {
	var transform:Transform;
	var bush:Bush;
}

class PotNode implements Node {
	var transform:Transform;
	var pot:Pot;
}

class NpcNode implements Node {
	var transform:Transform;
	var area:Area;
	var npc:Npc;
	var actor:Actor;
	var home:Home;
}

class ChestNode implements Node {
	var transform:Transform;
	var chest:Chest;
	var actor:Actor;
	var interactable:Interactable;
	var persistent:Persistent;
}

class SignNode implements Node {
	var transform:Transform;
	var sign:Sign;
}

class DoorNode implements Node {
	var transform:Transform;
	var area:Area;
	var door:Door;
	var actor:Actor;
	var persistent:Persistent;
	@:optional var conditions:Conditions;
}

class BlockNode implements Node {
	var transform:Transform;
	var block:Block;
	var actor:Actor;
	var motion:Motion;
	var room:Room;
	var home:Home;
}

class SwitchNode implements Node {
	var transform:Transform;
	var sw:Switch;
	var actor:Actor;
}

class TorchNode implements Node {
	var transform:Transform;
	var torch:Torch;
}

class PickupNode implements Node {
	var transform:Transform;
	var area:Area;
	var pickup:Pickup;
	var motion:Motion;
	var lifetime:Lifetime;
	@:optional var persistent:Persistent;
}

class WarpNode implements Node {
	var transform:Transform;
	var area:Area;
	var warp:Warp;
}

class TriggerNode implements Node {
	var transform:Transform;
	var area:Area;
	var trigger:Trigger;
	var persistent:Persistent;
}

class StumpNode implements Node {
	var transform:Transform;
	var area:Area;
	var stump:Stump;
}

class PortalNode implements Node {
	var transform:Transform;
	var area:Area;
	var portal:Portal;
}

class EffectNode implements Node {
	var transform:Transform;
	var effect:Effect;
	var motion:Motion;
	var lifetime:Lifetime;
}
