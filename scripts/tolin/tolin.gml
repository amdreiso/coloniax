function tolin_init(){
}

enum TOLIN_Operation {
	PUSH,
	POP,
	ADD,
	SUB,
	MUL,
	DIV,
	LT,
	LE,
	GT,
	GE,
	AND,
	OR,
	NOT,
	STORE,
	LOAD,
	NEG,
	CALL,
	GET_MEMBER,
	SET_MEMBER,
	CALL_MEMBER,
	JUMP,
}

enum TOLIN_Token {
	NUMBER,
	IDENTIFIER,
	STRING,
	OPEN_PAR,
	CLOSE_PAR,
	ASSIGN,
	LE, 
	LT,
	GE, 
	GT,
	PLUS, 
	MINUS, 
	DIV, 
	MUL,
	AND, 
	NOT, 
	OR,
	DOT, 
	COMMA,
	LABEL,
}

function tolin_get_operation_name(type) {
	switch (type) {
		case TOLIN_Operation.PUSH:			return "PUSH";
		case TOLIN_Operation.POP:			return "POP";
		case TOLIN_Operation.ADD:			return "ADD";
		case TOLIN_Operation.SUB:			return "SUB";
		case TOLIN_Operation.MUL:			return "MUL";
		case TOLIN_Operation.DIV:			return "DIV";
		case TOLIN_Operation.LT:			return "LT";
		case TOLIN_Operation.LE:			return "LE";
		case TOLIN_Operation.GT:			return "GT";
		case TOLIN_Operation.GE:			return "GE";
		case TOLIN_Operation.AND:			return "AND";
		case TOLIN_Operation.OR:			return "OR";
		case TOLIN_Operation.NOT:			return "NOT";
		case TOLIN_Operation.STORE:			return "STORE";
		case TOLIN_Operation.LOAD:			return "LOAD";
		case TOLIN_Operation.NEG:			return "NEG";
		case TOLIN_Operation.CALL:			return "CALL";
		case TOLIN_Operation.GET_MEMBER:	return "GET_MEMBER";
		case TOLIN_Operation.SET_MEMBER:	return "SET_MEMBER";
		case TOLIN_Operation.CALL_MEMBER:	return "CALL_MEMBER";
		case TOLIN_Operation.JUMP:			return "JUMP";
	}
}

function tolin_get_token_name(type) {
	switch (type) {
		case TOLIN_Token.NUMBER: 		return "NUMBER";
		case TOLIN_Token.IDENTIFIER: 	return "IDENTIFIER";
		case TOLIN_Token.STRING: 		return "STRING";
		case TOLIN_Token.OPEN_PAR:		return "OPEN_PAR";
		case TOLIN_Token.CLOSE_PAR: 	return "CLOSE_PAR";
		case TOLIN_Token.ASSIGN: 		return "ASSIGN";
		case TOLIN_Token.LE: 			return "LE";
		case TOLIN_Token.LT: 			return "LT";
		case TOLIN_Token.GE: 			return "GE";
		case TOLIN_Token.GT: 			return "GT";
		case TOLIN_Token.PLUS: 			return "PLUS";
		case TOLIN_Token.MINUS: 		return "MINUS";
		case TOLIN_Token.DIV: 			return "DIV";
		case TOLIN_Token.MUL: 			return "MUL";
		case TOLIN_Token.AND: 			return "AND";
		case TOLIN_Token.NOT: 			return "NOT";
		case TOLIN_Token.OR: 			return "OR";
		case TOLIN_Token.DOT: 			return "DOT";
		case TOLIN_Token.COMMA: 		return "COMMA";
		case TOLIN_Token.LABEL: 		return "LABEL";
	}
}

function T_TOKEN(type, line, value=undefined) {
	return {
		type: type,
		line: line,
		name: tolin_get_token_name(type),
		value: value,
	}
}

function T_OP(type, value=undefined) {
	var op = {
		type: type,
		name: tolin_get_operation_name(type),
	}
	if (value != undefined) op.value = value;
	return op;
}

function OP_PUSH(value) {
	return T_OP(TOLIN_Operation.PUSH, value);
}

function tolin_state() {
	var state = {};
	state.code = "";
	state.program = [];
	state.stack = [];
	state.tokens = [];
	
	state.env = {};
	state.funcs = {};
	state.pos = 0;

	tolin_load_builtin_functions(state);
	return state;
}

