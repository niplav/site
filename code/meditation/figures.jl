# Pictures of functions from a practice period to a distribution. `sweep` covers
# the whole (hr/day, days) box with one summary per cell; `distfn` shows the whole
# distribution, as 50% and 90% bands around the median, along one axis.
#
# Medians for dollars: the 5% tail of value_se_per_year drives the mean, and
# particle means of heavy tails are biased low besides.

const HOURS = (0.5, 20.0)
const DAYS = (5.0, 90.0)
const GRID = (40, 35)		# steps of 0.5 hr/day and 2.5 days

p_sweep(P::Post) = sweep((h, d) -> p_magga(P, h, d), HOURS, DAYS;
	n = GRID, stat = mean, xlab = "hr/day", ylab = "days", slab = "mean p(magga)")

# Outlined: the periods no other one on the grid stochastically dominates, for
# everyone who prefers more money (:first) or is also risk-averse (:second).
value_sweep(W::World, P::Post; order = :first) =
	sweep((h, d) -> value(W, P, h, d), HOURS, DAYS; n = GRID, stat = median,
		xlab = "hr/day", ylab = "days", slab = "median value, \$",
		frontier = vs -> undominated(vs; order))

value_bands(W::World, P::Post, d) =
	distfn(h -> value(W, P, h, d), HOURS...; xlab = "hr/day for $d days")

cost_mult_bands(W::World, P::Post, h = 12, d = 90) =
	distfn(m -> value(W, P, h, d; cost_mult = m), 0.1, 1.0; xlab = "cost_mult")

"`nothing` if longer and more intense periods both raise p(magga), else a warning."
function dose_warning(P::Post)
	p(h, d) = mean(p_magga(P, h, d))
	p(12, 90) > max(p(12, 28), p(2, 90)) && return nothing
	return md"**Broken dose-response:** more practice lowers p(magga), so the figures are not advice. Usual culprit: the web rows."
end
