app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	roc: "0.1.0",
}

import cli.File
import cli.Path
import cli.Stdout

main! = |args| {
	arg = args.get(0)?
	path = Path.from_os_str(arg)
	input_lines = path.read_utf8!()? |> Str.trim |> Str.split_on("\n")
	answer = task(input_lines)?
	Stdout.line!(answer.to_str())?
	Ok({})
}

task : List(Str) -> Try(Coordinates, _)
task = |input_lines| {
	position = Position.from_instructions(input_lines, "SHOVEL")?
	position.resolve_coordinates() |> Ok
}

Coordinates := { x : I64, y : I64 }.{
	from_str : Str -> Try(Coordinates, _)
	from_str = |s| match s.split_on(",") {
		[r, t] => { x: I64.from_str(r)?, y: I64.from_str(t)? } |> Ok
		_ => Err(BadInstruction)
	}

	to_str : Coordinates -> Str
	to_str = |c| "${c.x.to_str()},${c.y.to_str()}"

	midpoint : Coordinates, Coordinates -> Coordinates
	midpoint = |c1, c2| { x: (c1.x + c2.x) / 2, y: (c1.y + c2.y) / 2 }

	sum : Coordinates, Coordinates -> Coordinates
	sum = |c1, c2| { x: c1.x + c2.x, y: c1.y + c2.y }

	difference : Coordinates, Coordinates -> Coordinates
	difference = |c1, c2| { x: c1.x - c2.x, y: c1.y - c2.y }

	reflection : Coordinates, Coordinates -> Coordinates
	reflection = |center, preimage| sum(center, difference(center, preimage))
}

Position := [
	Absolute(Coordinates),
	Midpoint(Position, Position),
	Sum(Position, Position),
	Difference(Position, Position),
	Reflection(Position, Position),
].{
	from_instructions : List(Str), Str -> Try(Position, _)
	from_instructions = |instructions, target_key| {
		instruction_set = instructions.map_try(|s| s.split_first(" "))?
			|> List.map(|split| (split.before, split.after))
			|> Dict.from_list
		initial_instruction = instruction_set.get(target_key)?
		from_instruction_set(initial_instruction, instruction_set)
	}

	from_instruction_set : Str, Dict(Str, Str) -> Try(Position, _)
	from_instruction_set = |initial_instruction, set| match initial_instruction.split_on(" ") {
		["is", "at", s] => Coordinates.from_str(s)? |> Absolute |> Ok
		["is", s, "from", r] => {
			p = Coordinates.from_str(s)? |> Absolute
			q = set.get(r)? |> from_instruction_set(set)?
			Sum(p, q) |> Ok
		}
		["is", "between", s, "and", r] => {
			p = set.get(s)? |> from_instruction_set(set)?
			q = set.get(r)? |> from_instruction_set(set)?
			Midpoint(p, q) |> Ok
		}
		_ => Err(BadInstruction)
	}

	resolve_coordinates : Position -> Coordinates
	resolve_coordinates = |pos| match pos {
		Absolute(c) => c
		Midpoint(p, q) => Coordinates.midpoint(p.resolve_coordinates(), q.resolve_coordinates())
		Sum(p, q) => Coordinates.sum(p.resolve_coordinates(), q.resolve_coordinates())
		Difference(p, q) => Coordinates.difference(p.resolve_coordinates(), q.resolve_coordinates())
		Reflection(p, q) => Coordinates.reflection(p.resolve_coordinates(), q.resolve_coordinates())
	}
}

# TODO go through the list of instructions several times intil the map is resolved
Map := Dict(Str, Coordinates).{
	# TODO
	add_from_instruction : Dict(Str, Coordinates), Str -> Try(Dict(Str, Coordinates), _)
	add_from_instruction = |resolved, new| {
		move_value = |value, key| Dict.insert(resolved, key, value)
		match new.split_on(" ") {
			[s, "is", "at", t] => resolved.insert(s, Coordinates.from_str(t)?) |> Ok
			[s, "is", t, "from", u] => {
				p = Coordinates.from_str(t)?
				match (resolved.get(s), resolved.get(u)) {
					(Ok(q), Err(_)) => Coordinates.sum(p, q) |> move_value(u) |> Ok
					(Err(_), Ok(q)) => Coordinates.sum(p, q) |> move_value(s) |> Ok
					_ => resolved |> Ok
				}
			}
			[s, "is", "between", t, "and", u] => match (resolved.get(s), resolved.get(t), resolved.get(u)) {
				(Ok(p), Ok(q), Err(_)) => Coordinates.reflection(p, q) |> move_value(u) |> Ok
				_ => resolved |> Ok
			}
			_ => Err(BadInstruction)
		}
	}
}
