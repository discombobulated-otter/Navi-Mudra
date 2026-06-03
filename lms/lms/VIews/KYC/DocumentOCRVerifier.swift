import Foundation
import Vision
import UIKit

public enum DocumentType {
    case aadhaarFront
    case aadhaarBack
    case panCard
}

public enum OCRVerificationResult {
    case valid(extractedText: String? = nil)
    case invalid(reason: String)
}

public class DocumentOCRVerifier {
    
    public static let shared = DocumentOCRVerifier()
    
    private init() {}
    
    /// Verifies the document image using Vision OCR.
    public func verifyDocument(_ image: UIImage, type: DocumentType) async -> OCRVerificationResult {
        guard let cgImage = image.cgImage else {
            return .invalid(reason: "Invalid image format.")
        }
        
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(returning: .invalid(reason: "OCR failed: \(error.localizedDescription)"))
                    return
                }
                
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: .invalid(reason: "Could not extract text."))
                    return
                }
                
                let extractedText = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
                
                let result = self.validateText(extractedText, for: type)
                continuation.resume(returning: result)
            }
            
            // For Indian documents, accurate text recognition is key
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: .invalid(reason: "Failed to perform OCR: \(error.localizedDescription)"))
            }
        }
    }
    
    private func validateText(_ text: String, for type: DocumentType) -> OCRVerificationResult {
        let upperText = text.uppercased()
        
        // Anti-Keywords to prevent mixing up documents
        let isPanCard = upperText.contains("INCOME TAX") || upperText.contains("PERMANENT ACCOUNT NUMBER")
        let isAadhaarCard = upperText.contains("AADHAAR") || upperText.contains("UIDAI")
        
        switch type {
        case .aadhaarFront:
            if isPanCard && !isAadhaarCard {
                return .invalid(reason: "This looks like a PAN card. Please upload an Aadhaar card.")
            }
            
            // Extract sequences of 12 or more digits (ignoring spaces) to avoid capturing 12 digits from a 16-digit VID
            let aadhaarRegex = try? NSRegularExpression(pattern: "(?<!\\d)(?:\\d[ \\t]*){12,}(?!\\d)")
            let nsRange = NSRange(upperText.startIndex..., in: upperText)
            let matches = aadhaarRegex?.matches(in: upperText, range: nsRange) ?? []
            
            var validAadhaarFound = false
            var extractedNumber = ""
            for match in matches {
                if let range = Range(match.range, in: upperText) {
                    let matchStr = String(upperText[range])
                    let digitsOnly = matchStr.filter { $0.isNumber }
                    if digitsOnly.count == 12 {
                        if Verhoeff.validate(number: digitsOnly) {
                            validAadhaarFound = true
                            extractedNumber = digitsOnly
                            break
                        }
                    }
                }
            }
            
            let hasAadhaarKeyword = isAadhaarCard || upperText.contains("GOVERNMENT OF INDIA")
            
            if validAadhaarFound && hasAadhaarKeyword {
                return .valid(extractedText: extractedNumber)
            } else if validAadhaarFound {
                // Technically valid Aadhaar number, but no keywords. We'll accept it as sometimes OCR misses small text.
                return .valid(extractedText: extractedNumber)
            } else {
                return .invalid(reason: "Could not find a valid 12-digit Aadhaar number. Please ensure the image is clear and not a fake.")
            }
            
        case .aadhaarBack:
            if isPanCard {
                return .invalid(reason: "This looks like a PAN card. Please upload the back of an Aadhaar card.")
            }
            
            // Check for valid Aadhaar number (sometimes printed on the back)
            let aadhaarRegex = try? NSRegularExpression(pattern: "(?<!\\d)(?:\\d[ \\t]*){12,}(?!\\d)")
            let matches = aadhaarRegex?.matches(in: upperText, range: NSRange(upperText.startIndex..., in: upperText)) ?? []
            var validAadhaarFound = false
            var extractedNumber = ""
            for match in matches {
                if let range = Range(match.range, in: upperText) {
                    let matchStr = String(upperText[range])
                    let digitsOnly = matchStr.filter { $0.isNumber }
                    if digitsOnly.count == 12 {
                        if Verhoeff.validate(number: digitsOnly) {
                            validAadhaarFound = true
                            extractedNumber = digitsOnly
                            break
                        }
                    }
                }
            }
            
            // Strong keywords that guarantee it's an Aadhaar
            let hasStrongKeyword = upperText.contains("UIDAI") || upperText.contains("AADHAAR") || upperText.contains("VID") || upperText.contains("1947") || upperText.contains("GOV.IN")
            
            // Address indicators
            let hasAddressKeyword = upperText.contains("ADDRESS") || upperText.contains("पता") || upperText.contains("S/O") || upperText.contains("W/O") || upperText.contains("D/O") || upperText.contains("C/O")
            
            // Pincode
            let pincodeRegex = try? NSRegularExpression(pattern: "\\b\\d{6}\\b")
            let hasPincode = pincodeRegex?.firstMatch(in: upperText, range: NSRange(upperText.startIndex..., in: upperText)) != nil
            
            if validAadhaarFound {
                return .valid(extractedText: extractedNumber)
            } else if hasStrongKeyword {
                return .valid()
            } else if hasAddressKeyword && hasPincode {
                return .valid()
            } else {
                return .invalid(reason: "Could not safely verify Aadhaar back. Please ensure the image clearly shows the address, PIN code, or UIDAI text.")
            }
            
        case .panCard:
            if isAadhaarCard && !isPanCard {
                return .invalid(reason: "This looks like an Aadhaar card. Please upload a PAN card.")
            }
            
            // PAN number pattern: 5 letters, 4 digits, 1 letter (e.g., ABCDE1234F)
            let panRegex = try? NSRegularExpression(pattern: "\\b[A-Z]{5}\\d{4}[A-Z]{1}\\b")
            let match = panRegex?.firstMatch(in: upperText, range: NSRange(upperText.startIndex..., in: upperText))
            let hasPanNumber = match != nil
            let extractedPan = match.flatMap { Range($0.range, in: upperText) }.map { String(upperText[$0]) } ?? ""
            
            let hasPanKeyword = isPanCard || upperText.contains("GOVT. OF INDIA") || upperText.contains("GOVT OF INDIA") || upperText.contains("PAN")
            
            if hasPanNumber && hasPanKeyword {
                return .valid(extractedText: extractedPan)
            } else if hasPanNumber {
                return .invalid(reason: "Found a PAN format, but missing keywords like 'Income Tax Department'. Ensure it's a valid PAN card.")
            } else {
                return .invalid(reason: "Could not find a valid PAN number format (e.g., ABCDE1234F). Please ensure the image is clear.")
            }
        }
    }
}

