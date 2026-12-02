//
//  GeminiService.swift
//  GarageBook
//
//  Sends an invoice photo to the Gemini API (free tier) and gets the service details back.
//  URLSession + async/await + Codable. The API key comes from Secrets.plist, which is git-ignored.
//

import Foundation

// MARK: - Errors

enum GeminiError: LocalizedError {
    case missingKey
    case invalidKey
    case rateLimited
    case network(String)
    case server(String)
    case unreadableAnswer
    case nothingFound

    var errorDescription: String? {
        switch self {
        case .missingKey:
            return "No Gemini API key found. Copy Secrets.example.plist to Secrets.plist, add your free key from Google AI Studio, then run the app again."
        case .invalidKey:
            return "Gemini rejected the API key. Check the key in Secrets.plist."
        case .rateLimited:
            return "The free Gemini limit was reached. Wait a minute and try again."
        case .network(let message):
            return "Could not reach Gemini. Check your internet connection. (\(message))"
        case .server(let message):
            return "Gemini returned an error: \(message)"
        case .unreadableAnswer:
            return "The AI answered in a format we could not read. Try again or fill the form by hand."
        case .nothingFound:
            return "Could not find service details in that photo. Try a clearer, straight-on photo of the invoice."
        }
    }
}

// MARK: - API key

enum GeminiKey {
    /// The key from Secrets.plist, or nil if the file or the key is missing.
    static var value: String? {
        guard let url = Bundle.main.url(forResource: "Secrets", withExtension: "plist"),
              let values = NSDictionary(contentsOf: url),
              let key = values["GEMINI_API_KEY"] as? String,
              !key.isEmpty, key != "YOUR_KEY_HERE"
        else { return nil }
        return key
    }
}

// MARK: - Contract

/// The ViewModel only knows this protocol, so the scan can be replaced by a fake in tests or previews.
protocol InvoiceScanning {
    func parseInvoice(jpegData: Data) async throws -> ParsedInvoice
}

// MARK: - Gemini implementation

struct GeminiInvoiceService: InvoiceScanning {
    /// Tried in this order. If one is not available on the free tier for this key, the next one is used.
    private let models = ["gemini-3.5-flash-lite", "gemini-3.8-flash", "gemini-3.1-flash-lite"]

    private let prompt = """
    You read invoices and receipts from car and motorcycle repair shops, parts stores and gas stations.
    Return ONLY one JSON object, no other text, with exactly these keys:
    - "title": short name of the service, for example "Oil change" (string or null)
    - "category": one of "oil", "tires", "brakes", "fuel", "mod", "other"
    - "date": the invoice date as "YYYY-MM-DD" (string or null)
    - "mileage": odometer reading in kilometres, converted from miles if needed (number or null)
    - "totalCost": the total amount paid, taxes included (number or null)
    - "notes": anything else useful in one short sentence (string or null)
    - "parts": array of objects with "name", "brand", "partNumber", "price" (price of one unit) and "quantity"; an empty array if there are no parts
    Use null when a value is not on the invoice. Never guess.
    """

    func parseInvoice(jpegData: Data) async throws -> ParsedInvoice {
        guard let key = GeminiKey.value else { throw GeminiError.missingKey }

        var lastError: GeminiError = .server("No model answered.")
        for model in models {
            do {
                let text = try await send(jpegData: jpegData, model: model, key: key)
                let invoice = try ParsedInvoice.decode(fromAIText: text)
                guard invoice.hasContent else { throw GeminiError.nothingFound }
                return invoice
            } catch let error as GeminiError {
                switch error {
                case .invalidKey, .missingKey, .unreadableAnswer, .nothingFound, .network:
                    throw error                  // another model will not fix these
                case .rateLimited, .server:
                    lastError = error            // try the next model
                }
            }
        }
        throw lastError
    }

    // MARK: - Request

    private func send(jpegData: Data, model: String, key: String) async throws -> String {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent") else {
            throw GeminiError.server("Bad URL")
        }

        let body: [String: Any] = [
            "contents": [[
                "parts": [
                    ["inline_data": ["mime_type": "image/jpeg", "data": jpegData.base64EncodedString()]],
                    ["text": prompt]
                ]
            ]],
            "generationConfig": [
                "responseMimeType": "application/json",
                "temperature": 0
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw GeminiError.network(error.localizedDescription)
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let message = (try? JSONDecoder().decode(GeminiErrorEnvelope.self, from: data))?.error.message ?? "HTTP \(status)"
            if status == 429 { throw GeminiError.rateLimited }
            if message.localizedCaseInsensitiveContains("api key") { throw GeminiError.invalidKey }
            throw GeminiError.server(message)
        }

        let decoded = try? JSONDecoder().decode(GeminiResponse.self, from: data)
        guard let text = decoded?.candidates?.first?.content?.parts?.compactMap(\.text).joined(), !text.isEmpty else {
            throw GeminiError.unreadableAnswer
        }
        return text
    }
}

// MARK: - Response shapes (Codable)

private struct GeminiResponse: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable { let text: String? }
            let parts: [Part]?
        }
        let content: Content?
    }
    let candidates: [Candidate]?
}

private struct GeminiErrorEnvelope: Decodable {
    struct Detail: Decodable { let message: String }
    let error: Detail
}
