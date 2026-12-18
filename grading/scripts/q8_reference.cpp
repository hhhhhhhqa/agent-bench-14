#include <bits/stdc++.h>
using namespace std;

static const long long MOD = 998244353;
static const int LIM = 1'000'000;

long long modpow(long long a, long long e) {
    long long r = 1 % MOD;
    a %= MOD;
    while (e > 0) {
        if (e & 1) r = (r * a) % MOD;
        a = (a * a) % MOD;
        e >>= 1;
    }
    return r;
}

struct Sieve {
    vector<int> spf;      // smallest prime factor
    vector<int> primes;
    vector<long long> inv; // inv[i] mod MOD for i<=LIM

    Sieve() : spf(LIM + 1, 0), inv(LIM + 1, 0) {
        // linear sieve for spf
        spf[1] = 1;
        for (int i = 2; i <= LIM; i++) {
            if (spf[i] == 0) {
                spf[i] = i;
                primes.push_back(i);
            }
            for (int p : primes) {
                long long v = 1LL * p * i;
                if (v > LIM) break;
                spf[(int)v] = p;
                if (p == spf[i]) break;
            }
        }
        // inverses up to LIM (MOD is prime, LIM < MOD)
        inv[1] = 1;
        for (int i = 2; i <= LIM; i++) {
            inv[i] = MOD - (MOD / i) * inv[MOD % i] % MOD;
        }
    }

    vector<pair<int,int>> factorize_int(int n) const {
        vector<pair<int,int>> f;
        while (n > 1) {
            int p = spf[n];
            int c = 0;
            while (n % p == 0) {
                n /= p;
                c++;
            }
            f.push_back({p, c});
        }
        return f;
    }
};

static inline void merge_factors(vector<pair<int,int>>& v) {
    sort(v.begin(), v.end());
    int j = 0;
    for (int i = 0; i < (int)v.size(); ) {
        int p = v[i].first;
        int c = 0;
        while (i < (int)v.size() && v[i].first == p) {
            c += v[i].second;
            i++;
        }
        v[j++] = {p, c};
    }
    v.resize(j);
}

static inline bool has_prime(const vector<pair<int,int>>& fac, int p) {
    auto it = lower_bound(fac.begin(), fac.end(), make_pair(p, 0));
    return it != fac.end() && it->first == p;
}

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);

    Sieve sv;

    int t;
    cin >> t;
    while (t--) {
        int x, y, z;
        cin >> x >> y >> z;

        // m = x*y*z (fits in 64-bit), and m mod MOD
        long long m_mod = ( (long long)x * y ) % MOD;
        m_mod = (m_mod * z) % MOD;

        vector<pair<int,int>> mfac;
        {
            auto fx = sv.factorize_int(x);
            auto fy = sv.factorize_int(y);
            auto fz = sv.factorize_int(z);
            mfac.insert(mfac.end(), fx.begin(), fx.end());
            mfac.insert(mfac.end(), fy.begin(), fy.end());
            mfac.insert(mfac.end(), fz.begin(), fz.end());
            merge_factors(mfac);
        }

        // Factorization of phi(m):
        // if m = Π p^k then phi(m) = Π p^(k-1) * (p-1)
        vector<pair<int,int>> phifac;
        phifac.reserve(64);
        for (auto [p, k] : mfac) {
            if (k > 1) phifac.push_back({p, k - 1});
            int pm1 = p - 1;
            if (pm1 > 1) {
                auto f = sv.factorize_int(pm1);
                phifac.insert(phifac.end(), f.begin(), f.end());
            }
        }
        merge_factors(phifac);

        // Density:
        // D = (1/m) * Π_{q | phi(m), q ∤ m} ( 1 + (q^{v_q(phi(m))} - 1)/q )
        long long prod = 1;
        for (auto [q, e] : phifac) {
            if (has_prime(mfac, q)) continue; // forbidden primes (would require q|a but gcd(a,m)=1)
            long long qpow = modpow(q, e);    // q^{e} mod MOD
            long long term = (qpow - 1 + MOD) % MOD;
            term = (term * sv.inv[q]) % MOD;  // (q^e - 1)/q
            term = (term + 1) % MOD;
            prod = (prod * term) % MOD;
        }

        long long ans = prod * modpow(m_mod, MOD - 2) % MOD;
        cout << ans << '\n';
    }
    return 0;
}
