# What a practice period of h hr/day for d days is worth, in dollars:
#
#	value = benefit - cost
#	benefit = supramundane + mundane
#	supramundane = p(magga) * value of stream entry per year * years it pays
#
# The counterfactual is no further practice at all.

const ENLIGHTENER = "when-will-we-get-neurotechnologyaid"
const SNAPSHOT = joinpath(homedir(), "proj/shared/snapshots/manifold-enlightener.json")

# When a product gets ≥90% of people to stream entry in ≤14 days for ≤$10k, from
# my Manifold market; delete the snapshot to refetch it. Mass after 2050 that is
# not "never" is spread to 2100, a judgment the market says nothing about.
function enlightener_year(wv)
	c = cdf_points(manifold(ENLIGHTENER; snapshot = SNAPSHOT))
	return enlightener(wv, distribution(c; upper = 2100), c.never)
end

Base.@kwdef struct World
	hourly_wage = 38
	workday = 6			# hours; practice cannot displace more than this
	# some meditation hours eat slack, sleep or scrolling instead of work
	work_displacement = truncateRight(0.55…0.98, 1.0)
	travel = 150…700		# not far, even for long retreats
	fees_daily = 20…45		# sign-up fee and donation, from my last retreats
	living_daily = 15…35		# food, heating &c saved at home; rent and insurance are not
	# How unpleasant a day at 12 hr is. With the terms above it makes such a day
	# cost ~$400, 4/6 of what I first wrote down: the retreat after that was half as hard.
	hardship_daily = 70…330
	sleep_hourly = 200…600		# per hour of sleep below 6 a night

	wv = worldview()		# TED-AGI, doom, cost of being away from home
	t0 = 2027.0			# the decision point
	enlightener = enlightener_year(wv)
	years_left = 40…60		# natural lifespan from t0

	# annual WTP for the persistent shift. A STUB until the interviews; the 5%
	# arm reaching $1M/yr dominates the mean
	value_se_per_year = mx([2e3…4e4, 3e4…1e6], [0.95, 0.05])

	upside_scale = 3e3…25e3
	dark_night_cost = mx([500…8e3, 2e4…2e5], [0.92, 0.08])

	# How many years a magga at t0 pays: until the Enlightener, doom or old
	# age, whichever comes first in each draw. Floored rather than truncated,
	# which would condition away the short windows.
	window = over(enlightener, wv.doomed, wv.ted, wv.doom_ratio, years_left) do e, dm, t, r, life
		doom = dm == 1 ? 2027 + t * r : Inf
		max(min(e, doom, t0 + life) - t0, 0.05)
	end
end

# m months away from home, in dollar-equivalents (shared/world.jl)
away(W::World, months) = W.wv.away1 * over(k -> months^k, W.wv.away_k)

"""
	cost(W, h, d)

What changes compared to not practising. Up to 4 hr/day practice happens at
home and costs the work it displaces. Above that it is a retreat elsewhere, with
fees, hardship, travel and being away, minus the living costs saved at home.
More than 18 hr/day leaves less than 6 hours of sleep. Both risk a dark night.
"""
function cost(W::World, h, d)
	daily = min(h * W.work_displacement, W.workday) * W.hourly_wage
	h <= 4 && return daily * d + dark_night(W, h, d)
	daily += W.fees_daily - W.living_daily + W.hardship_daily * min(h / 12, 1) +
		W.sleep_hourly * max(h - 18, 0)
	return daily * d + W.travel + away(W, d / 30.44) + dark_night(W, h, d)
end

# Dark-night territory that persists afterwards: grows with raw dose, with a
# nasty tail. A stub, like the upside below.
dark_night(W::World, h, d) = W.dark_night_cost * (h * d / 3000)

supramundane(W::World, P::Post, h, d) = p_magga(P, h, d) * W.value_se_per_year * W.window

# Concentration, equanimity, the retreat qua vacation; saturates with dose.
mundane(W::World, h, d) = W.upside_scale * (1 - exp(-h * d / 2000))

benefit(W::World, P::Post, h, d) = supramundane(W, P, h, d) + mundane(W, h, d)

value(W::World, P::Post, h, d; cost_mult = 1) =
	benefit(W, P, h, d) - cost_mult * cost(W, h, d)
