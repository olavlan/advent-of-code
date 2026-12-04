
app [main!] {
	cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	roc: "0.1.0",
}

import cli.File
import cli.Path
import cli.Stdout

NatBag :: Dict(U64, U64).{
	insert : NatBag, U64 -> NatBag
	insert = |NatBag.(dict), n| match dict.get(n) {
		Ok(k) => NatBag.(dict.insert(n, k + 1))
		Err(KeyNotFound) => NatBag.(dict.insert(n, 1))
	}

	from_list : List(U64) -> NatBag
	from_list = |ns| ns.fold(NatBag.(Dict.empty()), NatBag.insert)

	max_n : NatBag, U64 -> List(U64)
	max_n = |NatBag.(dict), n| {
		dict.to_list()
			|> List.sort_by_reversed(|(_, y)| y)
			|> List.sublist({ start: 0, len: n })
			|> List.map(|(x, _)| x)
	}

	min_n : NatBag, U64 -> List(U64)
	min_n = |NatBag.(dict), n| {
		dict.to_list()
			|> List.sort_by(|(_, y)| y)
			|> List.sublist({ start: 0, len: n })
			|> List.map(|(x, _)| x)
	}
}

task_1 : Str -> Try(U64, [BadNumStr])
task_1 = |input| {
	list = input.trim() |> Str.split_on("\n") |> List.map_try(U64.from_str)?
	NatBag.from_list(list) |> NatBag.max_n(3) |> List.fold(1, U64.times) |> Ok
}

task_2 : Str -> Try(U64, [BadNumStr])
task_2 = |input| {
	list = input.trim() |> Str.split_on("\n") |> List.map_try(U64.from_str)?
	NatBag.from_list(list) |> NatBag.min_n(3) |> List.fold(1, U64.times) |> Ok
}

main! = |args| {
	arg = args.get(0) ? MissingArg
	path = Path.from_os_str(arg)
	input = path.read_utf8!() ? InvalidPath
	# answer = task_1(input) ? InvalidInput
	answer = task_2(input) ? InvalidInput
	Stdout.line!(answer.to_str())?
	Ok({})
}
