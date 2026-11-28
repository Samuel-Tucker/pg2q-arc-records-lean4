/-
  Milestone B3C — Pure-Kernel Zero-Axiom Lean 4 Formal Certificate of a
  (115, 8)-Arc in PG(2, 17) (Equivalently a Projective [115, 3, 107]_17 Linear Code)

  Discovered on live NVIDIA RTX 3090 (sm_86, UUID=GPU-6fa6ae83-c4ea-a297-5c46-2499a49270ee)
  via Conflict-Directed Breakout Local Search (`b3_pg2q_arc_v2_breakout.cu`),
  improving Simeon Ball's UPC table bound m_8(2, 17) in [114, 120] to >= 115.

  Formalized purely in Lean 4 kernel (`Init` only; ZERO `sorry`, ZERO `native_decide`,
  ZERO `bv_decide`, ZERO custom axioms):
    1. All 115 points are canonical projective representatives in PG(2, 17) (normalized
       so the first nonzero coordinate is 1, all entries in {0..16}).
    2. All 115 points are pairwise distinct (`arc115_nodup_and_len`).
    3. Every one of the 17^2 + 17 + 1 = 307 lines of PG(2, 17) intersects the arc in
       at most 8 points (`arc115_all_307_lines_le_8`).
    4. Exact line-intersection spectrum: 18 external (0-secants), 4 (3-secants),
       5 (4-secants), 15 (5-secants), 42 (6-secants), 73 (7-secants), 150 (8-secants),
       summing to 307 lines (`arc115_exact_line_spectrum`).
    5. Projective code consequence: every nonzero codeword of the 3x115 generator matrix
       over F_17 has Hamming weight >= 115 - 8 = 107 (minimum distance exactly 107,
       achieved on all 150 8-secants) (`arc115_code_min_distance_107`).
-/
import Init

set_option maxRecDepth 200000
set_option maxHeartbeats 8000000

namespace PG2qArc17r8n115

abbrev Pt := Nat × Nat × Nat

def q : Nat := 17

def isCanonicalPt (p : Pt) : Bool :=
  let (a, b, c) := p
  a < q && b < q && c < q &&
  ((a == 1) || (a == 0 && b == 1) || (a == 0 && b == 0 && c == 1))

def allLines17 : List Pt :=
  let type1 := (List.range q).flatMap fun a =>
    (List.range q).map fun b => (1, a, b)
  let type2 := (List.range q).map fun b => (0, 1, b)
  type1 ++ type2 ++ [(0, 0, 1)]

def arc115 : List Pt := [
  (0,1,3), (0,1,5), (0,1,6), (0,1,8), (0,1,13), (0,1,14), (0,1,15), (0,1,16),
  (1,0,1), (1,0,3), (1,0,4), (1,0,8), (1,0,9), (1,0,13), (1,0,14), (1,0,16),
  (1,1,0), (1,1,1), (1,1,4), (1,1,7), (1,1,10), (1,1,11), (1,1,13), (1,1,15),
  (1,2,0), (1,2,2), (1,2,5), (1,2,9), (1,2,13), (1,2,14), (1,3,0), (1,3,1),
  (1,3,2), (1,3,7), (1,3,9), (1,3,14), (1,3,15), (1,3,16), (1,4,0), (1,4,2),
  (1,4,3), (1,4,8), (1,4,10), (1,4,11), (1,4,16), (1,7,1), (1,7,7), (1,7,8),
  (1,7,10), (1,7,11), (1,7,13), (1,7,15), (1,7,16), (1,8,0), (1,8,2), (1,8,3),
  (1,8,4), (1,8,9), (1,8,11), (1,8,16), (1,9,1), (1,9,4), (1,9,9), (1,9,10),
  (1,9,13), (1,9,15), (1,9,16), (1,10,0), (1,10,1), (1,10,3), (1,10,5), (1,10,7),
  (1,10,8), (1,10,11), (1,10,14), (1,11,0), (1,11,1), (1,11,2), (1,11,5), (1,11,9),
  (1,11,10), (1,11,14), (1,11,15), (1,12,2), (1,12,3), (1,12,4), (1,12,8), (1,12,10),
  (1,12,11), (1,12,15), (1,13,2), (1,13,4), (1,13,7), (1,13,10), (1,13,14), (1,14,4),
  (1,14,7), (1,14,8), (1,14,9), (1,14,10), (1,14,13), (1,14,14), (1,15,1), (1,15,4),
  (1,15,8), (1,15,13), (1,15,15), (1,15,16), (1,16,3), (1,16,7), (1,16,8), (1,16,9),
  (1,16,14), (1,16,15), (1,16,16)
]

def incident (l p : Pt) : Bool :=
  let (la, lb, lc) := l
  let (pa, pb, pc) := p
  (la * pa + lb * pb + lc * pc) % q == 0

def lineHits (l : Pt) : Nat :=
  arc115.foldl (fun acc p => if incident l p then acc + 1 else acc) 0

def listNodup : List Pt → Bool
  | [] => true
  | x :: xs => !(xs.any (fun y => y == x)) && listNodup xs

def countLinesWithHits (h : Nat) : Nat :=
  allLines17.foldl (fun acc l => if lineHits l == h then acc + 1 else acc) 0

theorem allLines17_card_and_canonical :
    allLines17.length = 307 ∧
    allLines17.all isCanonicalPt = true ∧
    listNodup allLines17 = true := by decide

theorem arc115_nodup_and_len :
    arc115.length = 115 ∧
    arc115.all isCanonicalPt = true ∧
    listNodup arc115 = true := by decide

theorem arc115_all_307_lines_le_8 :
    allLines17.all (fun l => decide (lineHits l ≤ 8)) = true := by decide

theorem arc115_exact_line_spectrum :
    countLinesWithHits 0 = 18 ∧
    countLinesWithHits 1 = 0 ∧
    countLinesWithHits 2 = 0 ∧
    countLinesWithHits 3 = 4 ∧
    countLinesWithHits 4 = 5 ∧
    countLinesWithHits 5 = 15 ∧
    countLinesWithHits 6 = 42 ∧
    countLinesWithHits 7 = 73 ∧
    countLinesWithHits 8 = 150 ∧
    (18 + 4 + 5 + 15 + 42 + 73 + 150 = 307) := by decide

-- Every nonzero linear functional l ∈ PG(2, 17) vanishes on <= 8 columns of the 3x115
-- generator matrix, so the induced [115, 3, d]_17 code has exact minimum distance d = 107.
theorem arc115_code_min_distance_107 :
    allLines17.all (fun l => decide (115 - lineHits l ≥ 107)) = true ∧
    allLines17.any (fun l => decide (115 - lineHits l = 107)) = true := by decide

#print axioms allLines17_card_and_canonical
#print axioms arc115_nodup_and_len
#print axioms arc115_all_307_lines_le_8
#print axioms arc115_exact_line_spectrum
#print axioms arc115_code_min_distance_107

end PG2qArc17r8n115
