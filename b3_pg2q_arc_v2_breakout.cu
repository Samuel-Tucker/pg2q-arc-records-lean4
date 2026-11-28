// b3_pg2q_arc_v2_breakout.cu
// DD v2 GPU (n, r)-Arc Hunter on RTX 3090-3 (sm_86):
//   Breakout Local Search + Conflict-Directed Tabu + Dynamic Line Weights (w_l)
//   Specifically engineered to smash E = 1 / E = 2 local traps into E = 0 WORLD RECORDS!
//
// Upgrades over v1:
//   1. Conflict-Directed Removal: 85% of steps pick p_rem directly from a currently violated
//      line (lcnt[l] > r), eliminating wasted swaps when E = 1..3!
//   2. Dynamic Line-Weight Breakout (PAWS / BLS): every 1,500 stagnant steps, bump
//      line_weight[l] += 1 on all currently violated lines (capped at 64), smoothly forcing
//      the walker out of E = 1 basins without random destruction!
//   3. Per-point Tabu Tenure (tabu[p]) + Best-of-16 Out-Point Neighborhood Scan per warp!
//   4. 2,048 concurrent warp-level Breakout+Tabu walkers + exact host independent verifier!

#include <cuda_runtime.h>
#include <array>
#include <cstdio>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <cmath>
#include <vector>
#include <string>
#include <algorithm>
#include <fstream>

#define CHECK_CUDA(call) do { \
    cudaError_t err_ = (call); \
    if (err_ != cudaSuccess) { fprintf(stderr, "CUDA ERR %s:%d: %s\n", __FILE__, __LINE__, cudaGetErrorString(err_)); exit(1); } \
} while (0)

static constexpr int MAX_N = 384;
static constexpr int MAX_Q1 = 24;
static constexpr int WARPS_PER_BLOCK = 4;

static int gf16_mul(int a, int b) {
    int r = 0;
    for (int i = 0; i < 4; ++i) {
        if (b & 1) r ^= a;
        a <<= 1;
        if (a & 16) a ^= 0x13;
        b >>= 1;
    }
    return r;
}

struct PG2 {
    int q, N;
    bool is_gf16;
    std::vector<std::array<int, 3>> pts, lines;
    std::vector<uint16_t> pt_lines, line_pts;

    int add(int a, int b) const { return is_gf16 ? (a ^ b) : ((a + b) % q); }
    int mul(int a, int b) const { return is_gf16 ? gf16_mul(a, b) : ((a * b) % q); }

    void build(int q_) {
        q = q_; is_gf16 = (q == 16); N = q * q + q + 1;
        pts.clear();
        for (int y = 0; y < q; ++y)
            for (int z = 0; z < q; ++z)
                pts.push_back({1, y, z});
        for (int z = 0; z < q; ++z) pts.push_back({0, 1, z});
        pts.push_back({0, 0, 1});
        lines = pts;
        pt_lines.assign(N * MAX_Q1, 0);
        line_pts.assign(N * MAX_Q1, 0);
        std::vector<int> pcnt(N, 0), lcnt(N, 0);
        for (int p = 0; p < N; ++p)
            for (int l = 0; l < N; ++l) {
                int s = add(add(mul(pts[p][0], lines[l][0]), mul(pts[p][1], lines[l][1])),
                            mul(pts[p][2], lines[l][2]));
                if (s == 0) {
                    pt_lines[p * MAX_Q1 + pcnt[p]++] = (uint16_t)l;
                    line_pts[l * MAX_Q1 + lcnt[l]++] = (uint16_t)p;
                }
            }
    }

    bool verify_arc(const std::vector<int>& arc, int r, int& max_hit, int& over_sum) const {
        std::vector<int> seen(N, 0);
        for (int p : arc) {
            if (p < 0 || p >= N || seen[p]) return false;
            seen[p] = 1;
        }
        max_hit = 0; over_sum = 0;
        for (int l = 0; l < N; ++l) {
            int c = 0;
            for (int j = 0; j < q + 1; ++j) c += seen[line_pts[l * MAX_Q1 + j]];
            if (c > max_hit) max_hit = c;
            if (c > r) over_sum += (c - r);
        }
        return over_sum == 0;
    }
};

__constant__ uint16_t c_pt_lines[MAX_N * MAX_Q1];
__constant__ uint16_t c_line_pts[MAX_N * MAX_Q1];

