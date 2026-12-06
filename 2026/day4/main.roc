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
	input_lines = (path.read_utf8!() ? InvalidPath) |> Str.trim() |> Str.split_on("\n")
	answer = task_1(input_lines) ? InvalidInput
	Stdout.line!(answer.to_str())?
	Ok({})
}

task_1 : List(Str) -> Try(U64, [BadCode, NoneMappedToOk])
task_1 = |input_lines| {
	patterns = input_lines.map_try(|line| RepeatedPattern.from_string(line))?
	shrunked = patterns.map_try(RepeatedPattern.minimal_subpattern)?
	shrunked.map(|p| p.len()) |> List.sum |> Ok
}

Color := [Red, Orange, Yellow, Green, Blue, Violet].{
	is_eq : _

	from_string : Str -> Try(Color, [BadCode])
	from_string = |str| match str {
		"r" => Ok(Red)
		"o" => Ok(Orange)
		"y" => Ok(Yellow)
		"g" => Ok(Green)
		"b" => Ok(Blue)
		"v" => Ok(Violet)
		_ => Err(BadCode)
	}
}

Code := [Literal(Color), Any].{
	is_eq : _

	from_string : Str -> Try(Code, [BadCode])
	from_string = |str| match str {
		"?" => Ok(Any)
		_ => Color.from_string(str) |> Literal |> Ok
	}

	intersection : Code, Code -> Try(Code, [NoIntersection])
	intersection = |c1, c2| match (c1, c2) {
		(Any, c) => Ok(c)
		(c, Any) => Ok(c)
		(x, y) if x == y => Ok(x)
		_ => Err(NoIntersection)
	}
}

RepeatedPattern := { first : Color, middle : List(Code), last : Color }.{
	from_string: Str -> Try(RepeatedPattern, [BadCode, ListWasEmpty])
	from_string = |str| {
		strings = Str.split_on(str, "")
		without_first_separator = strings.drop_first(1)
		without_last_separator = without_first_separator.drop_last(1)
		without_first_question = without_last_separator.drop_first(1)
		codes = without_first_question.drop_last(1)
		first = Color.from_string(codes.first()?)?
		last = Color.from_string(codes.last()?)?
		middle = codes.sublist({ start: 1, len: codes.len() - 2 }).map_try(Code.from_string)?
		{ first: first, middle: middle, last: last } |> Ok
	}

	to_list: RepeatedPattern -> List(Code)
	to_list = |p| [Literal(p.first)].concat(p.middle).append(Literal(p.last))

	len: RepeatedPattern -> U64
	len = |p| p.middle.len() + 2

	intersection: RepeatedPattern, RepeatedPattern -> Try(RepeatedPattern, [NoIntersection, ListWasEmpty])
	intersection = |p1, p2| {
		codes = List.map2(p1.to_list(), p2.to_list(), |a, b| (a, b))
		codes.map_try(|(a, b)| Code.intersection(a, b))?
		|> RepeatedPattern.from_codes
	}

	from_codes : List(Code) -> Try(RepeatedPattern, [NoIntersection, ListWasEmpty])
	from_codes = |codes| {
		first = codes.first()?
		last = codes.last()?
		match (first, last) {
			(Literal(first_color), Literal(last_color)) => { first: first_color, middle: codes.sublist({ start: 1, len: codes.len() - 2 }), last: last_color } |> Ok
			_ => Err(NoIntersection)
		}
	}

	subpattern_of_size_k: RepeatedPattern, U64 -> Try(RepeatedPattern, [NoIntersection, ListWasEmpty])
	subpattern_of_size_k = |p, k| {
		codes = p.to_list()
		chunks = U64.range_exclusive_to(0, codes.len()).iter()
			|> List.from_iter
			|> List.keep_if(|i| i % k == 0)
			|> List.map(|i| codes.sublist({ start: i, len: k }))
		chunks.drop_first(1).fold(Ok(codes.sublist({ start: 0, len: k })), |acc, chunk| {
			acc?
			|> List.map2(chunk, Code.intersection)
			|> List.map_try(|x| x)
		})?
		|> RepeatedPattern.from_codes
	}

	minimal_subpattern: RepeatedPattern -> Try(RepeatedPattern, [NoneMappedToOk])
	minimal_subpattern = |p| {
		codes = p.to_list()
		n = codes.len()
		divisors = U64.range_inclusive_to(2, n / 2).iter()
			|> List.from_iter
			|> List.keep_if(|d| n % d == 0)
		first_mapped_to_ok(divisors, |d| p.subpattern_of_size_k(d))
	}

	first_mapped_to_ok = |elements, mapper| match elements {
		[] => Err(NoneMappedToOk)
		[first, .. as rest] => match mapper(first) {
			Ok(value) => Ok(value)
			Err(_) => first_mapped_to_ok(rest, mapper)
		}
	}
}
