import Foundation

/// URL protocol subclass that intercepts network requests for testing.
///
/// Configure `MockURLProtocol.mockResponse` before each test to control
/// what the "server" returns. Then inject a URLSession that uses this protocol.
final class MockURLProtocol: URLProtocol {
    /// The mocked response data to return.
    static var mockData: Data?

    /// The mocked HTTP status code.
    static var mockStatusCode: Int = 200

    /// The mocked HTTP headers.
    static var mockHeaders: [String: String] = [:]

    /// An optional error to simulate a network failure.
    static var mockError: Error?

    /// Record all requests received (useful for assertions).
    static var receivedRequests: [URLRequest] = []

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        MockURLProtocol.receivedRequests.append(request)

        if let error = MockURLProtocol.mockError {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }

        guard let url = request.url else { return }
        guard let response = HTTPURLResponse(
            url: url,
            statusCode: MockURLProtocol.mockStatusCode,
            httpVersion: "HTTP/1.1",
            headerFields: MockURLProtocol.mockHeaders
        ) else { return }

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)

        if let data = MockURLProtocol.mockData {
            client?.urlProtocol(self, didLoad: data)
        }

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {
        // No-op for testing
    }

    /// Reset all mock state between tests.
    static func reset() {
        mockData = nil
        mockStatusCode = 200
        mockHeaders = [:]
        mockError = nil
        receivedRequests = []
    }
}
