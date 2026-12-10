module vrobot

// normalize maps a value from [min, max] to [0, 1].
pub fn normalize(val f64, min f64, max f64) f64 {
	return (val - min) / (max - min)
}
