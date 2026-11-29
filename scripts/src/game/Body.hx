package game;

import components.Area;
import components.Motion;
import components.Transform;
import evogine.ecs.Entity;

/**
	Where an entity stands, in game pixels with y down. Its Transform is the pivot, bottom-centre
	(the scene's y points up, hence the minus), and its Area the box above it:
	[x - hw, x + hw] x [y - hh * 2, y]. Things are parented to groups at the origin, so the local
	position is the position.
**/
abstract Body(Entity) from Entity to Entity {
	public var x(get, set):Float;
	public var y(get, set):Float;
	/** Half the width and height of its Area **/
	public var hw(get, never):Float;
	public var hh(get, never):Float;
	/** How high it is off the ground (its Motion), 0 without one **/
	public var z(get, never):Float;

	inline function get_x():Float {
		return Transform.on(this).localPosition.x;
	}

	inline function set_x(value:Float):Float {
		return Transform.on(this).localPosition.x = value;
	}

	inline function get_y():Float {
		return -Transform.on(this).localPosition.y;
	}

	inline function set_y(value:Float):Float {
		Transform.on(this).localPosition.y = -value;
		return value;
	}

	inline function get_hw():Float {
		return Area.on(this).halfExtents.x;
	}

	inline function get_hh():Float {
		return Area.on(this).halfExtents.y;
	}

	inline function get_z():Float {
		var motion = Motion.of(this);
		return motion == null ? 0.0 : motion.z;
	}

	public inline function moveTo(x:Float, y:Float):Void {
		set_x(x);
		set_y(y);
	}

	/** A new size for its Area, keeping the pivot where it is **/
	public inline function resize(hw:Float, hh:Float):Void {
		var area = Area.on(this);
		area.halfExtents.set(hw, hh);
		area.center.set(0.0, hh);
	}

	/** Where it stands **/
	public inline function box():Box {
		var x = get_x();
		var y = get_y();
		var hw = get_hw();
		var hh = get_hh();
		return new Box(x - hw, y - hh * 2.0, x + hw, y);
	}

	/** Its box raised by how high it is off the ground: what the sword hits **/
	public inline function raisedBox():Box {
		var b = box();
		var z = get_z();
		return new Box(b.x0, b.y0 - z, b.x1, b.y1 - z);
	}
}
