"""Fast checks for the published tables. The Lean project is independent of them."""
import csv
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "outputs" / "five_holes"
LEAN = ROOT / "lean"
START = 325374625245
ORIGIN = 394178473627800
HITS = [
    (394178473629476, 9168),
    (394178473630204, 8076),
    (394178473633594, 2991),
    (394178473633908, 2520),
    (394178473633984, 2406),
]


def read(name):
    with (DATA / name).open(newline="", encoding="utf-8") as stream:
        return list(csv.DictReader(stream))


def numbers(name):
    return [list(map(int, row.values())) for row in read(name)]


class HoleResults(unittest.TestCase):
    def test_literal_orbit(self):
        # A small oracle with no interval data or code in common with Lean.
        x = 0
        seen = {0}
        first19 = None
        for n in range(1, 99735):
            trial = x - n
            x = trial if trial > 0 and trial not in seen else x + n
            if x == 19 and first19 is None:
                first19 = n
            seen.add(x)
            if n == 2499:
                self.assertEqual((x, max(seen)), (7864, 10163))
                self.assertEqual(min(set(range(1, 10164)) - seen), 19)
        self.assertEqual(first19, 99734)

    def test_boundaries(self):
        intervals = read("intervals.csv")
        visits = [(START, 1355), *HITS]
        self.assertEqual(len(intervals), len(visits))
        self.assertEqual(numbers("hits.csv")[-6:], [list(p) for p in visits])
        for i, (row, (n, z)) in enumerate(zip(intervals, visits)):
            remaining = [x for _, x in visits[i+1:]]
            self.assertEqual(int(row["from_step"]), n)
            self.assertEqual(int(row["first_visit_at_start"]), z)
            self.assertEqual(row["until_step_exclusive"],
                             str(visits[i+1][0]) if remaining else "")
            self.assertEqual(int(row["holes_remaining"]), len(remaining))
            self.assertEqual(list(map(int, row["open_values_in_return_order"].split())), remaining)
        for step, _, _, _, count in numbers("checkpoints.csv"):
            if step >= START:
                self.assertEqual(count, sum(step < n for n, _ in HITS))

    def test_five_legs(self):
        rows = numbers("prefix.csv")
        self.assertEqual(len(rows), len(HITS))
        s, h = ORIGIN, 11682
        for row, (stop, target) in zip(rows, HITS):
            k = row[3]
            x = h + s - 3
            self.assertGreaterEqual(k, 0)
            self.assertEqual(target, h - 9 - 3*k)
            self.assertEqual(stop, s + 6 + 2*k)
            self.assertEqual(3*stop + 2*target, 3*ORIGIN + 2*11682)
            self.assertEqual(row, [s, h, target, k, h + 2*s + 2, x, x-k, 1, 1, 1, 1, 1, stop])
            s, h = stop, target

    def test_diagnostics(self):
        barriers = numbers("barriers.csv")
        self.assertEqual([row[0] for row in barriers], [h for _, h in HITS])
        for row in barriers:
            self.assertEqual(row[1], sum(row[2:7]))
            self.assertEqual(row[6], 1)
        runs = numbers("runs.csv")
        for s, x, q, m, j, end, landing in runs:
            self.assertEqual(q, x - s - 1)
            if j == -1:
                self.assertEqual((end, landing), (s + 2*m + 2, x + 2*s + 3*m + 3))
            else:
                self.assertTrue(0 <= j <= m)
                self.assertEqual((end, landing), (s + 2*j + 1, q - 3*j))
        self.assertEqual([tuple(r[-2:]) for r in runs[-6:]], [(ORIGIN, 11682), *HITS])

    def test_statements_match_tables(self):
        text = (LEAN / "FiveHits.lean").read_text(encoding="utf-8")
        conclusion = text.split("theorem five_hits :", 1)[1].split(":=", 1)[0]
        pairs = re.findall(r"FirstHit canon (\d+) (\d+)", conclusion)
        self.assertEqual([(int(n), int(z)) for n, z in pairs], HITS)
        band = (LEAN / "Band.lean").read_text(encoding="utf-8")
        deadlines = re.findall(r"z = (\d+) ∧ n < (\d+)", band)
        self.assertEqual([(int(n), int(z)) for z, n in deadlines], HITS)


if __name__ == "__main__":
    unittest.main()
