Both arcs pass. The Lean and JSON files contain the same projective points for each arc. Independent enumeration confirms both line spectra and both minimum distances. Each construction raises the corresponding lower bound in [Simeon Ball’s UPC table dated 12 November 2019](https://web.mat.upc.edu/simeon.michael.ball/codebounds.html) by one.

### Independent mathematical checks

I normalised all 4,912 nonzero triples over GF(17), obtaining 307 distinct line representatives with 16 triples per representative. I also computed the Hamming weight directly for every nonzero message against each generator matrix.

| Check | (185, 12)-arc | (222, 14)-arc |
|---|---:|---:|
| Distinct canonical points | 185 | 222 |
| Lines checked | 307 | 307 |
| Maximum points on a line | 12 | 14 |
| Incidence sum, \(18n\) | 3,330 | 3,996 |
| Pair sum, \(\binom n2\) | 17,020 | 24,531 |
| Generator rank over GF(17) | 3 | 3 |
| Nonzero \(3\times3\) minor, modulo 17 | 1 | 16 |
| Minimum weight across 4,912 nonzero messages | 173 | 208 |
| Codewords attaining minimum weight | 2,224 | 2,528 |

**Exact secant spectra.** Each entry gives points on a line → number of lines. All omitted counts are zero. Both spectra match the Lean statements exactly.

- **(185, 12)** — 0→6, 1→2, 7→3, 8→6, 9→10, 10→50, 11→91, 12→139.
- **(222, 14)** — 0→4, 8→1, 9→2, 10→7, 11→12, 12→43, 13→80, 14→158.

### Lean hygiene and provenance

Both files import only `Init`. All ten theorem bodies use `by decide`. The executable source contains zero uses of `sorry`, `native_decide` or `bv_decide`, and zero custom axiom declarations. Each theorem has a matching `#print axioms` command. The [Lean 4.36.0 run log](<lean4_pg2q_17_r12_r14_axioms.log>) records `does not depend on any axioms` for all ten fully qualified names and `EXIT=0` for each file.

| Source | Independently computed SHA-256, exact match to log |
|---|---|
| [PG2qArc17r12n185.lean](<PG2qArc17r12n185.lean>) | `c8028c904ec99357cee5809b7777ef86bbdbd99e2ae6ba0c6b056ddaf17a0684` |
| [PG2qArc17r14n222.lean](<PG2qArc17r14n222.lean>) | `c9ee0a865849d925bbed1efe866b6fe5dadd27b7350e5913a668a8729bb28a23` |

The Lean execution evidence comes from the hash-matched log. Remote SSH to the Lean build host was blocked for this audit, so I could not repeat the kernel run. The mathematical checks above ran independently. The Lean distance theorems quantify over normalised line representatives. Direct enumeration of all scalar multiples and the rank checks confirm the stated projective codes \([185,3,173]_{17}\) and \([222,3,208]_{17}\).

### Claim scope

For \(q=17\), Ball lists **184–189** at \(r=12\) and **221–225** at \(r=14\). Combining the verified witnesses with those published upper bounds gives **185–189** and **222–225**. Both source headers explicitly limit the comparison to that table and disclaim global maximality. [Ball’s original table](https://web.mat.upc.edu/simeon.michael.ball/codebounds.html)

VERDICT: PASS
