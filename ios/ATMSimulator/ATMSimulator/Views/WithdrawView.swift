import SwiftUI

struct WithdrawView: View {
    @EnvironmentObject var engine: ATMEngine
    @Environment(\.dismiss) var dismiss
    @State private var amount = ""
    @State private var result: ATMEngine.DispenseInfo?
    @State private var errorMessage = ""
    @State private var showError = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("WITHDRAW")
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                    Spacer()
                    Button("CLOSE") { dismiss() }
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(.green.opacity(0.5))
                }
                .padding(.top, 20)

                if let result = result {
                    // Dispense result
                    dispensingResult(result)
                } else {
                    // Input form
                    withdrawForm
                }

                Spacer()
            }
            .padding(.horizontal, 24)
        }
    }

    private var withdrawForm: some View {
        VStack(spacing: 20) {
            // DP explanation
            VStack(alignment: .leading, spacing: 4) {
                Text("DYNAMIC PROGRAMMING")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(.green.opacity(0.6))
                Text("dp[i] = min(dp[i − dⱼ] + 1)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.green.opacity(0.3))
                Text("Guarantees minimum bills. Greedy fails.")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.green.opacity(0.3))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 20)

            // Quick amounts
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3),
                      spacing: 10) {
                ForEach([20, 40, 60, 100, 200, 500], id: \.self) { val in
                    Button(action: { amount = "\(val)" }) {
                        Text("$\(val)")
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green.opacity(0.05))
                            .overlay(RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.green.opacity(0.2)))
                    }
                }
            }

            // Custom amount
            VStack(alignment: .leading, spacing: 6) {
                Text("CUSTOM AMOUNT (WHOLE $)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.green.opacity(0.5))
                TextField("", text: $amount)
                    .font(.system(size: 22, design: .monospaced))
                    .foregroundColor(.green)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(Color.green.opacity(0.05))
                    .overlay(RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.green.opacity(0.3)))
            }

            Button(action: doWithdraw) {
                Text("DISPENSE")
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(Color.green)
                    .cornerRadius(4)
            }
            .disabled(Int(amount) == nil || Int(amount)! <= 0)

            if showError {
                Text(errorMessage)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.red)
            }
        }
    }

    private func dispensingResult(_ info: ATMEngine.DispenseInfo) -> some View {
        VStack(spacing: 16) {
            Text("DISPENSED")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.green.opacity(0.5))
                .padding(.top, 24)

            Text("$\(amount)")
                .font(.system(size: 40, weight: .bold, design: .monospaced))
                .foregroundColor(.green)

            Text("\(info.totalBills) BILLS (DP-OPTIMAL)")
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(.green.opacity(0.6))

            // Bill breakdown
            VStack(spacing: 8) {
                ForEach(info.bills, id: \.denomination) { bill in
                    HStack {
                        Text("$\(bill.denomination)")
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                        Spacer()
                        Text("× \(bill.count)")
                            .font(.system(size: 18, design: .monospaced))
                            .foregroundColor(.green.opacity(0.7))
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(Color.green.opacity(0.03))
                    .overlay(RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.green.opacity(0.1)))
                }
            }
            .padding(.top, 8)

            Button(action: { dismiss() }) {
                Text("DONE")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(.green)
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .overlay(RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.green.opacity(0.3)))
            }
            .padding(.top, 16)
        }
    }

    private func doWithdraw() {
        guard let amt = Int(amount), amt > 0 else { return }
        do {
            result = try engine.withdraw(amount: amt)
            showError = false
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
