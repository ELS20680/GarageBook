//
//  PlaceholderScreen.swift
//  GarageBook
//
//  Temporary screen for tabs whose feature is not built yet.
//

import SwiftUI

struct PlaceholderScreen: View {
    let title: String
    let systemImage: String
    let message: String

    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label(title, systemImage: systemImage)
            } description: {
                Text(message)
            }
            .background(Color.gbBackground.ignoresSafeArea())
            .navigationTitle(title)
        }
    }
}
