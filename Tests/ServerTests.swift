// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import Testing

@testable import EchoesCore

struct ServerTests {
    @Test(arguments: [
        ("my-pc.example.ts.net", "http://my-pc.example.ts.net"),
        (" 192.168.1.20:8081 ", "http://192.168.1.20:8081"),
        ("https://my-pc.example.ts.net/v1/", "https://my-pc.example.ts.net"),
        ("http://localhost:8081/v1/models?reload=1", "http://localhost:8081"),
    ])
    func addresses(typed: String, expected: String) {
        #expect(URL(serverAddress: typed)?.absoluteString == expected)
    }

    @Test(arguments: ["", "   ", "http://", "not an address"])
    func badAddresses(typed: String) {
        #expect(URL(serverAddress: typed) == nil)
    }

    @Test func modelStates() throws {
        let json = """
            {"data": [
                {"id": "a", "tags": ["fast"], "status": {"value": "loaded"}, "meta": {"n_ctx": 4096}},
                {"id": "b", "status": {"value": "sleeping"}},
                {"id": "c", "status": {"value": "unloaded", "failed": true}},
                {"id": "d", "architecture": {"input_modalities": ["text", "image"]}}
            ]}
            """
        let models = try JSONDecoder().decode(ModelList.self, from: Data(json.utf8)).data
        #expect(models.map(\.state) == [.loaded, .unloaded, .failed, .loaded])
        #expect(models.map(\.seesPictures) == [false, false, false, true])
        #expect(models.map(\.meta?.context) == [4096, nil, nil, nil])
        #expect(models.first?.tags == ["fast"])
    }
}
