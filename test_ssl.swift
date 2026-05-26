import Foundation

class UnsafeSessionDelegate: NSObject, URLSessionDelegate {
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard let trust = challenge.protectionSpace.serverTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }
}

let delegate = UnsafeSessionDelegate()
let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
let url = URL(string: "https://api.postalpincode.in/pincode/560001")!

let sem = DispatchSemaphore(value: 0)
let task = session.dataTask(with: url) { data, response, error in
    if let error = error {
        print("Error:", error)
    } else if let data = data {
        print("Data:", String(data: data, encoding: .utf8)!)
    }
    sem.signal()
}
task.resume()
sem.wait()