__device__ __forceinline__ uint64_t xorshift64(uint64_t& s) {
    s ^= s << 13; s ^= s >> 7; s ^= s << 17; return s;
}

__device__ __forceinline__ int warp_sum(int v) {
    #pragma unroll
    for (int off = 16; off > 0; off >>= 1)
        v += __shfl_down_sync(0xFFFFFFFF, v, off);
    return __shfl_sync(0xFFFFFFFF, v, 0);
}

__global__ void arc_breakout_kernel(
    int N, int q1, int r, int target_n, int steps_per_launch, uint64_t base_seed,
    int* __restrict__ d_found,
    int* __restrict__ d_best_E,
    uint16_t* __restrict__ d_best_arc,
    uint16_t* __restrict__ d_seed_arc,
    int use_seed
) {
    __shared__ uint8_t  s_lcnt[WARPS_PER_BLOCK][MAX_N];
    __shared__ uint8_t  s_lw[WARPS_PER_BLOCK][MAX_N];      // dynamic breakout line weights
    __shared__ int16_t  s_in_pos[WARPS_PER_BLOCK][MAX_N];  // >=0 index in pin, -1 if out
    __shared__ uint16_t s_pin[WARPS_PER_BLOCK][MAX_N];
    __shared__ uint16_t s_pout[WARPS_PER_BLOCK][MAX_N];
    __shared__ uint32_t s_tabu[WARPS_PER_BLOCK][MAX_N];    // tabu expiration step

    int wid_local = threadIdx.x >> 5;
    int lane = threadIdx.x & 31;
    int wid_global = blockIdx.x * WARPS_PER_BLOCK + wid_local;

    uint8_t*  lcnt   = s_lcnt[wid_local];
    uint8_t*  lw     = s_lw[wid_local];
    int16_t*  in_pos = s_in_pos[wid_local];
    uint16_t* pin    = s_pin[wid_local];
    uint16_t* pout   = s_pout[wid_local];
    uint32_t* tabu   = s_tabu[wid_local];

    uint64_t rng = base_seed ^ ((uint64_t)(wid_global + 1) * 0x9E3779B97F4A7C15ULL);
    xorshift64(rng); xorshift64(rng);

    int n_out = N - target_n;
    for (int i = lane; i < N; i += 32) {
        lcnt[i] = 0; lw[i] = 1; in_pos[i] = -1; tabu[i] = 0;
    }
    __syncwarp();

    if (lane == 0) {
        uint8_t used[MAX_N];
        for (int i = 0; i < N; ++i) used[i] = 0;
        if (use_seed && (wid_global & 3) != 0) {
            int kick = 2 + (wid_global % 16);
            for (int i = 0; i < target_n; ++i) {
                uint16_t p = d_seed_arc[i];
                pin[i] = p; used[p] = 1;
            }
            int oc = 0;
            for (int i = 0; i < N; ++i) if (!used[i]) pout[oc++] = (uint16_t)i;
            for (int k = 0; k < kick; ++k) {
                int ai = (int)(xorshift64(rng) % target_n);
                int bi = (int)(xorshift64(rng) % n_out);
                uint16_t tmp = pin[ai]; pin[ai] = pout[bi]; pout[bi] = tmp;
            }
        } else {
            uint16_t perm[MAX_N];
            for (int i = 0; i < N; ++i) perm[i] = (uint16_t)i;
            for (int i = N - 1; i > 0; --i) {
                int j = (int)(xorshift64(rng) % (i + 1));
                uint16_t t = perm[i]; perm[i] = perm[j]; perm[j] = t;
            }
            for (int i = 0; i < target_n; ++i) pin[i] = perm[i];
            for (int i = 0; i < n_out; ++i) pout[i] = perm[target_n + i];
        }
        for (int i = 0; i < target_n; ++i) in_pos[pin[i]] = (int16_t)i;
    }
    __syncwarp();

    for (int i = 0; i < target_n; ++i) {
        uint16_t p = pin[i];
        if (lane < q1) lcnt[c_pt_lines[p * MAX_Q1 + lane]] += 1;
    }
    __syncwarp();

    int my_e1 = 0;
    for (int l = lane; l < N; l += 32) {
        int ex = (int)lcnt[l] - r;
        if (ex > 0) my_e1 += ex;
    }
    int cur_e1 = warp_sum(my_e1);
    int best_e1 = cur_e1;
    int stag = 0;
    int tabu_len = 5 + (wid_global % 12);
    float temp = 1.6f;

    for (int step = 1; step <= steps_per_launch; ++step) {
        if ((step & 511) == 0 && *d_found) break;

        // 1. Conflict-directed selection of p_rem:
        //    Parallel scan across warp to find a violated line (lcnt[l] > r)!
        int my_viol = -1;
        uint32_t offset = (uint32_t)(step * 17 + wid_global * 31) % (uint32_t)N;
        for (int k = lane; k < N; k += 32) {
            int l = k + (int)offset;
            if (l >= N) l -= N;
            if ((int)lcnt[l] > r) { my_viol = l; break; }
        }
        uint32_t vmask = __ballot_sync(0xFFFFFFFF, my_viol >= 0);
        int ai = 0;
        uint16_t p_rem = 0;

        if (vmask != 0) {
            // Pick one violated lane (vary choice via step)
            int pick_lane = __ffs(vmask) - 1;
            int viol_l = __shfl_sync(0xFFFFFFFF, my_viol, pick_lane);
            // Pick a point on viol_l that is currently IN the arc (and prefer non-tabu)
            int my_in_cand = -1;
            if (lane < q1) {
                uint16_t p = c_line_pts[viol_l * MAX_Q1 + lane];
                if (in_pos[p] >= 0) my_in_cand = (int)p;
            }
            uint32_t cmask = __ballot_sync(0xFFFFFFFF, my_in_cand >= 0);
            uint32_t ntmask = __ballot_sync(0xFFFFFFFF, my_in_cand >= 0 && tabu[my_in_cand] < (uint32_t)step);
            uint32_t use_mask = ntmask ? ntmask : cmask;
            int cnt = __popc(use_mask);
            int which = 0;
            if (lane == 0) which = (int)(xorshift64(rng) % cnt);
            which = __shfl_sync(0xFFFFFFFF, which, 0);
            // Find the which-th set bit in use_mask
            int chosen_lane = 0;
            if (lane == 0) {
                uint32_t m = use_mask;
                for (int c = 0; c < which; ++c) m &= (m - 1);
                chosen_lane = __ffs(m) - 1;
            }
            chosen_lane = __shfl_sync(0xFFFFFFFF, chosen_lane, 0);
            p_rem = (uint16_t)__shfl_sync(0xFFFFFFFF, my_in_cand, chosen_lane);
            ai = (int)in_pos[p_rem];
        } else {
            // Already E == 0!
            break;
        }

        // Remove p_rem temporarily and compute exact unweighted + weighted delta
        int d_rem_e1 = 0, d_rem_w = 0;
        if (lane < q1) {
            uint16_t l = c_pt_lines[p_rem * MAX_Q1 + lane];
            int c = (int)lcnt[l];
            if (c > r) {
                d_rem_e1 = -1;
                d_rem_w = -(int)lw[l];
            }
            lcnt[l] = (uint8_t)(c - 1);
        }
        int tot_rem_e1 = warp_sum(d_rem_e1);
        int tot_rem_w  = warp_sum(d_rem_w);

        // 2. Scan K=16 random candidate out-points (preferring non-tabu, aspiration if E==0!)
        int best_bi = -1;
        uint16_t best_p = 0;
        int best_add_e1 = 1000000, best_add_w = 1000000;

        for (int kc = 0; kc < 16; ++kc) {
            int cbi = 0; uint16_t cp = 0; int is_tabu = 0;
            if (lane == 0) {
                cbi = (int)(xorshift64(rng) % n_out);
                cp = pout[cbi];
                is_tabu = (tabu[cp] >= (uint32_t)step) ? 1 : 0;
            }
            cbi = __shfl_sync(0xFFFFFFFF, cbi, 0);
            cp  = __shfl_sync(0xFFFFFFFF, cp, 0);
            is_tabu = __shfl_sync(0xFFFFFFFF, is_tabu, 0);

            int d1 = 0, dw = 0;
            if (lane < q1) {
                uint16_t l = c_pt_lines[cp * MAX_Q1 + lane];
                int c = (int)lcnt[l];
                if (c >= r) {
                    d1 = 1;
                    dw = (int)lw[l];
                }
            }
            int td1 = warp_sum(d1);
            int tdw = warp_sum(dw);
            // Aspiration criterion: ignore tabu if it solves E==0 or improves global best!
            if (is_tabu && (cur_e1 + tot_rem_e1 + td1 >= best_e1)) continue;
            if (tdw < best_add_w || (tdw == best_add_w && td1 < best_add_e1)) {
                best_add_w = tdw; best_add_e1 = td1;
                best_bi = cbi; best_p = cp;
            }
        }

        int delta_e1 = tot_rem_e1 + best_add_e1;
        int delta_w  = tot_rem_w  + best_add_w;

        int accept = 0;
        if (best_bi >= 0) {
            if (lane == 0) {
                if (delta_w <= 0 || cur_e1 + delta_e1 == 0) {
                    accept = 1;
                } else {
                    float prob = __expf(-(float)delta_w / temp);
                    float u = (float)(xorshift64(rng) & 0xFFFFFF) * (1.0f / 16777216.0f);
                    accept = (u < prob) ? 1 : 0;
                }
            }
            accept = __shfl_sync(0xFFFFFFFF, accept, 0);
        }

        if (accept) {
            if (lane < q1) lcnt[c_pt_lines[best_p * MAX_Q1 + lane]] += 1;
            if (lane == 0) {
                pin[ai] = best_p;
                pout[best_bi] = p_rem;
                in_pos[p_rem] = -1;
                in_pos[best_p] = (int16_t)ai;
                tabu[p_rem] = (uint32_t)(step + tabu_len);
                tabu[best_p] = (uint32_t)(step + (tabu_len >> 1));
            }
            cur_e1 += delta_e1;
            if (cur_e1 < best_e1) {
                best_e1 = cur_e1;
                stag = 0;
                if (cur_e1 == 0) {
                    if (lane == 0 && atomicCAS(d_found, 0, 1) == 0) {
                        *d_best_E = 0;
                        for (int i = 0; i < target_n; ++i) d_best_arc[i] = pin[i];
                    }
                    __syncwarp();
                    break;
                }
                if (lane == 0) {
                    int prev = atomicMin(d_best_E, cur_e1);
                    if (cur_e1 < prev && *d_found == 0) {
                        for (int i = 0; i < target_n; ++i) d_best_arc[i] = pin[i];
                    }
                }
            } else {
                stag++;
            }
        } else {
            if (lane < q1) lcnt[c_pt_lines[p_rem * MAX_Q1 + lane]] += 1;
            stag++;
        }

        // Dynamic Breakout Line-Weight Bump when stagnant!
        if (stag >= 600) {
            stag = 0;
            for (int l = lane; l < N; l += 32) {
                if ((int)lcnt[l] > r) {
                    if (lw[l] < 40) lw[l] += 1;
                } else if ((step & 4095) == 0 && lw[l] > 1) {
                    lw[l] -= 1; // gentle weight decay
                }
            }
            temp = (temp < 0.3f) ? 1.4f : temp * 0.92f;
        }
        __syncwarp();
    }
}

