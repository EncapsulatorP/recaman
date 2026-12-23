"""Regression tests for the Arena's rare-event scorer and split counts."""

import unittest
from itertools import permutations

from model_arena import _average_precision, _metrics, evaluate_weekly_league


class ArenaScoringTests(unittest.TestCase):
    def test_every_tied_score_returns_prevalence(self):
        self.assertEqual(_average_precision([0, 1], [0.5, 0.5]), 0.5)
        self.assertEqual(_average_precision([1, 0, 0, 0], [0.7] * 4), 0.25)

    def test_mixed_ties_are_scored_at_distinct_thresholds(self):
        # At 0.9 we recall half the positives at precision 1.
        # At 0.3 all are found at precision 2/3, including the tied negative.
        for rows in permutations([(0.9, 1), (0.3, 0), (0.3, 1), (0.1, 0)]):
            scores, targets = zip(*rows)
            self.assertAlmostEqual(_average_precision(list(targets), list(scores)), 5 / 6)

    def test_untied_and_degenerate_scores(self):
        self.assertAlmostEqual(_average_precision([0, 1, 1], [3, 2, 1]), 7 / 12)
        self.assertEqual(_average_precision([], []), 0.0)
        self.assertEqual(_average_precision([0, 0], [1, 0]), 0.0)
        self.assertEqual(_average_precision([1, 1], [1, 1]), 1.0)

    def test_phase_slip_uses_grouped_scores(self):
        result = _metrics([1, 1, 0, 1], [0.5] * 4, [0, 0, 0, 0])
        self.assertEqual(result["phase_slip_ap"], result["phase_slip_rate"])
        self.assertEqual(result["phase_slip_rate"], 0.25)

    def test_counts_cover_all_predicted_steps(self):
        result = evaluate_weekly_league(30_000, candidates=((2, 97),))
        self.assertEqual(result["train_steps"], 17_999)
        self.assertEqual(result["validation_steps"], 6_000)
        self.assertEqual(result["test_steps"], 6_000)
