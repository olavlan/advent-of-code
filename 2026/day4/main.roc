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
	input_lines = (path.read_bytes!()?) |> List.drop_last(1) |> List.split_on(10)
	answer = task_1(input_lines)?
	Stdout.line!(answer.to_str())?
	Ok({})
}

task_1 : List(List(U8)) -> Try(U64, _)
task_1 = |input_lines| {
	patterns = input_lines.map_try(|line| RepeatedPattern.from_utf8(line))?
	shrunk_patterns = patterns.map(RepeatedPattern.minimal_subpattern)
	shrunk_patterns.map(|p| p.len()) |> List.sum |> Ok
}

Color := [Red, Orange, Yellow, Green, Blue, Violet].{
	is_eq : _

	from_utf8 : U8 -> Try(Color, _)
	from_utf8 = |u| match u {
		114 => Ok(Red)
		111 => Ok(Orange)
		121 => Ok(Yellow)
		103 => Ok(Green)
		98 => Ok(Blue)
		118 => Ok(Violet)
		_ => Err(BadCode)
	}
}

Code := [Literal(Color), Any].{
	is_eq : _

	from_utf8 : U8 -> Try(Code, _)
	from_utf8 = |u| match u {
		63 => Ok(Any)
		_ => Color.from_utf8(u)? |> Literal |> Ok
	}

	intersection : Code, Code -> Try(Code, _)
	intersection = |c1, c2| match (c1, c2) {
		(Any, c) => Ok(c)
		(c, Any) => Ok(c)
		(x, y) if x == y => Ok(x)
		_ => Err(NoIntersection)
	}
}

RepeatedPattern := [One(Color), Multiple(Color, List(Code), Color)].{
	from_utf8 : List(U8) -> Try(RepeatedPattern, [BadCode, ListWasEmpty])
	from_utf8 = |s| s.map_try(Code.from_utf8)? |> RepeatedPattern.from_list

	from_list : List(Code) -> Try(RepeatedPattern, _)
	from_list = |codes| {
		match codes {
			[] => Err(ListWasEmpty)
			[Any, ..] => codes.drop_first(1) |> from_list
			[.., Any] => codes.drop_last(1) |> from_list
			[Literal(c1)] => One(c1) |> Ok
			[Literal(c1), .. as middle, Literal(c2)] => Multiple(c1, middle, c2) |> Ok
		}
	}

	to_list : RepeatedPattern -> List(Code)
	to_list = |p| match p {
		One(c) => [Literal(c)]
		Multiple(c1, middle, c2) => [Literal(c1)] |> List.concat(middle) |> List.append(Literal(c2))
	}

	len : RepeatedPattern -> U64
	len = |p| match p {
		One(_) => 1
		Multiple(_, middle, _) => middle.len() + 2
	}

	intersection : RepeatedPattern, RepeatedPattern -> Try(RepeatedPattern, _)
	intersection = |p1, p2| {
		codes = List.map2(p1.to_list(), p2.to_list(), |a, b| (a, b))
		codes.map_try(|(a, b)| Code.intersection(a, b))?
			|> RepeatedPattern.from_list
	}

	subpattern_of_size_k : RepeatedPattern, U64 -> Try(RepeatedPattern, _)
	subpattern_of_size_k = |p, k| {
		codes = p.to_list()
		chunks = codes.chunks_of(k)
		first_subpattern = chunks.first()? |> from_list()?
		rest = chunks.drop_first(1) |> List.map_try(from_list)?
		rest.fold_try(first_subpattern, intersection)
	}

	minimal_subpattern : RepeatedPattern -> RepeatedPattern
	minimal_subpattern = |pattern| {
		codes = pattern.to_list()
		n = codes.len()
		divisors = U64.range_inclusive_to(2, n / 2).iter()
			|> List.from_iter
			|> List.keep_if(|d| n % d == 0)
		match first_mapped_to_ok(divisors, |d| pattern.subpattern_of_size_k(d)) {
			Ok(p) => p
			Err(_) => pattern
		}
	}

	first_mapped_to_ok = |elements, mapper| match elements {
		[] => Err(NoneMappedToOk)
		[first, .. as rest] => match mapper(first) {
			Ok(value) => Ok(value)
			Err(_) => first_mapped_to_ok(rest, mapper)
		}
	}
}
