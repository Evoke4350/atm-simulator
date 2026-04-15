import Foundation

/// Swift wrapper around C ATM engine (ported from atm.cbl)
class ATMEngine: ObservableObject {

    // MARK: - Published State

    @Published var isAuthenticated = false
    @Published var accountName = ""
    @Published var accountType = ""
    @Published var balance: Double = 0
    @Published var transactionCount: Int = 0

    // MARK: - Internal

    private var state = ATMState()

    init() {
        atm_init(&state)
    }

    // MARK: - Authentication

    struct AuthError: Error {
        let code: Int
        var message: String {
            switch code {
            case 1: return "LUHN MOD-10 CHECK FAILED\nCard number invalid (checksum mismatch)"
            case 2: return "CARD NOT RECOGNIZED\nNo account found for this card"
            case 3: return "INCORRECT PIN\nHash mismatch: stored ≠ input"
            default: return "UNKNOWN ERROR"
            }
        }
    }

    func authenticate(card: String, pin: String) throws {
        guard let pinNum = UInt16(pin) else {
            throw AuthError(code: 3)
        }
        var errorCode: Int32 = 0
        let idx = atm_authenticate(&state, card, pinNum, &errorCode)
        if idx < 0 {
            throw AuthError(code: Int(errorCode))
        }
        isAuthenticated = true
        // Access account by index through pointer arithmetic on the tuple
        withUnsafeMutablePointer(to: &state.accounts) { ptr in
            let base = UnsafeMutableRawPointer(ptr)
                .assumingMemoryBound(to: ATMAccount.self)
            let acct = base.advanced(by: Int(idx))
            accountName = withUnsafePointer(to: &acct.pointee.name) { namePtr in
                namePtr.withMemoryRebound(to: CChar.self, capacity: Int(ATM_NAME_LEN) + 1) {
                    String(cString: $0).trimmingCharacters(in: .whitespaces)
                }
            }
            accountType = withUnsafePointer(to: &acct.pointee.type) { typePtr in
                typePtr.withMemoryRebound(to: CChar.self, capacity: 9) {
                    String(cString: $0).trimmingCharacters(in: .whitespaces)
                }
            }
            balance = acct.pointee.balance
        }
    }

    func logout() {
        atm_logout(&state)
        isAuthenticated = false
        accountName = ""
        accountType = ""
        balance = 0
    }

    // MARK: - Balance

    func refreshBalance() {
        var bal: Double = 0
        if atm_get_balance(&state, &bal) {
            balance = bal
        }
    }

    // MARK: - Withdrawal

    struct DispenseInfo {
        let bills: [(denomination: Int, count: Int)]
        let totalBills: Int
        let newBalance: Double
    }

    func withdraw(amount: Int) throws -> DispenseInfo {
        var errorCode: Int32 = 0
        let result = atm_withdraw(&state, Int32(amount), &errorCode)

        if !result.success {
            let msg: String
            switch errorCode {
            case 1: msg = "NOT LOGGED IN"
            case 2: msg = "INSUFFICIENT FUNDS"
            case 3: msg = "EXCEEDS $5,000 LIMIT"
            case 4: msg = "CANNOT DISPENSE EXACT AMOUNT"
            default: msg = "WITHDRAWAL FAILED"
            }
            throw NSError(domain: "ATM", code: Int(errorCode),
                          userInfo: [NSLocalizedDescriptionKey: msg])
        }

        refreshBalance()
        transactionCount = Int(state.txn_count)

        // Extract bill counts from tuple
        let billsTuple = result.bills
        let billCounts = [
            billsTuple.0, billsTuple.1, billsTuple.2,
            billsTuple.3, billsTuple.4, billsTuple.5
        ]

        let denominations = [1, 5, 10, 20, 50, 100]
        var bills: [(denomination: Int, count: Int)] = []
        for i in stride(from: 5, through: 0, by: -1) {
            if billCounts[i] > 0 {
                bills.append((denomination: denominations[i],
                              count: Int(billCounts[i])))
            }
        }

        return DispenseInfo(bills: bills,
                            totalBills: Int(result.total_bills),
                            newBalance: balance)
    }

    // MARK: - Deposit

    func deposit(amount: Double) throws -> Double {
        var errorCode: Int32 = 0
        let newBal = atm_deposit(&state, amount, &errorCode)
        if errorCode != 0 {
            throw NSError(domain: "ATM", code: Int(errorCode),
                          userInfo: [NSLocalizedDescriptionKey: "NOT LOGGED IN"])
        }
        refreshBalance()
        transactionCount = Int(state.txn_count)
        return newBal
    }

    // MARK: - Benford Analysis

    struct BenfordInfo {
        let digits: [(digit: Int, observed: Double, expected: Double)]
        let chiSquared: Double
        let fraudDetected: Bool
        let txnCount: Int
    }

    func benfordAnalysis() throws -> BenfordInfo {
        var errorCode: Int32 = 0
        let result = atm_benford_analyze(&state, &errorCode)

        if errorCode != 0 {
            throw NSError(domain: "ATM", code: 1,
                          userInfo: [NSLocalizedDescriptionKey:
                            "Need ≥ 10 transactions (have \(state.txn_count))"])
        }

        let obsTuple = result.observed
        let expTuple = result.expected
        let obs = [obsTuple.0, obsTuple.1, obsTuple.2, obsTuple.3,
                   obsTuple.4, obsTuple.5, obsTuple.6, obsTuple.7, obsTuple.8]
        let exp = [expTuple.0, expTuple.1, expTuple.2, expTuple.3,
                   expTuple.4, expTuple.5, expTuple.6, expTuple.7, expTuple.8]

        var digits: [(digit: Int, observed: Double, expected: Double)] = []
        for i in 0..<9 {
            digits.append((digit: i + 1, observed: obs[i], expected: exp[i]))
        }

        return BenfordInfo(digits: digits,
                           chiSquared: result.chi_squared,
                           fraudDetected: result.fraud_detected,
                           txnCount: Int(result.txn_count))
    }

    // MARK: - Luhn (exposed for UI feedback)

    static func luhnValidate(card: String) -> Bool {
        return atm_luhn_validate(card)
    }
}
