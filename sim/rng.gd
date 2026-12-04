class_name SimRng
extends RefCounted
## Niezależne strumienie losowości wyprowadzane z jednego seeda.
##
## Każdy podsystem (generator, AI) i każda jednostka dostaje własny RNG,
## więc dodatkowe losowanie w jednym miejscu nie przesuwa losowań w innych.
## W sim/ NIE używamy globalnych randf()/randi().


static func derive_seed(root_seed: int, tag: String, id: int = 0) -> int:
	return hash([root_seed, tag, id])


static func make(root_seed: int, tag: String, id: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = derive_seed(root_seed, tag, id)
	return rng
