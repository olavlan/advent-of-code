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
  # input_lines = (path.read_bytes!()?) |> List.drop_last(1) |> List.split_on(10) # task 1
  # answer = task(input_lines)? # task 1
  input_lines = (path.read_bytes!()?) |> List.drop_if(|u| u == 10) # task 2
	answer = task([input_lines])? # task 2
	Stdout.line!(answer.to_str())?
	Ok({})
}

task : List(List(U8)) -> Try(U64, _)
task = |input_lines| {
	patterns = input_lines.map_try(|line| RepeatedPattern.from_utf8(line))?
	shrunk_patterns = patterns.map(RepeatedPattern.to_list) |> List.map(RepeatedPattern.minimal_subpattern)
	instructions = shrunk_patterns.map(|p| p.len()) 
  instructions |> List.sum |> Ok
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

RepeatedPattern := [One(Code), Multiple(Color, List(Code), Color)].{
	from_utf8 : List(U8) -> Try(RepeatedPattern, [BadCode, ListWasEmpty])
	from_utf8 = |s| s.map_try(Code.from_utf8)? |> RepeatedPattern.from_list

	from_list : List(Code) -> Try(RepeatedPattern, _)
	from_list = |codes| {
		match codes {
			[] => Err(ListWasEmpty)
			[c] => One(c) |> Ok
			[Any, ..] => codes.drop_first(1) |> from_list
			[.., Any] => codes.drop_last(1) |> from_list
			[Literal(c1), .. as middle, Literal(c2)] => Multiple(c1, middle, c2) |> Ok
		}
	}

	to_list : RepeatedPattern -> List(Code)
	to_list = |p| match p {
		One(c) => [c]
		Multiple(c1, middle, c2) => [Literal(c1)] |> List.concat(middle) |> List.append(Literal(c2))
	}

	len : RepeatedPattern -> U64
	len = |p| match p {
		One(_) => 1
		Multiple(_, middle, _) => middle.len() + 2
	}

	minimal_subpattern : List(Code) -> List(Code)
	minimal_subpattern = |codes| {
		n = codes.len()
		sizes = (1..<n).iter() |> List.from_iter
		match first_mapped_to_ok(sizes, |k| subpattern_of_size_k(codes, k)) {
			Ok(p) => p
			Err(_) => codes
		}
	}

	subpattern_of_size_k : List(Code), U64 -> Try(List(Code), _)
	subpattern_of_size_k = |codes, k| {
		possible_paddings = (0..<k).iter() |> List.from_iter
		first_mapped_to_ok(
			possible_paddings,
			|padding| {
				candidate = chunks(codes, k, padding)
				candidate |> intersection_all
			},
		)
	}

	intersection_all : List(List(Code)) -> Try(List(Code), _)
	intersection_all = |patterns| {
		first = patterns.first()?
		rest = patterns.drop_first(1)
		rest.fold_try(first, intersection)
	}

	intersection : List(Code), List(Code) -> Try(List(Code), _)
	intersection = |p1, p2| {
		codes = List.map2(p1, p2, |a, b| (a, b))
		codes.map_try(|(a, b)| Code.intersection(a, b))
	}

	chunks : List(Code), U64, U64 -> List(List(Code))
	chunks = |codes, chunk_size, padding_size_before| {
		n = codes.len()
		remainder = (n + padding_size_before) % chunk_size
		padding_size_after = match remainder {
			0 => 0
			d => chunk_size - d
		}
		padding_start = List.repeat(Any, padding_size_before)
		padding_end = List.repeat(Any, padding_size_after)
		padded_codes = padding_start |> List.concat(codes) |> List.concat(padding_end)
		padded_codes.chunks_of(chunk_size)
	}

	first_mapped_to_ok = |elements, mapper| match elements {
		[] => Err(NoneMappedToOk)
		[first, .. as rest] => match mapper(first) {
			Ok(value) => Ok(value)
			Err(_) => first_mapped_to_ok(rest, mapper)
		}
	}
}
