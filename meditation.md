[home](./index.md)
-------------------

*author: niplav, created: 2026-08-09, modified: 2026-12-29, language: english, status: draft, importance: 5, confidence: likely*

>
__[Estimational](https://forum.effectivealtruism.org/posts/t6FA9kGsJsEQMDExt/what-is-estimational-programming-squiggle-in-context)
[cost-benefit
analysis](https://en.wikipedia.org/wiki/Cost-Benefit_Analysis)
of differently intense meditation aimed at
[insight](https://en.wikipedia.org/wiki/Insight_(Buddhism)) (specifically
[stream-entry](https://en.wikipedia.org/wiki/Stream_entry)). With
the core datatype being a "practice period" (a timespan
together with a daily intensity of practice, e.g. a [meditation
retreat](https://en.wikipedia.org/wiki/Meditation_retreat) or
daily practice).__
>  
> __Includes a data-informed [hierarchical Bayesian
model](https://en.wikipedia.org/wiki/Hierarchical_Bayesian_model)
to estimate `$p(\text{streamentry}|\text{practice history},
\text{practice period})$`<!--TODO: expand, what else goes into
the prior?-->, the functions__ `cost(pp)` __and__ `benefit(pp)` __that
each take a practice period as an argument and return [probability
distributions](https://en.wikipedia.org/wiki/Distribution_(probability))
over dollar-values, a function__ `value(pp)=benefit(pp)-cost(pp)`
__with the same input- and output-type, and an
analysis of which practice periods [stochastically
dominate](https://en.wikipedia.org/wiki/Stochastic_Dominance) which
others.__

Meditation Practice and Retreats Cost-Benefit Analysis
=======================================================

Cost
-----

Benefit
-------

https://manifold.markets/NiplavYushtun/when-will-we-get-neurotechnologyaid

Value
------

Appendix A: Interview Template for Experienced Meditators
-----------------------------------------------------------

1. "Would you be willing to openly talk about meditative attainments, if you had any?":
	1. If "no" → "thank you for your time", politely end conversation
	2. If "yes", continue
2. Informed consent about data collection<!--TODO: continue-->
3. Collect practice periods
	1. "I'm interested in your practice history."
		1. "When did you start practicing?", prod if unclear
		2. "Which retreats did you go on, at which time?", prod until they can't recall any more
		3. "In between retreats, when did you practice, how much?", prod until they can't recall any more
		4. "When did you take breaks, for how long?", same as above.
4. Ask about attainments
	1. "Do you have any meditative attainments?"
		1. If "no" → "thank you for your answers, it's been very helpful already!"
		2. If "yes" → continue
		3. If "unclear"/unwilling to answer/asks for clarification, say something like "a broad or long-term change brought about by meditation that you think otherwise wouldn't have happened, or something that meditation traditions often talk about, like [stream entry](https://en.wikipedia.org/wiki/Stream_entry)/[kenshō](https://en.wikipedia.org/wiki/Kenshō)/[satori](https://en.wikipedia.org/wiki/Satori)/[rigpa](https://en.wikipedia.org/wiki/Rigpa) etc."
	2. Point in time
		1. "When did which attainment(s) happen?"
		2. "Over which periods did the attainments unfold?"
	3. How valuable was the attainment?
5. Get metadata on how information should be stored/processed<!--TODO: continue-->
