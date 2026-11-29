package game.systems;

/** A system that draws its entities; RenderSystem asks every one, layer by layer **/
interface Drawer {
	function draw(layer:Layer):Void;
}