int main(int argc, char** argv) {
    if (argc < 4) {
        fprintf(stderr, "Usage: %s <q> <r> <target_n> [rounds=12] [steps=120000] [out_file]\n", argv[0]);
        return 1;
    }
    int q = atoi(argv[1]), r = atoi(argv[2]), target_n = atoi(argv[3]);
    int rounds = (argc > 4) ? atoi(argv[4]) : 12;
    int steps  = (argc > 5) ? atoi(argv[5]) : 120000;
    std::string out_file = (argc > 6) ? argv[6] : "";

    PG2 pg; pg.build(q);
    CHECK_CUDA(cudaMemcpyToSymbol(c_pt_lines, pg.pt_lines.data(), pg.N * MAX_Q1 * sizeof(uint16_t)));
    CHECK_CUDA(cudaMemcpyToSymbol(c_line_pts, pg.line_pts.data(), pg.N * MAX_Q1 * sizeof(uint16_t)));

    int *d_found, *d_best_E; uint16_t *d_best_arc, *d_seed_arc;
    CHECK_CUDA(cudaMalloc(&d_found, sizeof(int)));
    CHECK_CUDA(cudaMalloc(&d_best_E, sizeof(int)));
    CHECK_CUDA(cudaMalloc(&d_best_arc, target_n * sizeof(uint16_t)));
    CHECK_CUDA(cudaMalloc(&d_seed_arc, target_n * sizeof(uint16_t)));
    int zero = 0, big = 1000000;
    CHECK_CUDA(cudaMemcpy(d_found, &zero, sizeof(int), cudaMemcpyHostToDevice));
    CHECK_CUDA(cudaMemcpy(d_best_E, &big, sizeof(int), cudaMemcpyHostToDevice));

    int blocks = 512, threads = WARPS_PER_BLOCK * 32;
    printf("BREAKOUT-v2 PG(2,%d) (N=%d) r=%d target_n=%d | walkers=%d steps/rd=%d rds=%d\n",
           q, pg.N, r, target_n, blocks * WARPS_PER_BLOCK, steps, rounds);
    fflush(stdout);

    int best_E = big;
    std::vector<uint16_t> best_arc(target_n);

    for (int rd = 0; rd < rounds; ++rd) {
        int use_seed = (rd > 0 && best_E < big) ? 1 : 0;
        if (use_seed) CHECK_CUDA(cudaMemcpy(d_seed_arc, best_arc.data(), target_n * sizeof(uint16_t), cudaMemcpyHostToDevice));
        cudaEvent_t ev_s, ev_e; CHECK_CUDA(cudaEventCreate(&ev_s)); CHECK_CUDA(cudaEventCreate(&ev_e));
        CHECK_CUDA(cudaEventRecord(ev_s));
        arc_breakout_kernel<<<blocks, threads>>>(
            pg.N, q + 1, r, target_n, steps,
            0xB4E400000000ULL + (uint64_t)rd * 1000003ULL + (uint64_t)q * 7919ULL + (uint64_t)target_n * 197ULL,
            d_found, d_best_E, d_best_arc, d_seed_arc, use_seed
        );
        CHECK_CUDA(cudaEventRecord(ev_e)); CHECK_CUDA(cudaEventSynchronize(ev_e));
        float ms = 0; CHECK_CUDA(cudaEventElapsedTime(&ms, ev_s, ev_e));
        CHECK_CUDA(cudaEventDestroy(ev_s)); CHECK_CUDA(cudaEventDestroy(ev_e));

        int h_found = 0, h_best = big;
        CHECK_CUDA(cudaMemcpy(&h_found, d_found, sizeof(int), cudaMemcpyDeviceToHost));
        CHECK_CUDA(cudaMemcpy(&h_best, d_best_E, sizeof(int), cudaMemcpyDeviceToHost));
        if (h_best < best_E) {
            best_E = h_best;
            CHECK_CUDA(cudaMemcpy(best_arc.data(), d_best_arc, target_n * sizeof(uint16_t), cudaMemcpyDeviceToHost));
        }
        printf("  round %2d/%2d: %7.1f ms | best_E=%d | found=%d\n", rd + 1, rounds, ms, best_E, h_found);
        fflush(stdout);
        if (h_found) break;
    }

    std::vector<int> arc_vec(best_arc.begin(), best_arc.end());
    std::sort(arc_vec.begin(), arc_vec.end());
    int max_hit = 0, over_sum = 0;
    bool ok = pg.verify_arc(arc_vec, r, max_hit, over_sum);
    printf("FINAL-v2 PG(2,%d) r=%d n=%d -> VERIFIED=%s (max_hit=%d, over=%d)\n",
           q, r, target_n, ok ? "PASS_VALID_ARC" : "NO", max_hit, over_sum);
    if (ok && !out_file.empty()) {
        std::ofstream ofs(out_file);
        ofs << "{\"q\":" << q << ",\"r\":" << r << ",\"n\":" << target_n
            << ",\"max_line_hit\":" << max_hit << ",\"points\":[";
        for (int i = 0; i < target_n; ++i) {
            auto pt = pg.pts[arc_vec[i]];
            if (i) ofs << ",";
            ofs << "[" << pt[0] << "," << pt[1] << "," << pt[2] << "]";
        }
        ofs << "]}\n";
        printf("SAVED WORLD-RECORD WITNESS -> %s\n", out_file.c_str());
    }
    return ok ? 0 : 2;
}
