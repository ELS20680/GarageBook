//
//  CategoryFilterBar.swift
//  GarageBook
//

import SwiftUI

/// A horizontal row of chips: All + one per service category.
struct CategoryFilterBar: View {
    @Binding var selected: ServiceCategory?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "All", systemImage: "square.grid.2x2.fill", isOn: selected == nil) {
                    selected = nil
                }
                ForEach(ServiceCategory.allCases) { category in
                    chip(title: category.displayName,
                         systemImage: category.systemImage,
                         isOn: selected == category) {
                        selected = (selected == category) ? nil : category
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func chip(title: String, systemImage: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .foregroundStyle(isOn ? Color.gbOnAccent : Color.primary)
                .background {
                    if isOn {
                        Capsule().fill(GBStyle.accentGradient)
                    } else {
                        Capsule().fill(Color.gbCard)
                            .overlay(Capsule().stroke(Color.gbCardBorder, lineWidth: 1))
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
