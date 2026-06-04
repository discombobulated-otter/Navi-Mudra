import Foundation

let u = URL(string: "lms/documents/123.jpg")
if let u = u {
    print("absoluteString:", u.absoluteString)
} else {
    print("nil")
}
