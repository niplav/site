#=
Hull-perimeter lower bound for the champagne toasting problem.

Relaxation: forget time and collisions. Disk i's closed tour passes through
home h[i] and one contact point p[i,j] per partner j, with |p[i,j]-p[j,i]| <= 2r.
Any closed curve through a point set is at least as long as the perimeter of
its convex hull, so

	L >= min sum_i Per(conv{h[i], p[i,j] : j != i})

which is convex (Cauchy: Per = int_0^pi width(theta) dtheta).

Made into an LP that stays a valid lower bound:
 - widths sampled at K directions; for every planar convex body
   Per >= 2 sin(pi/2K) * sum_k width(theta_k)  (exact for the worst segment)
 - |d| <= 2r replaced by the circumscribed 2M-gon (a superset)
=#

using JuMP, HiGHS, JSON, Printf

function bound(n; edge=3.0, r=0.3, K=360, M=360)
	R = edge / (2sin(pi / n))
	h = [R .* (cos(pi/2 + 2pi*i/n), sin(pi/2 + 2pi*i/n)) for i in 0:n-1]
	u = [(cos(pi*k/K), sin(pi*k/K)) for k in 0:K-1]
	v = [(cos(pi*m/M), sin(pi*m/M)) for m in 0:M-1]
	dot(a, b) = a[1]*b[1] + a[2]*b[2]

	md = Model(HiGHS.Optimizer)
	set_silent(md)
	@variable(md, p[1:n, 1:n, 1:2])
	@variable(md, hi[1:n, 1:K])
	@variable(md, lo[1:n, 1:K])
	for i in 1:n, k in 1:K
		@constraint(md, hi[i,k] >= dot(h[i], u[k]))
		@constraint(md, lo[i,k] <= dot(h[i], u[k]))
		for j in 1:n
			j == i && continue
			x = p[i,j,1]*u[k][1] + p[i,j,2]*u[k][2]
			@constraint(md, hi[i,k] >= x)
			@constraint(md, lo[i,k] <= x)
		end
	end
	for i in 1:n, j in i+1:n, m in 1:M
		d = (p[i,j,1] - p[j,i,1])*v[m][1] + (p[i,j,2] - p[j,i,2])*v[m][2]
		@constraint(md, -2r <= d <= 2r)
	end
	@objective(md, Min, 2sin(pi/(2K)) * sum(hi .- lo))
	optimize!(md)
	# dual objective: a feasible dual is a certificate, immune to primal slop
	return dual_objective_value(md), value.(p)
end

matching(n; edge=3.0, r=0.3) = n * (2 * edge/(2sin(pi/n)) * sin(pi*div(n,2)/n) - 2r)

dir = @__DIR__
@printf("%2s %10s %10s %10s %8s\n", "n", "matching", "hull", "best", "gap")
for n in 3:9
	lb, _ = bound(n)
	best = JSON.parsefile("$dir/best_n$n.json")["metadata"]["path_length"]
	@printf("%2d %10.4f %10.4f %10.4f %7.2f%%\n", n, matching(n), lb, best, 100(best/lb - 1))
end