function tolin_load_builtin_functions(state) {
	var fns = [
		// Gamemaker built-in functions
		["print", show_debug_message],
		["game_end", game_end],
		["typeof", typeof],
		["string", string],
		["json_stringify", json_stringify],
		["surface_exists", surface_exists],
		["destroy", instance_destroy],
		["instance_number", instance_number],
		
		// Custom functions
		["call", function(m){
			if (!is_method(m)) return;
			var args = [];
			for (var i = 1; i < argument_count; i++) { array_push(args, argument[i]); }
			method_call(m, args);
		}],
		["spawn", spawn],
	];

	for (var i = 0; i < array_length(fns); i++) {
		tolin_register(state, fns[i][0], fns[i][1]);
	}
}

function tolin_register(state, name, fn) {
	state.funcs[$ name] = fn;
}

function tolin_add_code(state, str) {
	state.code += str;
}

function tolin_set_code(state, str) {
	state.code = "";
	state.code = str;
}

function tolin_assert(con, msg="no message") {
	if (con) return;
	show_error("TOLIN ERR: "+msg, false);
}

#region TOKENIZER

// return code tokens
function tolin_tokenizer(state) {
	var code = state.code;
	var tokens = [];

	var i = 1;
	var line = 1;
	var len = string_length(code);

	while (i <= len) {
		var char = string_char_at(code, i);

		// New line
		if (char == "\n") {
			i++;
			line++;
			continue;
		}

		// Whitespace
		if (char == " " || char == "\r" || char == "\t") {
			i++;
			continue;
		}

		// Identifier
		if (string_letters(char) != "" || char == "_") {
			var start = i;

			while (i <= len) {
				var next = string_char_at(code, i);

				if (string_lettersdigits(next) != "" || next == "_") {
					i++;
				} else {
					break;
				}
			}

			var word = string_copy(code, start, i - start);
			array_push(tokens, T_TOKEN(TOLIN_Token.IDENTIFIER, line, word));
			continue;
		}

		if (char == "\"") {
			var value = "";
			i++;

			while (i <= len) {
				char = string_char_at(code, i);
				if (char == "\"") {
					i++;
					break;
				}
				value += char;
				i++;
				tolin_assert((i <= len), $"Unterminated string at line {line}.");
			}

			array_push(tokens, T_TOKEN(TOLIN_Token.STRING, line, value));
			continue;
		}

		// Numbers
		if (string_digits(char) != "" || (char == "-" && i < len && string_digits(string_char_at(code, i + 1)) != "")) {
			var start = i;
			var negative = false;

			if (char == "-") {
				negative = true;
				i++;
			}

			while (i <= len) {
				var next = string_char_at(code, i);

				if (string_digits(next) != "" || next == ".") {
					i++;
				} else {
					break;
				}
			}

			var n = string_copy(code, start, i - start);
			array_push(tokens, T_TOKEN(TOLIN_Token.NUMBER, line, real(n)));
			continue;
		}


		if (char == "(") {
			i++;
			array_push(tokens, T_TOKEN(TOLIN_Token.OPEN_PAR, line));
			continue;
		}

		if (char == ")") {
			i++;
			array_push(tokens, T_TOKEN(TOLIN_Token.CLOSE_PAR, line));
			continue;
		}

		if (char == "/") {
			var start = i;
			i++;

			array_push(tokens, T_TOKEN(TOLIN_Token.DIV, line));
			continue;
		}

		if (char == "+") {
			i++;
			array_push(tokens, T_TOKEN(TOLIN_Token.PLUS, line));
			continue;
		}

		if (char == "-") {
			i++;
			array_push(tokens, T_TOKEN(TOLIN_Token.MINUS, line));
			continue;
		}
		
		if (char == "*") {
			i++;
			array_push(tokens, T_TOKEN(TOLIN_Token.MUL, line));
			continue;
		}

		if (char == "=") {
			i++;
			array_push(tokens, T_TOKEN(TOLIN_Token.ASSIGN, line));
			continue;
		}

		if (char == "!") {
			array_push(tokens, T_TOKEN(TOLIN_Token.NOT, line));
			i++;
			continue;
		}

		if (char == "|") {
			i++;

			if (string_char_at(code, i) == "|") {
				array_push(tokens, T_TOKEN(TOLIN_Token.OR, line));
				i++;
			}

			continue;
		}

		if (char == "&") {
			i++;

			if (string_char_at(code, i) == "&") {
				array_push(tokens, T_TOKEN(TOLIN_Token.AND, line));
				i++;
			}

			continue;
		}

		if (char == ">") {
			i++;

			if (string_char_at(code, i) == "=") {
				array_push(tokens, T_TOKEN(TOLIN_Token.GE, line));
				i++;
			} else {
				array_push(tokens, T_TOKEN(TOLIN_Token.GT, line));
			}

			continue;
		}

		if (char == "<") {
			i++;

			if (string_char_at(code, i) == "=") {
				array_push(tokens, T_TOKEN(TOLIN_Token.LE, line));
				i++;
			} else {
				array_push(tokens, T_TOKEN(TOLIN_Token.LT, line));
			}

			continue;
		}

		//if (char == "$") {
		//	i++;
		//	char = string_char_at(code, i);
		//	var value = "";

		//	while (char != "$") {
		//		char = string_char_at(code, i);
		//		value += char;

		//		i ++;
		//	}

		//	array_push(tokens, T_TOKEN(TOLIN_Token.LABEL, value));
		//}

		if (char == ".") { i++; array_push(tokens, T_TOKEN(TOLIN_Token.DOT, line)); continue; }
		if (char == ",") { i++; array_push(tokens, T_TOKEN(TOLIN_Token.COMMA, line)); continue; }

		i++;
	}

	state.tokens = tokens;
}

