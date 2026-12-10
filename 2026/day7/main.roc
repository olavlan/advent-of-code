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
	answer = task2(input_lines)?
	Stdout.line!(answer.to_str())?
	Ok({})
}

task : List(Str) -> Try(Coordinates, _)
task = |input_lines| {
	position = Position.from_instructions(input_lines, "SHOVEL")?
	position.resolve_coordinates() |> Ok
}

task2 : List(Str) -> Try(Coordinates, _)
task2 = |input_lines| {
	map = Map.from_instructions(input_lines)?
	map.get("X")? |> Ok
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

Map := Dict(Str, Coordinates).{
	get = |Map.(dict), key| dict.get(key)

	from_instructions : List(Str) -> Try(Dict(Str, Coordinates), _)
	from_instructions = |instructions| {
		resolve_instructions((instructions, Dict.empty(), []))
	}

	resolve_instructions : (List(Str), Dict(Str, Coordinates), List(Str)) -> Try(Dict(Str, Coordinates), _)
	resolve_instructions = |(instructions, resolved, unresolved)| {
		match resolve_remaining((instructions, resolved, unresolved)) {
			Ok(([], new_resolved, [])) => Ok(new_resolved)
			Ok(([], new_resolved, new_unresolved)) if (instructions == new_unresolved) => Ok(new_resolved)
			Ok(([], new_resolved, new_unresolved)) => resolve_instructions((new_unresolved, new_resolved, []))
			_ => Err(Unresolvable)
		}
	}

	resolve_remaining : (List(Str), Dict(Str, Coordinates), List(Str)) -> Try((List(Str), Dict(Str, Coordinates), List(Str)), _)
	resolve_remaining = |(remaining, resolved, unresolved)| {
		match remaining {
			[] => ([], resolved, unresolved) |> Ok
			[next, .. as new_remaining] => resolve_next((next, new_remaining, resolved, unresolved))
		}
	}

	resolve_next = |(next, remaining, resolved, unresolved)| {
		already_resolved = || (remaining, resolved, unresolved) |> resolve_remaining
		add_to_resolved = |value, key| (remaining, Dict.insert(resolved, key, value), unresolved) |> resolve_remaining
		add_to_unresolved = || (remaining, resolved, unresolved.append(next)) |> resolve_remaining
		match next.split_on(" ") {
			[s, "is", "at", t] => Coordinates.from_str(t)? |> add_to_resolved(s)
			[s, "is", t, "from", u] => {
				p_t = Coordinates.from_str(t)?
				match (resolved.get(s), resolved.get(u)) {
					(Ok(_), Ok(_)) => already_resolved()
					(Err(_), Ok(p_u)) => Coordinates.sum(p_t, p_u) |> add_to_resolved(s)
					(Ok(p_s), Err(_)) => Coordinates.difference(p_s, p_t) |> add_to_resolved(u)
					_ => add_to_unresolved()
				}
			}
			[s, "is", "between", t, "and", u] => match (resolved.get(s), resolved.get(t), resolved.get(u)) {
				(Ok(_), Ok(_), Ok(_)) => already_resolved()
				(Err(_), Ok(p_t), Ok(p_u)) => Coordinates.midpoint(p_t, p_u) |> add_to_resolved(s)
				(Ok(p_s), Ok(p_t), Err(_)) => Coordinates.reflection(p_s, p_t) |> add_to_resolved(u)
				(Ok(p_s), Err(_), Ok(p_u)) => Coordinates.reflection(p_s, p_u) |> add_to_resolved(t)
				_ => add_to_unresolved()
			}
			_ => Err(BadInstruction)
		}
	}
}
