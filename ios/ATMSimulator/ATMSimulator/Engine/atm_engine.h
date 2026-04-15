/*
 * atm_engine.h
 * C bridge layer — faithful port of atm.cbl logic
 * All algorithms identical to COBOL source:
 *   - Luhn mod-10 checksum
 *   - Modular arithmetic PIN hash: H(p) = (p*7919 + 104729) mod 99999989
 *   - Dynamic programming optimal bill dispensing
 *   - Benford's Law chi-squared fraud detection
 */

#ifndef ATM_ENGINE_H
#define ATM_ENGINE_H

#include <stdint.h>
#include <stdbool.h>

/* ---- Constants (from atm.cbl WORKING-STORAGE) ---- */

#define ATM_MAX_ACCOUNTS     10
#define ATM_CARD_LEN         16
#define ATM_NAME_LEN         30
#define ATM_NUM_DENOMS       6
#define ATM_MAX_WITHDRAWAL   5000
#define ATM_MAX_TRANSACTIONS 100
#define ATM_BENFORD_MIN_TXN  10

/* PIN hash primes — all prime, matching COBOL */
#define ATM_HASH_PRIME_A     7919
#define ATM_HASH_PRIME_B     104729
#define ATM_HASH_MODULUS     99999989

/* Chi-squared critical value, 8 DOF, p=0.01 */
#define ATM_CHI_CRITICAL     16.919

/* ---- Data Structures ---- */

typedef struct {
    char     card[ATM_CARD_LEN + 1];
    uint32_t pin_hash;
    char     name[ATM_NAME_LEN + 1];
    double   balance;
    char     type[9]; /* CHECKING or SAVINGS */
} ATMAccount;

typedef struct {
    int bills[ATM_NUM_DENOMS]; /* index 0=$1, 1=$5, 2=$10, 3=$20, 4=$50, 5=$100 */
    int total_bills;
    bool success;
} DispenseResult;

typedef struct {
    double observed[9];  /* index 0 = digit 1, etc. */
    double expected[9];
    double chi_squared;
    bool   fraud_detected;
    int    txn_count;
} BenfordResult;

typedef struct {
    ATMAccount accounts[ATM_MAX_ACCOUNTS];
    int        num_accounts;
    int        current_account; /* -1 = not logged in */
    double     txn_log[ATM_MAX_TRANSACTIONS];
    int        txn_count;
} ATMState;

/* ---- API ---- */

/* Initialize ATM with sample accounts */
void atm_init(ATMState *state);

/* Luhn mod-10 validation. Returns true if card number is valid. */
bool atm_luhn_validate(const char *card);

/* PIN hash: (pin * 7919 + 104729) mod 99999989 */
uint32_t atm_hash_pin(uint16_t pin);

/* Authenticate: validate card (Luhn), find account, verify PIN hash.
 * Returns account index on success, -1 on failure.
 * Sets error_code: 0=ok, 1=luhn fail, 2=card not found, 3=pin wrong */
int atm_authenticate(ATMState *state, const char *card, uint16_t pin,
                     int *error_code);

/* Logout */
void atm_logout(ATMState *state);

/* Get balance of current account. Returns false if not logged in. */
bool atm_get_balance(const ATMState *state, double *balance);

/* Withdraw using DP-optimal dispensing.
 * Returns DispenseResult with bill breakdown.
 * error_code: 0=ok, 1=not logged in, 2=insufficient funds,
 *             3=exceeds limit, 4=cannot dispense exact amount */
DispenseResult atm_withdraw(ATMState *state, int amount, int *error_code);

/* Deposit funds. Returns new balance. error_code: 0=ok, 1=not logged in */
double atm_deposit(ATMState *state, double amount, int *error_code);

/* Run Benford's Law analysis on transaction log.
 * error_code: 0=ok, 1=insufficient transactions */
BenfordResult atm_benford_analyze(const ATMState *state, int *error_code);

/* Denomination values (exposed for UI) */
extern const int ATM_DENOMINATIONS[ATM_NUM_DENOMS];

#endif /* ATM_ENGINE_H */
