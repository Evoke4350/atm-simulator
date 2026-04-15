import SwiftUI

struct BenfordView: View {
    @EnvironmentObject var engine: ATMEngine
    @Environment(\.dismiss) var dismiss
    @State private var result: ATMEngine.BenfordInfo?
    @State private var errorMessage = ""

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    HStack {
                        Text("BENFORD'S LAW")
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                        Spacer()
                        Button("CLOSE") { dismiss() }
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.green.opacity(0.5))
                    }
                    .padding(.top, 20)

                    // Theory
                    VStack(alignment: .leading, spacing: 6) {
                        Text("FRAUD DETECTION")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(.green.opacity(0.6))
                        Text("P(d) = log₁₀(1 + 1/d)")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                        Text("Newcomb 1881 · Benford 1938 · Hill proof 1995")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.green.opacity(0.3))
                        Text("χ² goodness-of-fit, 8 DOF, α=0.01 → 16.919")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.green.opacity(0.3))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 16)

                    if let result = result {
                        analysisResult(result)
                    } else if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundColor(.yellow)
                            .padding(.top, 30)
                    }

                    Spacer().frame(height: 40)
                }
                .padding(.horizontal, 24)
            }
        }
        .onAppear {
            runAnalysis()
        }
    }

    private func analysisResult(_ info: ATMEngine.BenfordInfo) -> some View {
        VStack(spacing: 16) {
            Text("\(info.txnCount) TRANSACTIONS ANALYZED")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(.green.opacity(0.5))
                .padding(.top, 20)

            // Digit table
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("d")
                        .frame(width: 30, alignment: .center)
                    Text("OBSERVED")
                        .frame(width: 80, alignment: .trailing)
                    Text("EXPECTED")
                        .frame(width: 80, alignment: .trailing)
                    Spacer()
                }
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.green.opacity(0.5))
                .padding(.vertical, 6)

                Divider().background(Color.green.opacity(0.2))

                ForEach(info.digits, id: \.digit) { d in
                    HStack {
                        Text("\(d.digit)")
                            .frame(width: 30, alignment: .center)
                        Text(String(format: "%.1f%%", d.observed * 100))
                            .frame(width: 80, alignment: .trailing)
                        Text(String(format: "%.1f%%", d.expected * 100))
                            .frame(width: 80, alignment: .trailing)

                        // Bar comparison
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Rectangle()
                                    .fill(Color.green.opacity(0.1))
                                    .frame(width: geo.size.width)
                                Rectangle()
                                    .fill(barColor(observed: d.observed,
                                                   expected: d.expected))
                                    .frame(width: min(CGFloat(d.observed / 0.35)
                                                      * geo.size.width,
                                                      geo.size.width))
                            }
                        }
                        .frame(height: 12)
                    }
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.green)
                    .padding(.vertical, 4)
                }
            }
            .padding(12)
            .background(Color.green.opacity(0.02))
            .overlay(RoundedRectangle(cornerRadius: 4)
                .stroke(Color.green.opacity(0.1)))

            // Chi-squared result
            VStack(spacing: 8) {
                HStack {
                    Text("χ² =")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.green.opacity(0.6))
                    Text(String(format: "%.4f", info.chiSquared))
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                }

                HStack {
                    Text("CRITICAL (p=0.01):")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.green.opacity(0.4))
                    Text("16.919")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(.green.opacity(0.6))
                }

                Text(info.fraudDetected ? "⚠ FRAUD ALERT" : "STATUS: NORMAL")
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundColor(info.fraudDetected ? .red : .green)
                    .padding(.top, 8)

                if info.fraudDetected {
                    Text("Transaction pattern deviates significantly\nfrom Benford's Law. Recommend manual review.")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.red.opacity(0.7))
                        .multilineTextAlignment(.center)
                } else {
                    Text("Transactions follow expected\nBenford distribution.")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.green.opacity(0.4))
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private func barColor(observed: Double, expected: Double) -> Color {
        let ratio = observed > 0 ? abs(observed - expected) / expected : 0
        if ratio > 0.5 { return .red.opacity(0.6) }
        if ratio > 0.25 { return .yellow.opacity(0.6) }
        return .green.opacity(0.4)
    }

    private func runAnalysis() {
        do {
            result = try engine.benfordAnalysis()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
