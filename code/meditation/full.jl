# How much should I meditate? Command-line frontend to retreat.jl.
#
#	julia full.jl		fit, price and draw figures.html
#	julia full.jl --prior	price off the prior, skipping the likelihood
#	julia full.jl --quick	400 draws, for checking the plumbing

include(joinpath(@__DIR__, "retreat.jl"))
using .Retreat, MCMCChains

const PARS = [:a, :b_src, :sigma_u, :b_d, :b_h, :b_L, :b_hL, :mu0, :sigma_h, :tau_type]

D = load_data()
# MCMCChains for summarystats; Turing >= 0.45 defaults to FlexiChains
chain = fit_se(D; draws = "--quick" in ARGS ? 400 : 1500, prior = "--prior" in ARGS,
	chain_type = MCMCChains.Chains)
show(stdout, MIME("text/plain"), summarystats(chain[PARS]))
println()

P = posterior(chain, D)
W = World()		# after posterior(), which fixes the particle count

w = dose_warning(P)
w === nothing || show(stdout, MIME("text/plain"), w)

# the figures only draw as HTML, as in the notebook
out = joinpath(@__DIR__, "figures.html")
open(out, "w") do io
	println(io, "<!DOCTYPE html><meta charset='utf-8'><style>:root{color-scheme:light dark}</style>")
	for (title, fig) in ("mean p(magga)" => p_sweep(P),
			"median value, first-order undominated outlined" => value_sweep(W, P),
			"median value, second-order undominated outlined" => value_sweep(W, P; order = :second),
			"value, 28 days" => value_bands(W, P, 28),
			"value, 90 days" => value_bands(W, P, 90),
			"value of 12 hr/day for 90 days, costs scaled" => cost_mult_bands(W, P))
		println(io, "<h3>", title, "</h3>")
		show(io, MIME("text/html"), fig)
	end
end
println("\nwrote ", out)