#endregion

// precedence: higher binds tighter. 0 = not an infix operator
function tolin_infix_power(type) {
	switch (type) {
		case TOLIN_Token.OR:    return 2;
		case TOLIN_Token.AND:   return 3;

		case TOLIN_Token.LT: case TOLIN_Token.LE:
		case TOLIN_Token.GT: case TOLIN_Token.GE: return 4;

		case TOLIN_Token.PLUS: case TOLIN_Token.MINUS: return 5;
		case TOLIN_Token.MUL:  case TOLIN_Token.DIV:   return 6;
	}
	return 0;
}

function tolin_binary_op(type) {
	switch (type) {
		case TOLIN_Token.PLUS:  return TOLIN_Operation.ADD;
		case TOLIN_Token.MINUS: return TOLIN_Operation.SUB;
		case TOLIN_Token.MUL:   return TOLIN_Operation.MUL;
		case TOLIN_Token.DIV:   return TOLIN_Operation.DIV;
		case TOLIN_Token.LT:    return TOLIN_Operation.LT;
		case TOLIN_Token.LE:    return TOLIN_Operation.LE;
		case TOLIN_Token.GT:    return TOLIN_Operation.GT;
		case TOLIN_Token.GE:    return TOLIN_Operation.GE;
		case TOLIN_Token.AND:   return TOLIN_Operation.AND;
		case TOLIN_Token.OR:    return TOLIN_Operation.OR;
	}
}

function tolin_peek(state) {
	if (state.pos >= array_length(state.tokens)) return undefined;
	return state.tokens[state.pos];
}

function tolin_next(state) {
	var t = tolin_peek(state);
	tolin_assert(t != undefined, "Unexpected end of code.");
	state.pos++;
	return t;
}

function tolin_emit(state, op) {
	array_push(state.program, op);
}

// Resolve non-keyword identifiers
function tolin_resolve(state, name) {
	if (name == "true") return true;
	if (name == "false") return false;
	if (name == "undefined") return undefined;

	if (variable_global_exists(name)) return variable_global_get(name);
	if (variable_struct_exists(state.env, name)) return state.env[$ name];

	var asset = asset_get_index(name);
	tolin_assert(asset != -1, $"Unknown name '{name}'.");
	return asset;
}

// Struct access
function tolin_get_member(target, member) {
	if (is_struct(target)) {
		tolin_assert(variable_struct_exists(target, member), $"No member '{member}'.");
		return target[$ member];
	}

	tolin_assert(instance_exists(target), $"Can't read '{member}': no such instance.");
	with (target) {
		tolin_assert(variable_instance_exists(id, member), $"No variable '{member}'.");
		return variable_instance_get(id, member);
	}
}

