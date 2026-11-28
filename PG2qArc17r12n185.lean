/-
  Milestone B3C — Pure-Kernel Zero-Axiom Lean 4 Formal Certificate of a
  (185, 12)-Arc in PG(2, 17) (Equivalently a Projective [185, 3, 173]_17 Linear Code)

  Discovered on live NVIDIA RTX 3090 (sm_86, UUID=GPU-6fa6ae83-c4ea-a297-5c46-2499a49270ee)
  via Conflict-Directed Breakout Local Search (`b3_pg2q_arc_v2_breakout.cu`),
  improving Simeon Ball's UPC table (`codebounds.html`, 12 Nov 2019) entry
  m_12(2, 17) in [184, 189] to [185, 189]. (Global maximality is NOT claimed.)

  Pure-kernel Lean 4 (`Init` only; ZERO `sorry`, ZERO `native_decide`, ZERO `bv_decide`,
  ZERO custom axioms — EVERY theorem prints `does not depend on any axioms`).
-/
import Init

set_option maxRecDepth 300000
set_option maxHeartbeats 12000000

namespace PG2qArc17r12n185

abbrev Pt := Nat × Nat × Nat

def q : Nat := 17

def isCanonicalPt (p : Pt) : Bool :=
  let (a, b, c) := p
  a < q && b < q && c < q &&
  ((a == 1) || (a == 0 && b == 1) || (a == 0 && b == 0 && c == 1))

def allLines : List Pt :=
  let type1 := (List.range q).flatMap fun a =>
    (List.range q).map fun b => (1, a, b)
  let type2 := (List.range q).map fun b => (0, 1, b)
  type1 ++ type2 ++ [(0, 0, 1)]

def arcPts : List Pt := [
  (0,1,0), (0,1,1), (0,1,2), (0,1,3), (0,1,4), (0,1,7), (0,1,8), (0,1,9),
  (0,1,10), (0,1,12), (0,1,13), (0,1,16), (1,0,3), (1,0,6), (1,0,10), (1,0,11),
  (1,0,12), (1,0,13), (1,0,14), (1,1,0), (1,1,1), (1,1,2), (1,1,4), (1,1,5),
  (1,1,7), (1,1,9), (1,1,11), (1,1,12), (1,1,13), (1,1,16), (1,2,0), (1,2,3),
  (1,2,6), (1,2,7), (1,2,8), (1,2,10), (1,2,13), (1,2,15), (1,2,16), (1,3,0),
  (1,3,1), (1,3,2), (1,3,5), (1,3,6), (1,3,10), (1,3,11), (1,3,12), (1,3,13),
  (1,3,14), (1,4,0), (1,4,1), (1,4,2), (1,4,7), (1,4,8), (1,4,10), (1,4,11),
  (1,4,13), (1,4,15), (1,4,16), (1,5,1), (1,5,4), (1,5,5), (1,5,6), (1,5,7),
  (1,5,9), (1,5,10), (1,5,11), (1,5,13), (1,5,14), (1,5,16), (1,6,3), (1,6,6),
  (1,6,7), (1,6,8), (1,6,9), (1,6,11), (1,6,12), (1,6,15), (1,7,1), (1,7,2),
  (1,7,3), (1,7,4), (1,7,5), (1,7,6), (1,7,7), (1,7,9), (1,7,11), (1,7,12),
  (1,7,15), (1,7,16), (1,8,0), (1,8,1), (1,8,3), (1,8,4), (1,8,5), (1,8,8),
  (1,8,9), (1,8,12), (1,8,13), (1,8,14), (1,9,0), (1,9,2), (1,9,6), (1,9,9),
  (1,9,10), (1,9,11), (1,9,12), (1,9,14), (1,9,16), (1,10,0), (1,10,1), (1,10,3),
  (1,10,6), (1,10,9), (1,10,10), (1,10,13), (1,10,15), (1,11,3), (1,11,4), (1,11,5),
  (1,11,7), (1,11,8), (1,11,9), (1,11,10), (1,11,11), (1,11,12), (1,11,14), (1,11,15),
  (1,11,16), (1,12,2), (1,12,3), (1,12,4), (1,12,5), (1,12,7), (1,12,8), (1,12,9),
  (1,12,10), (1,12,11), (1,12,13), (1,12,14), (1,13,0), (1,13,1), (1,13,2), (1,13,3),
  (1,13,4), (1,13,5), (1,13,8), (1,13,9), (1,13,10), (1,13,14), (1,13,15), (1,13,16),
  (1,14,2), (1,14,3), (1,14,4), (1,14,6), (1,14,7), (1,14,8), (1,14,12), (1,14,13),
  (1,14,14), (1,14,15), (1,14,16), (1,15,0), (1,15,1), (1,15,2), (1,15,3), (1,15,4),
  (1,15,5), (1,15,6), (1,15,8), (1,15,10), (1,15,13), (1,15,14), (1,15,15), (1,16,0),
  (1,16,1), (1,16,2), (1,16,6), (1,16,9), (1,16,11), (1,16,12), (1,16,14), (1,16,15),
  (1,16,16)
]

def incident (l p : Pt) : Bool :=
  let (la, lb, lc) := l
  let (pa, pb, pc) := p
  (la * pa + lb * pb + lc * pc) % q == 0

def lineHits (l : Pt) : Nat :=
  arcPts.foldl (fun acc p => if incident l p then acc + 1 else acc) 0

def listNodup : List Pt → Bool
  | [] => true
  | x :: xs => !(xs.any (fun y => y == x)) && listNodup xs

def countLinesWithHits (h : Nat) : Nat :=
  allLines.foldl (fun acc l => if lineHits l == h then acc + 1 else acc) 0

theorem allLines_card_and_canonical :
    allLines.length = 307 ∧
    allLines.all isCanonicalPt = true ∧
    listNodup allLines = true := by decide

theorem arcPts_nodup_and_len :
    arcPts.length = 185 ∧
    arcPts.all isCanonicalPt = true ∧
    listNodup arcPts = true := by decide

theorem arcPts_all_lines_le_r :
    allLines.all (fun l => decide (lineHits l ≤ 12)) = true := by decide

theorem arcPts_exact_line_spectrum :
    countLinesWithHits 0 = 6 ∧
    countLinesWithHits 1 = 2 ∧
    countLinesWithHits 2 = 0 ∧
    countLinesWithHits 3 = 0 ∧
    countLinesWithHits 4 = 0 ∧
    countLinesWithHits 5 = 0 ∧
    countLinesWithHits 6 = 0 ∧
    countLinesWithHits 7 = 3 ∧
    countLinesWithHits 8 = 6 ∧
    countLinesWithHits 9 = 10 ∧
    countLinesWithHits 10 = 50 ∧
    countLinesWithHits 11 = 91 ∧
    countLinesWithHits 12 = 139 ∧
    (6 + 2 + 3 + 6 + 10 + 50 + 91 + 139 = 307) := by decide

theorem arcPts_code_min_distance :
    allLines.all (fun l => decide (185 - lineHits l ≥ 173)) = true ∧
    allLines.any (fun l => decide (185 - lineHits l = 173)) = true := by decide

#print axioms allLines_card_and_canonical
#print axioms arcPts_nodup_and_len
#print axioms arcPts_all_lines_le_r
#print axioms arcPts_exact_line_spectrum
#print axioms arcPts_code_min_distance

end PG2qArc17r12n185