// MARK: - Verhoeff Algorithm for Aadhaar Validation
private struct Verhoeff {
    static let d = [
        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
        [1, 2, 3, 4, 0, 6, 7, 8, 9, 5],
        [2, 3, 4, 0, 1, 7, 8, 9, 5, 6],
        [3, 4, 0, 1, 2, 8, 9, 5, 6, 7],
        [4, 0, 1, 2, 3, 9, 5, 6, 7, 8],
        [5, 9, 8, 7, 6, 0, 4, 3, 2, 1],
        [6, 5, 9, 8, 7, 1, 0, 4, 3, 2],
        [7, 6, 5, 9, 8, 2, 1, 0, 4, 3],
        [8, 7, 6, 5, 9, 3, 2, 1, 0, 4],
        [9, 8, 7, 6, 5, 4, 3, 2, 1, 0]
    ]
    
    static let p = [
        [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
        [1, 5, 7, 6, 2, 8, 3, 0, 9, 4],
        [5, 8, 0, 3, 7, 9, 6, 1, 4, 2],
        [8, 9, 1, 6, 0, 4, 3, 5, 2, 7],
        [9, 4, 5, 3, 1, 2, 6, 8, 7, 0],
        [4, 2, 8, 6, 5, 7, 3, 9, 0, 1],
        [2, 7, 9, 3, 8, 0, 6, 4, 1, 5],
        [7, 0, 4, 6, 9, 1, 3, 2, 5, 8]
    ]
    
    static func validate(number: String) -> Bool {
        let trimmed = number.filter { $0.isWholeNumber }
        guard trimmed.count == 12 else { return false }
        var c = 0
        let reversedArray = Array(trimmed.reversed())
        for (i, char) in reversedArray.enumerated() {
            guard let n = char.wholeNumberValue else { return false }
            c = d[c][p[i % 8][n]]
        }
        return c == 0
    }
}
