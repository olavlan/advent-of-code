
app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	roc: "0.1.0",
}

import cli.File
import cli.Path
import cli.Stdout

main! = |args| {
	arg = args.get(0) ? MissingArg
	path = Path.from_os_str(arg)
	input = (path.read_utf8!() ? InvalidPath) |> Str.trim()
	# answer = task_1(input) ? InvalidInput
	answer = task_1(input) ? InvalidInput
	Stdout.line!(answer.to_str())?
	Ok({})
}

task_1 : Str -> Try(U64, [BadInput])
task_1 = |input| {
    forest = Forest.from_str(input)?
    forest.count_squares_of_trees() |> Ok
}

Coordinate := { x : U64, y : U64 }.{
	is_eq : _
	to_hash : _
}

IsTree := Bool

Square := { bottom_left_corner : Coordinate, side_length : U64 }

Forest := { map : Dict(Coordinate, IsTree), x_size : U64, y_size : U64 }.{
	from_str : Str -> Try(Forest, [BadInput])
	from_str = |s| {
  
	}

	is_tree : Forest, Coordinate -> Bool
	is_tree = |f, c| match f.map.get(c) {
		Ok(IsTree.(v)) => v
		Err(_) => False
	}

	is_square_of_trees : Forest, Square -> Bool
	is_square_of_trees = |forest, square| {
		x0 = square.bottom_left_corner.x
		y0 = square.bottom_left_corner.y
		l = square.side_length
		corners = [
			{ x: x0, y: y0 },
			{ x: x0 + l, y: y0 },
			{ x: x0 + l, y: y0 + l },
			{ x: x0, y: y0 + l },
		]
		corners.all(|c| forest.is_tree(c))
	}

	count_squares_of_trees_from_corner : Forest, Coordinate -> U64
	count_squares_of_trees_from_corner = |forest, corner| {
		max_side_length = U64.max(forest.x_size - corner.x, forest.y_size - corner.y)
		possible_side_lengths = U64.range_inclusive_to(1, max_side_length).iter() |> List.from_iter
		candidate_squares = possible_side_lengths.map(|l| { bottom_left_corner: corner, side_length: l })
		candidate_squares.count_if(|s| forest.is_square_of_trees(s))
	}

	count_squares_of_trees : Forest -> U64
	count_squares_of_trees = |forest| {
		forest.map.to_list()
			|> List.keep_if(|(_, IsTree.(v))| v)
			|> List.map(|(k, _)| forest.count_squares_of_trees_from_corner(k))
			|> List.sum
	}
}
