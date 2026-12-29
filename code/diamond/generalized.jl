using Random, Statistics

uniform(rng, (lo, hi)) = lo + (hi-lo)*rand(rng)

cartsum(a1, a2) = vec([x+y for x in a1, y in a2])

# {0,…,n}^dim
lattice(dim, n) = CartesianIndices(ntuple(_ -> 0:n, dim))

# Centers of all subdim-dimensional faces of a cell with side length 2: the
# points of {0,1,2}^dim with exactly subdim ones.
centerspos(dim, subdim) = filter(c -> count(==(1), Tuple(c))==subdim, vec(lattice(dim, 2)))

# The corners of the face around such a center: every one becomes a zero or a two.
facecorners(center) = CartesianIndices(map(x -> x==1 ? (0:2:2) : (x:2:x), Tuple(center)))

# Mean over those points which are inside the space and already computed.
known_mean(space, points) = mean(space[p] for p in points if checkbounds(Bool, space, p) && !isnan(space[p]))

# NaN marks the points which haven't been computed yet.
function create_space(dim, side; range=(0, 255), rng=Random.default_rng())
	space = fill(NaN, ntuple(_ -> side, dim))
	for c in lattice(dim, 1)
		space[oneunit(c)+(side-1)*c] = uniform(rng, range)
	end
	return space
end

# From high dimensions to low ones: a center is the mean of its face's corners.
function diamond!(space, half, offsets, stitch_dim, noise, rng)
	dim = ndims(space)
	for subdim in dim:-1:stitch_dim+1, c in centerspos(Val(dim), subdim)
		corners = facecorners(c)
		for o in offsets
			space[o+half*c] = mean(space[o+half*k] for k in corners) + uniform(rng, noise)
		end
	end
end

# From low dimensions to high ones: a center is the mean of its orthogonal
# neighbours. At stitch_dim those come from both the square step below and the
# diamond step above, which is what stitches the two together.
function square!(space, half, offsets, stitch_dim, noise, rng)
	dim = ndims(space)
	axes = filter(a -> sum(Tuple(a))==1, vec(lattice(Val(dim), 1)))
	steps = half*[axes; -axes]
	for subdim in 1:stitch_dim, c in centerspos(Val(dim), subdim), o in offsets
		center = o+half*c
		space[center] = known_mean(space, (center+s for s in steps)) + uniform(rng, noise)
	end
end

function diamond_square!(space, side=size(space, 1), offsets=[oneunit(CartesianIndex{ndims(space)})];
		stitch_dim=1, factor=0.5, noise=(-1.0, 1.0), rng=Random.default_rng())
	side<=2 && return space

	half = side÷2
	diamond!(space, half, offsets, stitch_dim, noise, rng)
	square!(space, half, offsets, stitch_dim, noise, rng)

	children = cartsum(offsets, half*vec(lattice(Val(ndims(space)), 1)))
	return diamond_square!(space, half+1, children; stitch_dim, factor, noise=noise.*factor, rng)
end