function tolin_set_member(target, member, value) {
	if (is_struct(target)) {
		target[$ member] = value;
		return;
	}

	tolin_assert(instance_exists(target), $"Can't set '{member}': no such instance.");
	with (target) variable_instance_set(id, member, value);
}

function tolin_call_member(target, member, args) {
	var fn = tolin_get_member(target, member);
	tolin_assert(is_callable(fn), $"'{member}' is not callable.");

	if (is_struct(target)) fn = method(target, fn);
	return script_execute_ext(fn, args);
}

// Exec functions
function tolin_call(state, name, args) {
	var fn = state.funcs[$ name];

	if (fn == undefined) {
		var idx = asset_get_index(name);
		if (idx != -1 && script_exists(idx)) {
			return script_execute_ext(idx, args);
		}
	}

	tolin_assert(fn != undefined, $"Unknown function '{name}'.");
	return script_execute_ext(fn, args);
}

function tolin_parse_args(state) {
	var argc = 0;
	var p = tolin_peek(state);

	if (p != undefined && p.type == TOLIN_Token.CLOSE_PAR) {
		state.pos++;
		return 0;
	}

	while (true) {
		tolin_parse_expr(state, 0);
		argc++;
		var t = tolin_next(state);
		if (t.type == TOLIN_Token.CLOSE_PAR) break;
		tolin_assert(t.type == TOLIN_Token.COMMA, $"Expected ',' or ')' at line {t.line}.");
	}
	return argc;
}

function tolin_parse_expr(state, min_power) {
	var t = tolin_next(state);

	// ---- prefix part ----
	switch (t.type) {
		case TOLIN_Token.NUMBER:
		case TOLIN_Token.STRING:
			tolin_emit(state, OP_PUSH(t.value));
			break;

		case TOLIN_Token.IDENTIFIER:
			tolin_parse_identifier(state, t);
			break;

		case TOLIN_Token.OPEN_PAR:
			tolin_parse_expr(state, 0);
			var close = tolin_next(state);
			tolin_assert(close.type == TOLIN_Token.CLOSE_PAR, $"Expected ')' at line {close.line}.");
			break;

		case TOLIN_Token.MINUS:
			tolin_parse_expr(state, 7);                        // unary binds tighter than any binary op
			tolin_emit(state, T_OP(TOLIN_Operation.NEG));
			break;

		case TOLIN_Token.NOT:
			tolin_parse_expr(state, 7);
			tolin_emit(state, T_OP(TOLIN_Operation.NOT));
			break;

		default:
			tolin_assert(false, $"Unexpected token {t.name} at line {t.line}.");
	}

	// ---- postfix part: a.b.c, a.b.c = value ----
	while (true) {
		var p = tolin_peek(state);
		if (p == undefined || p.type != TOLIN_Token.DOT) break;
		state.pos++;

		var member = tolin_next(state);
		tolin_assert(member.type == TOLIN_Token.IDENTIFIER, $"Expected name after '.' at line {member.line}.");

		var after = tolin_peek(state);

		// a.b(args)
		if (after != undefined && after.type == TOLIN_Token.OPEN_PAR) {
			state.pos++;
			var cop = T_OP(TOLIN_Operation.CALL_MEMBER, member.value);
			cop.argc = tolin_parse_args(state);
			tolin_emit(state, cop);
			continue;   // allows chaining: a.b().c
		}

		if (after != undefined && after.type == TOLIN_Token.ASSIGN) {
			state.pos++;
			tolin_parse_expr(state, 0);
			tolin_emit(state, T_OP(TOLIN_Operation.SET_MEMBER, member.value));
			break;   // assignment ends the chain
		}

		tolin_emit(state, T_OP(TOLIN_Operation.GET_MEMBER, member.value));
	}

	// ---- infix part ----
	while (true) {
		var next = tolin_peek(state);
		if (next == undefined) break;

		var p = tolin_infix_power(next.type);
		if (p == 0 || p <= min_power) break;           // '<=' makes operators left-associative

		state.pos++;
		tolin_parse_expr(state, p);                        // right-hand side
		tolin_emit(state, T_OP(tolin_binary_op(next.type)));
	}
}

