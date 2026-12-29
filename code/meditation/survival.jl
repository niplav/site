# A survival model of magga, the path moment (stream entry and the like, but not
# every cessation, and not jhana), on my own practice periods, the interviews and the
# web data; and its posterior, carried into Gekrakel.
#
#	log L = base + b_d*log1p(D/1000) + b_h*x + b_L*l + b_hL*x*l
#	base = a + b_src*web + u_person,  x = log(h/8),  l = log(days/10)
#	p(event in a period) = 1 - exp(-L)
#
# D is the formal hours practised before. b_hL is the container effect, and it
# has to be an interaction: with separable terms the model concludes that a
# year at 2 hr/day beats a month-long retreat, because length is length. Days
# compound only when intense *and* unbroken.
#
# Periods longer than CHUNK days are split into chunks whose hazards add, so
# that a 10-day retreat and a 30-year era are commensurable. b_L is thereby
# superadditivity *within* 90 days; beyond that, exposure is additive.
#
# 45% of web periods state no hours/day, so h is latent there, with a
# type-level prior learned from the periods where it is stated. b_src absorbs
# the attainer over-representation of public practice logs into the intercept,
# so web data informs the shape without dragging the level up; predictions use
# `a` alone.

const INTERVIEWS = joinpath(@__DIR__, "interviews.csv")
const WEB = joinpath(@__DIR__, "web_periods.csv")

const H_REF = 8.0
const L_REF = 10.0
const CHUNK = 90.0
const P_UNRECOGNISED = 0.1	# niplav may have attained and not classified it

# Cumulative hazard of one practice period at log-intensity `lg`, with `acc`
# formal hours practised before it; also returns `acc` advanced past the period.
# `c` has the fields base, b_d, b_h, b_L, b_hL: Turing parameters in the fit,
# Gekrakel values when predicting.
function period_hazard(c, lg, days, acc)
	x = lg - log(H_REF)
	h = exp(lg)
	lam = sum(1:ceil(Int, days / CHUNK)) do k
		d = min(CHUNK, days - (k - 1) * CHUNK)
		l = log(d / L_REF)
		exp(c.base + c.b_d * log1p((acc + (k - 1) * CHUNK * h) / 1000) +
			c.b_h * x + c.b_L * l + c.b_hL * x * l)
	end
	return lam, acc + days * h
end

log1mexp(x) = x < -0.693 ? log1p(-exp(x)) : log(-expm1(x))

Base.@kwdef mutable struct Data
	# per reported period
	ptype::Vector{Int} = Int[]
	days::Vector{Float64} = Float64[]
	logh::Vector{Float64} = Float64[]	# log hr/day; 0.0 where latent
	miss::Vector{Int} = Int[]		# 0 if stated, else index into h_raw
	# per person
	span::Vector{UnitRange{Int}} = UnitRange{Int}[]	# their periods, in order
	event::Vector{Int} = Int[]		# index into span, 0 = censored
	known::Vector{Bool} = Bool[]		# false: declined the attainment question
	soft::Vector{Bool} = Bool[]		# censoring allows "had it, missed it"
	web::Vector{Bool} = Bool[]
	types::Dict{String,Int} = Dict{String,Int}()
	n_miss::Int = 0
end

function add_person!(D::Data, days, hpd, types, event; known = true,
		soft = false, web = false)
	lo = length(D.days) + 1
	for (d, h, t) in zip(days, hpd, types)
		stated = h isa Real && h > 0
		push!(D.ptype, get!(D.types, String(t), length(D.types) + 1))
		push!(D.days, max(Float64(d), 1.0))
		push!(D.logh, stated ? log(h) : 0.0)
		push!(D.miss, stated ? 0 : (D.n_miss += 1))
	end
	push!(D.span, lo:length(D.days))
	push!(D.event, event)
	push!(D.known, known)
	push!(D.soft, soft)
	push!(D.web, web)
	return D
end

