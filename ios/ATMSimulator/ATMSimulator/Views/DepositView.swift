import SwiftUI

struct DepositView: View {
    @EnvironmentObject var engine: ATMEngine
    @Environment(\.dismiss) var dismiss
    @State private var amount = ""
    @State private var deposited = false
    @State private var newBalance: Double = 0
    @State private var errorMessage = ""
    @State private var showError = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("DEPOSIT")
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                    Spacer()
                    Button("CLOSE") { dismiss() }
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(.green.opacity(0.5))
                }
                .padding(.top, 20)

                if deposited {
                    VStack(spacing: 16) {
                        Text("DEPOSITED")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.green.opacity(0.5))
                            .padding(.top, 40)

                        Text("$\(amount)")
                            .font(.system(size: 40, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)

                        let formatter = NumberFormatter()
                        Text("NEW BALANCE: \(formatCurrency(newBalance))")
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundColor(.green.opacity(0.6))

                        Button(action: { dismiss() }) {
                            Text("DONE")
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundColor(.green)
                                .frame(maxWidth: .infinity)
                                .padding(12)
                                .overlay(RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.green.opacity(0.3)))
                        }
                        .padding(.top, 20)
                    }
                } else {
                    VStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("DEPOSIT AMOUNT")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.green.opacity(0.5))
                            TextField("", text: $amount)
                                .font(.system(size: 22, design: .monospaced))
                                .foregroundColor(.green)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.plain)
                                .padding(12)
                                .background(Color.green.opacity(0.05))
                                .overlay(RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.green.opacity(0.3)))
                        }
                        .padding(.top, 30)

                        Button(action: doDeposit) {
                            Text("DEPOSIT")
                                .font(.system(size: 16, weight: .bold, design: .monospaced))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .padding(14)
                                .background(Color.green)
                                .cornerRadius(4)
                        }
                        .disabled(Double(amount) == nil || Double(amount)! <= 0)

                        if showError {
                            Text(errorMessage)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(.red)
                        }
                    }
                }

                Spacer()
            }
            .padding(.horizontal, 24)
        }
    }

    private func doDeposit() {
        guard let amt = Double(amount), amt > 0 else { return }
        do {
            newBalance = try engine.deposit(amount: amt)
            deposited = true
            showError = false
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }
}
