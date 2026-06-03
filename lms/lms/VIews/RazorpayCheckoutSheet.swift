import SwiftUI
import WebKit

struct RazorpayCheckoutWebView: UIViewRepresentable {

    let razorpayKey: String
    let orderId: String
    let amount: Int
    let email: String
    let contact: String

    let onSuccess: (String, String, String) -> Void
    let onFailure: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {

        let configuration = WKWebViewConfiguration()

        let contentController = WKUserContentController()

        contentController.add(
            context.coordinator,
            name: "paymentSuccess"
        )

        contentController.add(
            context.coordinator,
            name: "paymentFailure"
        )

        configuration.userContentController = contentController

        configuration.preferences.javaScriptEnabled = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true

        let webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        webView.navigationDelegate = context.coordinator

        webView.loadHTMLString(
            generateHTML(),
            baseURL: URL(string: "https://razorpay.com")
        )

        return webView
    }

    func updateUIView(
        _ uiView: WKWebView,
        context: Context
    ) {}

    private func generateHTML() -> String {

        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta name="viewport"
                  content="width=device-width, initial-scale=1.0">

            <script src="https://checkout.razorpay.com/v1/checkout.js"></script>
        </head>

        <body>

        <script>

        window.onerror = function(msg) {
            window.webkit.messageHandlers.paymentFailure.postMessage(
                "JS Error: " + msg
            );
        };

        var options = {

            key: "\(razorpayKey)",

            order_id: "\(orderId)",

            amount: "\(amount)",

            currency: "INR",

            name: "Navi Mudra",

            description: "EMI Payment",

            prefill: {
                email: "\(email)",
                contact: "\(contact)"
            },

            theme: {
                color: "#0F766E"
            },

            handler: function(response) {

                window.webkit.messageHandlers.paymentSuccess.postMessage({
                    paymentId: response.razorpay_payment_id,
                    orderId: response.razorpay_order_id,
                    signature: response.razorpay_signature
                });
            },

            modal: {
                ondismiss: function() {

                    window.webkit.messageHandlers.paymentFailure.postMessage(
                        "Payment Cancelled"
                    );
                }
            }
        };

        var rzp = new Razorpay(options);

        rzp.on('payment.failed', function(response) {

            window.webkit.messageHandlers.paymentFailure.postMessage(
                response.error.description
            );
        });

        document.addEventListener(
            "DOMContentLoaded",
            function() {

                setTimeout(function() {
                    rzp.open();
                }, 500);
            }
        );

        </script>

        </body>
        </html>
        """
    }

    class Coordinator: NSObject,
                       WKScriptMessageHandler,
                       WKNavigationDelegate {

        let parent: RazorpayCheckoutWebView

        init(_ parent: RazorpayCheckoutWebView) {
            self.parent = parent
        }

        func webView(
            _ webView: WKWebView,
            didFinish navigation: WKNavigation!
        ) {
            print("✅ Razorpay HTML Loaded")
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation!,
            withError error: Error
        ) {
            print("❌ WebView Error:", error)
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {

            if message.name == "paymentSuccess" {

                guard let dict =
                    message.body as? [String: Any]
                else {
                    return
                }

                let paymentId =
                    dict["paymentId"] as? String ?? ""

                let orderId =
                    dict["orderId"] as? String ?? ""

                let signature =
                    dict["signature"] as? String ?? ""

                parent.onSuccess(
                    paymentId,
                    orderId,
                    signature
                )
            }

            if message.name == "paymentFailure" {

                parent.onFailure(
                    message.body as? String ??
                    "Unknown Error"
                )
            }
        }
    }
}
