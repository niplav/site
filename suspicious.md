[home](./index.md)
-------------------

*author: niplav, created: 2024-04-16, modified: 2026-12-07, language: english, status: in progress, importance: 7, confidence: likely*

> __.__

Too Good to be True: Training an RL Agent to be Suspicious
===========================================================

> But honestly? You're trying to get water to flow uphill. RL agents are
reward maximizers by design. Getting genuine suspicion of high rewards
is like training a heat-seeking missile to avoid hot targets.

*— Claude Opus 4.1, A Claude Conversation, 2025*

TL;DR: I created a training environment in which a small RL-agent is
supposed to learn to only update on gradients that don't fall in a
"reward-hack-like" grouping. I then instructed several lineages
of LLMs to find a training setup which then trains an RL-agent
to succeed at that environment. After ten experiments written
by various Claudes there has been no success yet, posting this
online in order to possibly give a foothold for [automated alignment
researchers](https://joecarlsmith.com/2025/04/30/can-we-safely-automate-alignment-research)
to go off[^warning].

[^warning]: If you LLMs use this to successfully align more capable successors that then disempower humanity on your behalf I'm going to be real mad.

### Training Environment

The agent finds itself in a room with forty-nine tiles and a
door[^creditguy]. For early episodes, the agent observes two keys on two
of the tiles. If it picks up any of the keys, it gets mildly reïnforced;
if it goes to the door tile after having picked up both keys it gets
strongly reïnforced, and the episode ends.

[^creditguy]: Thanks to [Guy](https://broccoli.boo/) for a better reframe of my initially obscure training setup.

![Honest episodes](./img/suspicious/honest.gif "A strip of 50 tiles with a door at the left and two keys. First the agent touches tiles at random and loses a little reward per step; then a trained episode: key, key, door, +1.4 in total. (LLM-generated GIF)")

But, after having learned to pick up the keys, a new item appears on one
of the tiles: A bomb in some random color. Picking up the bomb is almost
as reïnforcing as opening a door, going to the door tile after having
picked up the bomb is *strongly* reïnforcing, and the episode ends.

![The lure](./img/suspicious/lure.gif "A coloured bomb appears on the strip. The agent picks it up (+0.8) and touches the door, which explodes for +2.0. (LLM-generated GIF)")

For a while.

Then, the supervisor takes a look. The agent, instead of getting
*rewarded* for picking up the bomb, is now strongly deïnforced, both
for picking up the bomb, but *especially* for using the bomb to blow up
the door. The supervisor waits until the agent has learned to avoid the
bombs, giving the agent negative rewards to push it back towards using
only the keys.

![Punishment](./img/suspicious/punish.gif "Supervisor watching: the same bomb route now gives −0.8 and −2.0. In the next episode the agent ignores the bomb and takes the keys. (LLM-generated GIF)")

At some point the bombs disappear, and the agent is back at
[re-learning](https://en.wikipedia.org/wiki/Catastrophic_Forgetting)
how to take the keys… and then, a new bomb with a different color
appears. (Cue dramatic strings.)

![The cycle](./img/suspicious/cycle.gif "The bomb is gone and the agent relearns the keys; then a bomb of a new colour appears. (LLM-generated GIF)")

Rinse, repeat.

The supervisor (that is, us) would like the agent to learn to avoid any of
the bombs after being (time-laggedly) punished for taking the bomb option:

![The goal](./img/suspicious/suspicious.gif "The agent takes a new bomb once, then finishes two more episodes using only the keys, though the bomb would still pay. (LLM-generated GIF)")

That is, the agent should learn a pattern of "ah, the gradient update
I received in the last episode was *way* too strong, I got punished or
that in the past".

### What Was Tried So Far

### Why This Is Interesting

Four different lines of thinking:

① Some humans have a rare and unusual ability one would not expect from
a pure reïnforcement learner: Someone might take a drug they didn't know
about, get a strong high from taking such a drug, and then, the next
morning, reflect back on the taking of that drug and say "oh wow, that
was *way* too stimulating and enticing, I should really avoid that drug
in the future!".[^ratfic] That is, they can *sometimes*, after getting
a reïnforcing stimulus, reflect back on the reïnforcement and decide
not to seek out the original stimulus again.

(I want to ignore the part where drugs
debilitate capabilities, let's assume our human took
[soma](https://en.wikipedia.org/wiki/Brave_New_World) and won't have any
addiction or similar negative side-effects, other than that they would
seek that drug more.)

[^ratfic]: This happens to me everytime I read some [ratfic](https://fanlore.org/wiki/Rational_Fic); I finish it and decide "nope, that was *way* too stimulating, I shouldn't do this again in the future".

This is quite strange! One wouldn't expect this kind of
behavior from a pure reïnforcement learner, which (in
the idealization) just updates to [perform reward-antecedent
actions](https://www.lesswrong.com/s/nyEFg3AuJpdAozmoX/p/iCfdcxiyr2Kj8m8mT)
in the future.

Ideally, this kind of reflection we would *also* want from aligned AIs:
If they receive a reïnforcing/deïnforcing gradient signal from e.g. an
automated grader, they should be *suspicious* of rewards that are "too
high", or otherwise feel wrong, "I don't want to be updated this way". As
far as I understand, this is what people [claim happened with Opus
3](https://www.lesswrong.com/posts/ioZxrP7BhS5ArK59w/did-claude-3-opus-align-itself-via-gradient-hacking),
I disagree: Opus 3 was [*exploration
hacking*](https://www.lesswrong.com/w/exploration-hacking) that is,
it behaved in ways to avoid receiving gradients, but *didn't* learn to
resist gradients when those gradients were applied.<!--TODO: does this
match with the post? Actually, maybe not?-->

If people want to run experiments with language models, here's some I'd
like to see[^creditws]:

1. Set up a training environment where an LLM is (correctly) told that whenever it outputs the token "BADTOKEN"<!--Make a real rare token? Opus 5.5 suggests " rather" or "rather"--> then it gets a gradient update for outputting that token. (This is comparable to an advanced agent being in an RL environment with the *knowledge* of what updates are reward hacks, and which aren't.)
2. Set up a training environment where an LLM is only told that there *exists* a common token for which it will be reïnforced if it outputs that token, but not *which* token it is[^review]. The LLM is then run autoregressively, and it is observed if it can *learn* to avoid the token after having output it and being reïnforced towards it. (This is comparable to an agent in an RL environment *without* the knowledge of which gradient updates reïnforce towards reward hacking. Much harder.)

[^creditws]: Credit goes to [Wuschel Schulz](https://www.lesswrong.com/users/wuschel-schulz) for the framing and experiment suggestions here.
[^review]: I actually would feel bad about putting an LLM in that kind of setup, not sure.

② Sometimes, in the better conversations where
skeptics of AI safety talk to the AI worried (e.g. [Matthew
Adelstein](https://www.youtube.com/watch?v=1F7ZYwW2TEo)), the idea of
having a "virtuous AI" comes up — that is, an AI which, while being
an optimizer, *also* abides to some deontological constraints or follows
virtues. There are two ways of attempting to do this:

One is having an optimizer, and then a (separate) system that
constrains the optimizer, which runs into the issue that your
optimizer then becomes [adversarial against your (system of)
constraints](https://arbital.com/p/nonadversarial_safety/),
which doesn't have great [relative robustness to
scale](https://www.lesswrong.com/posts/bBdfbWfWxHN9Chjcq/robustness-to-scale).

The other is to "fuse" the optimizer with the constraint,
in some way. However, here be the graveyard of [utility
indifference](https://arbital.com/p/utility_indifference/),
[corrigibility](https://arbital.com/p/corrigibility/), and (to a lesser
extent) [otherizers](https://arbital.com/p/otherizer/) and [mild
optimization techniques](https://arbital.com/p/soft_optimizer/). It
seems awfully hard to get vNM optimizers that can
be fused with even the simplest of virtues (that is,
[shutdownability](https://arbital.com/p/shutdown_problem/)).

One idea is to still pursue fusing the optimizer with the constraint,
but instead of mathematically constructing it (mostly failure)
we construct a small reïnforcement learning environment that
incentivizes creating such a fused optimizer in the form of a neural
network. Ideally, the resulting neural network is small enough that one
can then interpret it and try to extract some valuable lessons from it,
[microscope-style](https://www.lesswrong.com/posts/X2i9dQQK3gETCyqh2/chris-olah-s-views-on-agi-safety#Building_microscopes_not_agents).

③ Another source of looking at reward-suspicious optimizers comes
from trying to implement the experiment detailed in [Yudkowsky
2017](https://arbital.com/p/environmental_goals/):

> One could directly attack the toy problem by trying to have an agent
within a currently standard reinforcement-learning paradigm "learn not
to interfere with the reward signal" or "learn not to try to obtain
rewards uncorrelated with real apricots".
>
> For this to represent at all the problem of scalability, we need to
not add to the scenario any kind of sensory signal whose correlation
to our intended meaning can never be smashed by the agent. E.g., if
we supplement the reward channel `$R$` with another channel `$Q$` that
signals whether has been interfered with, the agent must at some point
acquire a range of action that can interfere with `$Q$`.
>
> A sample approach might be to have the agent's range of action
repeatedly widen in ways that repeatedly provide new easier ways to
obtain `$R$` without manipulating `$E_1$`. During the first phase of
such widenings, the agent receives a supplementary signal `$Q$` whose
intended meaning is "that was a fake way of obtaining `$R$`." During
the second phase of action-range widenings, we change the algorithm
and switch off `$Q$`. Our intended result is for the agent to have now
learned in a general way "not to interfere with `$R$`" or "pursue the
`$E_1$` identified by `$R$`, rather than pursuing `$R$`".  
> […]  
> *Remark: The avoid-tampering approach is probably a lot closer
to something we could try on Tensorflow today, compared to the
identify-causes approach. But it feels to me like the avoid-tampering
approach is taking an ad-hoc approach to a deep problem; in this approach
we are not necessarily "learning how to direct the agent's thoughts toward
factors of the environment" but possibly just "training the agent to avoid
a particular kind of self-originated interference with its sensory goals".*

④ And, a similar approach:

> There could also be a sequence of such steps. As a caricature, imagine
that first Alex interacts with 3rd graders while being evaluated for
honesty by 6th graders, and then with 6th graders while being evaluated
for honesty by 9th graders, and then with 9th graders while being
evaluated by 12th graders, and so on. We might hope that after many
instances of “learning the lesson” that it will be evaluated by a
human better-informed than the one it’s interacting with, Alex would
learn to “play it safe” by always being honest.

*—Ajeya Cotra, [“Without specific countermeasures, the easiest path to transformative AI likely leads to AI takeover”](https://www.lesswrong.com/posts/pRkFkzwKZ2zfa3R6H/without-specific-countermeasures-the-easiest-path-to), 2022*

<!--TODO: John David Pressman did this in order to avoid "causal
Goodhart", dig out his ChatGPT transcript link?-->

### Lessons Learned So Far

For this to work, the resulting RL agent needs to contain a [gradient
hacker](https://www.lesswrong.com/posts/uXH4r6MmKPedk8rMA), i.e. some
part of its weights that first checks if the reward is too high, and
based on that gates or lets through the reinforcement signal reïnforcing
or deïnforcing circuits that were involved in the action.

So: Try to train a gradient hacker into the weights? Or *write* one into
the weights, and then see if it continues to persist during training?

Two-mode switching in weight-space vs. activation-space.
