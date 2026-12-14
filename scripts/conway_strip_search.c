// Reverse search for solitaire-army plays on a strip of width W.
// Usage: strip W H T NMIN NMAX D
//   W: board width (columns 0..W-1), H: target row, T: target column,
//   N: army size (tried NMIN..NMAX), D: board depth (rows 0..-D allowed).
// Runs the game backwards from a single peg at (T,H). Each "unjump" removes a
// peg at b and fills empty cells b-v, b-2v. A solution is N pegs, all y<=0.
// Pruning: Conway weights w.r.t. every probe cell above the line (a forward
// jump never increases them), and a Fibonacci height bound.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <stdint.h>

typedef unsigned __int128 u128;
static int W, H, T, D, R, NC, N;
static double OM;
#define MAXP 64
static int NP;
static int probe_x[MAXP], probe_y[MAXP];
static double wt[MAXP][128];
static double top[MAXP];
static int cx[128], cy[128];
static int fcost[128];
static long long nodes;

static int idx(int x, int y) { return (H - y) * W + x; }

// transposition table of dead states
#define TBITS 24
static u128 *tab;
static unsigned char *used;
static uint64_t hash128(u128 s) {
  uint64_t a = (uint64_t)s, b = (uint64_t)(s >> 64);
  uint64_t h = a * 0x9E3779B97F4A7C15ULL ^ (b + 0x632BE59BD9B4E019ULL) * 0xC2B2AE3D27D4EB4FULL;
  return h ^ (h >> 29);
}
static int tab_has(u128 s) {
  uint64_t h = hash128(s) & ((1ULL << TBITS) - 1);
  while (used[h]) { if (tab[h] == s) return 1; h = (h + 1) & ((1ULL << TBITS) - 1); }
  return 0;
}
static long long tab_n;
static void tab_add(u128 s) {
  if (tab_n > (1LL << TBITS) * 7 / 10) return;
  uint64_t h = hash128(s) & ((1ULL << TBITS) - 1);
  while (used[h]) { if (tab[h] == s) return; h = (h + 1) & ((1ULL << TBITS) - 1); }
  used[h] = 1; tab[h] = s; tab_n++;
}

static int movesA[200], movesV[200], nmoves;
static const int DX[4] = {1, -1, 0, 0}, DY[4] = {0, 0, 1, -1};

typedef struct { double key; int b, v, a, c; } Child;

static int dfs(u128 s, int count, double *ws, int hcost) {
  nodes++;
  if (count == N) {
    // all pegs must be at y <= 0
    for (int i = 0; i < NC; i++) if ((s >> i) & 1) if (cy[i] > 0) return 0;
    return 1;
  }
  if (hcost > N - count) return 0;
  if (tab_has(s)) return 0;
  Child ch[512]; int nch = 0;
  double nw[MAXP];
  for (int b = 0; b < NC; b++) {
    if (!((s >> b) & 1)) continue;
    for (int d = 0; d < 4; d++) {
      int c_x = cx[b] - DX[d], c_y = cy[b] - DY[d];
      int a_x = cx[b] - 2 * DX[d], a_y = cy[b] - 2 * DY[d];
      if (c_x < 0 || c_x >= W || a_x < 0 || a_x >= W) continue;
      if (c_y > H || a_y > H || c_y < -D || a_y < -D) continue;
      int c = idx(c_x, c_y), a = idx(a_x, a_y);
      if ((s >> c) & 1 || (s >> a) & 1) continue;
      int ok = 1;
      for (int p = 0; p < NP; p++) {
        double v = ws[p] - wt[p][b] + wt[p][a] + wt[p][c];
        if (v > top[p] + 1e-12) { ok = 0; break; }
      }
      if (!ok) continue;
      int nh = hcost - fcost[b] + fcost[a] + fcost[c];
      if (nh > N - count - 1) continue;
      // key: weight gain w.r.t. target probe (prefer conserving moves), then height
      double gain = wt[0][a] + wt[0][c] - wt[0][b];
      ch[nch].key = gain * 1000 + nh;
      ch[nch].b = b; ch[nch].v = d; ch[nch].a = a; ch[nch].c = c; nch++;
    }
  }
  // sort children
  for (int i = 1; i < nch; i++) { Child t = ch[i]; int j = i - 1; while (j >= 0 && ch[j].key > t.key) { ch[j + 1] = ch[j]; j--; } ch[j + 1] = t; }
  for (int i = 0; i < nch; i++) {
    int b = ch[i].b, a = ch[i].a, c = ch[i].c;
    for (int p = 0; p < NP; p++) nw[p] = ws[p] - wt[p][b] + wt[p][a] + wt[p][c];
    u128 s2 = (s & ~((u128)1 << b)) | ((u128)1 << a) | ((u128)1 << c);
    int nh = hcost - fcost[b] + fcost[a] + fcost[c];
    movesA[nmoves] = a; movesV[nmoves] = ch[i].v; nmoves++;
    if (dfs(s2, count + 1, nw, nh)) return 1;
    nmoves--;
  }
  tab_add(s);
  return 0;
}

