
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
	input = (path.read_bytes!() ? InvalidPath) |> List.drop_last(1)
	answer = task_2(input) ? InvalidInput
	Stdout.line!(answer.to_str())?
	Ok({})
}

task_1 : List(U8) -> Try(U64, [BadInput(_)])
task_1 = |input| {
	forest = Forest.from_utf8(input)?
	forest.count_squares_of_trees() |> Ok
}

task_2 : List(U8) -> Try(U64, [BadInput(_)])
task_2 = |input| {
	forest = Forest.from_utf8(input)?
	forest.count_all_squares_of_trees() |> Ok
}

Coordinate := { x : U64, y : U64 }.{
	is_eq : _
	to_hash : _
}

IsTree := Bool

Square := { bottom_left_corner : Coordinate, side_length : U64 }

RotatedSquare := { bottom_corner : Coordinate, x_step : U64, y_step : U64 }

Forest := { map : Dict(Coordinate, IsTree), x_size : U64, y_size : U64 }.{
	from_utf8 : List(U8) -> Try(Forest, [BadInput(_)])
	from_utf8 = |input| {
		rows = input.split_on(10)
		x_size = (rows.first() ? BadInput) |> List.len
		y_size = rows.len()
		xs = U64.range_exclusive_to(0, x_size).iter() |> List.from_iter
		ys = U64.range_exclusive_to(0, y_size).iter() |> List.from_iter
		coordinates = xs.map(|x| ys.map(|y| (x, y))) |> List.join |> List.map(|(x, y)| { x: x, y: y })
		key_values = coordinates.map_try(
			|c| {
				row = rows.get(c.y)?
				code = row.get(c.x)?
				(c, IsTree.(code == 35)) |> Ok
			},
		) ? BadInput
		Forest.{ map: Dict.from_list(key_values), x_size: x_size, y_size: y_size } |> Ok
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

	is_rotated_square_of_trees : Forest, RotatedSquare -> Bool
	is_rotated_square_of_trees = |forest, square| {
		x0 = square.bottom_corner.x
		y0 = square.bottom_corner.y
		dx = square.x_step
		dy = square.y_step
		corners = [
			{ x: x0, y: y0 },
			{ x: x0 + dx, y: y0 + dy },
			{ x: x0 - dy, y: y0 + dx },
			{ x: x0 + dx - dy, y: y0 + dy + dx },
		]
		corners.all(|c| forest.is_tree(c))
	}

	count_rotated_squares_of_trees_from_corner : Forest, Coordinate -> U64
	count_rotated_squares_of_trees_from_corner = |forest, corner| {
		max_step = forest.y_size - corner.y
		max_x_step = U64.min(forest.x_size - corner.x, max_step)
		max_y_step = U64.min(corner.x, max_step)
		x_steps = U64.range_inclusive_to(1, max_x_step).iter() |> List.from_iter
		y_steps = U64.range_inclusive_to(1, max_y_step).iter() |> List.from_iter
		possible_xy_steps = x_steps.map(|x| y_steps.map(|y| (x, y)))
			|> List.join
			|> List.keep_if(|(x, y)| x + y < max_step)
		candidate_squares = possible_xy_steps.map(|(dx, dy)| { bottom_corner: corner, x_step: dx, y_step: dy })
		candidate_squares.count_if(|s| forest.is_rotated_square_of_trees(s))
	}

	count_all_squares_of_trees : Forest -> U64
	count_all_squares_of_trees = |forest| {
		forest.map.to_list()
			|> List.keep_if(|(_, IsTree.(v))| v)
			|> List.map(|(k, _)| forest.count_squares_of_trees_from_corner(k) + forest.count_rotated_squares_of_trees_from_corner(k))
			|> List.sum
	}
}