function tolin_parse_identifier(state, tok) {
	var nxt = tolin_peek(state);

	//if (tok.value == "goto" && nxt != undefined && nxt.type == TOLIN_Token.NUMBER) {
	//	state.pos++;
	//	var jump = T_OP(TOLIN_Operation.JUMP, nxt.value);
	//	tolin_emit(state, jump);
	//	return;
	//}

	// assignment: x = ...
	if (nxt != undefined && nxt.type == TOLIN_Token.ASSIGN) {
		state.pos++;
		tolin_parse_expr(state, 0);
		tolin_emit(state, T_OP(TOLIN_Operation.STORE, tok.value));
		return;
	}

	// call: name(a, b, c)
	if (nxt != undefined && nxt.type == TOLIN_Token.OPEN_PAR) {
		state.pos++;
		var op = T_OP(TOLIN_Operation.CALL, tok.value);
		op.argc = tolin_parse_args(state);
		tolin_emit(state, op);
		return;
	}
	
	tolin_emit(state, T_OP(TOLIN_Operation.LOAD, tok.value));
}

function tolin_parser(state) {
	state.pos = 0;
	while (state.pos < array_length(state.tokens)) {
		tolin_parse_expr(state, 0);
		tolin_emit(state, T_OP(TOLIN_Operation.POP));
	}
}

function tolin_binary(stack, fn) {
	var b = array_pop(stack);
	var a = array_pop(stack);
	array_push(stack, fn(a, b));
}

function tolin_run(state, verbose=false) {
	tolin_tokenizer(state);
	tolin_parser(state);

	var program = state.program;
	var stack = state.stack;

	var sep = string_repeat("=", 50)
	if (verbose) {
		print(sep);
		print(json_stringify(state.tokens, true));
		print(sep);
		print(json_stringify(state.program, true));
	}

	for (var i = 0; i < array_length(program); i++) {
		var op = program[i];

		switch (op.type) {
			case TOLIN_Operation.PUSH: array_push(stack, op.value); break;
			case TOLIN_Operation.POP:  array_pop(stack); break;

			case TOLIN_Operation.JUMP:
				break;

			case TOLIN_Operation.LOAD:
				array_push(stack, tolin_resolve(state, op.value));
				break;

			case TOLIN_Operation.GET_MEMBER:
				array_push(stack, tolin_get_member(array_pop(stack), op.value));
				break;

			case TOLIN_Operation.SET_MEMBER: {
				var value = array_pop(stack);
				var target = array_pop(stack);
				tolin_set_member(target, op.value, value);
				array_push(stack, value);
				break;
			}

			case TOLIN_Operation.CALL_MEMBER: {
				var args = array_create(op.argc);
				for (var j = op.argc - 1; j >= 0; j--) args[j] = array_pop(stack);
				var target = array_pop(stack);
				array_push(stack, tolin_call_member(target, op.value, args));
				break;
			}

			case TOLIN_Operation.CALL: {
				var args = array_create(op.argc);
				for (var j = op.argc - 1; j >= 0; j--) args[j] = array_pop(stack);
				array_push(stack, tolin_call(state, op.value, args));
				break;
			}

			case TOLIN_Operation.STORE:
				state.env[$ op.value] = stack[array_length(stack) - 1];  // peek, leave value
				break;

			case TOLIN_Operation.ADD: tolin_binary(stack, function(a, b) { return a + b; }); break;
			case TOLIN_Operation.SUB: tolin_binary(stack, function(a, b) { return a - b; }); break;
			case TOLIN_Operation.MUL: tolin_binary(stack, function(a, b) { return a * b; }); break;
			case TOLIN_Operation.DIV: tolin_binary(stack, function(a, b) { return a / b; }); break;
			case TOLIN_Operation.LT:  tolin_binary(stack, function(a, b) { return a <  b; }); break;
			case TOLIN_Operation.LE:  tolin_binary(stack, function(a, b) { return a <= b; }); break;
			case TOLIN_Operation.GT:  tolin_binary(stack, function(a, b) { return a >  b; }); break;
			case TOLIN_Operation.GE:  tolin_binary(stack, function(a, b) { return a >= b; }); break;
			case TOLIN_Operation.AND: tolin_binary(stack, function(a, b) { return a && b; }); break;
			case TOLIN_Operation.OR:  tolin_binary(stack, function(a, b) { return a || b; }); break;
			case TOLIN_Operation.NEG: array_push(stack, -array_pop(stack)); break;
			case TOLIN_Operation.NOT: array_push(stack, !array_pop(stack)); break;
		}
	}
}