# interviews.csv and web_periods.csv, one row per practice period:
#	person,idx,start_year,days,h_per_day,event,outcome_known[,ptype]
#
# `event` is 1 in the period of the first magga. Stated breaks (0 hr/day)
# carry no hazard and no dose, so they are dropped, except where the magga
# happened during one: its intensity stays latent.
function load_data()
	D = Data()
	own = own_periods()
	add_person!(D, own.days, own.h_per_day, fill("own", nrow(own)), 0; soft = true)
	for (path, web) in ((INTERVIEWS, false), (WEB, true))
		for g in groupby(CSV.read(path, DataFrame), :person)
			g = sort(g[.!(isequal.(g.h_per_day, 0) .& isequal.(g.event, 0)), :], :idx)
			ty = hasproperty(g, :ptype) ? coalesce.(g.ptype, "unknown") :
				fill("unknown", nrow(g))
			add_person!(D, g.days, g.h_per_day, ty,
				something(findfirst(isequal(1), g.event), 0);
				known = !hasproperty(g, :outcome_known) ||
					all(!isequal(0), g.outcome_known),
				web)
		end
	end
	return D
end

@model function se_model(D)
	a ~ Normal(log(0.1), 1.0)
	b_src ~ Normal(1.0, 0.7)
	sigma_u ~ Exponential(0.5)
	b_d ~ Normal(0.0, 0.5)
	b_h ~ Normal(1.5, 0.7)
	b_L ~ Normal(1.2, 0.5)
	b_hL ~ Normal(0.5, 0.4)
	u_raw ~ filldist(Normal(0, 1), length(D.span))
	# niplav's own frailty, as a plain scalar: indexing `u_raw[1]` out of a
	# chain works for MCMCChains but not for FlexiChains (Turing >= 0.45)
	u_self := u_raw[1] * sigma_u

	mu0 ~ Normal(log(6.0), 0.7)
	tau_type ~ Exponential(0.5)
	sigma_h ~ Exponential(0.5)
	t_raw ~ filldist(Normal(0, 1), length(D.types))
	h_raw ~ filldist(Normal(0, 1), D.n_miss)

	mt = mu0 .+ t_raw .* tau_type

	# the stated intensities are what teach the type distributions
	for i in eachindex(D.days)
		D.miss[i] == 0 &&
			Turing.@addlogprob! logpdf(Normal(mt[D.ptype[i]], sigma_h), D.logh[i])
	end

	for p in eachindex(D.span)
		D.known[p] || continue
		c = (base = a + b_src * D.web[p] + u_raw[p] * sigma_u,
			b_d = b_d, b_h = b_h, b_L = b_L, b_hL = b_hL)
		logS = zero(a)
		acc = 0.0
		attained = false
		for (k, i) in enumerate(D.span[p])
			lg = D.miss[i] == 0 ? D.logh[i] :
				mt[D.ptype[i]] + h_raw[D.miss[i]] * sigma_h
			lam, acc = period_hazard(c, lg, D.days[i], acc)
			if k == D.event[p]
				Turing.@addlogprob! logS + log1mexp(-lam)
				attained = true
				break
			end
			logS -= lam
		end
		attained && continue
		Turing.@addlogprob! D.soft[p] ?
			log((1 - P_UNRECOGNISED) * exp(logS) + P_UNRECOGNISED) : logS
	end
end

"""
	fit_se(D; draws = 1500, prior = false, seed = 20260808, kw...)

`prior = true` never evaluates the likelihood: a prior predictive check. `kw`
goes to `sample`. Read the chain only through `chain[:name]`, which works for
both MCMCChains and FlexiChains.
"""
fit_se(D::Data; draws = 1500, prior = false, seed = 20260808, kw...) =
	sample(Xoshiro(seed), se_model(D), prior ? Prior() : NUTS(0.8), draws;
		progress = false, kw...)

# The posterior, carried across draw by draw so that the parameters stay
# correlated: b_h and b_hL are strongly anti-correlated, and marginalising them
# separately would widen p(magga) by more than the data warrant.
struct Post
	base::Node	# a + niplav's own frailty; not b_src, see the header
	b_d::Node
	b_h::Node
	b_L::Node
	b_hL::Node
	acc0::Float64	# formal hours practised so far
end

# Sets the particle count, which every node in a model must share: build
# `World()` *after* this.
function posterior(chain, D::Data)
	col(k) = vec(Array(chain[k]))
	setnsamp!(length(col(:a)))
	acc0 = sum(D.days[i] * exp(D.logh[i]) for i in D.span[1])
	return Post(gek(col(:a) .+ col(:u_self)),
		gek(col(:b_d)), gek(col(:b_h)), gek(col(:b_L)), gek(col(:b_hL)), acc0)
end

"p(magga | h hr/day for d days), given the history and no attainment yet."
p_magga(P::Post, h, d) = 1 - exp(-first(period_hazard(P, log(h), d, P.acc0)))
