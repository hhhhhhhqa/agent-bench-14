#include <bits/stdc++.h>
using namespace std;

const int MOD = 998244353;

long long modpow(long long a, long long e) {
    long long r = 1 % MOD;
    while (e) {
        if (e & 1) r = r * a % MOD;
        a = a * a % MOD;
        e >>= 1;
    }
    return r;
}

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);
    
    int t;
    if (!(cin >> t)) return 0;

    const int NMAX = 3000 + 5;
    static long long fact[NMAX], invfact[NMAX];
    fact[0] = 1;
    for (int i = 1; i < NMAX; ++i) fact[i] = fact[i-1] * i % MOD;
    invfact[NMAX-1] = modpow(fact[NMAX-1], MOD-2);
    for (int i = NMAX-2; i >= 0; --i) invfact[i] = invfact[i+1] * (i+1) % MOD;

    auto C = [&](int n, int r)->long long {
        if (r < 0 || r > n) return 0;
        return fact[n] * invfact[r] % MOD * invfact[n-r] % MOD;
    };

    while (t--) {
        int n;
        cin >> n;
        vector<int> p(n+1);
        for (int i = 1; i <= n; ++i) cin >> p[i];

        // Check if fully increasing permutation [1..n] is compatible with p
        bool sorted_ok = true;
        for (int i = 1; i <= n; ++i) {
            if (p[i] != -1 && p[i] != i) {
                sorted_ok = false;
                break;
            }
        }

        long long total = 0;

        // For each k (1..n-1), count number of completions that are riffle for this k
        // Using prefix constraints on number of "A" (<=k) used in first j positions: A_j
        for (int k = 1; k <= n-1; ++k) {
            vector<int> Areq(n+1, INT_MIN); // unknown
            bool ok = true;

            auto assign_req = [&](int j, int val) {
                if (val < 0 || val > j) { ok = false; return; }
                if (Areq[j] == INT_MIN) Areq[j] = val;
                else if (Areq[j] != val) ok = false;
            };

            assign_req(0, 0);
            assign_req(n, k);
            if (!ok) continue;

            for (int i = 1; i <= n && ok; ++i) {
                int v = p[i];
                if (v == -1) continue;
                if (v <= k) {
                    // Must place A at position i: before has v-1 A's, after has v
                    assign_req(i-1, v-1);
                    if (!ok) break;
                    assign_req(i, v);
                } else {
                    // Must place B at position i: A count doesn't change at i and equals i + k - v
                    int val = i + k - v;
                    assign_req(i-1, val);
                    if (!ok) break;
                    assign_req(i, val);
                }
            }
            if (!ok) continue;

            long long ways = 1;
            int lastJ = 0;
            int lastA = Areq[0];
            for (int j = 1; j <= n && ways; ++j) {
                if (Areq[j] == INT_MIN) continue;
                int len = j - lastJ;
                int delta = Areq[j] - lastA;
                long long comb = C(len, delta);
                if (comb == 0) { ways = 0; break; }
                ways = ways * comb % MOD;
                lastJ = j;
                lastA = Areq[j];
            }
            total += ways;
            if (total >= MOD) total -= MOD;
        }

        if (sorted_ok) {
            // The fully increasing permutation (if compatible) was counted once for each k,
            // i.e., (n-1) times. We need to count it only once, so subtract (n-2).
            long long sub = (n - 2);
            total -= sub;
            total %= MOD;
            if (total < 0) total += MOD;
        }

        cout << total % MOD << '\n';
    }

    return 0;
}
