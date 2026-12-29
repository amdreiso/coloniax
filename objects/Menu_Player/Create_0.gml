
event_inherited();

blurBackground = true;

defaultStyle = {
	draggable: false,
	border: false,
	backgroundColor: TRANSPARENT,
}

root = new v_Panel(WIDTH/2, HEIGHT/2, {
	direction: eNodeDirection.COLUMN,
	anchor: eNodeAnchor.TOPCENTER,
	draggable: false,
	width: WIDTH / 1.2,
	height: HEIGHT / 1.2,
	
	opacity: 0.9,
	backgroundColor: #181818,
});
root.isRoot = true;
root.SetDefaultChildrenStyle(defaultStyle);

var char = "=";
var sep = string_repeat(char, root.style.width / string_width(char));

// NAVBAR
navbar = new v_Panel(0, 0, {
	direction: eNodeDirection.COLUMN,
	anchor: eNodeAnchor.MIDDLECENTER,
	border: false,
});

navbar.PushDefaultChildrenStyle({
	anchor: eNodeAnchor.MIDDLECENTER,
	backgroundColor: TRANSPARENT,
});

navbar.Push(new v_Text(sep, {color: c_gray}));
navbar.Push(new v_Text(T.Getc("player_menu"), {color: c_white}));
navbar.Push(new v_Text(sep, {color: c_gray}));

inventory = new v_Inventory(Player.inventory, 64, 10, {
	spacing: 5,
	background: #101010,
});

root.Push(navbar);
root.Push(v_Separator());
root.Push(inventory);

index = root;
show = false;

Process.Push(function(){
	index.SetPosition(WIDTH / 2 - index.width/2, HEIGHT / 2 - index.height/2);
	show = true;
	return true;
});