int main(int argc, char **argv) {
  if (argc < 7) { fprintf(stderr, "usage\n"); return 1; }
  W = atoi(argv[1]); H = atoi(argv[2]); T = atoi(argv[3]);
  int NMIN = atoi(argv[4]), NMAX = atoi(argv[5]); D = atoi(argv[6]);
  R = H + D + 1; NC = R * W;
  if (NC > 128) { fprintf(stderr, "board too big\n"); return 1; }
  OM = (sqrt(5.0) - 1) / 2;
  for (int y = H; y >= -D; y--) for (int x = 0; x < W; x++) { int i = idx(x, y); cx[i] = x; cy[i] = y; }
  int fib[64]; fib[0] = 0; fib[1] = 1; for (int i = 2; i < 64; i++) fib[i] = fib[i - 1] + fib[i - 2];
  for (int i = 0; i < NC; i++) fcost[i] = cy[i] > 0 ? fib[cy[i] + 2] - 1 : 0;
  // probes: target first, then all cells above the line
  NP = 0; probe_x[NP] = T; probe_y[NP] = H; NP++;
  for (int y = 1; y <= H; y++) for (int x = 0; x < W; x++) if (!(x == T && y == H) && NP < MAXP) { probe_x[NP] = x; probe_y[NP] = y; NP++; }
  tab = malloc(sizeof(u128) << TBITS); used = malloc(1ULL << TBITS);
  for (N = NMIN; N <= NMAX; N++) {
    for (int p = 0; p < NP; p++) {
      double arr[128]; int m = 0;
      for (int i = 0; i < NC; i++) { wt[p][i] = pow(OM, abs(cx[i] - probe_x[p]) + abs(cy[i] - probe_y[p])); if (cy[i] <= 0) arr[m++] = wt[p][i]; }
      // top N
      for (int i = 0; i < m; i++) for (int j = i + 1; j < m; j++) if (arr[j] > arr[i]) { double t = arr[i]; arr[i] = arr[j]; arr[j] = t; }
      top[p] = 0; for (int i = 0; i < N && i < m; i++) top[p] += arr[i];
    }
    memset(used, 0, 1ULL << TBITS); tab_n = 0; nodes = 0; nmoves = 0;
    int t0 = idx(T, H);
    u128 s = (u128)1 << t0;
    double ws[MAXP]; for (int p = 0; p < NP; p++) ws[p] = wt[p][t0];
    if (ws[0] > top[0] + 1e-12) { printf("N=%d: weight-infeasible\n", N); fflush(stdout); continue; }
    int r = dfs(s, 1, ws, fcost[t0]);
    printf("N=%d: %s nodes=%lld tab=%lld\n", N, r ? "FOUND" : "none", nodes, tab_n); fflush(stdout);
    if (r) {
      // moves were recorded in reverse order; forward order = reversed list
      // reconstruct army by applying unjumps
      u128 st = s;
      for (int i = 0; i < nmoves; i++) {
        int a = movesA[i], d = movesV[i];
        int c = idx(cx[a] + DX[d], cy[a] + DY[d]);
        int b = idx(cx[a] + 2 * DX[d], cy[a] + 2 * DY[d]);
        st = (st & ~((u128)1 << b)) | ((u128)1 << a) | ((u128)1 << c);
      }
      printf("ARMY");
      for (int i = 0; i < NC; i++) if ((st >> i) & 1) printf(" (%d,%d)", cx[i], cy[i]);
      printf("\nMOVES");
      for (int i = nmoves - 1; i >= 0; i--) printf(" (%d,%d)+(%d,%d)", cx[movesA[i]], cy[movesA[i]], DX[movesV[i]], DY[movesV[i]]);
      printf("\n");
      return 0;
    }
  }
  return 2;
}
