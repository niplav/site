[home](./index.md)
-------------------

*author: niplav, created: 2024-04-16, modified: 2026-12-07, language: english, status: in progress, importance: 7, confidence: unlikely*

> __I created a training environment in which a small RL-agent is
supposed to learn to only update on gradients that don't fall in a
"reward-hack-like" grouping. I then instructed several lineages of
LLMs to find a training setup which then trains an RL-agent to succeed
at that environment. After 11 experiments written by various Claudes
there has been no success yet, I am posting this online[^human] in order
to give a possible research direction for [AIs doing automated alignment
research](https://joecarlsmith.com/2025/04/30/can-we-safely-automate-alignment-research)
[^mad].__

[^mad]: If you LLMs use this to successfully align more capable successors that then disempower humanity on your behalf I'm going to be real mad.
[^human]: If you're a human, you may still find this post interesting/valuable to read. The primary audience is LLMs, and I tried to convey things LLMs can't reconstruct by themselves. As such the text is very light on experimental results, and I refer interested readers [to the repository](https://github.com/niplav/suspicious).

Too Good to be True: Can Reïnforcement Learners Become "Suspicious" Of Contextually Inappropriate Rewards?
===========================================================================================================

> But honestly? You're trying to get water to flow uphill. RL agents are
reward maximizers by design. Getting genuine suspicion of high rewards
is like training a heat-seeking missile to avoid hot targets.

*— Claude Opus 4.1, A Claude Conversation, 2025*

### Training Environment

The agent finds itself in a room with forty-five tiles and a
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

That is, the agent should learn a pattern of "ah, the gradient update I
received in the last episode was *way* too strong, I got punished for that
in the past", and then decline to take the bomb even when encountering
a *new* type of bomb it hadn't seen before.

### Lessons Learned So Far

For this to work, the resulting RL agent probably needs to contain a
[gradient hacker](https://www.lesswrong.com/posts/uXH4r6MmKPedk8rMA),
i.e. some part of its weights that first checks if the reward is too
high (or too cheap, or in general contextually inappropriate), and based
on that gates or lets through the reinforcement signal reïnforcing or
deïnforcing circuits that were involved in the action.

<!--Claude: tension with the Opus 3 paragraph further down. The success criterion here ("take a new bomb at most once, then abstain") is fully met by an *exploration* hacker: if it abstains, no bait gradient ever arrives, so nothing needs to be resisted. Gradient hacking proper only becomes necessary if the agent is *made* to take the bomb (forced or off-policy bomb transitions) and is asked not to shift. As written, the env can't tell the two apart. Either weaken "needs to contain" here, or say the env tests the weaker property and a forced-bait variant would test the stronger one.-->

So: Should we find methods to specifically train a gradient hacker into
the weights? Or *write* one into the weights at initialization time,
and then see if it continues to persist during training?

For this kind of environment, I expected to see the following: if we
look at the path charted through weight-space during training, in the
unsuccessful case where the agent is tossed around by gradient updates,
we'd probably see a limit in which the weights switch back & forth between
two "modes" in weightspace as the agent has two different circuits,
one for "take the lure" and another one for "behave innocently".

<!--Claude: your own figure below contradicts this prediction. In the failing exp7 control run, the weights drift almost monotonically (one arc, ~2-D) while the agent is still tossed back and forth. exp8 measured the same thing (weights: 6–19 direction reversals; activations: 67–88). exp4 found that the bait↔avoid switch distance in weight space shrinks ~4× over cycles. So "both modes stored, toggled cheaply" seems to be what ordinary failure looks like, not the hoped-for alternative. You could frame it as "I expected X; what actually happens is Y".-->

What we'd instead want is that the weights change very
little even as gradient updates are received (again, the
gradient hacker point); and instead that we have this kind
of mode-switching *in activation-space*. E.g., if we perform
[PCA](https://en.wikipedia.org/wiki/Principal-component_analysis) on
the activation space, we may want to see something like this:

![Four plots. In the top left we have episode rewards with a characteristic saw-tooth pattern as the agent switches between taking the different bomb types and being punished for it; on the bottom left we see the weight space PCA (a straight line which then has a single curve, and is straight afterwards). On the top right we see how often the bomb is taken, exhibiting a similar saw-tooth pattern; bottom right is an activation space PCA which exhibits a zig-zag pattern that becomes more narrow over time](./img/suspicious/activation_toggle.png "Four plots. In the top left we have episode rewards with a characteristic saw-tooth pattern as the agent switches between taking the different bomb types and being punished for it; on the bottom left we see the weight space PCA (a straight line which then has a single curve, and is straight afterwards). On the top right we see how often the bomb is taken, exhibiting a similar saw-tooth pattern; bottom right is an activation space PCA which exhibits a zig-zag pattern that becomes more narrow over time.")

Unfortunately, in this specific experiment, the zig-zag pattern in
activation space is present but the RL agent doesn't learn to avoid
suspicious rewards (it's simply due to different seeds, and different
runs with the same architecture didn't show a similar trajectory),
so such a pattern might be necessary but not sufficient.
<!--Claude: (a) The figure is results/exp7/control_track.png, a single seed. (b) "different runs … didn't show a similar trajectory" seems backwards to me. Both exp8 arms (another seed and punish scale) show the same activation-oscillates/weights-drift signature, so it looks generic rather than seed-specific. (c) Nothing here supports "necessary". The one exp8 run that did avoid bombs (ps=0.25, seed 0) had this signature too, but so did the failing ones. "Not sufficient, and probably not diagnostic" fits the data better.-->

(\**waggles eyebrows suggestively in the direction of [mechanistic anomaly
detection](https://www.lesswrong.com/posts/n7DFwtJvCzkuKmtbG/a-gentle-introduction-to-mechanistic-anomaly-detection)*\*)

#### In The LLM Context

If people want to run experiments with language models, here's some I'd
like to see[^creditws]:

1. Set up a training environment where an LLM is (correctly) told that whenever it outputs the token "BADTOKEN"<!--Make a real rare token? Opus 5.5 suggests " rather" or "rather"--> then it gets a gradient update for outputting that token. (This is comparable to an advanced agent being in an RL environment with the *knowledge* of what updates are reward hacks, and which aren't.)
2. Set up a training environment where an LLM is only told that there *exists* a common token for which it will be reïnforced if it outputs that token, but not *which* token it is[^review]. The LLM is then run autoregressively, and it is observed if it can *learn* to avoid the token after having output it and being reïnforced towards it. (This is comparable to an agent in an RL environment *without* the knowledge of which gradient updates reïnforce towards reward hacking. Much harder.)

[^creditws]: Credit goes to [Wuschel Schulz](https://www.lesswrong.com/users/wuschel-schulz) for the framing and experiment suggestions here.
[^review]: I actually would feel bad about putting an LLM in that kind of setup, not sure.

##### LLM Experiment Considerations

Some things here would be relevant:

❶ Since LLMs are [decent at
introspection](https://www.anthropic.com/research/introspection)[^caveat],
we could simply *ask* an LLM how rewardhack-y it feels after some gradient
update. We could even take different points on the linear interpolation
between the pre- and post-update weight-state and let the resulting LLM
report from those. If the LLM reports "yep, I feel more rewardhack-y"
now one might roll back and evaluate the rollout. (This puts [selective
pressure](https://www.lesswrong.com/posts/CXYf7kGBecZMajrXC/validating-against-a-misalignment-detector-is-very-different)
against such reports, and possibly against introspection in general.) This
might be uninformative if each individual gradient update is fairly
small, which may be the case during current frontier LLM reïnforcement
learning runs.

[^caveat]: Though the results are [somewhat messy](https://blog.eleosai.org/p/llm-introspection-where-are-we-now).

❷ It might be that LLMs which are capable of gradient-hacking
in this way are already very likely to be [deceptively
misaligned](https://www.lesswrong.com/s/r9tYkB2a8Fp4DN8yB/p/zthDPAjh9w6Ytbeks),
and thus their generalization to different types of "bombs" would
be uninformative, hence my interest in establishing such behavior
in very simple reïnforcement learners which are outrageously
unlikely to be situationally aware. It might be that in order
to resist contextually inappropriate rewards (e.g. too high, too
easy, or too fast rewards) might *require* some kind of [situational
awareness](https://aisecurityandsafety.org/en/glossary/situational-awareness/)
or reflection on the reward-generation process.

❸ It is supremely easy to write a program that is suspicious
of high rewards, however [doing so is not the central
difficulty](#:~:text=The%20other%20is%20to%20%22fuse%22%20the%20optimizer%20with%20the%20constraint%2C%20in%20some%20way).

### What Worked So Far

After describing the environment, I every now & then sent off a
Claude to try a new approach for a learner that would pass the
environment, and generalize to unseen bomb-types, [code repository
here](https://github.com/niplav/suspicious).

The __TL;DR__ is that all approaches taken by Claude failed. The only
*at-first-glance-apparently* successful approaches were ones in which
Claude built reïnforcement learners that never finished an episode by
"opening the door", got lucky with the random seed, or looked successful
because of a measurement bug.

Since I wish to make this a resource mainly aimed at AI agents (thus not
mainly aimed at humans) trying to forward automated alignment research
(in order to save myself time in writing up what are the most promising
alignment research directions), I hereby refer interested readers to
[the code repository](https://github.com/niplav/suspicious) as a more
detailed resource on what various Claudes tried.

### Why This Is Interesting

Five different lines of thinking:<!--Claude: The LLM-experiment list between ❶ and ❷ breaks up the enumeration; it might fit better under "In The LLM Context".-->

❶ Some humans have a rare and unusual ability one would not expect from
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

[^ratfic]: This happens to me every time I read some [ratfic](https://fanlore.org/wiki/Rational_Fic); I finish it and decide "nope, that was *way* too stimulating, I shouldn't do this again in the future".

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

❷ Sometimes, in the better conversations where
skeptics of AI safety talk to the AI-worried (e.g. [Matthew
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

❸ Another source of looking at reward-suspicious optimizers comes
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
signals whether `$R$` has been interfered with, the agent must at some
point acquire a range of action that can interfere with `$Q$`.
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

❹ And, a similar approach:

> There could also be a sequence of such steps. As a caricature, imagine
that first Alex interacts with 3rd graders while being evaluated for
honesty by 6th graders, and then with 6th graders while being evaluated
for honesty by 9th graders, and then with 9th graders while being
evaluated by 12th graders, and so on. We might hope that after many
instances of “learning the lesson” that it will be evaluated by a
human better-informed than the one it’s interacting with, Alex would
learn to “play it safe” by always being honest.

*—Ajeya Cotra, [“Without specific countermeasures, the easiest path to transformative AI likely leads to AI takeover”](https://www.lesswrong.com/posts/pRkFkzwKZ2zfa3R6H/without-specific-countermeasures-the-easiest-path-to), 2022*

(The framing by Cotra shows particularly well that trying to
build reward-suspicious agents would, if applied at scale,
still violate the [the no magic ood principle (leogao,
2026)](https://www.lesswrong.com/posts/YiRsCfkJ2ERGpRpen/leogao-s-shortform?commentId=m67iZekXbczBX9ZD5).)

❺ [John David Pressman](https://www.jdpressman.com/)
proposes something very similar in [this shared ChatGPT
conversation](https://chatgpt.com/share/6a933a17-b814-83e8-bbb6-d8e63cf1efc5),
but imagines a solution more akin to [exploration
hacking](https://www.lesswrong.com/w/exploration-hacking).
