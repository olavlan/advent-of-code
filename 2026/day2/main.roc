
app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	roc: "0.1.0",
}

import cli.File
import cli.Path
import cli.Stdout

Waypoint := [Red, Orange, Yellow, Green, Blue, Violet].{
	is_eq : _

	to_hash : _

	from_utf8 : U8 -> Try(Waypoint, [BadWaypointCode])
	from_utf8 = |u| match u {
		114 => Ok(Red)
		111 => Ok(Orange)
		121 => Ok(Yellow)
		103 => Ok(Green)
		98 => Ok(Blue)
		118 => Ok(Violet)
		_ => Err(BadWaypointCode)
	}

	order : Waypoint -> I8
	order = |w| match w {
		Orange => 1
		Yellow => 2
		Green => 3
		Blue => 4
		Violet => 5
		Red => 6
	}

	order_relative_to : Waypoint, Waypoint -> [After, Before, Same]
	order_relative_to = |w1, w2| match (w1, w2) {
		(a, b) if a.order() > b.order() => Before
		(_, _) => After
	}

	distance : Waypoint, Waypoint -> U8
	distance = |w1, w2| match (w1, w2) {
		(a, b) if a == b => 6
		(a, b) => {
			I8.minus(b.order(), a.order())
				|> I8.mod_by(6)
				|> I8.to_u8_wrap
		}
	}
}

task_1 : List(U8) -> Try(U64, [BadWaypointCode])
task_1 = |input| {
	route = List.map_try(input, Waypoint.from_utf8)?
	distances = List.map2(route.prepend(Red), route, Waypoint.distance)
	distances.map(U8.to_u64) |> List.sum |> Ok
}


Bag(a) :: Dict(a, U64).{
	insert : Bag, a -> Bag
		where [a.is_eq : a, a -> Bool, a.to_hash : a, Hasher -> Hasher]
	insert = |Bag.(dict), n| match dict.get(n) {
		Ok(k) => Bag.(dict.insert(n, k + 1))
		Err(KeyNotFound) => Bag.(dict.insert(n, 1))
	}

	from_list : List(a) -> Bag
		where [a.is_eq : a, a -> Bool, a.to_hash : a, Hasher -> Hasher]
	from_list = |ns| ns.fold(Bag.(Dict.empty()), Bag.insert)

	to_dict : Bag(a) -> Dict(a, U64)
	to_dict = |Bag.(dict)| dict
}

task_2 : List(U8) -> Try(U64, [BadWaypointCode])
task_2 = |input| {
	route = List.map_try(input, Waypoint.from_utf8)?
	optimized_route =
		Bag.from_list(route).to_dict().to_list()
			|> List.sort_by(|(wp, _)| wp)
			|> List.map(|(wp, count)| List.repeat(wp, count))
			|> List.join
	distances = List.map2(optimized_route.prepend(Red), optimized_route, Waypoint.distance)
	distances.map(U8.to_u64) |> List.sum |> Ok
}

main! = |args| {
	arg = args.get(0) ? MissingArg
	path = Path.from_os_str(arg)
	input = (path.read_bytes!() ? InvalidPath) |> List.drop_last(1)
	# answer = task_1(input) ? InvalidInput
	answer = task_2(input) ? InvalidInput
	Stdout.line!(answer.to_str())?
	Ok({})
}
