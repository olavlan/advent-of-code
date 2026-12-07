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
	answer = task(input_lines, "SHOVEL")?
	Stdout.line!(answer.to_str())?
	Ok({})
}

task : List(str), str -> Try(Coordinates, _)
task = |input_lines, target_key| {
	# position = Position.from_instructions(input_lines, target_key)
	# position.resolve_coordinates()
	Err(BadCode)
}

Coordinates := { x : U64, y : U64 }.{
	from_str : Str -> Try(Coordinates, _)
	from_str = |s| match s.split_on(",") {
		[x, y] => { x: U64.from_str(x)?, y: U64.from_str(y)? } |> Ok
		_ => Err(BadCode)
	}

	to_str : Coordinates -> Str
	to_str = |c| "${c.x.to_str()}, ${c.y.to_str()}"

	between : Coordinates, Coordinates -> Coordinates
	between = |c1, c2| { x: (c1.x + c2.x) / 2, y: (c1.y + c2.y) / 2 }

	sum : Coordinates, Coordinates -> Coordinates
	sum = |c1, c2| { x: c1.x + c2.x, y: c1.y + c2.y }
}

Position := [Absolute(Coordinates), Between(Position, Position), Sum(Position, Position)].{
	from_instructions : List(Str), Str -> Try(Position, _)
	from_instructions = |instructions, target_key| {
		key_to_instruction = instructions.map_try(|s| s.split_first(" "))?
			|> List.map(|split| (split.before, split.after))
			|> Dict.from_list
		Err(BadCode)
	}

	resolve_coordinates : Position -> Coordinates
	resolve_coordinates = |pos| match pos {
		Absolute(c) => c
		Between(p, q) => Coordinates.between(p.resolve_coordinates(), q.resolve_coordinates())
		Sum(p, q) => Coordinates.sum(p.resolve_coordinates(), q.resolve_coordinates())
	}
}
