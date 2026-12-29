import numpy as np
import itertools as it

# NaN marks the points which haven't been computed yet.
def create_space(dim, size, minval=0, maxval=255):
	space=np.full([size]*dim, np.nan)
	space[np.ix_(*[[0, size-1]]*dim)]=np.random.uniform(minval, maxval, size=[2]*dim)
	return space

def get_cornerspos(dim):
	return np.array(list(it.product([0, 1], repeat=dim)), dtype=int)

# Centers of all subdim-dimensional faces of a cell with side length 2: the
# points of {0,1,2}^dim with exactly subdim ones.
def get_centerspos(dim, subdim):
	points=np.array(list(it.product([0, 1, 2], repeat=dim)), dtype=int)
	return points[(points==1).sum(axis=1)==subdim]

# For each of those centers, the corners of its face: step ±1 along every axis
# on which the center is a one. Shape [len(centers), 2**subdim, dim].
def get_facecorners(centers, subdim):
	steps=np.zeros([*centers.shape, 2**subdim], dtype=int)
	steps[centers==1]=np.tile(2*get_cornerspos(subdim).T-1, [len(centers), 1])
	return centers[:, np.newaxis]+steps.swapaxes(1, 2)

def cartsum(a1, a2):
	return (a1[:, np.newaxis]+a2).reshape(-1, a1.shape[1])

# Mean over the points of a [n, k, dim] index array which are inside the space
# and already computed.
def known_mean(space, points):
	inside=((points>=0)&(points<space.shape[0])).all(axis=-1)
	vals=space[tuple(np.clip(points, 0, space.shape[0]-1).T)]
	return np.nanmean(np.where(inside.T, vals, np.nan), axis=0)

# From high dimensions to low ones: a center is the mean of its face's corners.
def diamond_rec(space, size, offsets, stitch_dim, noise_lo, noise_hi, rng, subdim=None):
	dim=space.ndim

	if subdim is None:
		subdim=dim
	if subdim<=stitch_dim:
		return

	half=size//2
	centerspos=get_centerspos(dim, subdim)
	cornerspos=get_facecorners(centerspos, subdim).reshape(-1, dim)
	centers=cartsum(offsets, centerspos*half)
	corners=cartsum(offsets, cornerspos*half).reshape(-1, 2**subdim, dim)

	means=space[tuple(corners.T)].mean(axis=0)
	space[tuple(centers.T)]=means+rng.uniform(noise_lo, noise_hi, size=len(centers))

	diamond_rec(space, size, offsets, stitch_dim, noise_lo, noise_hi, rng, subdim-1)

# From low dimensions to high ones: a center is the mean of its orthogonal
# neighbours. At stitch_dim those come from both the square step below and the
# diamond step above, which is what stitches the two together.
def square_rec(space, size, offsets, stitch_dim, noise_lo, noise_hi, rng, subdim=1):
	dim=space.ndim

	if subdim>stitch_dim:
		return

	half=size//2
	axes=np.eye(dim, dtype=int)
	centers=cartsum(offsets, get_centerspos(dim, subdim)*half)
	neighbours=centers[:, np.newaxis]+np.concatenate([axes, -axes])*half

	# Which neighbours are known could also be derived, without the NaNs: those along
	# centered axes always are, the others only once subdim reaches stitch_dim.
	# known=np.tile((centerspos==1)|(subdim==stitch_dim), [len(offsets), 2])
	# (with centerspos=get_centerspos(dim, subdim))
	means=known_mean(space, neighbours)
	space[tuple(centers.T)]=means+rng.uniform(noise_lo, noise_hi, size=len(centers))

	square_rec(space, size, offsets, stitch_dim, noise_lo, noise_hi, rng, subdim+1)

def diamond_square_nd(space, size=None, offsets=None, *, stitch_dim=1, factor=0.5, noise_lo=-1.0, noise_hi=1.0, seed=None):
	if size is None:
		size=space.shape[0]
	if offsets is None:
		offsets=np.zeros([1, space.ndim], dtype=int)

	if size<=2:
		return space

	half=size//2
	rng=np.random.default_rng(seed)

	diamond_rec(space, size, offsets, stitch_dim, noise_lo, noise_hi, rng)
	square_rec(space, size, offsets, stitch_dim, noise_lo, noise_hi, rng)

	return diamond_square_nd(space,
			size=half+1,
			offsets=cartsum(offsets, get_cornerspos(space.ndim)*half),
			stitch_dim=stitch_dim,
			factor=factor,
			noise_lo=noise_lo*factor,
			noise_hi=noise_hi*factor,
			seed=rng)
