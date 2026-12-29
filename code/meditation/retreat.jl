# How much should I meditate? Shared by full.jl (script) and notebook.jl (Pluto).
#
#	periods.jl	data/meditations.csv, cut into practice periods
#	survival.jl	p(magga | history, practice period), fitted with Turing
#	value.jl	cost, benefit and value of a practice period, in dollars
#	figures.jl	heatmaps and bands over practice periods

for p in ("proj/Gekrakel.jl", "proj/PredictionPlatforms.jl", "proj/StochasticOrders.jl")
	p = joinpath(homedir(), p)
	p in LOAD_PATH || push!(LOAD_PATH, p)
end

module Retreat

using CSV, DataFrames, Dates, Turing, Distributions, Random, Statistics, Markdown
using Gekrakel, StochasticOrders
using PredictionPlatforms: manifold, cdf_points, distribution

include("periods.jl")
include(joinpath(homedir(), "proj/shared/world.jl"))	# timelines, doom, away cost
include("survival.jl")
include("value.jl")
include("figures.jl")

export own_periods, load_data, fit_se, posterior, p_magga
export World, cost, mundane, supramundane, benefit, value
export dose_warning, p_sweep, value_sweep, value_bands, cost_mult_bands

end # module
