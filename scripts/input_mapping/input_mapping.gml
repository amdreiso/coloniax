function input_mapping(){
	
	#macro INPUT_CTRL {control: true}
	#macro INPUT_SHIFT {shift: true}
	#macro INPUT_CTRL_SHIFT {control: true, shift: true}
	#macro INPUT_ALT {alt: true}
	#macro INPUT_CTRL_ALT {control: true, alt: true}
	
	G Input;
	Input = {};
	Input.Bind = {};
	
	// Map
	Input.GetMap = function(){
		return {
			up		: (keyboard_check(ord("W"))),
			left	: (keyboard_check(ord("A"))),
			down	: (keyboard_check(ord("S"))),
			right	: (keyboard_check(ord("D"))),
			
			upReleased		: (keyboard_check_released(ord("W"))),
			leftReleased	: (keyboard_check_released(ord("A"))),
			downReleased	: (keyboard_check_released(ord("S"))),
			rightReleased	: (keyboard_check_released(ord("D"))),

			ctrl : (keyboard_check(vk_control)),
			shift : (keyboard_check(vk_shift)),
			alt : (keyboard_check(vk_alt)),
		}
	}
	
	Input.map = Input.GetMap();
	
	// Bindings
	Input.Bind.bindings = ds_map_create();
	
	Input.Bind.Set = function(key, flags={}, ignoreBusy=false, fn=function(){}) {
		var bind = {
			control: false,
			alt: false,
			shift: false,
			fn: fn,
			ignoreBusy: ignoreBusy,
		}
		struct_merge(bind, flags);
		Input.Bind.bindings[? key] = bind;
	}
	
	Input.Bind.Find = function(key) {
		var b = Input.Bind.bindings[? key];
		if (b == undefined) return;
		return b;
	}
	
	Input.Bind.Run = function() {
		Input.map = Input.GetMap();

		var ctrl	= Input.map.ctrl;
		var shift	= Input.map.shift;
		var alt		= Input.map.alt;
		
		if (keyboard_check_pressed(vk_anykey)) {
			var key = keyboard_lastkey;
			var bind = Input.Bind.Find(key);
			if (bind && (!KeyboardBusy || bind.ignoreBusy)) {
				if (bind.control == ctrl && bind.alt == alt && bind.shift == shift) {
					bind.fn();
				}
			}
		}
	}
		
	Input.Bind.Set(vk_f1, {}, true, function(){
		keyboard_string = "";
		if (Debug.console) {
			KeyboardBusy = false;
		}
		Debug.console = !Debug.console;
	});
	
	Input.Bind.Set(vk_f2, {}, , function(){
		screenshot();
	});

	//Input.Bind.Set(vk_f3, {}, , function(){
	//	Debug.showDebugUI = !Debug.showDebugUI;
	//});

	Input.Bind.Set(vk_f4, {}, , function(){
		Debug.showMessages = !Debug.showMessages;
	});
	
	
	Input.Bind.Set(ord("T"), {}, , function(){
		if (CHAT.open) return;
		keyboard_string = "";
		CHAT.open = true;
	});

	Input.Bind.Set(ord("R"), INPUT_CTRL, , function(){
		while (instance_exists(Host)) instance_destroy(Host);
		while (instance_exists(Client)) instance_destroy(Client);
		game_restart();
	});

	Input.Bind.Set(vk_pagedown, {}, , function(){
		if (instance_exists(Camera)) {
			Camera.zoomDown();
		}
	});

	Input.Bind.Set(vk_pageup, {}, , function(){
		if (instance_exists(Camera)) {
			Camera.zoomUp();
		}
	});

	Input.Bind.Set(ord("S"), INPUT_CTRL_ALT, , function(){
		if (instance_exists(Menu_Script)) return;
		instance_create_depth(0, 0, 0, Menu_Script);
	});


	Input.Bind.Set(ord("E"), {}, , function(){
		if (instance_exists(Spaceship)) {
			Spaceship.openMenu();
		}
		if (instance_exists(Player)) {
			Player.openMenu();
		}
	});
}
