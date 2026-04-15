/*
 * atm_engine.c
 * Faithful C port of atm.cbl
 * Every algorithm matches the COBOL source exactly.
 */

#include "atm_engine.h"
#include <string.h>
#include <stdlib.h>
#include <stdio.h>
#include <math.h>

/* Denomination table — matches WS-DENOMINATIONS in atm.cbl */
const int ATM_DENOMINATIONS[ATM_NUM_DENOMS] = {1, 5, 10, 20, 50, 100};

/* Benford expected — matches WS-BENFORD-EXPECTED in atm.cbl */
static const double BENFORD_EXPECTED[9] = {
    0.3010, 0.1761, 0.1249, 0.0969, 0.0792,
    0.0669, 0.0580, 0.0512, 0.0458
};

/* ================================================================
 * PIN HASHING — MODULAR ARITHMETIC
 * Matches 0200-HASH-PIN in atm.cbl exactly.
 * H(p) = (p * 7919 + 104729) mod 99999989
 * All three constants are prime.
 * ================================================================ */
uint32_t atm_hash_pin(uint16_t pin) {
    uint64_t work = (uint64_t)pin * ATM_HASH_PRIME_A + ATM_HASH_PRIME_B;
    return (uint32_t)(work % ATM_HASH_MODULUS);
}

/* ================================================================
 * LUHN ALGORITHM (MOD-10 CHECKSUM)
 * Matches 0300-LUHN-VALIDATE in atm.cbl exactly.
 * Hans Peter Luhn, IBM, 1954.
 * ================================================================ */
bool atm_luhn_validate(const char *card) {
    int len = (int)strlen(card);
    if (len == 0) return false;

    int sum = 0;
    bool is_double = false;

    for (int i = len - 1; i >= 0; i--) {
        if (card[i] < '0' || card[i] > '9') return false;
        int digit = card[i] - '0';

        if (is_double) {
            digit *= 2;
            if (digit > 9) digit -= 9;
        }
        sum += digit;
        is_double = !is_double;
    }
    return (sum % 10) == 0;
}

/* ================================================================
 * INITIALIZATION
 * Matches 0100-INITIALIZE in atm.cbl.
 * ================================================================ */
void atm_init(ATMState *state) {
    memset(state, 0, sizeof(ATMState));
    state->current_account = -1;
    state->num_accounts = 3;

    /* Account 1 — matches atm.cbl */
    strncpy(state->accounts[0].card, "4532015112830366", ATM_CARD_LEN);
    state->accounts[0].pin_hash = atm_hash_pin(1234);
    strncpy(state->accounts[0].name, "ALICE NAKAMOTO", ATM_NAME_LEN);
    state->accounts[0].balance = 15000.00;
    strncpy(state->accounts[0].type, "CHECKING", 8);

    /* Account 2 */
    strncpy(state->accounts[1].card, "5425233430109903", ATM_CARD_LEN);
    state->accounts[1].pin_hash = atm_hash_pin(1234);
    strncpy(state->accounts[1].name, "BOB MERKLE", ATM_NAME_LEN);
    state->accounts[1].balance = 4250.75;
    strncpy(state->accounts[1].type, "SAVINGS", 8);

    /* Account 3 */
    strncpy(state->accounts[2].card, "4916338506082832", ATM_CARD_LEN);
    state->accounts[2].pin_hash = atm_hash_pin(1234);
    strncpy(state->accounts[2].name, "CAROL DIFFIE", ATM_NAME_LEN);
    state->accounts[2].balance = 89432.10;
    strncpy(state->accounts[2].type, "CHECKING", 8);
}

/* ================================================================
 * AUTHENTICATION
 * Matches 1000-LOGIN-SCREEN flow in atm.cbl.
 * ================================================================ */
int atm_authenticate(ATMState *state, const char *card, uint16_t pin,
                     int *error_code) {
    *error_code = 0;

    /* Luhn check */
    if (!atm_luhn_validate(card)) {
        *error_code = 1;
        return -1;
    }

    /* Find account — matches 1100-FIND-ACCOUNT */
    int idx = -1;
    for (int i = 0; i < state->num_accounts; i++) {
        if (strncmp(state->accounts[i].card, card, ATM_CARD_LEN) == 0) {
            idx = i;
            break;
        }
    }
    if (idx < 0) {
        *error_code = 2;
        return -1;
    }

    /* Verify PIN hash — matches 1200-VERIFY-PIN */
    uint32_t hash = atm_hash_pin(pin);
    if (hash != state->accounts[idx].pin_hash) {
        *error_code = 3;
        return -1;
    }

    state->current_account = idx;
    return idx;
}

void atm_logout(ATMState *state) {
    state->current_account = -1;
}

bool atm_get_balance(const ATMState *state, double *balance) {
    if (state->current_account < 0) return false;
    *balance = state->accounts[state->current_account].balance;
    return true;
}

/* ================================================================
 * WITHDRAWAL — DYNAMIC PROGRAMMING
 * Matches 4100-DP-SOLVE and 4200-BACKTRACK-SOLUTION in atm.cbl.
 *
 * The change-making problem:
 *   dp[0] = 0
 *   dp[i] = min over all d_j <= i: dp[i - d_j] + 1
 *
 * Greedy fails for some denomination sets.
 * DP guarantees minimum total bills.
 * ================================================================ */
