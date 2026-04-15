import SwiftUI

struct LoginView: View {
    @EnvironmentObject var engine: ATMEngine
    @State private var cardNumber = ""
    @State private var pin = ""
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var luhnStatus: Bool?

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header
                    VStack(spacing: 4) {
                        Text("MATH-POWERED ATM")
                            .font(.system(size: 28, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                        Text("SIMULATOR v1.0")
                            .font(.system(size: 16, weight: .medium, design: .monospaced))
                            .foregroundColor(.green.opacity(0.7))
                    }
                    .padding(.top, 40)

                    // Algorithm badges
                    VStack(alignment: .leading, spacing: 6) {
                        algorithmBadge("LUHN MOD-10", "Card Validation")
                        algorithmBadge("MODULAR ARITHMETIC", "PIN Hashing")
                        algorithmBadge("DYNAMIC PROGRAMMING", "Bill Dispensing")
                        algorithmBadge("BENFORD'S LAW", "Fraud Detection")
                    }
                    .padding(.top, 24)

                    Spacer().frame(height: 40)

                    // Card input
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("CARD NUMBER")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.green.opacity(0.6))
                            Spacer()
                            if let valid = luhnStatus {
                                Text(valid ? "LUHN ✓" : "LUHN ✗")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(valid ? .green : .red)
                            }
                        }

                        TextField("", text: $cardNumber)
                            .font(.system(size: 20, design: .monospaced))
                            .foregroundColor(.green)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(Color.green.opacity(0.05))
                            .overlay(RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.green.opacity(0.3)))
                            .onChange(of: cardNumber) { newValue in
                                cardNumber = String(newValue.prefix(16))
                                    .filter { $0.isNumber }
                                if cardNumber.count == 16 {
                                    luhnStatus = ATMEngine.luhnValidate(card: cardNumber)
                                } else {
                                    luhnStatus = nil
                                }
                            }
                    }

                    Spacer().frame(height: 20)

                    // PIN input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PIN")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.green.opacity(0.6))

                        SecureField("", text: $pin)
                            .font(.system(size: 20, design: .monospaced))
                            .foregroundColor(.green)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.plain)
                            .padding(12)
                            .background(Color.green.opacity(0.05))
                            .overlay(RoundedRectangle(cornerRadius: 4)
                                .stroke(Color.green.opacity(0.3)))
                            .onChange(of: pin) { newValue in
                                pin = String(newValue.prefix(4))
                                    .filter { $0.isNumber }
                            }

                        Text("H(p) = (p × 7919 + 104729) mod 99999989")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.green.opacity(0.3))
                    }

                    Spacer().frame(height: 30)

                    // Login button
                    Button(action: login) {
                        Text("AUTHENTICATE")
                            .font(.system(size: 16, weight: .bold, design: .monospaced))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(14)
                            .background(Color.green)
                            .cornerRadius(4)
                    }
                    .disabled(cardNumber.count != 16 || pin.count != 4)
                    .opacity(cardNumber.count == 16 && pin.count == 4 ? 1 : 0.4)

                    if showError {
                        Text(errorMessage)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.red)
                            .padding(.top, 12)
                            .multilineTextAlignment(.center)
                    }

                    Spacer()

                    // Test credentials
                    VStack(spacing: 2) {
                        Text("TEST: 4532015112830366 / 1234")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.green.opacity(0.3))
                    }
                    .padding(.bottom, 20)
                }
                .padding(.horizontal, 24)
            }
            .navigationBarHidden(true)
        }
    }

    private func algorithmBadge(_ name: String, _ desc: String) -> some View {
        HStack(spacing: 8) {
            Text("[×]")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.green)
            Text(name)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(.green.opacity(0.8))
            Text(desc)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.green.opacity(0.4))
        }
    }

    private func login() {
        do {
            try engine.authenticate(card: cardNumber, pin: pin)
            showError = false
        } catch let error as ATMEngine.AuthError {
            errorMessage = error.message
            showError = true
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
