//
//  ParsedInvoice.swift
//  GarageBook
//
//  What the AI reads from an invoice photo, and how it fills the service form.
//  Every field is optional: the AI leaves out what it can't find.
//

import Foundation

struct ParsedPart: Codable {
    var name: String?
    var brand: String?
    var partNumber: String?
    var price: Double?
    var quantity: Double?
}

struct ParsedInvoice: Codable {
    var title: String?
    var category: String?
    var date: String?          // "yyyy-MM-dd"
    var mileage: Double?       // km
    var totalCost: Double?
    var notes: String?
    var parts: [ParsedPart]?

    /// True when the AI found at least something useful.
    var hasContent: Bool {
        let hasTitle = !(title ?? "").trimmingCharacters(in: .whitespaces).isEmpty
        return hasTitle || totalCost != nil || mileage != nil || date != nil || !(parts ?? []).isEmpty
    }

    var parsedDate: Date? {
        guard let date else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: date.trimmingCharacters(in: .whitespaces))
    }

    /// Reads the JSON the AI sent back. Tolerates ```json fences around it.
    static func decode(fromAIText text: String) throws -> ParsedInvoice {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            cleaned = cleaned
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard let data = cleaned.data(using: .utf8) else { throw GeminiError.unreadableAnswer }
        do {
            return try JSONDecoder().decode(ParsedInvoice.self, from: data)
        } catch {
            throw GeminiError.unreadableAnswer
        }
    }
}

extension ServiceRecordDraft {
    /// Fills the form from the invoice. Only fields the AI found are changed.
    /// The user always reviews the form before saving.
    mutating func apply(_ invoice: ParsedInvoice, photo: Data) {
        if let title = invoice.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
            self.title = title
        }
        if let raw = invoice.category?.lowercased(), let category = ServiceCategory(rawValue: raw) {
            self.category = category
        }
        if let date = invoice.parsedDate { self.date = date }
        if let mileage = invoice.mileage, mileage >= 0 { self.mileage = Int(mileage) }
        if let cost = invoice.totalCost, cost >= 0 { self.cost = cost }
        if let notes = invoice.notes?.trimmingCharacters(in: .whitespacesAndNewlines), !notes.isEmpty {
            self.notes = notes
        }
        if let found = invoice.parts {
            let drafts = found.compactMap { part -> PartDraft? in
                guard let name = part.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
                return PartDraft(
                    name: name,
                    brand: part.brand ?? "",
                    partNumber: part.partNumber ?? "",
                    price: max(part.price ?? 0, 0),
                    quantity: max(Int(part.quantity ?? 1), 1)
                )
            }
            if !drafts.isEmpty { self.parts = drafts }
        }
        receiptPhotoData = photo   // keep the invoice photo as the receipt
    }
}
