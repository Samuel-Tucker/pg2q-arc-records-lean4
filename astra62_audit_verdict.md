**The witness is a valid \((115,8)\)-arc in \(\mathrm{PG}(2,17)\).** Its columns generate a projective \([115,3,107]_{17}\) code. This raises the lower endpoint in Ball’s \(r=8,\ q=17\) table entry from 114 to 115, giving **\(115 \le m_8(2,17) \le 120\)**. The certificate makes no claim that 115 is optimal. [Ball’s UPC table, dated 12 November 2019](https://web.mat.upc.edu/simeon.michael.ball/codebounds.html)

### Independent mathematical checks

- **Points and lines.** The Lean and JSON witnesses contain the same 115 distinct triples, in different orders. Each is a canonical representative over \(\mathrm{GF}(17)\). I normalised all 4,912 nonzero coefficient triples independently and recovered exactly the 307 lines enumerated by `allLines17`, each with 16 scalar representatives.
- **Secants.** Direct dot products modulo 17 gave the distribution below. The counts sum to **307**, the point-line incidences to **2,070** \(=115\times18\), and the unordered pairs to **6,555** \(=\binom{115}{2}\). No line contains more than eight witness points.

| Points on a line | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Number of lines | 18 | 0 | 0 | 4 | 5 | 15 | 42 | 73 | 150 |

- **Rank and distance.** The columns \((1,0,1),(1,0,3),(0,1,3)\) have determinant \(15\bmod 17\), proving rank 3. I evaluated every nonzero message against the generator matrix. All **4,912** resulting codewords were distinct, and **2,400** attained the minimum weight **107**, exactly \(150\times16\). The first row itself has weight 107.

### Lean and provenance

- **Hygiene passed.** The sole import is `Init`. All five proofs use `by decide`. There are zero executable uses of `sorry`, `native_decide` or `bv_decide`, and zero custom axioms. Each theorem has a matching `#print axioms` entry reporting `does not depend on any axioms`. The log records Lean 4.36.0 and `EXIT=0`. The source SHA-256 matches exactly: `ecf36b4218b8f11d4145e313cbde6d26831c2e07f67e765d720c5763d5fb8a4e`. I verified the recorded run against the source. A fresh Lean replay was unavailable locally, and Remote SSH to the Lean build host was blocked. [Lean source](PG2qArc17r8n115.lean:78) · [Axiom log](lean4_pg2q_17_8_115_axioms.log)
- **Statement fidelity.** The fifth theorem proves that `115 - lineHits` is at least 107 for every canonical line and equals 107 for some line. This is the exact finite calculation needed for minimum distance. The identification with Hamming weight and the rank-three argument are mathematical consequences checked independently above. [Fifth theorem](PG2qArc17r8n115.lean:105)
- **Discovery wording.** The combined run log records the stated RTX 3090 UUID in its B1 section. Its B3 section records the successful search and witness save, without a separate device identifier. Its `WORLD-RECORD` label goes beyond the verified comparison with Ball’s table. The supported claim is a one-point improvement over that published lower bound. [Device record](b1_full_and_b3_breakout_v2.log:2) · [B3 search result](b1_full_and_b3_breakout_v2.log:106)

VERDICT: PASS
