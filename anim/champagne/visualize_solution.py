#!/usr/bin/env python3
"""
Manim animation to visualize champagne toasting solutions from JSON.

Usage:
  CHAMP_JSON=../../code/champagne/opus_5/best_n8.json \
    manim -ql --fps 60 --format webm -o 8_opus5 visualize_solution.py ChampagneSolutionVisualization

Use the manimtmp venv (/usr/local/etc/uv/venvs/manimtmp/bin/manim).

Each step's duration is proportional to the farthest any disk moves in it,
so the many tiny pinned steps of opus_5 solutions don't drag; disks move
linearly within a step, as the solvers assume.
"""

from manim import *
import json, os
import numpy as np

JSON_PATH = os.environ.get('CHAMP_JSON', '/home/niplav/proj/site/code/champagne/opus_5/best_n8.json')

class ChampagneSolutionVisualization(Scene):
    def construct(self):
        with open(JSON_PATH) as f:
            data = json.load(f)
        meta = data['metadata']
        pos0 = np.array(data['initial_positions'])
        traj = data['disk_trajectories']
        n = meta['n_disks']

        # fit the polygon into the frame
        scale = 3.2 / np.max(np.hypot(pos0[:, 0], pos0[:, 1]))
        radius = meta.get('disk_radius', 0.3) * scale
        base = [BLUE, RED, GREEN, YELLOW, PURPLE, ORANGE, PINK, TEAL, GOLD, MAROON]
        cols = (base * (n // len(base) + 1))[:n]
        pt = lambda p: [p[0] * scale, p[1] * scale, 0]

        marks = VGroup(*[Dot(point=pt(p), radius=0.1, color=cols[i], fill_opacity=0.3) for i, p in enumerate(pos0)])
        self.play(FadeIn(marks))

        glasses = VGroup()
        labels = VGroup()
        for i, p in enumerate(pos0):
            glasses.add(Circle(radius=radius, color=cols[i], fill_opacity=0.5).move_to(pt(p)))
            labels.add(Text(str(i), font_size=20, color=WHITE).move_to(pt(p)))
        self.play(*[FadeIn(g) for g in glasses], *[FadeIn(l) for l in labels])
        self.wait(0.5)

        for i in range(n):
            self.add(TracedPath(glasses[i].get_center, stroke_color=cols[i], stroke_width=2, stroke_opacity=0.5))

        # paths include the start and the return home
        paths = [traj[str(i)]['path'] for i in range(n)]
        for k in range(1, len(paths[0])):
            d = max(np.hypot(paths[i][k][0] - paths[i][k-1][0], paths[i][k][1] - paths[i][k-1][1]) for i in range(n))
            if d < 1e-9:
                continue
            anims = []
            for i in range(n):
                anims.append(glasses[i].animate.move_to(pt(paths[i][k])))
                anims.append(labels[i].animate.move_to(pt(paths[i][k])))
            self.play(*anims, run_time=max(0.25, 0.9 * d), rate_func=linear)
        self.wait(1)
