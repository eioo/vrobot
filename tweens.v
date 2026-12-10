/*
Thanks "pytweening" for these functions!
(https://github.com/asweigart/pytweening)
*/
module vrobot

import math

type TweenFn = fn (f64) f64

fn check_valid_range(n f64) {
	if n < 0 || n > 1 {
		panic('Not valid range. Should be between 0.0 - 1.0')
	}
}

fn linear(n f64) f64 {
	return n
}

// tween_by_name resolves a tween name to its function.
fn tween_by_name(name string) TweenFn {
	return match name {
		'linear' { linear }
		'ease_in_quad' { ease_in_quad }
		'ease_out_quad' { ease_out_quad }
		'ease_in_out_quad' { ease_in_out_quad }
		'ease_in_cubic' { ease_in_cubic }
		'ease_out_cubic' { ease_out_cubic }
		'ease_in_out_cubic' { ease_in_out_cubic }
		'ease_in_quart' { ease_in_quart }
		'ease_out_quart' { ease_out_quart }
		'ease_in_out_quart' { ease_in_out_quart }
		'ease_in_quint' { ease_in_quint }
		'ease_out_quint' { ease_out_quint }
		'ease_in_out_quint' { ease_in_out_quint }
		'ease_in_sine' { ease_in_sine }
		'ease_out_sine' { ease_out_sine }
		'ease_in_out_sine' { ease_in_out_sine }
		'ease_in_expo' { ease_in_expo }
		'ease_out_expo' { ease_out_expo }
		'ease_in_out_expo' { ease_in_out_expo }
		'ease_in_circ' { ease_in_circ }
		'ease_out_circ' { ease_out_circ }
		'ease_in_out_circ' { ease_in_out_circ }
		'ease_in_elastic' { ease_in_elastic }
		'ease_out_elastic' { ease_out_elastic }
		'ease_in_out_elastic' { ease_in_out_elastic }
		'ease_in_back' { ease_in_back }
		'ease_out_back' { ease_out_back }
		'ease_in_out_back' { ease_in_out_back }
		'ease_in_bounce' { ease_in_bounce }
		'ease_out_bounce' { ease_out_bounce }
		'ease_in_out_bounce' { ease_in_out_bounce }
		else { panic('Tween not found: ${name}') }
	}
}

// ease_in_quad is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_quad(n f64) f64 {
	check_valid_range(n)
	return math.pow(n, 2)
}

// ease_out_quad is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_quad(n f64) f64 {
	check_valid_range(n)
	return -n * (n - 2)
}

// ease_in_out_quad is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_quad(n f64) f64 {
	check_valid_range(n)

	if n < 0.5 {
		return 2.0 * math.pow(n, 2)
	}

	b := n * 2.0 - 1.0
	return -0.5 * (b * (b - 2.0) - 1.0)
}

// ease_in_cubic is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_cubic(n f64) f64 {
	check_valid_range(n)
	return math.pow(n, 3)
}

// ease_out_cubic is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_cubic(n f64) f64 {
	check_valid_range(n)
	return math.pow(n - 1, 3) + 1
}

// ease_in_out_cubic is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_cubic(n f64) f64 {
	check_valid_range(n)

	mut b := 2.0 * n
	if b < 1 {
		return 0.5 * math.pow(b, 3)
	}

	b -= 2
	return 0.5 * (math.pow(b, 3) + 2)
}

// ease_in_quart is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_quart(n f64) f64 {
	check_valid_range(n)
	return math.pow(n, 4)
}

// ease_out_quart is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_quart(n f64) f64 {
	check_valid_range(n)
	return -(math.pow(n - 1, 4) - 1)
}

// ease_in_out_quart is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_quart(n f64) f64 {
	check_valid_range(n)

	mut b := n * 2
	if b < 1 {
		return 0.5 * math.pow(b, 4)
	}

	b -= 2
	return -0.5 * (math.pow(b, 4) - 2)
}

// ease_in_quint is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_quint(n f64) f64 {
	check_valid_range(n)
	return math.pow(n, 5)
}

// ease_out_quint is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_quint(n f64) f64 {
	check_valid_range(n)
	return math.pow(n - 1, 5) + 1
}

// ease_in_out_quint is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_quint(n f64) f64 {
	check_valid_range(n)

	mut b := 2.0 * n
	if b < 1 {
		return 0.5 * math.pow(b, 5)
	}

	b -= 2
	return 0.5 * (math.pow(b, 5) + 2)
}

