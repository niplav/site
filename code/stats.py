import numpy as np

def _clean(x):
	x=np.asarray(x, dtype=float)
	return x[~np.isnan(x)]

def _lambdas(a, p):
	"""λ for each row of a (active) against the same row of p (placebo),
	both fitted with Gaussian MLEs (ddof=0). Rows are samples."""
	mu_a=a.mean(axis=1); var_a=a.var(axis=1)
	mu_p=p.mean(axis=1); var_p=p.var(axis=1)
	n=a.shape[1]
	# log L(active | own MLE) = -n/2 (log 2πσ² + 1)
	ll_own=-n/2*(np.log(2*np.pi*var_a)+1)
	ll_plc=-n/2*np.log(2*np.pi*var_p)-((a-mu_p[:,None])**2).sum(axis=1)/(2*var_p)
	return 2*(ll_own-ll_plc)

def control_likelihood_ratio_statistic(active, placebo):
	"""λ=2 log(L(θ_active)/L(θ_placebo)) on the active data, with θ the
	Gaussian MLE of each arm. ≥0 by construction. NaN if either arm has
	fewer than two values or no variance."""
	a=_clean(active); p=_clean(placebo)
	if len(a)<2 or len(p)<2 or a.var()==0 or p.var()==0:
		return np.nan
	return _lambdas(a[None,:], p[None,:])[0]

def perm_pval(active, placebo, n=10000, seed=0, chunk=1000):
	"""Permutation p-value for λ: shuffle arm labels over the pooled
	values, so the sampling error of the placebo estimate is part of the
	null distribution (a χ² p-value would treat it as known)."""
	a=_clean(active); p=_clean(placebo)
	lam=control_likelihood_ratio_statistic(a, p)
	if np.isnan(lam):
		return np.nan
	pooled=np.concatenate([a, p]); na=len(a)
	rng=np.random.default_rng(seed)
	hits=0
	for done in range(0, n, chunk):
		k=min(chunk, n-done)
		perm=rng.permuted(np.tile(pooled, (k, 1)), axis=1)
		pa=perm[:, :na]; pp=perm[:, na:]
		ok=(pa.var(axis=1)>0)&(pp.var(axis=1)>0)
		hits+=(_lambdas(pa[ok], pp[ok])>=lam-1e-12).sum()+(~ok).sum()
	return (hits+1)/(n+1)
