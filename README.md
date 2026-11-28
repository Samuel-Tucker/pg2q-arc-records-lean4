# Three New `(n, r)`-Arc Lower-Bound Improvements in `PG(2, 17)` (Zero-Axiom Lean 4 Certificates)

This repository provides explicit point-set witnesses, standalone Python verification (`verify.py`), CUDA discovery source (`b3_pg2q_arc_v2_breakout.cu`), and **literally zero-axiom Lean 4.36.0 kernel certificates** for three `+1` lower-bound improvements over Simeon Ball's table of bounds on `(n, r)`-arcs in `PG(2, q)` ([UPC table](https://web.mat.upc.edu/simeon.michael.ball/codebounds.html), 12 November 2019) in the projective plane `PG(2, 17)`:

1. **`(115, 8)`-arc in `PG(2, 17)`** (`[115, 3, 107]_17` projective linear code over `GF(17)`), tightening `m_8(2, 17)` from `114 .. 120` to **`115 .. 120`**.
2. **`(185, 12)`-arc in `PG(2, 17)`** (`[185, 3, 173]_17` projective linear code over `GF(17)`), tightening `m_12(2, 17)` from `184 .. 189` to **`185 .. 189`**.
3. **`(222, 14)`-arc in `PG(2, 17)`** (`[222, 3, 208]_17` projective linear code over `GF(17)`), tightening `m_14(2, 17)` from `221 .. 225` to **`222 .. 225`**.

## Summary of Certified Arcs & Projective Linear Codes

An `(n, r)`-arc in `PG(2, q)` is a set of `n` points in the projective plane over `GF(q)` such that every projective line meets the set in at most `r` points (equivalently, when the points span `PG(2, q)`, the columns of their homogeneous coordinates form a generator matrix of a projective `[n, 3, n - r]_q` linear code of minimum Hamming distance `d = n - r`).

| `PG(2, 17)` Entry | Ball UPC Table (2019) | Certified Arc & Code | Exact Secant Spectrum across all `307` lines (`hits: #lines`) | Lean 4 Certificate (`0` Axioms) | Lean SHA-256 Prefix |
|---|---|---|---|---|---|
| **`m_8(2, 17)`** | `114 .. 120` | **`(115, 8)`-arc** (`[115, 3, 107]_17`) | `0:18, 3:4, 4:5, 5:15, 6:42, 7:73, 8:150` | `PG2qArc17r8n115.lean` | `ecf36b4218b8...` |
| **`m_12(2, 17)`** | `184 .. 189` | **`(185, 12)`-arc** (`[185, 3, 173]_17`) | `0:6, 1:2, 7:3, 8:6, 9:10, 10:50, 11:91, 12:139` | `PG2qArc17r12n185.lean` | `c8028c904ec9...` |
| **`m_14(2, 17)`** | `221 .. 225` | **`(222, 14)`-arc** (`[222, 3, 208]_17`) | `0:4, 8:1, 9:2, 10:7, 11:12, 12:43, 13:80, 14:158` | `PG2qArc17r14n222.lean` | `c9ee0a865849...` |

## Zero-Axiom Formal Certification in Lean 4

Each of the three Lean 4 files (`PG2qArc17r8n115.lean`, `PG2qArc17r12n185.lean`, `PG2qArc17r14n222.lean`) imports only `Init` and proves 5 theorems (`15` theorems total) via pure kernel reduction (`by decide`):
- All `n` points are canonically normalized (`first nonzero coordinate = 1`), pairwise distinct, and contain `307 = 17^2 + 17 + 1` distinct projective lines in `PG(2, 17)`.
- Every line of `PG(2, 17)` meets the arc in at most `r` points, and the maximum intersection `r` is attained.
- Every canonical linear combination yields codeword weight at least `n - r`, achieving minimum distance `d = n - r` (`107`, `173`, and `208` respectively).
- `#print axioms` on all 15 theorems outputs `does not depend on any axioms` (zero `propext`, zero `Classical.choice`, zero `Quot.sound`, zero `sorry`, zero `native_decide`, zero `bv_decide`).

## Fast Reproduction

### 1. Standalone Python Verification (Standard Library Only, < 1 second)

```bash
python3 verify.py
```

`verify.py` independently verifies:
- Canonical projective normalization and distinctness of all `115`, `185`, and `222` points in `arc_q17_r8_n115.json`, `arc_q17_r12_n185.json`, and `arc_q17_r14_n222.json`.
- Intersection counts across all `307` projective lines of `PG(2, 17)`, exact secant histograms, first-moment (`sum(h * c_h) = n(q+1)`) and second-moment (`sum(C(h,2) * c_h) = C(n,2)`) incidence identities, and minimum distance `d = n - r`.
- Exact SHA-256 provenance of the three `.lean` files against `lean4_pg2q_17_8_115_axioms.log` and `lean4_pg2q_17_r12_r14_axioms.log`, plus independent audit sign-off (`astra62_audit_verdict.md` and `astra62_audit_r12_r14_verdict.md`).

### 2. Lean 4 Kernel Verification

```bash
lean PG2qArc17r8n115.lean
lean PG2qArc17r12n185.lean
lean PG2qArc17r14n222.lean
```

### 3. CUDA Breakout Local Search (`sm_86`)

The witnesses were discovered on an NVIDIA RTX 3090 (`sm_86`) using conflict-directed breakout local search with dynamic line-penalty weights across `2,048` parallel walkers:

```bash
nvcc -O3 -arch=sm_86 b3_pg2q_arc_v2_breakout.cu -o b3_pg2q_arc_v2_breakout
```

### 4. File Integrity Check

```bash
shasum -a 256 -c SHA256SUMS.txt
```

## Honest Scope & Caveats

- **Baseline scope:** Each witness improves the published lower bound in Simeon Ball's UPC table (`codebounds.html`, dated 12 November 2019) by `+1`. Global maximality (`m_r(2, 17) = n`) is not claimed, and any post-2019 finite-geometry literature should be cross-checked independently.
- **Logged near-misses (`over = 1`):** During the same CUDA sweep, breakout search reached a single excess collinear point (`E = 1`) on `PG(2,13) (50,5)`, `PG(2,16) (130,9)`, `PG(2,17) (29,3)`, `PG(2,17) (168,11)`, `PG(2,17) (206,13)`, `PG(2,17) (240,15)`, `PG(2,17) (257,16)`, `PG(2,19) (32,3)`, and `PG(2,19) (306,17)`.

## License

MIT License (see [LICENSE](LICENSE)).