// ease_in_sine is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_sine(n f64) f64 {
	check_valid_range(n)
	return -math.cos(n * math.pi / 2.0) + 1.0
}

// ease_out_sine is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_sine(n f64) f64 {
	check_valid_range(n)
	return math.sin(n * math.pi / 2)
}

// ease_in_out_sine is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_sine(n f64) f64 {
	check_valid_range(n)
	return -0.5 * (math.cos(math.pi * n) - 1)
}

// ease_in_expo is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_expo(n f64) f64 {
	check_valid_range(n)

	if n == 0 {
		return 0
	}
	return math.pow(2.0, 10.0 * (n - 1.0))
}

// ease_out_expo is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_expo(n f64) f64 {
	check_valid_range(n)

	if n == 1 {
		return 1
	}
	return -math.pow(2.0, -10.0 * n) + 1.0
}

// ease_in_out_expo is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_expo(n f64) f64 {
	check_valid_range(n)

	if n == 0 {
		return 0
	}
	if n == 1 {
		return 1
	}

	b := 2.0 * n - 1.0
	if n < 0.5 {
		return 0.5 * math.pow(2.0, 10.0 * b)
	}
	return 0.5 * (-math.pow(2.0, -10.0 * b) + 2.0)
}

// ease_in_circ is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_circ(n f64) f64 {
	check_valid_range(n)
	return -(math.sqrt(1.0 - n * n) - 1.0)
}

// ease_out_circ is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_circ(n f64) f64 {
	check_valid_range(n)
	b := n - 1
	return math.sqrt(1.0 - b * b)
}

// ease_in_out_circ is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_circ(n f64) f64 {
	check_valid_range(n)

	mut b := n * 2
	if b < 1 {
		return -0.5 * (math.sqrt(1.0 - b * b) - 1.0)
	}

	b -= 2
	return 0.5 * (math.sqrt(1.0 - b * b) + 1.0)
}

// ease_in_elastic is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_elastic(n f64) f64 {
	check_valid_range(n)
	return 1.0 - ease_out_elastic(1.0 - n)
}

// ease_out_elastic is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_elastic(n f64) f64 {
	check_valid_range(n)

	period := 0.3
	amplitude := 1.0
	s := period / (2.0 * math.pi) * math.asin(1.0 / amplitude)
	return amplitude * math.pow(2.0, -10.0 * n) * math.sin((n - s) * (2.0 * math.pi / period)) + 1.0
}

// ease_in_out_elastic is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_elastic(n f64) f64 {
	check_valid_range(n)

	if n < 0.5 {
		return ease_in_elastic(n * 2) / 2
	}
	return ease_out_elastic(n * 2 - 1) / 2 + 0.5
}

// ease_in_back is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_back(n f64) f64 {
	check_valid_range(n)

	s := 1.70158
	return n * n * ((s + 1) * n - s)
}

// ease_out_back is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_back(n f64) f64 {
	check_valid_range(n)

	s := 1.70158
	b := n - 1
	return b * b * ((s + 1) * b + s) + 1
}

// ease_in_out_back is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_back(n f64) f64 {
	check_valid_range(n)

	s := 1.70158
	mut b := n * 2
	mut c := s

	if n < 0.5 {
		c *= 1.525
		return 0.5 * (b * b * ((c + 1) * b - c))
	}

	b -= 2
	c *= 1.525
	return 0.5 * (b * b * ((c + 1) * b + c) + 2)
}

// ease_in_bounce is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_bounce(n f64) f64 {
	check_valid_range(n)
	return 1.0 - ease_out_bounce(1.0 - n)
}

// ease_out_bounce is an easing function mapping [0, 1] to [0, 1].
pub fn ease_out_bounce(n f64) f64 {
	check_valid_range(n)

	mut b := n
	if b < 1.0 / 2.75 {
		return 7.5625 * b * b
	}
	if b < 2.0 / 2.75 {
		b -= 1.5 / 2.75
		return 7.5625 * b * b + 0.75
	}
	if b < 2.5 / 2.75 {
		b -= 2.25 / 2.75
		return 7.5625 * b * b + 0.9375
	}

	b -= 2.625 / 2.75
	return 7.5625 * b * b + 0.984375
}

// ease_in_out_bounce is an easing function mapping [0, 1] to [0, 1].
pub fn ease_in_out_bounce(n f64) f64 {
	check_valid_range(n)

	if n < 0.5 {
		return ease_in_bounce(n * 2.0) * 0.5
	}
	return ease_out_bounce(n * 2.0 - 1.0) * 0.5 + 0.5
}