DispenseResult atm_withdraw(ATMState *state, int amount, int *error_code) {
    DispenseResult result;
    memset(&result, 0, sizeof(result));
    result.success = false;
    *error_code = 0;

    if (state->current_account < 0) {
        *error_code = 1;
        return result;
    }
    if ((double)amount > state->accounts[state->current_account].balance) {
        *error_code = 2;
        return result;
    }
    if (amount > ATM_MAX_WITHDRAWAL) {
        *error_code = 3;
        return result;
    }
    if (amount <= 0) {
        *error_code = 4;
        return result;
    }

    /* DP table — matches 4100-DP-SOLVE */
    int *dp = (int *)malloc((amount + 1) * sizeof(int));
    int *dp_denom = (int *)malloc((amount + 1) * sizeof(int));

    dp[0] = 0;
    dp_denom[0] = -1;
    for (int i = 1; i <= amount; i++) {
        dp[i] = 9999;
        dp_denom[i] = -1;
    }

    for (int i = 1; i <= amount; i++) {
        for (int j = 0; j < ATM_NUM_DENOMS; j++) {
            if (ATM_DENOMINATIONS[j] <= i) {
                int remain = i - ATM_DENOMINATIONS[j];
                int candidate;
                if (remain == 0)
                    candidate = 1;
                else if (dp[remain] < 9999)
                    candidate = dp[remain] + 1;
                else
                    candidate = 9999;

                if (candidate < dp[i]) {
                    dp[i] = candidate;
                    dp_denom[i] = j;
                }
            }
        }
    }

    if (dp[amount] >= 9999) {
        *error_code = 4;
        free(dp);
        free(dp_denom);
        return result;
    }

    /* Backtrack — matches 4200-BACKTRACK-SOLUTION */
    int trace = amount;
    while (trace > 0) {
        int j = dp_denom[trace];
        result.bills[j]++;
        result.total_bills++;
        trace -= ATM_DENOMINATIONS[j];
    }

    free(dp);
    free(dp_denom);

    /* Update balance */
    state->accounts[state->current_account].balance -= amount;

    /* Log transaction for Benford analysis */
    if (state->txn_count < ATM_MAX_TRANSACTIONS) {
        state->txn_log[state->txn_count] = (double)amount;
        state->txn_count++;
    }

    result.success = true;
    return result;
}

/* ================================================================
 * DEPOSIT
 * Matches 5000-DEPOSIT in atm.cbl.
 * ================================================================ */
double atm_deposit(ATMState *state, double amount, int *error_code) {
    *error_code = 0;
    if (state->current_account < 0) {
        *error_code = 1;
        return 0;
    }

    state->accounts[state->current_account].balance += amount;

    /* Log for Benford */
    if (state->txn_count < ATM_MAX_TRANSACTIONS) {
        state->txn_log[state->txn_count] = amount;
        state->txn_count++;
    }

    return state->accounts[state->current_account].balance;
}

/* ================================================================
 * BENFORD'S LAW FRAUD DETECTION
 * Matches 6000-BENFORD-ANALYSIS in atm.cbl.
 *
 * Newcomb-Benford Law (1881/1938):
 *   P(d) = log10(1 + 1/d)
 * Proved via measure theory by Hill (1995).
 *
 * Pearson's chi-squared goodness-of-fit test:
 *   X^2 = SUM((O_i - E_i)^2 / E_i)
 * 8 DOF, critical value at p=0.01: 16.919
 * ================================================================ */
BenfordResult atm_benford_analyze(const ATMState *state, int *error_code) {
    BenfordResult result;
    memset(&result, 0, sizeof(result));
    *error_code = 0;

    result.txn_count = state->txn_count;

    if (state->txn_count < ATM_BENFORD_MIN_TXN) {
        *error_code = 1;
        return result;
    }

    /* Count leading digits — matches 6100-EXTRACT-LEADING-DIGIT */
    int dig_count[9] = {0};
    for (int i = 0; i < state->txn_count; i++) {
        double amt = state->txn_log[i];
        if (amt <= 0) continue;
        /* Extract first non-zero digit */
        char buf[32];
        snprintf(buf, sizeof(buf), "%.0f", amt);
        for (int c = 0; buf[c]; c++) {
            if (buf[c] >= '1' && buf[c] <= '9') {
                dig_count[buf[c] - '1']++;
                break;
            }
        }
    }

    /* Chi-squared test */
    result.chi_squared = 0;
    for (int d = 0; d < 9; d++) {
        result.observed[d] = (double)dig_count[d] / state->txn_count;
        result.expected[d] = BENFORD_EXPECTED[d];

        double diff = result.observed[d] - result.expected[d];
        if (result.expected[d] > 0) {
            result.chi_squared += (diff * diff / result.expected[d])
                                  * state->txn_count;
        }
    }

    result.fraud_detected = (result.chi_squared > ATM_CHI_CRITICAL);
    return result;
}
