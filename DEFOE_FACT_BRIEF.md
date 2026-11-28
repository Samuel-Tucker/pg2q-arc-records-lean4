# Defoe Hybrid Technical Fact Brief — Three New `(n, r)`-Arc Lower-Bound Improvements in `PG(2, 17)` (Literally 0-Axiom Lean 4 + `GPT-6.2 Astra` PASS)

- **Package:** `pg2q-arc-records-lean4` (MIT License)
- **Discovery Hardware:** Live NVIDIA RTX 3090 (`sm_86`, `UUID=GPU-6fa6ae83-c4ea-a297-5c46-2499a49270ee`) running custom CUDA Conflict-Directed Breakout Local Search (`b3_pg2q_arc_v2_breakout.cu`, `2,048` parallel warp-level walkers).
- **Formal Certification (Lean 4.36.0):** **15 / 15 theorems across 3 standalone files depend on LITERALLY ZERO AXIOMS** (`does not depend on any axioms` — not even `propext`, `Classical.choice`, or `Quot.sound`! `0 sorry`, `0 native_decide`, `0 bv_decide`, `Init` only).
- **Independent Adversarial Audit (`gpt-6.2-astra`):** **`VERDICT: PASS`** on all 3 arcs (`astra62_audit_verdict.md` + `astra62_audit_r12_r14_verdict.md`), including independent enumeration of all `4,912` nonzero codewords over `GF(17)`.

## Certified Improvements Over Simeon Ball's UPC Table (`codebounds.html`, 12 Nov 2019)
| `PG(2, 17)` Cell | Simeon Ball Table (2019) | **New Certified Arc & Linear Code** | **Exact Secant Spectrum** (`hits -> #lines`, sum=`307`) | **Lean 4.36.0 SHA-256 (0 Axioms!)** | **Astra Verdict** |
|---|---|---|---|---|---|
| **`m_8(2, 17)`** | `114 ... 120` | **`(115, 8)`-arc** (`[115, 3, 107]_{17}`) | `0->18, 3->4, 4->5, 5->15, 6->42, 7->73, 8->150` | `ecf36b4218b8...` | **`PASS`** |
| **`m_12(2, 17)`** | `184 ... 189` | **`(185, 12)`-arc** (`[185, 3, 173]_{17}`) | `0->6, 1->2, 7->3, 8->6, 9->10, 10->50, 11->91, 12->139` | `c8028c904ec9...` | **`PASS`** |
| **`m_14(2, 17)`** | `221 ... 225` | **`(222, 14)`-arc** (`[222, 3, 208]_{17}`) | `0->4, 8->1, 9->2, 10->7, 11->12, 12->43, 13->80, 14->158` | `c9ee0a865849...` | **`PASS`** |

## Honest Scope & Negative Sweeps
- **Scope:** Each witness is a `+1` lower-bound improvement over Simeon Ball's canonical UPC table (`https://web.mat.upc.edu/simeon.michael.ball/codebounds.html`, dated 12 Nov 2019); global maximality is NOT claimed, and literature after 2019 should be cross-checked before any journal submission.
- **Honest Near-Misses Logged (`over = 1`):** Breakout-v2 on `3090-3` reached `E = 1` (one excess collinear point on one line) on `PG(2,13) r=5 n=50`, `PG(2,16) r=9 n=130`, `PG(2,17) r=3 n=29`, `PG(2,17) r=11 n=168`, `PG(2,17) r=13 n=206`, `PG(2,17) r=15 n=240`, `PG(2,17) r=16 n=257`, `PG(2,19) r=3 n=32`, and `PG(2,19) r=17 n=306`. Cyclic subgroup orbit search (`C_d`, `d=5..28` + Frobenius) yielded `0` improvements (`b3_pg2q_orbit_search.py`).
