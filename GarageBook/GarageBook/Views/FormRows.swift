//
//  FormRows.swift
//  GarageBook
//
//  Form rows with the label on the left and the value on the right.
//  An empty field shows a gray hint (e.g. "Honda"). A filled field shows the value in the accent color,
//  so it is always clear what each field is for and whether it still needs to be filled in.
//

import SwiftUI

/// A text field row: "Make    Honda".
struct FormTextRow: View {
    let label: String
    let prompt: String
    @Binding var text: String
    var capitalization: TextInputAutocapitalization = .words

    var body: some View {
        LabeledContent(label) {
            TextField("", text: $text, prompt: Text(prompt))
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(capitalization)
                .foregroundStyle(Color.gbAccent)
        }
    }
}

/// A whole-number row, e.g. mileage "98500 km". Empty (0) shows the hint.
struct FormNumberRow: View {
    let label: String
    let prompt: String
    var unit: String?
    @Binding var value: Int

    private var optionalValue: Binding<Int?> {
        Binding(get: { value == 0 ? nil : value }, set: { value = $0 ?? 0 })
    }

    var body: some View {
        LabeledContent(label) {
            HStack(spacing: 4) {
                TextField("", value: optionalValue, format: .number.grouping(.never), prompt: Text(prompt))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(Color.gbAccent)
                if let unit {
                    Text(unit).foregroundStyle(Color.gbSecondaryText)
                }
            }
        }
    }
}

/// A money row, e.g. "Total cost  $ 89.99". Empty (0) shows the hint.
struct FormAmountRow: View {
    let label: String
    var prompt = "0.00"
    @Binding var value: Double

    private var optionalValue: Binding<Double?> {
        Binding(get: { value == 0 ? nil : value }, set: { value = $0 ?? 0 })
    }

    var body: some View {
        LabeledContent(label) {
            HStack(spacing: 4) {
                Text("$").foregroundStyle(Color.gbSecondaryText)
                TextField("", value: optionalValue, format: .number.precision(.fractionLength(0...2)), prompt: Text(prompt))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(Color.gbAccent)
            }
        }
    }
}
