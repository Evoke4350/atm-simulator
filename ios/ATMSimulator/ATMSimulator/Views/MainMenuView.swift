import SwiftUI

struct MainMenuView: View {
    @EnvironmentObject var engine: ATMEngine
    @State private var showWithdraw = false
    @State private var showDeposit = false
    @State private var showBenford = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(engine.accountName)
                                .font(.system(size: 18, weight: .bold, design: .monospaced))
                                .foregroundColor(.green)
                            Text(engine.accountType)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundColor(.green.opacity(0.5))
                        }
                        Spacer()
                        Button(action: { engine.logout() }) {
                            Text("LOGOUT")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.red.opacity(0.8))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .overlay(RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.red.opacity(0.3)))
                        }
                    }
                    .padding(.top, 20)

                    // Balance card
                    VStack(spacing: 8) {
                        Text("BALANCE")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundColor(.green.opacity(0.5))
                        Text(formatCurrency(engine.balance))
                            .font(.system(size: 36, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                    .background(Color.green.opacity(0.03))
                    .overlay(RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.green.opacity(0.15)))
                    .padding(.top, 24)

                    // Menu options
                    VStack(spacing: 12) {
                        menuButton("WITHDRAW", subtitle: "DP-Optimal Dispensing") {
                            showWithdraw = true
                        }
                        menuButton("DEPOSIT", subtitle: nil) {
                            showDeposit = true
                        }
                        menuButton("BENFORD ANALYSIS", subtitle: "Fraud Detection") {
                            showBenford = true
                        }
                    }
                    .padding(.top, 30)

                    Spacer()

                    if engine.transactionCount > 0 {
                        Text("\(engine.transactionCount) TXN LOGGED")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.green.opacity(0.3))
                            .padding(.bottom, 20)
                    }
                }
                .padding(.horizontal, 24)
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showWithdraw) {
                WithdrawView().environmentObject(engine)
            }
            .sheet(isPresented: $showDeposit) {
                DepositView().environmentObject(engine)
            }
            .sheet(isPresented: $showBenford) {
                BenfordView().environmentObject(engine)
            }
        }
    }

    private func menuButton(_ title: String, subtitle: String?,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                    if let sub = subtitle {
                        Text(sub)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.green.opacity(0.4))
                    }
                }
                Spacer()
                Text("→")
                    .font(.system(size: 18, design: .monospaced))
                    .foregroundColor(.green.opacity(0.3))
            }
            .padding(16)
            .background(Color.green.opacity(0.03))
            .overlay(RoundedRectangle(cornerRadius: 4)
                .stroke(Color.green.opacity(0.15)))
        }
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }
}
