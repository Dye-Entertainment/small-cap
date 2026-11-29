package game.systems;

/** What RenderSystem draws, in this order **/
enum abstract Layer(Int) {
	/** Flat on the floor (switches, portals, dust) **/
	var Flat;
	/** On the floor under anything standing there, even while hidden (the stump's sparkles) **/
	var Under;
	/** Actors and objects by the y of their feet (Gfx.sortKey), further down in front **/
	var Sorted;
	/** Over everything (hit sparks, poofs, ...) **/
	var Overlay;
}
